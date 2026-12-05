// Crosses a fight with TiboRoleBind's recording (TiboRoleBindCharDB.record, written by TiboRoleBind's Record.lua): what Hekili
// asked for at each moment, the player's own casts and the game's loss-of-control notices.
// A row is "<wall clock seconds>|<kind>|<fields>": C|spell (own cast), R|display|spell (first recommendation of a
// Hekili display changed; empty spell: none), L|type|spell|seconds (loss of control began).

const WINDOW = 0.6; // a press matches what Hekili showed at any point in this many seconds before it
const round = (n) => Math.round(n * 100) / 100;
const same = (a, b) => a.toLowerCase() === b.toLowerCase();

// Rows of the saved-variables file, on the clock the combat log uses (local wall clock read as if it were UTC).
export function parseRecord(text) {
    const rows = [];
    for (const m of text.matchAll(/"(\d+\.\d+)\|([CRL])\|([^"\n]*)"/g)) {
        const d = new Date(Number(m[1]) * 1000);
        const abs = Date.UTC(d.getFullYear(), d.getMonth(), d.getDate(), d.getHours(), d.getMinutes(), d.getSeconds(), d.getMilliseconds()) / 1000;
        rows.push({ abs, kind: m[2], f: m[3].split("|") });
    }
    return rows;
}

// Adds fight.hekili, a verdict to each of the owner's casts and what Hekili asked for during each gap.
// Does nothing when the recording does not cover the fight.
export function crossRecord(fight, rows) {
    const from = fight.startAbs - 15, to = fight.startAbs + fight.duration + 15;
    const near = rows.filter((r) => r.abs >= from && r.abs <= to);
    const casts = fight.events.filter((e) => e.side === "me" && e.kind === "cast");

    // The recording's clock is only good to the second: the casts both sides saw give the exact shift.
    const deltas = [];
    for (const c of casts) {
        let best = null;
        for (const r of near) {
            if (r.kind !== "C" || !same(r.f[0], c.spell)) continue;
            const d = r.abs - (fight.startAbs + c.t);
            if (Math.abs(d) <= 1.5 && (best === null || Math.abs(d) < Math.abs(best))) best = d;
        }
        if (best !== null) deltas.push(best);
    }
    if (deltas.length < Math.min(3, casts.length) || !deltas.length) return;
    deltas.sort((a, b) => a - b);
    const shift = deltas[Math.floor(deltas.length / 2)];
    const rel = (r) => r.abs - shift - fight.startAbs;

    // What each display showed over time: the last change before the fight sets the opening state.
    const spans = {};
    const changes = rows.filter((r) => r.kind === "R" && r.abs <= to);
    for (const r of changes) {
        const list = (spans[r.f[0]] ||= []);
        const t = rel(r);
        if (list.length) list[list.length - 1].end = t;
        list.push({ start: t, end: fight.duration, spell: r.f[1] || "" });
    }
    const clip = (list = []) => list
        .filter((s) => s.spell && s.end > 0 && s.start < fight.duration)
        .map((s) => ({ start: round(Math.max(0, s.start)), end: round(Math.min(fight.duration, s.end)), spell: s.spell }));
    const primary = clip(spans.Primary);
    const others = [...clip(spans.Defensives), ...clip(spans.Interrupts)];
    // Verdicts read the spans as recorded: what was on screen just before the opening press counts for it.
    const named = (list = []) => list.filter((s) => s.spell);
    const allPrimary = named(spans.Primary);
    const allOthers = [...named(spans.Defensives), ...named(spans.Interrupts)];
    const shown = (list, a, b) => list.filter((s) => s.start <= b && s.end >= a);

    let matched = 0, judged = 0;
    for (const c of casts) {
        const asked = shown(allPrimary, c.t - WINDOW, c.t + 0.05);
        const extra = shown(allOthers, c.t - WINDOW, c.t + 0.05);
        if (!asked.length && !extra.length) {
            c.hekili = { state: "none" };
            continue;
        }
        judged += 1;
        if ([...asked, ...extra].some((s) => same(s.spell, c.spell))) {
            c.hekili = { state: "match" };
            matched += 1;
        } else {
            c.hekili = { state: "other", asked: [...new Set(asked.map((s) => s.spell))] };
        }
    }

    const loc = near.filter((r) => r.kind === "L").map((r) => {
        const start = rel(r), seconds = Number(r.f[2]) || 0;
        return { start: round(start), end: round(start + seconds), type: r.f[0], spell: r.f[1] };
    }).filter((l) => l.end > 0 && l.start < fight.duration);

    for (const g of fight.gaps) {
        const asked = new Map();
        for (const s of shown(primary, g.start + 1, g.end)) {
            const seconds = Math.min(g.end, s.end) - Math.max(g.start + 1, s.start);
            if (seconds > 0.3) asked.set(s.spell, (asked.get(s.spell) || 0) + seconds);
        }
        g.asked = [...asked].map(([spell, seconds]) => ({ spell, seconds: round(seconds) })).sort((a, b) => b.seconds - a.seconds);
        // The game's own loss-of-control notices beat the hand-made list of control debuffs.
        let covered = 0;
        for (const l of loc) {
            if (l.type === "ROOT") continue; // a root does not stop a press
            const overlap = Math.min(g.end, l.end) - Math.max(g.start, l.start);
            if (overlap > 0.3) {
                covered += overlap;
                g.notes.push(`${l.spell || l.type} (${l.type.toLowerCase()}) ${overlap.toFixed(1)} s`);
            }
        }
        if (covered && g.length - covered <= 2) {
            g.explained = true;
            g.capped = false;
            const reading = fight.energy.find((s) => s.t === g.end);
            if (reading) reading.capped = false;
        }
    }
    fight.hekili = { shift: round(shift), primary, others, loc, matched, judged };
}
