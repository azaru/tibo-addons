// Rebuilds the PvP fights of a WoW combat log (Logs/WoWCombatLog-*.txt, advanced logging on).
// A fight is every exchange between the log owner (unit flags 0x511) and hostile players with no pause longer
// than GAP seconds. Field numbers below are 1-based positions in a log line after the timestamp (1 = event name).
import { crossRecord } from "./hekili.js";

const GAP = 30;
const IDLE = 2; // seconds between two of the owner's casts that count as a gap
const SHOW_TICKS = new Set(["Death Mark"]); // periodic damage worth an event of its own
// Debuffs that stop the victim from acting. A gap is explained when these or Stealth cover all of it but IDLE
// seconds, or when a press in it failed for a control reason. Hand-made list: the log does not say what a debuff does.
const CONTROL = new Set([
    "Blind", "Cheap Shot", "Kidney Shot", "Gouge", "Sap", "Hammer of Justice", "Repentance", "Polymorph",
    "Fear", "Psychic Scream", "Howl of Terror", "Death Coil", "Seduction", "Intimidating Shout", "Charge Stun",
    "Intercept Stun", "Concussion Blow", "Bash", "Pounce", "Hibernate", "Scatter Shot", "Freezing Trap Effect",
    "Wyvern Sting", "War Stomp", "Mind Control", "Intimidation",
]);
const CONTROL_FAIL = /stunned|disoriented|fleeing|feared|incapacitated|confused|charmed|pacified|silenced/i;
// Fail reasons that describe the fight itself: they count even on a spell a macro tries on its own.
const WORLD_FAIL = /out of range|in front|not enough|line of sight/i;

// Quote-aware split; null for a line cut short (the client flushes the log in blocks).
function split(s) {
    const out = [null];
    let i = 0;
    while (i <= s.length) {
        if (s[i] === '"') {
            const j = s.indexOf('"', i + 1);
            if (j < 0) return null;
            out.push(s.slice(i + 1, j));
            i = j + 2;
        } else {
            let j = s.indexOf(",", i);
            if (j < 0) j = s.length;
            out.push(s.slice(i, j));
            i = j + 1;
        }
    }
    return out;
}

const has = (flags, mask) => (Number(flags) & mask) === mask;
const isPlayer = (guid) => guid.startsWith("Player-");
const hostilePlayer = (guid, flags) => isPlayer(guid) && has(flags, 0x440);
const hostilePet = (guid, flags) => !isPlayer(guid) && has(flags, 0x140) && (Number(flags) & 0x3000) !== 0;
const short = (name) => name.replace(/-.*/, "");
const round = (n) => Math.round(n * 100) / 100;

function readEvents(text) {
    const events = [];
    const line = /^(\d+)\/(\d+)\/(\d+) (\d+):(\d+):([\d.]+) {2}(.*)$/;
    for (const raw of text.split(/\r?\n/)) {
        const m = line.exec(raw);
        const f = m && split(m[7]);
        if (!f || f.length < 10 || f[1] === "SWING_DAMAGE_LANDED") continue;
        f.t = Date.UTC(+m[3], +m[1] - 1, +m[2], +m[4], +m[5], 0) / 1000 + Number(m[6]);
        f.clock = `${m[4].padStart(2, "0")}:${m[5]}:${m[6].slice(0, 4).padStart(4, "0")}`;
        f.date = `${m[3]}-${m[1].padStart(2, "0")}-${m[2].padStart(2, "0")}`;
        events.push(f);
    }
    return events;
}

// [owner GUID, opponent GUID] when the event is an exchange between the log owner and a hostile player.
function exchange(f) {
    if (has(f[4], 0x511) && hostilePlayer(f[6], f[8])) return [f[2], f[6], f[3], f[7]];
    if (has(f[8], 0x511) && hostilePlayer(f[2], f[4])) return [f[6], f[2], f[7], f[3]];
    return null;
}

function findFights(events) {
    const fights = [];
    events.forEach((f, i) => {
        const x = exchange(f);
        if (!x) return;
        let cur = fights[fights.length - 1];
        if (!cur || f.t - cur.stop > GAP || cur.owner !== x[0]) {
            cur = { first: i, start: f.t, owner: x[0], ownerName: short(x[2]), ownerFull: x[2], opps: new Map() };
            fights.push(cur);
        }
        cur.last = i;
        cur.stop = f.t;
        if (!cur.opps.has(x[1])) cur.opps.set(x[1], short(x[3]));
    });
    return fights;
}

