-- Rebuilds the PvP fights of a WoW combat log (Logs/WoWCombatLog-*.txt, advanced logging on) as text timelines:
-- the log owner's presses with energy and combo points, failed casts (other than presses during the global
-- cooldown) and misses with their reason, when each debuff one side put on the other ended and how long it lasted, Death Mark payouts, deaths, and damage by spell both ways.
-- Usage: luajit tools/combat_log_fights.lua <log> [<fight number> | all]
-- Without a fight number it lists the fights found. A fight is every exchange between the log owner and hostile
-- players with no pause longer than GAP seconds.
-- License: GPL-3.0-or-later.
local bit = require("bit")
local GAP = 30
local SHOW_TICKS = { ["Death Mark"] = true } -- periodic damage worth a line of its own
local path, pick = arg[1], arg[2]
if not path then
    io.stderr:write("usage: luajit tools/combat_log_fights.lua <log> [<fight number> | all]\n")
    os.exit(1)
end

-- Quote-aware split; nil for a line cut short (the client flushes the log in blocks).
local function split(s)
    local out, i, n = {}, 1, #s
    while i <= n + 1 do
        if s:sub(i, i) == '"' then
            local j = s:find('"', i + 1, true)
            if not j then return nil end
            out[#out + 1] = s:sub(i + 1, j - 1)
            i = j + 2
        else
            local j = s:find(",", i, true) or n + 1
            out[#out + 1] = s:sub(i, j - 1)
            i = j + 1
        end
    end
    return out
end

local function has(flags, mask)
    local f = tonumber(flags)
    return f ~= nil and bit.band(f, mask) == mask
end

local events = {}
for line in io.lines(path) do
    local mo, d, y, h, mi, s, rest = line:match("^(%d+)/(%d+)/(%d+) (%d+):(%d+):([%d.]+)  (.-)\r?$")
    local f = rest and split(rest)
    if f and #f >= 9 and f[1] ~= "SWING_DAMAGE_LANDED" then
        f.t = os.time({ year = y, month = mo, day = d, hour = h, min = mi, sec = 0 }) + tonumber(s)
        f.clock = ("%02d:%02d:%04.1f"):format(h, mi, math.floor(tonumber(s) * 10) / 10)
        events[#events + 1] = f
    end
end

local function hostile(guid, flags)
    return guid:sub(1, 7) == "Player-" and has(flags, 0x440)
end

-- The log owner (flags 0x511: a log can hold several characters) and the hostile player on the other end of an
-- exchange between the two, if this event is one.
local function opponent(f)
    if has(f[4], 0x511) and hostile(f[6], f[8]) then return f[2], f[6] end
    if has(f[8], 0x511) and hostile(f[2], f[4]) then return f[6], f[2] end
end

local fights = {}
for i, f in ipairs(events) do
    local owner, opp = opponent(f)
    if owner then
        local cur = fights[#fights]
        if not cur or f.t - cur.stop > GAP or cur.owner ~= owner then
            cur = { first = i, start = f.t, owner = owner, opps = {}, names = {} }
            fights[#fights + 1] = cur
        end
        cur.last, cur.stop = i, f.t
        if not cur.opps[opp] then
            cur.opps[opp] = true
            cur.names[#cur.names + 1] = ((f[2] == opp and f[3] or f[7]):gsub("%-.*", ""))
        end
    end
end

local function name(s)
    return (s:gsub("%-.*", ""))
end

local function report(n, fight)
    local owner = fight.owner
    local unit = { [owner] = true }
    for g in pairs(fight.opps) do unit[g] = true end
    local hp, dmg, total, debuff, out, died = {}, { {}, {} }, { 0, 0 }, {}, {}, {}

    local function hpText()
        local parts = {}
        for _, g in ipairs({ owner, (next(fight.opps)) }) do
            parts[#parts + 1] = hp[g] and ("%4d"):format(hp[g]) or "   ?"
        end
        return table.concat(parts, " / ")
    end

    local function emit(f, who, text)
        local last = out[#out]
        if last and last.who == who and last.text == text and f.t - last.t < 1.5 then
            last.count, last.t = last.count + 1, f.t
        else
            out[#out + 1] = { t = f.t, start = f.t, clock = f.clock, who = who, text = text, count = 1, hp = hpText() }
        end
    end

    local last = fight.last
    while events[last + 1] and events[last + 1].t - fight.stop < 2 do last = last + 1 end -- deaths come just after
    for i = fight.first, last do
        local f = events[i]
        local ev, src, dst = f[1], f[2], f[6]
        local swing = ev:sub(1, 5) == "SWING"
        local base = swing and 10 or 13 -- first field after the event's own prefix
        local advanced = ev:find("DAMAGE") or ev == "SPELL_CAST_SUCCESS" or ev:find("HEAL")
        if advanced and unit[f[base]] and tonumber(f[base + 2]) then hp[f[base]] = tonumber(f[base + 2]) end
        local spell = swing and "white" or f[11]
        local who = unit[src] and name(f[3]) or nil
        local between = (src == owner and fight.opps[dst]) or (fight.opps[src] and dst == owner)

        if ev == "SPELL_CAST_SUCCESS" and unit[src] then
            local text = spell
            if src == owner then
                local kind, power, cost = f[23] or "", f[24] or "", f[26] or ""
                local energy, points = power:match("^(%d+)|?(%d*)")
                local spent = cost:match("|(%d+)")
                text = text .. ("   [%s%s%s]"):format(energy or "?", kind:sub(1, 1) == "3" and " energy" or " power",
                    points ~= "" and kind:find("|4") and (", %s pts, spends %s"):format(points, spent or "?") or "")
            end
            if dst ~= src and f[7] ~= "nil" then text = text .. " -> " .. name(f[7]) end
            emit(f, who, text)
        elseif ev == "SPELL_CAST_START" and fight.opps[src] then
            emit(f, who, "starts casting " .. spell)
        elseif ev == "SPELL_CAST_FAILED" and src == owner and f[13] ~= "Not yet recovered" then
            emit(f, who, ("FAILED %s: %s"):format(spell, f[13] or "?"))
        elseif ev == "SPELL_MISSED" and between then
            emit(f, who, ("MISSED %s: %s"):format(spell, f[13] or "?"))
        elseif ev == "SWING_MISSED" and between then
            local side = src == owner and 1 or 2
            dmg[side]["white (missed)"] = (dmg[side]["white (missed)"] or 0) + 1
        elseif (ev:find("_DAMAGE$") or ev == "DAMAGE_SHIELD") and between then
            local amount = tonumber(f[base + 19]) or 0
            local side = src == owner and 1 or 2
            local row = dmg[side][spell] or { 0, 0, 0 }
            row[1], row[2] = row[1] + amount, row[2] + 1
            if f[base + 26] == "1" then row[3] = row[3] + 1 end
            dmg[side][spell], total[side] = row, total[side] + amount
            if SHOW_TICKS[spell] then emit(f, who, ("%s pays %d"):format(spell, amount)) end
        elseif ev == "SPELL_HEAL" and unit[src] then
            emit(f, who, ("heals %d with %s"):format(tonumber(f[32]) or 0, spell))
        elseif ev == "SPELL_AURA_APPLIED" and between and f[13] == "DEBUFF" then
            debuff[dst .. spell] = f.t
        elseif ev == "SPELL_AURA_REMOVED" and between and f[13] == "DEBUFF" and debuff[dst .. spell] then
            emit(f, who, ("%s ends on %s after %.1f s"):format(spell, name(f[7]), f.t - debuff[dst .. spell]))
            debuff[dst .. spell] = nil
        elseif ev == "UNIT_DIED" and unit[dst] then
            died[#died + 1] = name(f[7])
            emit(f, name(f[7]), "DIES")
        end
    end

    local me = name(events[fight.first][2] == owner and events[fight.first][3] or events[fight.first][7])
    print(("== Fight %d: %s vs %s, %s, %.0f s%s"):format(n, me, table.concat(fight.names, ", "),
        events[fight.first].clock, fight.stop - fight.start,
        #died > 0 and ", died: " .. table.concat(died, ", ") or ", nobody died"))
    if not pick then return end
    print(("%-10s %6s  %-11s  %-12s %s"):format("clock", "+s", "hp me/them", "who", "what"))
    for _, o in ipairs(out) do
        print(("%-10s %6.1f  %-11s  %-12s %s%s"):format(o.clock, o.start - fight.start, o.hp, o.who, o.text,
            o.count > 1 and (" (x%d)"):format(o.count) or ""))
    end
    for side, label in ipairs({ "Damage dealt", "Damage taken" }) do
        print(("-- %s: %d"):format(label, total[side]))
        local rows = {}
        for spell, row in pairs(dmg[side]) do
            if type(row) == "table" then rows[#rows + 1] = { spell, row } end
        end
        table.sort(rows, function(a, b) return a[2][1] > b[2][1] end)
        for _, r in ipairs(rows) do
            print(("   %5d  %2d hits%s  %s"):format(r[2][1], r[2][2],
                r[2][3] > 0 and (", %d crit"):format(r[2][3]) or "", r[1]))
        end
        if dmg[side]["white (missed)"] then print(("          %d white swings missed"):format(dmg[side]["white (missed)"])) end
    end
    print()
end

for n, fight in ipairs(fights) do
    if not pick or pick == "all" or tonumber(pick) == n then report(n, fight) end
end
if #fights == 0 then print("no PvP fights in this log") end
