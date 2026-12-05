// Viewer: lists the fights the server found in the combat logs and draws the chosen one.
const $ = (id) => document.getElementById(id);
const esc = (s) => String(s).replace(/[&<>"]/g, (c) => ({ "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;" }[c]));
const THEM = ["var(--them-1)", "var(--them-2)", "var(--them-3)"];
const FONT = '11px -apple-system, BlinkMacSystemFont, "Segoe UI", sans-serif';
const pen = document.createElement("canvas").getContext("2d");
pen.font = FONT;
const textWidth = (s) => pen.measureText(s).width;
const sec = (n) => `${n.toFixed(1)} s`;

let logs = [];
let fight = null;
let zoom = null; // pixels per second chosen with the slider; null: fit the width
let showMacro = false;

// "win", "loss", "trade" or "open", with its label.
function result(owner, died) {
    const me = died.includes(owner), them = died.some((n) => n !== owner);
    if (me && them) return ["trade", "Caísteis los dos"];
    if (me) return ["loss", "Derrota"];
    if (them) return ["win", "Victoria"];
    return ["open", "Sin desenlace"];
}
const pill = ([kind, label]) => `<span class="pill ${kind}">${esc(label)}</span>`;

async function loadLogs() {
    const data = await (await fetch("/api/logs")).json();
    logs = data.logs;
    $("folder").textContent = data.folder;
    let html = "";
    for (const log of logs) {
        if (!log.fights.length) continue;
        html += `<h4>${esc(log.fights[0].date)}</h4>`;
        for (const f of log.fights) {
            const quiet = f.dealt + f.taken === 0;
            html += `<a href="#${esc(log.name)}/${f.index}" class="${quiet ? "quiet" : ""}">`
                + `<span class="vs">${esc(f.opponents.join(", "))}${quiet ? "" : pill(result(f.owner, f.died))}</span>`
                + `<small>${esc(f.owner)} · ${esc(f.clock.slice(0, 5))} · ${Math.round(f.duration)} s${f.recorded ? " · Hekili" : ""}</small></a>`;
        }
    }
    $("fights").innerHTML = html || '<p class="empty">No hay peleas PvP en los logs.</p>';
    route();
}

async function route() {
    const [name, index] = decodeURIComponent(location.hash.slice(1)).split("/");
    for (const a of document.querySelectorAll("nav a")) a.classList.toggle("on", a.getAttribute("href") === location.hash);
    if (!name) return;
    const res = await fetch(`/api/fights?log=${encodeURIComponent(name)}`);
    fight = (res.ok && (await res.json()).find((f) => f.index === Number(index))) || null;
    zoom = null;
    draw();
}

function draw() {
    $("main").innerHTML = fight ? render(fight) : '<p class="empty">Esa pelea ya no está en el log.</p>';
    if (!fight) return;
    drawTimeline();
    $("zoom").addEventListener("input", (ev) => {
        zoom = Number(ev.target.value);
        drawTimeline();
    });
    $("macro").addEventListener("change", (ev) => {
        showMacro = ev.target.checked;
        draw();
    });
}

function describe(e) {
    const s = esc(e.spell || "");
    switch (e.kind) {
        case "cast": {
            const bits = [];
            if (e.energy !== undefined) bits.push(`${e.energy} energía`);
            if (e.points !== undefined) bits.push(`${e.points} pts`);
            return s + (e.target ? ` → ${esc(e.target)}` : "") + (bits.length ? ` <span class="sub">${bits.join(" · ")}</span>` : "");
        }
        case "caststart": return `empieza a lanzar ${s}`;
        case "fail": return `falla ${s}: ${esc(e.reason)}${e.macro ? ' <span class="sub">(macro de TiboRoleBind)</span>' : ""}`;
        case "miss": return `no entra ${s}: ${esc(e.reason)}`;
        case "payout": return `<b>${s} paga ${e.amount}</b>`;
        case "heal": return `${s} cura ${e.amount}`;
        case "auraend": return `<span class="sub">${s} termina en ${esc(e.on)} tras ${sec(e.lasted)}</span>`;
        case "death": return "<b>muere</b>";
        default: return esc(e.text);
    }
}
const withCount = (e) => describe(e) + (e.count > 1 ? ` <span class="sub">×${e.count}</span>` : "");
const asked = (e) => {
    if (!e.hekili || e.hekili.state === "none") return "";
    return e.hekili.state === "match" ? "✓ lo pedía" : `≠ pedía ${esc(e.hekili.asked.join(", ") || "otra cosa")}`;
};

// Greedy packing into rows so that nothing covers anything else; each item gets `.tier`.
function pack(items, gap) {
    const ends = [];
    for (const it of items) {
        let tier = ends.findIndex((end) => end + gap <= it.x0);
        if (tier < 0) tier = ends.push(0) - 1;
        ends[tier] = it.x1;
        it.tier = tier;
    }
    return Math.max(ends.length, 1);
}

let geo = null; // geometry of the drawn timeline, for the hover layer

function drawTimeline() {
    const f = fight;
    const avail = Math.max(420, $("tl").clientWidth - 150);
    const fit = (avail - 40) / Math.max(f.duration, 1);
    const pxs = zoom || Math.max(30, fit);
    $("zoom").value = Math.round(pxs);
    const PAD = 14;
    const x = (t) => PAD + t * pxs;
    const width = Math.ceil(x(f.duration) + 190); // room for the labels of the last chips and bars
    const themColor = (name) => THEM[f.opponents.indexOf(name)] || "var(--neutral)";
    let y = 0, svg = "", labels = "", stripes = "";
    const lane = (title, height, hint = "") => {
        const top = y;
        stripes += `<rect class="lane" x="0" y="${top}" width="${width}" height="${height}" rx="8"/>`;
        labels += `<div style="top:${top}px;height:${height}px"><b>${esc(title)}</b>${hint ? `<small>${esc(hint)}</small>` : ""}</div>`;
        y += height + 6;
        return top;
    };

    // A lane of chips: one per action, left edge on its moment, stacked in tiers where they would overlap.
    const chips = (title, hint, items, color, under) => {
        for (const it of items) {
            it.x0 = x(it.t);
            it.x1 = it.x0 + textWidth(it.label) + 16;
        }
        const tiers = pack(items, 4);
        const height = tiers * 22 + 16 + under;
        const top = lane(title, height, hint);
        const base = top + tiers * 22 + 8;
        svg += `<line class="axis" x1="${PAD}" x2="${x(f.duration)}" y1="${base}" y2="${base}"/>`;
        for (const it of items) {
            const cy = base - 6 - (it.tier + 1) * 22 + 6;
            svg += `<line x1="${it.x0}" x2="${it.x0}" y1="${cy + 16}" y2="${base}" stroke="${color}" stroke-width="1.5"/>`;
            svg += `<rect x="${it.x0}" y="${cy}" width="${it.x1 - it.x0}" height="18" rx="5" fill="${color}" fill-opacity="${it.strong ? 0.38 : 0.16}"`
                + ` stroke="${color}" stroke-width="1.2"${it.dashed ? ' stroke-dasharray="4 3"' : ""}/>`;
            svg += `<text x="${it.x0 + 8}" y="${cy + 13}"${it.strong ? ' font-weight="600"' : ""}>${esc(it.label)}</text>`;
            svg += `<circle cx="${it.x0}" cy="${base}" r="3.5" fill="${color}" stroke="var(--surface)" stroke-width="1.5"/>`;
        }
        return { top, base, height };
    };
    const cross = (px, cy, count, muted) => {
        let s = muted
            ? `<circle cx="${px}" cy="${cy}" r="2.5" fill="var(--neutral)"/>`
            : `<path d="M${px - 4} ${cy - 4}L${px + 4} ${cy + 4}M${px + 4} ${cy - 4}L${px - 4} ${cy + 4}" stroke="var(--critical)" stroke-width="2" stroke-linecap="round"/>`;
        if (count > 1) s += `<text class="dim" x="${px + 7}" y="${cy + 4}">×${count}</text>`;
        return s;
    };

    // Deaths, above everything.
    const deaths = f.events.filter((e) => e.kind === "death");
    if (deaths.length) y += 22;

    // My presses.
    const mine = [];
    for (const e of f.events) {
        if (e.side !== "me") continue;
        if (e.kind === "cast") {
            const state = e.hekili ? e.hekili.state : "none";
            mine.push({ t: e.t, label: e.spell + (state === "match" ? "  ✓" : state === "other" ? "  ≠" : ""), dashed: state === "other" });
        } else if (e.kind === "payout") {
            mine.push({ t: e.t, label: `◆ ${e.spell} paga ${e.amount}`, strong: true });
        }
    }
    const me = chips(f.owner, "pulsaciones", mine, "var(--me)", 34);
    for (const g of f.gaps) {
        const color = g.explained ? "var(--neutral)" : "var(--warning)";
        const gx = x(g.start) + 6, gw = Math.max(2, (g.end - g.start) * pxs - 12);
        stripes += `<rect x="${gx}" y="${me.top + 3}" width="${gw}" height="${me.height - 6}" rx="6" fill="${color}" opacity="${g.explained ? 0.16 : 0.24}"/>`;
        const text = `${g.explained ? "" : "▲ "}${sec(g.length)} sin pulsar`;
        if (textWidth(text) < gw) svg += `<text class="dim" x="${gx + gw / 2}" y="${me.top + me.height - 6}" text-anchor="middle">${text}</text>`;
    }
    for (const e of f.events) {
        if (e.side !== "me" || (e.kind !== "fail" && e.kind !== "miss")) continue;
        if (e.macro && !showMacro) continue;
        svg += cross(x(e.t), me.base + 14, e.count, e.macro);
    }

    // What Hekili showed, when TiboRoleBind recorded it.
    if (f.hekili) {
        const top = lane("Hekili", 30, "lo que pedía");
        for (const s of f.hekili.primary) {
            const w = Math.max(3, (s.end - s.start) * pxs - 2);
            svg += `<rect x="${x(s.start)}" y="${top + 6}" width="${w}" height="18" rx="5" fill="none" stroke="var(--text-2)" stroke-width="1.2"/>`;
            if (textWidth(s.spell) + 10 < w) svg += `<text x="${x(s.start) + 6}" y="${top + 19}">${esc(s.spell)}</text>`;
        }
    }

    // Each opponent in a lane of its own.
    for (const name of f.opponents) {
        const items = [];
        for (const e of f.events) {
            if (e.who !== name || e.side !== "them") continue;
            if (e.kind === "cast") items.push({ t: e.t, label: e.spell });
            else if (e.kind === "caststart") items.push({ t: e.t, label: `${e.spell}…`, dashed: true });
        }
        const opp = chips(name, "acciones", items, themColor(name), 20);
        for (const e of f.events) {
            if (e.who === name && e.side === "them" && e.kind === "miss") svg += cross(x(e.t), opp.base + 12, e.count, false);
        }
    }

    // Debuffs as bars with their real duration: strong for control, light for the rest.
    const bars = (title, hint, list, colorOf) => {
        if (!list.length) return;
        const items = list.map((a) => {
            const label = `${a.spell} ${sec(a.end - a.start)}`;
            const w = Math.max(3, (a.end - a.start) * pxs - 2);
            const inside = textWidth(label) + 12 < w;
            return { a, label, w, inside, x0: x(a.start), x1: x(a.start) + (inside ? w : w + textWidth(label) + 10) };
        });
        const rows = pack(items, 6);
        const top = lane(title, rows * 22 + 8, hint);
        for (const it of items) {
            const by = top + 5 + it.tier * 22, color = colorOf(it.a);
            svg += `<rect x="${it.x0}" y="${by}" width="${it.w}" height="18" rx="5" fill="${color}" fill-opacity="${it.a.control ? 0.5 : 0.16}"`
                + ` stroke="${color}" stroke-width="${it.a.control ? 1.5 : 0.8}"/>`;
            svg += `<text x="${it.inside ? it.x0 + 6 : it.x0 + it.w + 6}" y="${by + 13}"${it.a.control ? ' font-weight="600"' : ' class="dim"'}>${esc(it.label)}</text>`;
        }
    };
    bars("Sobre el rival", "mis efectos", f.auras.filter((a) => a.by === "me"), () => "var(--me)");
    bars("Sobre mí", "sus efectos", f.auras.filter((a) => a.by === "them"), (a) => themColor(a.who));
    if (f.hekili) {
        bars("Sin control", "según el juego", f.hekili.loc.map((l) => ({ ...l, spell: l.spell || l.type, control: true })), () => "var(--critical)");
    }

    // Life of each unit as a share of its maximum, on one axis.
    const hpTop = lane("Vida", 132, "% del máximo") + 10, hpBottom = hpTop + 112;
    const hy = (pct) => hpBottom - (pct / 100) * (hpBottom - hpTop);
    for (const pct of [0, 50, 100]) {
        svg += `<line class="grid" x1="${PAD}" x2="${x(f.duration)}" y1="${hy(pct)}" y2="${hy(pct)}"/>`;
        svg += `<text class="dim" x="${x(f.duration) + 6}" y="${hy(pct) + 4}">${pct}</text>`;
    }
    for (const u of f.hp) {
        if (!u.points.length) continue;
        const color = u.side === "me" ? "var(--me)" : themColor(u.name);
        const d = u.points.map((p, i) => `${i ? "L" : "M"}${x(p.t).toFixed(1)} ${hy((100 * p.hp) / p.max).toFixed(1)}`).join("");
        const first = u.points[0], end = u.points.at(-1), endY = hy((100 * end.hp) / end.max);
        if (u.side === "me") svg += `<path d="${d}L${x(end.t)} ${hy(0)}L${x(first.t)} ${hy(0)}Z" fill="${color}" opacity="0.08"/>`;
        svg += `<path d="${d}" fill="none" stroke="${color}" stroke-width="2" stroke-linejoin="round"/>`;
        svg += `<circle cx="${x(end.t)}" cy="${endY}" r="4" fill="${color}" stroke="var(--surface)" stroke-width="2"/>`;
        svg += `<text x="${x(end.t) + 30}" y="${endY + 4}">${esc(u.name)} ${Math.round((100 * end.hp) / end.max)}%</text>`;
    }

    // Energy: only the reading at each press is known, so it is drawn as separate stems, not as a line.
    const peak = Math.max(100, ...f.energy.map((p) => p.max));
    const enTop = lane("Energía", 74, "al pulsar") + 16, enBottom = enTop + 48;
    const ey = (v) => enBottom - (v / peak) * (enBottom - enTop);
    svg += `<line class="grid" x1="${PAD}" x2="${x(f.duration)}" y1="${ey(peak)}" y2="${ey(peak)}"/>`;
    svg += `<text class="dim" x="${x(f.duration) + 6}" y="${ey(peak) + 4}">${peak}</text>`;
    svg += `<line class="axis" x1="${PAD}" x2="${x(f.duration)}" y1="${ey(0)}" y2="${ey(0)}"/>`;
    for (const p of f.energy) {
        svg += `<line x1="${x(p.t)}" x2="${x(p.t)}" y1="${ey(0)}" y2="${ey(p.value)}" stroke="var(--me)" stroke-width="3" stroke-linecap="round"/>`;
        if (p.capped) svg += `<text x="${x(p.t)}" y="${ey(p.value) - 5}" text-anchor="middle" style="fill:var(--warning)">▲</text>`;
    }

    // Time axis, grid and deaths over the whole height.
    const bottom = y;
    let frame = "";
    const step = pxs >= 40 ? 1 : pxs >= 14 ? 5 : 10;
    for (let t = 0; t <= f.duration; t += step) {
        const major = t % 5 === 0;
        if (major) frame += `<line class="grid" x1="${x(t)}" x2="${x(t)}" y1="0" y2="${bottom}"/>`;
        if (major || pxs >= 60) frame += `<text class="${major ? "" : "dim"}" x="${x(t)}" y="${bottom + 16}" text-anchor="middle">${major ? `+${t} s` : t}</text>`;
    }
    for (const e of deaths) {
        frame += `<line x1="${x(e.t)}" x2="${x(e.t)}" y1="18" y2="${bottom}" stroke="var(--text)" stroke-width="1.2"/>`;
        frame += `<text x="${x(e.t)}" y="13" text-anchor="middle" font-weight="600">† ${esc(e.who)}</text>`;
    }
    const height = bottom + 26;
    $("tl").innerHTML = `<div class="tl-labels" style="height:${height}px">${labels}</div><div class="tl-scroll">`
        + `<svg id="svg" width="${width}" height="${height}" role="img" aria-label="Línea de tiempo de la pelea">${stripes}${frame}${svg}`
        + `<line id="cross" class="cross" x1="0" x2="0" y1="0" y2="${bottom}" visibility="hidden"/></svg></div>`;
    geo = { pxs, pad: PAD, duration: f.duration };
    hover(f);
}

function notes(f) {
    const items = [];
    const item = (t, kind, text) => items.push([t, `<li class="${kind}"><span class="at">+${sec(t)}</span><span class="mark"></span><span>${text}</span></li>`]);
    for (const g of f.gaps) {
        let text = `<b>${sec(g.length)} sin pulsar</b>`;
        text += g.notes.length ? ` — ${g.notes.map(esc).join("; ")}` : " — el log no muestra motivo";
        if (g.capped) text += "; llegaste con la energía al máximo";
        if (g.asked && g.asked.length) text += `<br><span class="sub">Hekili pedía: ${g.asked.map((a) => `${esc(a.spell)} ${sec(a.seconds)}`).join(", ")}</span>`;
        item(g.start, g.explained ? "ok" : "flag", text);
    }
    for (const e of f.events) {
        if (e.side !== "me") continue;
        if (e.kind === "miss") item(e.t, "flag", `<b>No entra ${esc(e.spell)}</b> (${esc(e.reason)})`);
        if (e.kind === "cast" && e.hekili && e.hekili.state === "other") {
            item(e.t, "ok", `<b>${esc(e.spell)}</b> cuando Hekili pedía ${esc(e.hekili.asked.join(", ") || "otra cosa")}`);
        }
    }
    items.sort((a, b) => a[0] - b[0]);
    return items.length ? `<ul class="notes">${items.map((i) => i[1]).join("")}</ul>` : '<p class="sub">Nada que señalar.</p>';
}

function failures(f) {
    const reasons = new Map(), macro = new Map();
    for (const e of f.events) {
        if (e.side !== "me" || e.kind !== "fail") continue;
        const into = e.macro ? macro : reasons, key = e.macro ? e.spell : `${e.spell}: ${e.reason}`;
        into.set(key, (into.get(key) || 0) + e.count);
    }
    const rows = [...reasons].sort((a, b) => b[1] - a[1]);
    let html = rows.length
        ? `<table>${rows.map(([k, n]) => `<tr><td>${esc(k)}</td><td class="num">${n}</td></tr>`).join("")}</table>`
        : '<p class="sub">Ninguna.</p>';
    if (macro.size) {
        html += `<p class="sub">Aparte, ${[...macro].map(([k, n]) => `${n} de ${esc(k)}`).join(", ")}: los intenta una macro de TiboRoleBind en cada pulsación de otra tecla, así que no cuentan como error.</p>`;
    }
    return html;
}

function damage(title, d, color, scale) {
    let html = `<section class="card"><h3>${title}<span>${d.total}</span></h3>`;
    for (const r of d.rows) {
        const name = r.spell === "white" ? "Golpes blancos" : r.spell.replace(/^white \(pet/, "Golpes blancos (mascota");
        html += `<div class="bar"><span class="name">${esc(name)}</span><span class="track"><i style="width:${Math.max(1, (100 * r.amount) / scale)}%;background:${color}"></i></span>`
            + `<span class="num">${r.amount}</span><span class="sub">${r.hits} golpe${r.hits === 1 ? "" : "s"}${r.crits ? `, ${r.crits} crít.` : ""}</span></div>`;
    }
    if (!d.rows.length) html += '<p class="sub">Nada.</p>';
    if (d.missed) html += `<p class="sub">${d.missed} golpes blancos fallados</p>`;
    return `${html}</section>`;
}

function render(f) {
    const flags = f.gaps.filter((g) => !g.explained).length
        + f.events.filter((e) => e.side === "me" && e.kind === "miss").length;
    const fails = f.events.filter((e) => e.side === "me" && e.kind === "fail");
    const real = fails.filter((e) => !e.macro).reduce((n, e) => n + e.count, 0);
    const macro = fails.filter((e) => e.macro).reduce((n, e) => n + e.count, 0);
    const presses = f.events.filter((e) => e.side === "me" && e.kind === "cast").length;
    const tiles = [
        [f.dealt.total, "daño hecho", ""],
        [f.taken.total, "daño recibido", ""],
        [presses, "pulsaciones", `${(presses / Math.max(f.duration, 1)).toFixed(2)} por segundo`],
        [real, "pulsaciones fallidas", macro ? `más ${macro} de macros de TiboRoleBind` : ""],
        [flags, "avisos", "huecos y golpes que no entran"],
        f.hekili
            ? [`${f.hekili.matched}/${f.hekili.judged}`, "siguen a Hekili", "pulsaciones que eran lo que pedía"]
            : ["—", "Hekili", "sin grabación: /trb record"],
    ];
    const scale = Math.max(1, ...f.dealt.rows.map((r) => r.amount), ...f.taken.rows.map((r) => r.amount));
    let html = `<header class="top"><div><h2>${esc(f.owner)} <span class="sub">vs</span> ${esc(f.opponents.join(", "))} ${pill(result(f.owner, f.died))}</h2>`;
    html += `<div class="sub">${esc(f.date)} · ${esc(f.clock.slice(0, 8))} · ${Math.round(f.duration)} s</div></div></header>`;
    html += `<div class="tiles">${tiles.map(([v, t, s]) => `<div class="tile"><b>${v}</b><span>${t}</span><small>${s}</small></div>`).join("")}</div>`;

    html += '<section class="card"><div class="cardhead"><h3>Línea de tiempo</h3><label class="zoom">Zoom <input id="zoom" type="range" min="12" max="180" step="2"></label></div>';
    html += `<div class="legend"><span><i style="background:var(--me)"></i>${esc(f.owner)}</span>`;
    f.opponents.forEach((o, i) => { html += `<span><i style="background:${THEM[i] || "var(--neutral)"}"></i>${esc(o)}</span>`; });
    html += '<span><em class="x">✕</em>fallo o golpe que no entra</span>';
    html += '<span><i class="band warn"></i>▲ hueco sin control ni sigilo que lo explique</span>';
    html += '<span><i class="band calm"></i>hueco bajo control o en sigilo</span>';
    html += "<span>barra intensa: control</span>";
    if (f.hekili) html += "<span>✓ lo pedía Hekili · ≠ pedía otra cosa</span>";
    html += '</div><div id="tl" class="tl"></div></section>';

    html += `<div class="cols"><section class="card"><h3>Qué mirar</h3>${notes(f)}</section>`;
    html += `<section class="card"><h3>Pulsaciones fallidas<span>${real}</span></h3>${failures(f)}</section></div>`;
    html += `<div class="cols">${damage("Daño hecho", f.dealt, "var(--me)", scale)}${damage("Daño recibido", f.taken, "var(--them-1)", scale)}</div>`;

    html += '<section class="card"><div class="cardhead"><h3>Secuencia</h3>';
    html += `<label class="zoom"><input id="macro" type="checkbox"${showMacro ? " checked" : ""}> ver intentos de macro</label></div>`;
    html += `<table class="seq"><tr><th>Hora</th><th class="num">+s</th><th>Quién</th><th>Qué</th>${f.hekili ? "<th>Hekili</th>" : ""}</tr>`;
    for (const e of f.events) {
        if (e.macro && !showMacro) continue;
        html += `<tr class="${e.side} ${e.kind}"><td class="sub">${esc(e.clock)}</td><td class="num">${e.t.toFixed(1)}</td><td class="who">${esc(e.who)}</td>`
            + `<td class="what">${withCount(e)}</td>${f.hekili ? `<td class="sub">${asked(e)}</td>` : ""}</tr>`;
    }
    return `${html}</table></section>`;
}

// Crosshair and tooltip: everything known about the moment under the pointer.
function hover(f) {
    const svg = $("svg"), cross = $("cross"), tip = $("tip");
    const leave = () => {
        cross.setAttribute("visibility", "hidden");
        tip.hidden = true;
    };
    svg.addEventListener("mousemove", (ev) => {
        const px = ev.clientX - svg.getBoundingClientRect().left;
        const t = (px - geo.pad) / geo.pxs;
        if (t < 0 || t > geo.duration) return leave();
        cross.setAttribute("x1", px);
        cross.setAttribute("x2", px);
        cross.setAttribute("visibility", "visible");
        let html = `<b>+${sec(t)}</b>`;
        for (const u of f.hp) {
            const p = u.points.filter((q) => q.t <= t).at(-1);
            if (p) html += `<div>${esc(u.name)}: ${p.hp} / ${p.max} de vida</div>`;
        }
        const en = f.energy.filter((p) => p.t <= t).at(-1);
        if (en) html += `<div>Energía: ${en.value} al pulsar ${esc(en.spell)} (+${sec(en.t)})</div>`;
        const want = f.hekili && f.hekili.primary.find((s) => s.start <= t && s.end >= t);
        if (want) html += `<div>Hekili pedía: ${esc(want.spell)}</div>`;
        for (const a of f.auras) {
            if (a.start <= t && a.end >= t) html += `<div class="sub">${esc(a.spell)} en ${esc(a.on)}</div>`;
        }
        for (const e of f.events) {
            if (Math.abs(e.t - t) <= 0.4 && e.kind !== "auraend" && (!e.macro || showMacro)) html += `<div>${esc(e.who)}: ${withCount(e)}</div>`;
        }
        tip.innerHTML = html;
        tip.hidden = false;
        const w = tip.offsetWidth, h = tip.offsetHeight;
        tip.style.left = `${ev.clientX + 16 + w > innerWidth ? ev.clientX - w - 16 : ev.clientX + 16}px`;
        tip.style.top = `${ev.clientY + 16 + h > innerHeight ? ev.clientY - h - 12 : ev.clientY + 16}px`;
    });
    svg.addEventListener("mouseleave", leave);
}

addEventListener("hashchange", route);
addEventListener("resize", () => { if (fight && !zoom) drawTimeline(); });
$("refresh").addEventListener("click", loadLogs);
loadLogs();
