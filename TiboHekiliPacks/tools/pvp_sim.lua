-- Dry run of the rogue's PvP lists of Recipes.lua: energy, combo points, cooldowns and the target's debuffs
-- modelled, one action a second. Prints the sequence of the first 34 seconds.
-- Usage (from the addon's folder): luajit tools/pvp_sim.lua <level> [stealth] [deathmark <target class>] [gsmiss] [noprep]
-- `gsmiss`: the first Ghostly Strike does not land (energy back, no point, no Garrote; on cooldown all the same, as in
-- the combat log of 2026-12-03). `noprep`: Preparation is on cooldown.
-- The stunlock list runs without talents; the Death Mark list runs with the player's Subtlety build (Initiative 3/3,
-- Dirty Deeds 2/2, Boot Knife 5/5, Premeditation, Preparation, Ghostly Strike, Hemorrhage, Death Mark), and also
-- prints when the mark paid out and whether the target was stunned then.
-- License: GPL-3.0-or-later.
local GSMISS, NOPREP
for i = #arg, 1, -1 do
    if arg[i] == "gsmiss" or arg[i] == "noprep" then
        GSMISS, NOPREP = GSMISS or arg[i] == "gsmiss", NOPREP or arg[i] == "noprep"
        table.remove(arg, i)
    end
