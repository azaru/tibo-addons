// Local viewer of the PvP fights in the WoW combat logs. No dependencies.
// Usage: node server.js [logs folder]      (PORT and WOW_LOGS environment variables also work)
import { createServer } from "node:http";
import { readFile, readdir, stat } from "node:fs/promises";
import { dirname, extname, join } from "node:path";
import { fileURLToPath } from "node:url";
import { parseLog } from "./lib/parser.js";
import { parseRecord } from "./lib/hekili.js";

const LOGS = process.argv[2] || process.env.WOW_LOGS || "/Applications/World of Warcraft/_forever_/Logs";
const PORT = Number(process.env.PORT) || 4517;
const PUBLIC = join(dirname(fileURLToPath(import.meta.url)), "public");
const LOG_NAME = /^WoWCombatLog-[\w-]+\.txt$/;
const TYPES = { ".html": "text/html", ".js": "text/javascript", ".css": "text/css" };

const GAME = dirname(LOGS); // TiboRoleBind's files are looked for next to the logs folder
const cache = new Map(); // log name -> { stamp, fights }

// Lower-case names of the spells TiboRoleBind's macros try on their own before the key's spell (`first = ...` and
// `npcFirst = ...` in its class data): their failures are the macro's doing, not a wrong press. A `sequence` spell is
// a real press.
async function macroSpells() {
    const dir = join(GAME, "Interface", "AddOns", "TiboRoleBind", "ClassData");
    const names = new Set();
    for (const file of await readdir(dir).catch(() => [])) {
        const text = await readFile(join(dir, file), "utf8");
        for (const m of text.matchAll(/\b(?:first|npcFirst)\s*=\s*("[A-Z_]+"|\{[^}]*\})/g)) {
            for (const key of m[1].matchAll(/"([A-Z_]+)"/g)) names.add(key[1].replace(/_/g, " ").toLowerCase());
        }
    }
    return names;
}

// TiboRoleBind's recording of each character (WTF/Account/<account>/<n>/<Name-Realm>/SavedVariables/TiboRoleBind.lua).
async function recordings() {
    const found = []; // [character folder name, rows, stamp]
    const accounts = join(GAME, "WTF", "Account");
    for (const account of await readdir(accounts).catch(() => [])) {
        for (const group of await readdir(join(accounts, account)).catch(() => [])) {
            for (const character of await readdir(join(accounts, account, group)).catch(() => [])) {
                const path = join(accounts, account, group, character, "SavedVariables", "TiboRoleBind.lua");
                const info = await stat(path).catch(() => null);
                if (info) found.push({ character, path, stamp: `${info.size}:${info.mtimeMs}` });
            }
        }
    }
    // A recording file given by hand stands for every character (for trying the viewer out).
    if (process.env.WOW_RECORD) found.push({ character: "", path: process.env.WOW_RECORD, stamp: "manual" });
    return found;
}

// The game appends to the log while it runs, so a log is parsed again whenever its size or date changes.
async function fights(name) {
    const path = join(LOGS, name);
    const info = await stat(path);
    const saved = await recordings();
    const stamp = `${info.size}:${info.mtimeMs}|${saved.map((r) => r.stamp).join("|")}`;
    const hit = cache.get(name);
    if (hit && hit.stamp === stamp) return hit.fights;
    const rows = new Map();
    for (const r of saved) rows.set(r.character, parseRecord(await readFile(r.path, "utf8")));
    const record = (owner) => [...rows].find(([character, list]) => list.length && owner.startsWith(character))?.[1];
    const parsed = parseLog(await readFile(path, "utf8"), { macro: await macroSpells(), record });
    cache.set(name, { stamp, fights: parsed });
    return parsed;
}

async function listLogs() {
    const names = (await readdir(LOGS)).filter((n) => LOG_NAME.test(n)).sort().reverse();
    const logs = [];
    for (const name of names) {
        const parsed = await fights(name);
        logs.push({
            name,
            fights: parsed.map((f) => ({
                index: f.index, date: f.date, clock: f.clock, duration: f.duration, owner: f.owner,
                opponents: f.opponents, died: f.died, dealt: f.dealt.total, taken: f.taken.total, recorded: Boolean(f.hekili),
            })),
        });
    }
    return logs;
}

const json = (res, code, body) => {
    res.writeHead(code, { "content-type": "application/json; charset=utf-8", "cache-control": "no-store" });
    res.end(JSON.stringify(body));
};

createServer(async (req, res) => {
    try {
        const url = new URL(req.url, "http://localhost");
        if (url.pathname === "/api/logs") return json(res, 200, { folder: LOGS, logs: await listLogs() });
        if (url.pathname === "/api/fights") {
            const name = url.searchParams.get("log") || "";
            if (!LOG_NAME.test(name)) return json(res, 400, { error: "bad log name" });
            return json(res, 200, await fights(name));
        }
        const file = url.pathname === "/" ? "index.html" : url.pathname.slice(1);
        if (!/^[\w.-]+$/.test(file) || !TYPES[extname(file)]) return json(res, 404, { error: "not found" });
        const body = await readFile(join(PUBLIC, file));
        res.writeHead(200, { "content-type": `${TYPES[extname(file)]}; charset=utf-8`, "cache-control": "no-store" });
        res.end(body);
    } catch (err) {
        json(res, err.code === "ENOENT" ? 404 : 500, { error: err.message });
    }
}).listen(PORT, "127.0.0.1", () => console.log(`http://localhost:${PORT}  (logs: ${LOGS})`));
