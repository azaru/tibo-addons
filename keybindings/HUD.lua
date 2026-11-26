-- On-screen overlay: one icon per bound key, laid out as a keyboard group and
-- a mouse group, showing what each key casts right now, for the modifier layer
-- being held. The keyboard group is on the left unless RoleBindDB.hudMouseFirst
-- is set (left-handed mouse).
-- License: GPL-3.0-or-later.
local _, ns = ...

local CELL, ICON = 40, 36
local HEADER = 14
local GROUP_GAP = 20
local UNKNOWN_ICON = 134400 -- question mark
local PERIOD = 0.2          -- seconds between state refreshes
local FLASH = 0.3           -- seconds the border flash of a pressed key lasts

local hud
local pool, active = {}, {}
local elapsed = 0
local warned = false
local durationsFailed = false -- the duration-object calls errored once
local modifier = ""           -- modifier layer the overlay is showing
local waiting = false         -- the binds shown are not applied yet (combat)
local inCombat = false        -- kept by PLAYER_REGEN_DISABLED / PLAYER_REGEN_ENABLED
local SCALES = { 0.8, 1, 1.2, 1.4 }
local ALPHAS = { 1, 0.8, 0.6, 0.4 }
local byKey = {}              -- WoW key name -> its icon, for the press flash
local flashing = {}           -- icons whose border is fading out
local title
local MODIFIERS = { ["SHIFT-"] = true, ["CTRL-"] = true, ["ALT-"] = true }
-- Game binding commands whose keys are drawn as empty reference cells.
-- GetBindingKey is tagged for Forever 1.60.1 on warcraft.wiki.gg.
-- TODO: the command names come from the wiki's BindingID list (current as of
-- 5.3); not confirmed in Forever.
local MOVEMENT = { "MOVEFORWARD", "MOVEBACKWARD", "STRAFELEFT", "STRAFERIGHT", "TURNLEFT", "TURNRIGHT" }

-- WoW key name -> { x = offset in key units, row = keyboard row }.
local function KeyPositions()
    local keyboard = ns.KEYBOARDS[RoleBindDB.keyboard]
    local calibration = RoleBindDB.calibration[RoleBindDB.keyboard] or {}
    local map = {}
    for rowIndex, row in ipairs(keyboard.rows) do
        local x = 0
        for _, def in ipairs(row) do
            local key = calibration[def[1]] or def[2]
            if key and not map[key] then
                map[key] = { x = x, row = rowIndex, label = def[1] }
            end
            x = x + (def[3] or 1)
        end
    end
    return map
end

local function MouseDef(id)
    local mouse = ns.MICE[RoleBindDB.mouse]
    for _, def in ipairs(mouse and mouse.buttons or {}) do
        if def.id == id then
            return def
        end
    end
end