function build(events, fight, index, macro) {
    const { owner, opps } = fight;
    const unit = (guid) => guid === owner || opps.has(guid);
    const rel = (f) => round(f.t - fight.start);
    const out = [];
    const recent = new Map(); // collapses repeated identical lines (key spam)
    const hp = new Map();
    const open = new Map();
    const auras = [];
    const energy = [];
    const stealth = []; // [from, to] spans of the owner in Stealth
    let stealthFrom = null;
    const damage = [{ total: 0, rows: new Map(), missed: 0 }, { total: 0, rows: new Map(), missed: 0 }];
    const died = [];

    const emit = (f, side, who, kind, text, extra = {}) => {
        const key = `${who}|${kind}|${text}`;
        const last = recent.get(key);
        if (kind !== "cast" && last && f.t - last.abs < 2) {
            last.count += 1;
            last.abs = f.t;
            last.until = rel(f);
            return;
        }
        const e = { t: rel(f), clock: f.clock, side, who, kind, text, count: 1, abs: f.t, ...extra };
        recent.set(key, e);
        out.push(e);
    };

    let last = fight.last;
    while (events[last + 1] && events[last + 1].t - fight.stop < 2) last += 1; // deaths come just after
    let end = round(fight.stop - fight.start);

    for (let i = fight.first; i <= last; i += 1) {
        const f = events[i];
        const ev = f[1], src = f[2], dst = f[6];
        const swing = ev.startsWith("SWING");
        const base = swing ? 10 : 13; // first field of the advanced block
        const advanced = ev.includes("DAMAGE") || ev.includes("HEAL") || ev === "SPELL_CAST_SUCCESS" || ev === "SPELL_ENERGIZE";
        if (advanced && f[base] && unit(f[base]) && Number(f[base + 3]) > 0) {
            if (!hp.has(f[base])) hp.set(f[base], []);
            hp.get(f[base]).push({ t: rel(f), hp: Number(f[base + 2]), max: Number(f[base + 3]) });
        }
        const spell = swing ? "white" : f[11];
        const side = src === owner ? "me" : "them";
        const who = unit(src) ? short(f[3]) : null;
        const between = (src === owner && opps.has(dst)) || (opps.has(src) && dst === owner);
        const petHit = dst === owner && hostilePet(src, f[4]);

        if (dst === owner && spell === "Stealth" && ev === "SPELL_AURA_APPLIED") stealthFrom = rel(f);
        if (dst === owner && spell === "Stealth" && ev === "SPELL_AURA_REMOVED") {
            stealth.push([stealthFrom ?? 0, rel(f)]);
            stealthFrom = null;
        }

        if (ev === "SPELL_CAST_SUCCESS" && unit(src)) {
            const extra = { spell };
            if (dst !== src && f[7] !== "nil") extra.target = short(f[7]);
            if (src === owner) {
                const kind = f[23] || "", power = (f[24] || "").split("|"), max = (f[25] || "").split("|");
                if (kind.startsWith("3") && power[0] !== "") {
                    extra.energy = Number(power[0]);
                    extra.maxEnergy = Number(max[0]);
                    energy.push({ t: rel(f), value: extra.energy, max: extra.maxEnergy, spell });
                }
                if (kind.includes("|4") && power[1] !== undefined) {
                    extra.points = Number(power[1]);
                    extra.spent = Number((f[26] || "").split("|")[1] ?? NaN);
                }
            }
            emit(f, side, who, "cast", spell, extra);
        } else if (ev === "SPELL_CAST_START" && opps.has(src)) {
            emit(f, side, who, "caststart", spell, { spell });
        } else if (ev === "SPELL_CAST_FAILED" && src === owner && f[13] !== "Not yet recovered") {
            // A spell a TiboRoleBind macro tries on every press of another key fails all the time without being a mistake.
            emit(f, side, who, "fail", `${spell}: ${f[13] || "?"}`, { spell, reason: f[13] || "?", macro: macro.has(spell.toLowerCase()) && !WORLD_FAIL.test(f[13] || "") && !CONTROL_FAIL.test(f[13] || "") });
        } else if (ev === "SPELL_MISSED" && between) {
            emit(f, side, who, "miss", `${spell}: ${f[13] || "?"}`, { spell, reason: f[13] || "?" });
        } else if (ev === "SWING_MISSED" && between) {
            damage[src === owner ? 0 : 1].missed += 1;
        } else if ((ev.endsWith("_DAMAGE") || ev === "DAMAGE_SHIELD") && (between || petHit)) {
            const amount = Number(f[base + 19]) || 0;
            const d = damage[src === owner ? 0 : 1];
            const label = petHit ? `${spell} (pet ${short(f[3])})` : spell;
            const row = d.rows.get(label) || { spell: label, amount: 0, hits: 0, crits: 0 };
            row.amount += amount;
            row.hits += 1;
            if (f[base + 26] === "1") row.crits += 1;
            d.rows.set(label, row);
            d.total += amount;
            if (SHOW_TICKS.has(spell) && between) emit(f, side, who, "payout", `${spell} pays ${amount}`, { spell, amount });
        } else if (ev === "SPELL_HEAL" && unit(src)) {
            emit(f, side, who, "heal", `${spell} heals ${Number(f[32]) || 0}`, { spell, amount: Number(f[32]) || 0 });
        } else if (ev === "SPELL_AURA_APPLIED" && between && f[13] === "DEBUFF") {
            open.set(dst + spell, { spell, by: side, who, on: short(f[7]), start: rel(f), control: CONTROL.has(spell) });
        } else if (ev === "SPELL_AURA_REMOVED" && between && f[13] === "DEBUFF" && open.has(dst + spell)) {
            const a = open.get(dst + spell);
            open.delete(dst + spell);
            a.end = rel(f);
            auras.push(a);
            emit(f, side, who, "auraend", `${spell} ends on ${a.on} after ${(a.end - a.start).toFixed(1)} s`, { spell, on: a.on, lasted: round(a.end - a.start) });
        } else if (ev === "UNIT_DIED" && unit(dst)) {
            died.push(short(f[7]));
            if (!hp.has(dst)) hp.set(dst, []);
            hp.get(dst).push({ t: rel(f), hp: 0, max: hp.get(dst).at(-1)?.max ?? 1 });
            emit(f, dst === owner ? "me" : "them", short(f[7]), "death", "dies");
        }
    }
    end = Math.max(end, ...out.map((e) => e.t));
    for (const a of open.values()) auras.push({ ...a, end, open: true });
    if (stealthFrom !== null) stealth.push([stealthFrom, end]);
    auras.sort((a, b) => a.start - b.start);
    for (const e of out) delete e.abs;

    // Gaps between the owner's casts, with what the log shows about each one.
    const casts = out.filter((e) => e.side === "me" && e.kind === "cast");
    const gaps = [];
    for (let i = 1; i < casts.length; i += 1) {
        const a = casts[i - 1].t, b = casts[i].t;
        if (b - a <= IDLE) continue;
        const notes = [];
        let explained = false, covered = 0; // seconds of the gap spent under control or in Stealth
        for (const au of auras) {
            if (au.by !== "them" || !au.control) continue;
            const overlap = Math.min(b, au.end) - Math.max(a, au.start);
            if (overlap >= 0.5) {
                notes.push(`${au.spell} ${overlap.toFixed(1)} s`);
                covered += overlap;
            }
        }
        const reasons = new Map();
        for (const e of out) {
            if (e.kind === "fail" && !e.macro && e.t > a && e.t <= b) reasons.set(e.reason, (reasons.get(e.reason) || 0) + e.count);
        }
        for (const [reason, count] of reasons) {
            notes.push(`${reason}${count > 1 ? ` x${count}` : ""}`);
            if (CONTROL_FAIL.test(reason)) explained = true;
        }
        for (const [from, to] of stealth) {
            const overlap = Math.min(b, to) - Math.max(a, from);
            if (overlap >= 1) {
                notes.push("Stealth");
                covered += overlap;
            }
        }
        if (b - a - covered <= IDLE) explained = true;
        // Energy is only known at each press: a gap that ends on a press at the maximum wasted regeneration.
        const reading = energy.find((s) => s.t === b);
        const capped = !explained && Boolean(reading) && reading.value >= reading.max;
        if (capped) reading.capped = true;
        gaps.push({ start: a, end: b, length: round(b - a), explained, capped, notes });
    }

    const table = (d) => ({
        total: d.total,
        missed: d.missed,
        rows: [...d.rows.values()].sort((a, b) => b.amount - a.amount),
    });
    const units = [{ guid: owner, name: fight.ownerName, side: "me" }];
    for (const [guid, name] of opps) units.push({ guid, name, side: "them" });
    return {
        index,
        date: events[fight.first].date,
        clock: events[fight.first].clock,
        duration: end,
        owner: fight.ownerName,
        ownerFull: fight.ownerFull,
        startAbs: fight.start,
        opponents: [...opps.values()],
        died,
        events: out,
        auras,
        gaps,
        energy,
        hp: units.map((u) => ({ name: u.name, side: u.side, points: hp.get(u.guid) || [] })),
        dealt: table(damage[0]),
        taken: table(damage[1]),
    };
}

// options.macro: lower-case names of the spells TiboRoleBind macros try on their own.
// options.record(owner's full name): rows of that character's TiboRoleBind recording (lib/hekili.js), or nothing.
export function parseLog(text, options = {}) {
    const events = readEvents(text);
    const fights = findFights(events).map((fight, i) => build(events, fight, i + 1, options.macro || new Set()));
    for (const fight of fights) {
        const rows = options.record && options.record(fight.ownerFull);
        if (rows && rows.length) crossRecord(fight, rows);
    }
    return fights;
}