end
local LEVEL, STEALTH = tonumber(arg[1]), arg[2] == "stealth"
local DEATHMARK = arg[2] == "deathmark" or arg[3] == "deathmark"
local CLASS = DEATHMARK and (arg[#arg] ~= "deathmark" and arg[#arg] or "warrior") or nil
local ns = {}
assert(loadfile("Recipes.lua"))("TiboHekiliPacks", ns)
-- The pre-pull line first, with the fight's clock standing in for "precombat".
local list = { { action = ns.lists.opener.action, off = false, criteria = ns.lists.opener.criteria .. "&time=0" } }
for _, entry in ipairs(DEATHMARK and ns.lists.deathmark or ns.lists.stunlock) do
    list[#list + 1] = { action = entry.action, off = entry.use_off_gcd == 1, criteria = entry.criteria }
end
local TALENT = DEATHMARK and 40 or 99 -- talents: 99 = not taken
local A = { -- cost, cooldown, level learned
    premeditation = { 0, 120, TALENT }, cheap_shot = { DEATHMARK and 40 or 60, 0, 26 }, kidney_shot = { 25, 20, 30 },
    gouge = { 45, 10, 6 }, blind = { 30, 300, 34 }, vanish = { 0, 300, 22 }, preparation = { 0, 600, NOPREP and 99 or TALENT },
    cold_blood = { 0, 180, 99 }, eviscerate = { 35, 0, 1 }, shank = { 5, 10, 24 }, ghostly_strike = { 40, 20, TALENT },
    hemorrhage = { 35, 0, TALENT }, sinister_strike = { 45, 0, 1 }, stealth = { 0, 10, 1 },
    rupture = { 25, 0, 20 }, garrote = { DEATHMARK and 30 or 50, 0, 14 }, death_mark = { 25, 10, TALENT },
}
local S = { t = 0, energy = 100, cp = 0, stealth = STEALTH, cd = {}, prev = {}, debuff = {}, buff = {}, notes = {} }
local function Known(a) return A[a] and A[a][3] <= LEVEL end
local function Remains(a) return math.max(0, (S.cd[a] or -1e9) - S.t) end
local function Aura(set, name)
    local r = math.max(0, (set[name] or -1e9) - S.t)
    return { up = r > 0, remains = r }
end
local env = setmetatable({}, { __index = function(_, k)
    if k == "stealthed" then return { all = S.stealth } end
    if k == "time" then return S.fight and (S.t - S.fight) or 0 end
    if k == "target" then return { is_player = true, is_friendly = false, class = CLASS } end
    if k == "combo_points" then return { current = S.cp } end
    if k == "energy" then return { lo = S.energy } end
    if k == "debuff" then return setmetatable({}, { __index = function(_, n) return Aura(S.debuff, n) end }) end
    if k == "buff" then return setmetatable({}, { __index = function(_, n) return Aura(S.buff, n) end }) end
    if k == "action" then return setmetatable({}, { __index = function(_, a) return { known = Known(a), cost = A[a] and A[a][1] or 0 } end }) end
    if k == "cooldown" then return setmetatable({}, { __index = function(_, a) return { remains = Remains(a), ready = Remains(a) <= 0, duration = A[a] and A[a][2] or 0 } end }) end
    if k == "prev" then return setmetatable({}, { __index = function(_, n) return setmetatable({}, { __index = function(_, a) return S.prev[n] == a end }) end }) end
end })
local function Pass(criteria)
    local lua = criteria:gsub("([^<>=!])=([^=])", "%1==%2"):gsub("||", " or "):gsub("&", " and "):gsub("!", " not ")
        :gsub("prev_gcd%.(%d)%.", "prev[%1].")
    local f = assert(loadstring("return " .. lua))
    setfenv(f, env)
    return f()
end
local function Gain(n) S.cp = math.min(5, S.cp + n) end
local function Stunned(at)
    return at < (S.debuff.cheap_shot or -1) or at < (S.debuff.kidney_shot or -1)
end
local out = {}
while S.t < 34 do
    if S.debuff.death_mark and not S.paid and S.t >= S.debuff.death_mark then
        S.paid = true
        out[#out + 1] = ("[mark pays at %.0fs, %s]"):format(S.debuff.death_mark,
            Stunned(S.debuff.death_mark) and "target stunned" or "TARGET FREE")
    end
    local done
    for _, e in ipairs(list) do
        local a = A[e.action]
        local usable = e.action ~= "cheap_shot" or S.stealth
        if e.action == "garrote" then usable = S.stealth or Aura(S.buff, "ghostly_strike_next").up end
        if a and Known(e.action) and Remains(e.action) <= 0 and S.energy >= a[1] and usable and Pass(e.criteria) then
            out[#out + 1] = ("%.0fs %s"):format(S.t, e.action)
            S.energy = S.energy - a[1]
            if a[2] > 0 then S.cd[e.action] = S.t + a[2] end
            local x = e.action
            if x == "cheap_shot" then
                Gain(DEATHMARK and 3 or 2) -- Initiative 3/3: one more
                S.debuff.cheap_shot = S.t + 4
            elseif x == "premeditation" then Gain(2)
            elseif x == "garrote" then
                Gain(DEATHMARK and 2 or 1)
                S.debuff.garrote, S.buff.ghostly_strike_next = S.t + 18, nil
            elseif x == "ghostly_strike" then
                if GSMISS then
                    GSMISS = false
                    S.energy = S.energy + a[1]
                    out[#out] = out[#out] .. " (does not land)"
                else
                    Gain(1)
                    S.buff.ghostly_strike_next = S.t + 7
                end
            elseif x == "gouge" or x:find("strike") or x == "hemorrhage" then Gain(1)
            elseif x == "kidney_shot" then
                -- As many seconds as points (combat log, level 40, 2026-12-04: 3.0 s at three, 2.0 and 2.1 s at two).
                out[#out] = out[#out] .. " (" .. S.cp .. " points, stun to " .. (S.t + S.cp) .. "s)"
                S.debuff.kidney_shot, S.cp = S.t + S.cp, 0
            elseif x == "rupture" then S.debuff.rupture, S.cp = S.t + 6 + 2 * S.cp, 0
            elseif x == "death_mark" then S.debuff.death_mark, S.cp, S.paid = S.t + 6, 0, false
            elseif x == "eviscerate" then S.cp = 0
            elseif x == "preparation" then
                for name in pairs(S.cd) do
                    if name ~= "preparation" then S.cd[name] = nil end
                end
            elseif x == "shank" then
                S.energy = math.min(100, S.energy + (LEVEL >= 44 and 25 or 15))
                if DEATHMARK then Gain(2) end -- Boot Knife 5/5
            elseif x == "vanish" or x == "stealth" then S.stealth = true end
            if x ~= "vanish" and x ~= "stealth" and x ~= "premeditation" and x ~= "cold_blood" then
                S.stealth = false
                S.fight = S.fight or S.t
                table.insert(S.prev, 1, x)
            end
            done = not e.off
            if done then break end
        end
    end
    local dt = done and 1 or 0.5
    S.t = S.t + dt
    S.energy = math.min(100, S.energy + 10 * dt)
end
print(("level %d, %s%s: %s"):format(LEVEL, STEALTH and "from stealth" or "no stealth",
    CLASS and (", target " .. CLASS) or "", table.concat(out, " > ")))