local function Icon(index)
    local icon = pool[index]
    if not icon then
        icon = CreateFrame("Frame", nil, hud)
        icon:SetSize(ICON, ICON)
        icon.bg = icon:CreateTexture(nil, "BACKGROUND")
        -- One pixel larger than the icon: reads as a dark border.
        icon.bg:SetPoint("TOPLEFT", -1, 1)
        icon.bg:SetPoint("BOTTOMRIGHT", 1, -1)
        icon.bg:SetColorTexture(0.059, 0.063, 0.078, 0.9)
        -- Ring around the icon of a spell Hekili recommends: 2px in the gap
        -- between cells here, and 3px over the icon's edge further down.
        -- ApplyHint colours it.
        icon.hint = { icon:CreateTexture(nil, "BORDER") }
        icon.hint[1]:SetPoint("TOPLEFT", -2, 2)
        icon.hint[1]:SetPoint("BOTTOMRIGHT", 2, -2)
        icon.tex = icon:CreateTexture(nil, "ARTWORK")
        icon.tex:SetAllPoints()
        icon.tex:SetTexCoord(0.08, 0.92, 0.08, 0.92)
        -- TODO: CooldownFrameTemplate is documented, not tried in Forever.
        local ok, cooldown = pcall(CreateFrame, "Cooldown", nil, icon, "CooldownFrameTemplate")
        if ok and cooldown then
            cooldown:SetAllPoints()
            icon.cooldown = cooldown
        end
        -- Above the cooldown sweep.
        local top = CreateFrame("Frame", nil, icon)
        top:SetAllPoints()
        if icon.cooldown then
            top:SetFrameLevel(icon.cooldown:GetFrameLevel() + 1)
        end
        icon.label = top:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        icon.label:SetPoint("TOPLEFT", 1, -1)
        -- Top, bottom, left, right.
        for _, def in ipairs({ { "TOPLEFT", "TOPRIGHT" }, { "BOTTOMLEFT", "BOTTOMRIGHT" },
            { "TOPLEFT", "BOTTOMLEFT" }, { "TOPRIGHT", "BOTTOMRIGHT" } }) do
            local edge = top:CreateTexture(nil, "ARTWORK")
            edge:SetPoint(def[1])
            edge:SetPoint(def[2])
            edge:SetSize(3, 3) -- the two points stretch the other dimension
            icon.hint[#icon.hint + 1] = edge
        end
        for _, part in ipairs(icon.hint) do
            part:Hide()
        end
        -- Gold border, 2px, shown for a moment when the key is pressed.
        icon.flash = {}
        for side = 1, 4 do
            local edge = top:CreateTexture(nil, "OVERLAY")
            edge:SetColorTexture(0.941, 0.780, 0.369, 1)
            edge:SetAlpha(0)
            icon.flash[side] = edge
        end
        local topEdge, bottomEdge, leftEdge, rightEdge = unpack(icon.flash)
        topEdge:SetPoint("TOPLEFT")
        topEdge:SetPoint("TOPRIGHT")
        topEdge:SetHeight(2)
        bottomEdge:SetPoint("BOTTOMLEFT")
        bottomEdge:SetPoint("BOTTOMRIGHT")
        bottomEdge:SetHeight(2)
        leftEdge:SetPoint("TOPLEFT")
        leftEdge:SetPoint("BOTTOMLEFT")
        leftEdge:SetWidth(2)
        rightEdge:SetPoint("TOPRIGHT")
        rightEdge:SetPoint("BOTTOMRIGHT")
        rightEdge:SetWidth(2)
        pool[index] = icon
        if ns.SkinIcon then
            ns.SkinIcon(icon) -- Masque, when installed (Integrations.lua)
        end
    end
    return icon
end

-- The modifier layer being held: "SHIFT-", "CTRL-", "ALT-", or "" for none
-- (also "" when several are held: the window only edits single modifiers).
-- TODO: warcraft.wiki.gg lists IsShiftKeyDown / IsControlKeyDown /
-- IsAltKeyDown beside IsModifierKeyDown, which is tagged for Forever; their
-- own pages were not opened.
local function HeldModifier()
    local held = ""
    for _, check in ipairs({ { IsAltKeyDown, "ALT-" }, { IsControlKeyDown, "CTRL-" }, { IsShiftKeyDown, "SHIFT-" } }) do
        if check[1] and check[1]() then
            if held ~= "" then
                return ""
            end
            held = check[2]
        end
    end
    return held
end

-- The clause of an action that would be cast right now, and whether any
-- clause applies at all.
local function CurrentClause(icon)
    local action = icon.action
    if not action.clauses then
        return action, true
    end
    local index = tonumber((SecureCmdOptionParse(icon.options)))
    if action.clauses[index] then
        return action.clauses[index], true
    end
    return action.clauses[1], false
end

-- Points the icon at the bind of the held modifier layer. A key without a
-- bind on that layer keeps showing its plain one.
-- TODO: this assumes the game falls back to the unmodified binding when
-- Shift+key has none of its own; not confirmed in Forever.
local function SelectLayer(icon)
    local row = icon.layers[modifier] or icon.layers[""]
    local action = row and row.action
    if row == icon.row then
        return
    end
    icon.row, icon.action, icon.spell, icon.options = row, action, nil, nil
    if action and action.clauses then
        -- e.g. "[stance:3] 1; 2": the result is the index of the clause.
        local parts = {}
        for index, clause in ipairs(action.clauses) do
            parts[index] = (clause.cond and ("[" .. clause.cond .. "] ") or "") .. index
        end
        icon.options = table.concat(parts, "; ")
    end
    if icon.cooldown then
        pcall(icon.cooldown.SetCooldown, icon.cooldown, 0, 0)
    end
    icon.dirty = true -- its cooldown must be read again
    if row or icon.ghost then
        icon:Show()
    else
        icon:Hide() -- a key that only has a bind on another layer
    end
    if action or icon.ghost then
        icon.tex:Show()
    else
        icon.tex:Hide()
    end
end

-- True only when the game says the spell cannot reach the target; nil (no
-- valid check, e.g. no target) and a missing API both count as in range.
-- Blizzard's API documentation for 1.60.1 gives a boolean or nil ("Nil if
-- range check was invalid") and does not mark it as a secret value
-- (docs/research-phase8.md, part 7).
-- TODO: not tried in game; the comparison stays inside the pcall in case
-- the result is secret in combat after all.
local function CheckRange(name)
    return C_Spell.IsSpellInRange(name, "target") == false
end

local function OutOfRange(name)
    if not (name and C_Spell and C_Spell.IsSpellInRange) then
        return false
    end
    local ok, out = pcall(CheckRange, name)
    return ok and out
end

-- Blue when only the mana, rage or energy is missing (the colour the game's
-- action bars use), grey when it cannot be cast for another reason. Both win
-- over red: an icon that cannot be cast is not also tinted for range.
local function SetLook(icon, ready, spell, noPower)
    icon.tex:SetDesaturated(not ready and not noPower)
    if noPower then
        icon.tex:SetVertexColor(0.5, 0.5, 1)
    elseif ready and OutOfRange(spell) then
        icon.tex:SetVertexColor(1, 0.3, 0.3)
    else
        icon.tex:SetVertexColor(1, 1, 1)
    end
end

local function UpdateState(icon)
    local action = icon.action
    if not action then
        return
    end
    if action.kind == "item" then
        icon.tex:SetTexture(C_Item.GetItemIconByID(action.id) or UNKNOWN_ICON)
        SetLook(icon, true) -- the pooled icon may have been grey or red
        return
    end
    if action.kind == "macro" then
        -- The spell the macro would cast now, e.g. Riposte once it lights up.
        local name = ns.MacroSpell(action.text)
        icon.tex:SetTexture(name and C_Spell.GetSpellTexture(name) or action.icon or UNKNOWN_ICON)
        if icon.spell ~= name then
            icon.spell = name
            icon.dirty = true
        end
        local usable, noPower
        if name then
            usable, noPower = C_Spell.IsSpellUsable(name)
        end
        -- A pet command (`label`) has no spell to ask about: always ready.
        SetLook(icon, (usable or action.label) and not waiting, name, noPower and not waiting)
        return
    end
    local clause, applies = CurrentClause(icon)
    icon.tex:SetTexture(C_Spell.GetSpellTexture(clause.id) or UNKNOWN_ICON)
    -- By name: the ID is rank 1 and the character may have a higher rank.
    if icon.spell ~= clause.name then
        icon.spell = clause.name
        icon.dirty = true
    end
    -- The second result is `insufficientPower` in Blizzard's API
    -- documentation for 1.60.1, not marked as a secret value
    -- (docs/research-phase8.md, part 7).
    -- TODO: not tried in game.
    local usable, noPower = C_Spell.IsSpellUsable(clause.name)
    SetLook(icon, applies and usable and not waiting, clause.name, applies and noPower and not waiting)
end

-- Seen in game: in combat the start time and duration are secret values and
-- SetCooldown refuses them from addon code. A duration object carries the
-- same cooldown without exposing the numbers.
-- TODO: both duration calls are listed for Forever 1.60.1 on the wiki; that
-- they are accepted from addon code in combat is not confirmed in game.
local function SetFromDuration(icon)
    local duration = C_Spell.GetSpellCooldownDuration(icon.spell)
    if duration then
        icon.cooldown:SetCooldownFromDurationObject(duration)
    else
        icon.cooldown:SetCooldown(0, 0)
    end
end

local function UpdateCooldown(icon)
    icon.dirty = nil
    if not (icon.cooldown and icon.spell) then
        return
    end
    if not durationsFailed and C_Spell.GetSpellCooldownDuration and icon.cooldown.SetCooldownFromDurationObject then
        if pcall(SetFromDuration, icon) then
            return
        end
        durationsFailed = true
    end
    -- Plain numbers: fine out of combat, refused in combat (reported once).
    local info = C_Spell.GetSpellCooldown(icon.spell)
    if info then
        icon.cooldown:SetCooldown(info.startTime, info.duration, info.modRate)
    end
end

-- Runs `update` on every icon; the first failure is reported once and the
-- overlay keeps showing what it can.
local function ForEach(update)
    for _, icon in ipairs(active) do
        local ok, message = pcall(update, icon)
        if not ok and not warned then
            warned = true
            ns.ReportError("overlay", message)
        end
    end
end

local function UpdateDirtyCooldown(icon)
    if icon.dirty then
        UpdateCooldown(icon)
    end
end

-- Hekili Forever ---------------------------------------------------------------
-- Seen in its code (v0.11.0, Integrations/Recommendations.lua):
-- Hekili:RegisterRecommendationListener(fn) calls fn(display, payload) after
-- every update of a display; payload[1].actionID is the spell ID of the first
-- recommendation, nil when there is none. Interrupts and defensives come in
-- displays of their own unless the player merged them into Primary there.
-- TODO: read in the code, not tried in game.
-- Source and ring colour; a later one wins when a key matches several. The
-- first three are Hekili's displays; other addons add theirs through the
-- public API (ns.SetHint).
local HINTS = {
    { "Primary", 0.30, 0.85, 1 },
    { "Defensives", 0.35, 1, 0.45 },
    { "Interrupts", 1, 0.40, 0.20 },
}
local HEKILI_HINTS = #HINTS
local hintNames = {} -- source -> name of the spell it recommends first
local listening = false
local hinted = {} -- icons wearing the ring, for the pulse

-- 2 when the icon's key casts `name` as its spell, 1 when it only casts it
-- before its own spell (Judgement before Holy Strike), nil otherwise.
local function HintLevel(icon, name)
    if not icon.action or not icon:IsShown() then
        return nil
    end
    if icon.spell == name then
        return 2
    end
    if icon.action.kind == "spell" then
        for _, first in ipairs(CurrentClause(icon).first or {}) do
            if first == name then
                return 1
            end
        end
    end
end

-- Rings the keys of each display's recommended spell: those that cast it as
-- their own spell, or failing that those that cast it first.
local function ApplyHint()
    for _, icon in ipairs(active) do
        icon.hintColor = nil
    end
    for _, hint in ipairs(HINTS) do
        local name = hintNames[hint[1]]
        local best = 0
        if name then
            for _, icon in ipairs(active) do
                icon.hintLevel = HintLevel(icon, name)
                best = math.max(best, icon.hintLevel or 0)
            end
        end
        if best > 0 then
            for _, icon in ipairs(active) do
                if icon.hintLevel == best then
                    icon.hintColor = hint
                end
            end
        end
    end
    wipe(hinted)
    for _, icon in ipairs(active) do
        local color = icon.hintColor
        if color then
            hinted[#hinted + 1] = icon
        end
        for _, part in ipairs(icon.hint) do
            if color then
                part:SetColorTexture(color[2], color[3], color[4], 1)
                part:Show()
            else
                part:Hide()
            end
        end
    end
end

local function OnRecommendation(display, payload)
    if display ~= "Primary" and display ~= "Defensives" and display ~= "Interrupts" then
        return
    end
    local id = payload and payload[1] and payload[1].actionID
    -- By name: Hekili's ID may be another rank than the one bound here.
    local name = type(id) == "number" and id > 0 and ns.SpellName(id) or nil
    if name ~= hintNames[display] then
        hintNames[display] = name
        if hud and hud:IsShown() then
            ApplyHint()
        end
    end
end

-- A ring asked for by another addon (API.lua): `source` names it, `name` is
-- the spell whose key gets the ring (nil takes it away), in its own colour.
function ns.SetHint(source, name, r, g, b)
    local hint
    for index = HEKILI_HINTS + 1, #HINTS do
        if HINTS[index][1] == source then
            hint = HINTS[index]
        end
    end
    if not hint then
        hint = { source, 0.30, 0.85, 1 }
        HINTS[#HINTS + 1] = hint
    end
    if r and g and b then
        hint[2], hint[3], hint[4] = r, g, b
    end
    hintNames[source] = name
    if hud and hud:IsShown() then
        ApplyHint()
    end
end

-- "on", "off" or "missing" (Hekili Forever is not loaded).
function ns.HekiliState()
    if not (Hekili and Hekili.RegisterRecommendationListener) then
        return "missing"
    end
    return RoleBindDB.noHekili and "off" or "on"
end

-- Passes a tree picked by hand to Hekili, as `/hekili spec <key>` would: its
-- keys are the lowercase English tree names with "_" for spaces (seen in
-- the nine Hekili_<Class> v0.11.0), the same names as the class table's
-- `specs`.
-- Hekili keeps the choice in its own settings for this character.
-- TODO: Hekili:SetSpecChoice read in its code, not tried in game.
function ns.TellHekiliSpec(index)
    local _, class = UnitClass("player")
    local data = RoleBindClassData[class]
    local name = data and data.specs and data.specs[index]
    if not name or ns.HekiliState() ~= "on" or not Hekili.SetSpecChoice then
        return
    end
    local ok, spec = pcall(Hekili.SetSpecChoice, Hekili, (name:lower():gsub(" ", "_")))
    print((ok and spec and ns.L["RoleBind: Hekili Forever now uses %s too."]
        or ns.L["RoleBind: Hekili Forever has nothing for %s and was left as it was."]):format(ns.SpecName(index)))
end

-- Starts or stops listening to match the setting. Safe to call at any time.
local function SyncHekili()
    local want = ns.HekiliState() == "on"
    if want and not listening then
        local ok, registered = pcall(Hekili.RegisterRecommendationListener, Hekili, OnRecommendation)
        listening = ok and registered == true
    elseif listening and not want then
        if Hekili and Hekili.UnregisterRecommendationListener then
            pcall(Hekili.UnregisterRecommendationListener, Hekili, OnRecommendation)
        end
        listening = false
        for index = 1, HEKILI_HINTS do
            hintNames[HINTS[index][1]] = nil
        end
    end
end

function ns.ToggleHekili()
    RoleBindDB.noHekili = not RoleBindDB.noHekili or nil
    SyncHekili()
    if hud then
        ApplyHint()
    end
end

-- Layer, icon and usability of every icon, then the cooldowns that changed.
local function Tick()
    modifier = HeldModifier()
    ForEach(SelectLayer)
    ForEach(UpdateState)
    ForEach(UpdateDirtyCooldown)
    SyncHekili() -- cheap; also picks Hekili up when it loads after RoleBind
    ApplyHint()
end

local function CreateHUD()
    hud = CreateFrame("Frame", "RoleBindHUD", UIParent)
    hud:SetMovable(true)
    -- A saved position can never end up off-screen.
    -- SetClampedToScreen is in Blizzard's frame API documentation for 1.60.1.
    hud:SetClampedToScreen(true)
    local saved = RoleBindCharDB.hud
    inCombat = InCombatLockdown()
    ns.ApplyHUDLook()

    -- Only the title takes the mouse, so the icons never block clicks.
    local handle = CreateFrame("Frame", nil, hud)
    handle:SetSize(70, HEADER)
    handle:SetPoint("TOPLEFT")
    handle:EnableMouse(true)
    handle:RegisterForDrag("LeftButton")
    handle:SetScript("OnDragStart", function() hud:StartMoving() end)
    handle:SetScript("OnDragStop", function()
        hud:StopMovingOrSizing()
        local point, _, relPoint, x, y = hud:GetPoint()
        saved.point, saved.relPoint, saved.x, saved.y = point, relPoint, x, y
        saved.scale = RoleBindDB.hudScale or 1 -- the offsets are in units of this scale
    end)
    title = handle:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    title:SetPoint("LEFT")

    hud:SetScript("OnUpdate", function(_, delta)
        elapsed = elapsed + delta
        if elapsed >= PERIOD then
            elapsed = 0
            Tick()
        end
        -- The ring breathes, so the eye finds it among forty icons.
        if hinted[1] then
            local alpha = 0.55 + 0.45 * math.abs(math.sin(GetTime() * 4))
            for _, icon in ipairs(hinted) do
                for _, part in ipairs(icon.hint) do
                    part:SetAlpha(alpha)
                end
            end
        end
        -- Fade the pressed-key flashes every frame.
        for index = #flashing, 1, -1 do
            local icon = flashing[index]
            icon.flashLeft = icon.flashLeft - delta
            local alpha = math.max(0, icon.flashLeft / FLASH)
            for _, edge in ipairs(icon.flash) do
                edge:SetAlpha(alpha)
            end
            if alpha == 0 then
                table.remove(flashing, index)
            end
        end
    end)
    hud:SetScript("OnEvent", function(_, event)
        if event == "MODIFIER_STATE_CHANGED" then
            Tick() -- follow Shift / Ctrl / Alt at once
        elseif event == "PLAYER_TARGET_CHANGED" then
            ForEach(UpdateState) -- the range tint
        elseif event == "PLAYER_REGEN_DISABLED" or event == "PLAYER_REGEN_ENABLED" then
            inCombat = event == "PLAYER_REGEN_DISABLED"
            -- A plain frame: showing and hiding it in combat is allowed.
            if RoleBindCharDB.enabled and RoleBindCharDB.hud.shown then
                if RoleBindDB.hudCombatOnly and not inCombat then
                    hud:Hide()
                else
                    hud:Show()
                    Tick()
                end
            end
        else
            ForEach(UpdateCooldown)
        end
    end)
    pcall(hud.RegisterEvent, hud, "SPELL_UPDATE_COOLDOWN")
    pcall(hud.RegisterEvent, hud, "MODIFIER_STATE_CHANGED")
    pcall(hud.RegisterEvent, hud, "PLAYER_TARGET_CHANGED")
    hud:RegisterEvent("PLAYER_REGEN_DISABLED")
    hud:RegisterEvent("PLAYER_REGEN_ENABLED")
end

-- Anchors the overlay at its saved place. Saved offsets are in units of the
-- scale they were saved at (saved.scale, 1 for older saves), so a scale change,
-- even one made on another character, keeps the same screen spot: the anchor
-- point stays put and the overlay grows or shrinks from it.
local function PlaceHUD()
    local saved = RoleBindCharDB.hud
    local scale = RoleBindDB.hudScale or 1
    hud:ClearAllPoints()
    if saved.point then
        local k = (saved.scale or 1) / scale
        hud:SetPoint(saved.point, UIParent, saved.relPoint or saved.point, (saved.x or 0) * k, (saved.y or 0) * k)
    else
        hud:SetPoint("CENTER", UIParent, "CENTER", 0, -220 / scale)
    end
end

-- Applies the account-wide size and opacity.
function ns.ApplyHUDLook()
    if not hud then
        return
    end
    hud:SetScale(RoleBindDB.hudScale or 1)
    hud:SetAlpha(RoleBindDB.hudAlpha or 1)
    PlaceHUD()
end

-- Rebuilds the overlay from an applied plan (see ns.Plan). One icon per
-- physical key or mouse button; each icon holds the bind of every modifier
-- layer and shows the one being held.
-- `notApplied` marks a plan whose binds are still waiting for combat to end.
function ns.UpdateHUD(rows, notApplied)
    if not hud then
        CreateHUD()
    end
    waiting = notApplied or false
    if waiting then
        title:SetText("|cffff5555" .. ns.L["RoleBind: waiting for combat to end"] .. "|r")
    else
        title:SetText("RoleBind")
    end
    for _, icon in ipairs(active) do
        icon:Hide()
    end
    active, byKey = {}, {}
    if not (RoleBindCharDB.enabled and RoleBindCharDB.hud.shown) then
        hud:Hide()
        return
    end

    local keys = KeyPositions()
    local cells, byId = {}, {}
    local minX, minRow, maxX, maxCol
    for _, row in ipairs(rows) do
        local entry = row.entry
        local id, mod, cell
        if entry.mouse then
            local def = MouseDef(entry.mouse)
            if def and def.key and def.hud then
                id, mod = "m:" .. entry.mouse, entry.mod or ""
                cell = byId[id] or { mouse = true, col = def.hud[1], line = def.hud[2], label = def.tag }
                maxCol = math.max(maxCol or 0, def.hud[1])
            end
        else
            local prefix, base = entry.key:match("^(%u+%-)(.+)$")
            if not MODIFIERS[prefix or ""] then
                prefix, base = "", entry.key
            end
            local position = keys[base]
            if position then
                id, mod = "k:" .. base, prefix
                cell = byId[id] or { x = position.x, line = position.row, label = position.label }
                minX = math.min(minX or position.x, position.x)
                maxX = math.max(maxX or position.x, position.x)
                minRow = math.min(minRow or position.row, position.row)
            end
        end
        if cell then
            if not byId[id] then
                byId[id] = cell
                cells[#cells + 1] = cell
                cell.layers = {}
            end
            cell.layers[mod] = row
        end
    end

    -- The player's own movement keys, as dim empty cells: they show where
    -- the hand rests. A key that RoleBind binds keeps its icon instead.
    if RoleBindDB.hudMovement then
        for _, command in ipairs(MOVEMENT) do
            for _, key in ipairs({ GetBindingKey(command) }) do
                local position = keys[key]
                local id = "k:" .. key
                if position and not byId[id] then
                    local cell = { x = position.x, line = position.row, label = position.label, layers = {}, ghost = true }
                    byId[id] = cell
                    cells[#cells + 1] = cell
                    minX = math.min(minX or position.x, position.x)
                    maxX = math.max(maxX or position.x, position.x)
                    minRow = math.min(minRow or position.row, position.row)
                end
            end
        end
    end

    -- Each group starts where the other one ends.
    local mouseWidth = maxCol and (maxCol * CELL + ICON + GROUP_GAP) or 0
    local keyWidth = maxX and ((maxX - minX) * CELL + ICON + GROUP_GAP) or 0
    local mouseLeft = RoleBindDB.hudMouseFirst and 0 or keyWidth
    local keysLeft = RoleBindDB.hudMouseFirst and mouseWidth or 0
    local width, height = 0, 0
    for index, cell in ipairs(cells) do
        local x, y
        if cell.mouse then
            x, y = mouseLeft + cell.col * CELL, cell.line * CELL
        else
            x, y = keysLeft + (cell.x - minX) * CELL, (cell.line - minRow) * CELL
        end
        local icon = Icon(index)
        active[index] = icon
        icon:ClearAllPoints()
        icon:SetPoint("TOPLEFT", hud, "TOPLEFT", x, -(HEADER + y))
        icon.label:SetText(cell.label or "")
        icon.layers = cell.layers
        icon.ghost = cell.ghost
        if cell.ghost then
            -- A dark fill inside a 1px grey rim, all of it dimmed.
            icon.bg:SetColorTexture(0.55, 0.57, 0.63, 1)
            icon.tex:SetColorTexture(0.059, 0.063, 0.078, 1)
            icon.tex:SetDesaturated(false)
            icon:SetAlpha(0.6)
        else
            icon.bg:SetColorTexture(0.059, 0.063, 0.078, 0.9)
            icon:SetAlpha(1)
        end
        for _, row in pairs(cell.layers) do
            if row.key then
                byKey[row.key] = icon
            end
        end
        icon.tex:SetVertexColor(1, 1, 1)
        icon.row = false -- never equal to a plan row: forces SelectLayer
        icon.action, icon.spell, icon.options = nil, nil, nil
        width = math.max(width, x + ICON)
        height = math.max(height, y + ICON)
    end

    hud:SetSize(math.max(width, 70), HEADER + height)
    if RoleBindDB.hudCombatOnly and not inCombat then
        hud:Hide() -- built now, shown when a fight starts
        return
    end
    hud:Show()
    Tick()
end

-- Called when a RoleBind key is pressed: flashes the border of its icon.
function ns.FlashKey(key)
    local icon = byKey[key]
    if not icon then
        return
    end
    if not icon.flashLeft or icon.flashLeft <= 0 then
        flashing[#flashing + 1] = icon
    end
    icon.flashLeft = FLASH
    for _, edge in ipairs(icon.flash) do
        edge:SetAlpha(1)
    end
end

-- One line describing the overlay, for /rolebind debug.
function ns.HUDStatus()
    if not hud then
        return "not created"
    end
    local point, _, relPoint, x, y = hud:GetPoint()
    return ("shown=%s visible=%s icons=%d at %s/%s %.0f,%.0f size %.0fx%.0f"):format(
        tostring(hud:IsShown()), tostring(hud:IsVisible()), #active, tostring(point), tostring(relPoint),
        x or 0, y or 0, hud:GetWidth() or 0, hud:GetHeight() or 0)
end

-- Every apply rebuilds the overlay, so it always matches the real binds.
local applyBindings = ns.ApplyBindings
function ns.ApplyBindings()
    local rows = applyBindings()
    ns.UpdateHUD(rows)
    return rows
end

-- Back to the default place, under the middle of the screen.
function ns.ResetHUDPosition()
    local saved = RoleBindCharDB.hud
    saved.point, saved.relPoint, saved.x, saved.y, saved.scale = nil, nil, nil, nil, nil
    if hud then
        PlaceHUD()
    end
end

-- Shows or hides the movement keys (account-wide).
function ns.ToggleHUDMovement()
    RoleBindDB.hudMovement = not RoleBindDB.hudMovement
    ns.UpdateHUD(ns.Plan(), waiting)
end

-- Swaps the two groups (account-wide: it follows the player's mouse hand).
function ns.SwapHUD()
    RoleBindDB.hudMouseFirst = not RoleBindDB.hudMouseFirst
    ns.UpdateHUD(ns.Plan(), waiting)
    return RoleBindDB.hudMouseFirst
end

-- The value after the current one in `values`; an unknown one restarts it.
local function NextValue(values, current)
    for index, value in ipairs(values) do
        if value == current then
            return values[index % #values + 1]
        end
    end
    return values[1]
end

function ns.CycleHUDScale()
    RoleBindDB.hudScale = NextValue(SCALES, RoleBindDB.hudScale or 1)
    ns.ApplyHUDLook()
end

function ns.CycleHUDAlpha()
    RoleBindDB.hudAlpha = NextValue(ALPHAS, RoleBindDB.hudAlpha or 1)
    ns.ApplyHUDLook()
end

-- Shows the overlay only while in combat (account-wide).
function ns.ToggleHUDCombatOnly()
    RoleBindDB.hudCombatOnly = not RoleBindDB.hudCombatOnly
    ns.UpdateHUD(ns.Plan(), waiting)
end

function ns.ToggleHUD()
    RoleBindCharDB.hud.shown = not RoleBindCharDB.hud.shown
    -- Plan() touches no binding, so this is safe in combat.
    ns.UpdateHUD(ns.Plan(), waiting)
    if ns.RefreshUI then
        ns.RefreshUI() -- the General tab shows this setting
    end
    return RoleBindCharDB.hud.shown
end
