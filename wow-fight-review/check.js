// Regression check of lib/parser.js against fights whose numbers are known.
// Usage: node check.js [logs folder]
import assert from "node:assert/strict";
import { readFileSync } from "node:fs";
import { join } from "node:path";
import { parseLog } from "./lib/parser.js";
import { parseRecord } from "./lib/hekili.js";

const dir = process.argv[2] || "/Applications/World of Warcraft/_forever_/Logs";
const load = (name) => parseLog(readFileSync(join(dir, name), "utf8"));
const payouts = (fight) => fight.events.filter((e) => e.kind === "payout").map((e) => e.amount);

const natur = load("WoWCombatLog-120426_074247.txt").find((f) => f.opponents.includes("Natur"));
assert.deepEqual(payouts(natur), [153, 279]);
assert.deepEqual(natur.died, ["Natur"]);
assert.equal(natur.events.find((e) => e.kind === "death").clock, "09:48:27.0");
assert.ok(natur.events.some((e) => e.kind === "miss" && e.spell === "Ghostly Strike"));
assert.deepEqual([natur.dealt.total, natur.taken.total], [2351, 1204]);
const late = natur.gaps.find((g) => g.start === 10.33);
assert.ok(late && !late.explained && late.capped); // the late Sprint

const [paladin, rogue] = load("WoWCombatLog-120426_104735.txt");
assert.deepEqual(payouts(paladin), [458]);
assert.deepEqual(paladin.died, ["Purificacion"]);
assert.deepEqual([paladin.dealt.total, paladin.taken.total], [1505, 696]);
assert.deepEqual(payouts(rogue), [369]);
assert.deepEqual([rogue.dealt.total, rogue.taken.total], [1808, 60]);
const blind = rogue.auras.find((a) => a.spell === "Blind");
assert.equal((blind.end - blind.start).toFixed(1), "10.0");
assert.ok(rogue.gaps.some((g) => g.explained && g.notes.some((n) => n.startsWith("Blind"))));

const [brawl] = load("WoWCombatLog-120326_233105.txt");
assert.deepEqual(brawl.opponents, ["Nukku", "Sana"]);
assert.deepEqual(brawl.died, ["Sana", "Khamul"]);

// A hostile player's pet (flags 0x1148) hitting the owner counts as damage taken; an NPC's guardian does not.
const swing = (source, flags, time) => `12/4/2026 10:57:${time}  SWING_DAMAGE,${source},${flags},0x80000000,Player-6950-006B7A79,`
    + `"Khamul-Cruzcampo-PvP-EU",0x511,0x80000000,${source.split(",")[0]},0000000000000000,100,100,0,0,0,0,0,0,0,0,0,0,`
    + "-7986.80,-4911.33,2548,5.4925,38,77,77,-1,1,0,0,0,nil,nil,nil";
const withPets = readFileSync(join(dir, "WoWCombatLog-120426_104735.txt"), "utf8").replace(/^12\/4\/2026 10:57:04/m,
    `${swing('Pet-0-1-2-3-4-0000000001,"Cat"', "0x1148", "02.0000")}\n${swing('Creature-0-1-2-3-4-0000000002,"Skeletal Servant"', "0x1248", "03.0000")}\n$&`);
const petFight = parseLog(withPets)[1];
assert.equal(petFight.taken.total, 60 + 77);
assert.ok(petFight.taken.rows.some((r) => r.spell === "white (pet Cat)"));

// Macro attempts: Riposte is tried by TiboRoleBind's builder macro on every press.
const tagged = parseLog(readFileSync(join(dir, "WoWCombatLog-120326_233105.txt"), "utf8"), { macro: new Set(["riposte"]) })[0];
assert.ok(tagged.events.filter((e) => e.kind === "fail" && e.spell === "Riposte").every((e) => e.macro === (e.reason === "You can't do that yet")));
assert.ok(tagged.events.some((e) => e.macro));

// Hekili: a made-up recording of the rogue fight, 0.4 s late and on the wall clock, as TiboRoleBind would write it.
// Hekili asks for every cast but Garrote (it asks for Shank then), and the game reports the 10 s Blind.
const local = (abs) => { // back from the log's clock (local time read as UTC) to a real epoch
    const d = new Date(abs * 1000);
    return new Date(d.getUTCFullYear(), d.getUTCMonth(), d.getUTCDate(), d.getUTCHours(), d.getUTCMinutes(), d.getUTCSeconds(), d.getUTCMilliseconds()).getTime() / 1000;
};
const lines = [];
for (const e of rogue.events.filter((x) => x.side === "me" && x.kind === "cast")) {
    const at = local(rogue.startAbs + e.t) + 0.4;
    lines.push(`"${(at - 0.9).toFixed(2)}|R|Primary|${e.spell === "Garrote" ? "Shank" : e.spell}"`, `"${at.toFixed(2)}|C|${e.spell}"`);
}
lines.push(`"${(local(rogue.startAbs + blind.start) + 0.4).toFixed(2)}|L|DISORIENT|Blind|10"`);
lines.sort();
const crossed = parseLog(readFileSync(join(dir, "WoWCombatLog-120426_104735.txt"), "utf8"), { record: () => parseRecord(lines.join(",\n")) })[1];
assert.equal(crossed.hekili.shift, 0.4);
const verdicts = crossed.events.filter((e) => e.hekili).map((e) => `${e.spell}:${e.hekili.state}`);
assert.ok(verdicts.includes("Garrote:other") && verdicts.includes("Rupture:match"));
assert.equal(crossed.hekili.judged - crossed.hekili.matched, 1);
assert.ok(crossed.gaps[0].explained && crossed.gaps[0].notes.some((n) => n.includes("disorient")));
assert.equal(crossed.gaps[0].asked[0].spell, "Shank"); // what the made-up recording showed through the Blind
assert.equal(rogue.hekili, undefined);

console.log("ok");
