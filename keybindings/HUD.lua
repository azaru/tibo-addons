-- On-screen overlay: one icon per bound key, laid out as a keyboard group and
-- a mouse group, showing what each key casts right now, for the modifier layer
-- being held. The keyboard group is on the left unless RoleBindDB.hudMouseFirst
-- is set (left-handed mouse).
-- License: GPL-3.0-or-later.
local _, ns = ...

local ICON = 36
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
local byKey = {}              -- WoW key name -> its icon, for the press flash
local byBase = {}             -- key name without modifiers -> its icon (an empty key pressed)
local flashing = {}           -- icons whose border is fading out
local title
-- "META-" is the Command key of a Mac client. IsMetaKeyDown is documented
-- for 1.60.1 (warcraft.wiki.gg, API IsModifierKeyDown).
-- TODO: the "META-" bind prefix has one source (another Forever addon).
local MODIFIERS = { ["SHIFT-"] = true, ["CTRL-"] = true, ["ALT-"] = true, ["META-"] = true }
-- The modifier cells of the overlay, top to bottom, and their labels.
local MODIFIER_KEYS = { { "SHIFT-", "Shift" }, { "CTRL-", "Ctrl" }, { "ALT-", "Alt" }, { "META-", "Cmd" } }
ns.HUD_MODIFIERS = MODIFIER_KEYS
-- Game binding commands whose keys are drawn as empty reference cells.
-- Seen in game (/rolebind check, 2026-11-26): these commands answer
-- GetBindingKey and have BINDING_NAME_ texts.
local MOVEMENT = { "MOVEFORWARD", "MOVEBACKWARD", "STRAFELEFT", "STRAFERIGHT", "TURNLEFT", "TURNRIGHT" }
-- The arrow drawn on each one's cell.
local ARROWS = { MOVEFORWARD = "up", MOVEBACKWARD = "down", STRAFELEFT = "left", STRAFERIGHT = "right",
    TURNLEFT = "left", TURNRIGHT = "right" }

-- A small grey arrowhead on a movement key's cell: five bars that widen
-- step by step, so no texture file is needed. `direction` nil hides it.
local function SetArrow(icon, direction)
    if not direction then
        for _, bar in ipairs(icon.arrow or {}) do
            bar:Hide()
        end
        return
    end
    icon.arrow = icon.arrow or {}
    for step = 0, 4 do
        local bar = icon.arrow[step + 1]
        if not bar then
            bar = icon:CreateTexture(nil, "OVERLAY")
            bar:SetColorTexture(0.6, 0.6, 0.6, 0.8)
            icon.arrow[step + 1] = bar
        end
        local long, across = 2 + 4 * step, 4 - 2 * step -- the tip is the short bar
        bar:ClearAllPoints()
        if direction == "up" or direction == "down" then
            bar:SetSize(long, 2)
            bar:SetPoint("CENTER", 0, direction == "up" and across or -across)
        else
            bar:SetSize(2, long)
            bar:SetPoint("CENTER", direction == "left" and -across or across, 0)
        end
        bar:Show()
    end
end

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
        -- A soft shadow under the cell, so it stands off the game world.
        icon.shadow = icon:CreateTexture(nil, "BACKGROUND")
        icon.shadow:SetPoint("TOPLEFT", -2, 1)
        icon.shadow:SetPoint("BOTTOMRIGHT", 2, -3)
        icon.shadow:SetColorTexture(0, 0, 0, 0.35)
        icon.bg = icon:CreateTexture(nil, "BACKGROUND")
        -- One pixel larger than the icon: reads as a dark border.
        icon.bg:SetPoint("TOPLEFT", -1, 1)
        icon.bg:SetPoint("BOTTOMRIGHT", 1, -1)
        icon.bg:SetColorTexture(0.059, 0.063, 0.078, 0.9)
        -- The plain "ring" mark of a recommended key: 2px in the gap between
        -- cells. The other marks are drawn by LibCustomGlow (ShowHint).
        icon.ring = icon:CreateTexture(nil, "BORDER")
        icon.ring:Hide()
        -- What LibCustomGlow draws around: a box a little larger than the
        -- icon, so the effect runs along the border and not over the icon.
        -- StyleIcon sizes both.
        icon.glowBox = CreateFrame("Frame", nil, icon)
        icon.glowBox:SetPoint("CENTER")
        icon.tex = icon:CreateTexture(nil, "ARTWORK")
        icon.tex:SetAllPoints()
        icon.tex:SetTexCoord(0.08, 0.92, 0.08, 0.92)
        -- Seen in game (/rolebind check, 2026-11-26): the template exists
        -- and has SetCooldownFromDurationObject.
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
        icon.labelFont = icon.label:GetFont() -- its size and outline: StyleIcon
        -- A lower rank than the highest: its number, bottom right.
        icon.rankText = top:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        icon.rankText:SetPoint("BOTTOMRIGHT", -1, 1)
        icon.rankText:SetTextColor(0.941, 0.780, 0.369)
        -- Gold border, 2px, shown for a moment when the key is pressed.
        icon.flash = {}
        for side = 1, 4 do
            local edge = top:CreateTexture(nil, "OVERLAY")
            edge:SetColorTexture(0.941, 0.780, 0.369, 1)
            edge:SetAlpha(0)
            icon.flash[side] = edge
        end
        -- And a wash of the same colour over the icon, fading with it.
        icon.flashFill = top:CreateTexture(nil, "ARTWORK")
        icon.flashFill:SetAllPoints()
        icon.flashFill:SetAlpha(0)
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

-- Whether the overlay draws the cell of a modifier ("SHIFT-", ...). Cmd is
-- hidden unless the player shows it or the client is a Mac one.
function ns.HUDModShown(mod)
    local set = RoleBindDB.hudMods and RoleBindDB.hudMods[mod]
    if set ~= nil then
        return set
    end
    return not RoleBindDB.hudHideMods and (mod ~= "META-" or (IsMacClient and IsMacClient()) or false)
end

function ns.ToggleHUDMod(mod)
    RoleBindDB.hudMods = RoleBindDB.hudMods or {}
    RoleBindDB.hudMods[mod] = not ns.HUDModShown(mod)
    ns.UpdateHUD(ns.Plan(), waiting)
end

-- Colours the player can change in the Visuals tab: the three Hekili marks
-- and the press flash. RoleBindDB.hudColors holds the changed ones.
local DEFAULT_COLORS = {
    Primary = { 0.30, 0.85, 1 },
    Defensives = { 0.35, 1, 0.45 },
    Interrupts = { 1, 0.40, 0.20 },
    flash = { 0.941, 0.780, 0.369 },
}

function ns.HUDColor(name)
    -- The defaults while the saved settings are not loaded yet.
    local color = (RoleBindDB and RoleBindDB.hudColors or {})[name] or DEFAULT_COLORS[name]
    return color[1], color[2], color[3]
end

-- The look settings of the Visuals tab that live on each icon.
local function StyleIcon(icon)
    -- How far outside the icon the mark runs.
    local out = RoleBindDB.hudGlowOffset or 3
    icon.ring:ClearAllPoints()
    icon.ring:SetPoint("TOPLEFT", -math.max(out, 2), math.max(out, 2))
    icon.ring:SetPoint("BOTTOMRIGHT", math.max(out, 2), -math.max(out, 2))
    -- Sized on the cell itself: modifier cells are half a key high.
    local width, height = icon:GetSize()
    icon.glowBox:SetSize(width + 2 * out, height + 2 * out)
    icon.hintShown = false -- a mark in place is redrawn at the new size
    for _, edge in ipairs(icon.flash) do
        edge:SetColorTexture(ns.HUDColor("flash"))
    end
    icon.flashFill:SetColorTexture(ns.HUDColor("flash"))
    -- An outline, as the game's own hotkey texts have: readable on any icon.
    if icon.labelFont then
        icon.label:SetFont(icon.labelFont, RoleBindDB.hudLabelSize or 10, "OUTLINE")
    end
    if RoleBindDB.hudHideLabels then
        icon.label:Hide()
    else
        icon.label:Show()
    end
    -- The game's own countdown digits over the sweep.
    if icon.cooldown and icon.cooldown.SetHideCountdownNumbers then
        icon.cooldown:SetHideCountdownNumbers(RoleBindDB.hudHideNumbers and true or false)
    end
end

-- The modifier layer being held: "SHIFT-", "CTRL-", "ALT-", "META-", or "" for none
-- (also "" when several are held: the window only edits single modifiers).
local function HeldModifier()
    local held = ""
    for _, check in ipairs({ { IsAltKeyDown, "ALT-" }, { IsControlKeyDown, "CTRL-" }, { IsShiftKeyDown, "SHIFT-" },
        { IsMetaKeyDown, "META-" } }) do
        if check[1] and check[1]() then
            if held ~= "" then
                return "SEVERAL-" -- no bind has two modifiers: every key is empty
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

-- A key with nothing to cast (a movement key, or a role without a spell on
-- this character): a dark fill inside a 1px grey rim, all of it dimmed, so
-- it reads as a place and not as a hole.
local function SetEmpty(icon, empty)
    if empty then
        icon.bg:SetColorTexture(0.42, 0.44, 0.52, 1)
        icon.tex:SetColorTexture(0.043, 0.047, 0.063, 1)
        icon.tex:SetDesaturated(false)
        icon.tex:SetVertexColor(1, 1, 1)
        icon:SetAlpha(0.6)
    else
        icon.bg:SetColorTexture(0.059, 0.063, 0.078, 0.9)
        icon:SetAlpha(1)
    end
end

-- The macro options that pick the clause of an action being cast right now,
-- e.g. "[stance:3] 1; 2": the result is the index of the clause.
local function ClauseOptions(action)
    local parts = {}
    for index, clause in ipairs(action.clauses) do
        parts[index] = (clause.cond and ("[" .. clause.cond .. "] ") or "") .. index
    end
    return table.concat(parts, "; ")
end

-- Points the icon at the bind of the held modifier layer. A key without a
-- bind on that layer is drawn empty, at the player's request: the overlay shows
-- what RoleBind put on that exact combination. Which modifier a key takes
-- is shown by the modifier's own cell (LightModifiers).
-- The game would fall back to the plain key's bind there; Apply.lua binds
-- those combinations to nothing, so the empty cell is true.
local function SelectLayer(icon)
    local shown = modifier
    -- With "Empty keys" left to the game, a key with nothing on the held
    -- layer casts its plain spell (the game's fallback): show that.
    local row = icon.layers[shown] or (RoleBindDB.keepEmptyKeys and icon.layers[""]) or nil
    local action = row and row.action
    if row == icon.row then
        return
    end
    icon.row, icon.action, icon.spell, icon.options = row, action, nil, nil
    icon.rankText:SetText(action and action.rank and ("R" .. action.rank) or "")
    if action and action.clauses then
        icon.options = ClauseOptions(action)
    end
    if icon.cooldown then
        pcall(icon.cooldown.SetCooldown, icon.cooldown, 0, 0)
    end
    icon.dirty = true -- its cooldown must be read again
    if icon.ghost or (row and (action or not RoleBindDB.hudHideEmpty))
        or (not row and shown ~= "" and not RoleBindDB.hudHideEmpty) then
        icon:Show()
    else
        -- With no modifier held, a key that only has a bind on another
        -- layer; or one without a spell when those are hidden.
        icon:Hide()
    end
    SetEmpty(icon, not action)
end

-- True only when the game says the spell cannot reach the target; nil (no
-- valid check, e.g. no target) and a missing API both count as in range.
-- Blizzard's API documentation for 1.60.1 gives a boolean or nil ("Nil if
-- range check was invalid") and does not mark it as a secret value
-- (docs/research-phase8.md, part 7).
-- The comparison stays inside the pcall in case the result is secret in
-- combat after all.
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

-- The same for an item (a trinket with a range).
-- TODO: C_Item.IsItemInRange is not checked on Forever; without it, or if it
-- answers nil (an item with no range), the icon is never tinted.
local function CheckItemRange(id)
    return C_Item.IsItemInRange(id, "target") == false
end

local function ItemOutOfRange(id)
    if not (C_Item and C_Item.IsItemInRange) then
        return false
    end
    local ok, out = pcall(CheckItemRange, id)
    return ok and out
end

-- Blue when only the mana, rage or energy is missing (the colour the game's
-- action bars use), grey and darker when it cannot be cast for another
-- reason. Both win over red: an icon that cannot be cast is not also tinted
-- for range.
local function SetLook(icon, ready, spell, noPower, item)
    icon.tex:SetDesaturated(not ready and not noPower)
    if noPower then
        icon.tex:SetVertexColor(0.5, 0.5, 1)
    elseif not ready then
        icon.tex:SetVertexColor(0.6, 0.6, 0.6) -- grey alone still looks lit
    elseif not RoleBindDB.hudNoRange and (OutOfRange(spell) or item and ItemOutOfRange(item)) then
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
        if icon.item ~= action.id then
            icon.item, icon.spell = action.id, nil
            icon.dirty = true -- its cooldown must be read
        end
        -- Grey when it cannot be used now: not carried, not equipped, or a
        -- trinket the game refuses. Its cooldown is the sweep (UpdateCooldown).
        local usable = not C_Item.IsUsableItem or C_Item.IsUsableItem(action.id)
        SetLook(icon, usable and not waiting, nil, nil, action.id)
        return
    end
    icon.item = nil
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
    -- By name: the ID is rank 1 and the character may have a higher rank.
    local name = clause.name
    local texture = C_Spell.GetSpellTexture(clause.id)
    if clause.sequence and #clause.sequence > 0 and QueryCastSequence then
        -- A sequence past its first spell: show the one the next press casts.
        -- TODO: QueryCastSequence is the Classic interface function, not
        -- checked against a Forever page; without it the first spell stays.
        local index, _, spell = QueryCastSequence(ns.SpellText(clause))
        if index and index > 1 and spell then
            name = spell:gsub("^!", "")
            texture = C_Spell.GetSpellTexture(name)
        end
    end
    icon.tex:SetTexture(texture or UNKNOWN_ICON)
    if icon.spell ~= name then
        icon.spell = name
        icon.dirty = true
    end
    -- The second result is `insufficientPower` in Blizzard's API
    -- documentation for 1.60.1, not marked as a secret value
    -- (docs/research-phase8.md, part 7).
    local usable, noPower = C_Spell.IsSpellUsable(name)
    SetLook(icon, applies and usable and not waiting, name, applies and noPower and not waiting)
end

-- Seen in game: in combat the start time and duration are secret values and
-- SetCooldown refuses them from addon code. A duration object carries the
-- same cooldown without exposing the numbers.
-- Both duration calls are listed for Forever 1.60.1 on the wiki.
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
    -- An item (a trinket, a potion): C_Item.GetItemCooldown answers start,
    -- duration, enabled and rate. Its values are plain in combat according to
    -- Hekili Forever's own API table (Game/API/Facade.lua, "plain [W PR13]"),
    -- whose overlay reads it the same way (UI/Styles/Classic.lua).
    if icon.cooldown and icon.item then
        local start, duration, _, rate = C_Item.GetItemCooldown(icon.item)
        if start and duration and duration > 0 then
            icon.cooldown:SetCooldown(start, duration, rate)
        else
            icon.cooldown:SetCooldown(0, 0)
        end
        return
    end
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
-- Read in its code.
-- Source and ring colour; a later one wins when a key matches several. The
-- first three are Hekili's displays; other addons add theirs through the
-- public API (ns.SetHint).
local HINTS = {
    { "Primary", ns.HUDColor("Primary") },
    { "Defensives", ns.HUDColor("Defensives") },
    { "Interrupts", ns.HUDColor("Interrupts") },
}
local HEKILI_HINTS = #HINTS
local hintNames = {} -- source -> name of the spell it recommends first
local listening = false
local hinted = {} -- icons wearing the plain ring, for the pulse

-- 2 when the bind of `row` casts `name` as its spell right now, 1 when it
-- only casts it before its own spell (Judgement before Holy Strike) or on a
-- later press of its sequence, nil otherwise.
local function RowLevel(row, name)
    local action = row and row.action
    if not action then
        return nil
    end
    if action.kind == "macro" then
        return ns.MacroSpell(action.text) == name and 2 or nil
    elseif action.kind ~= "spell" then
        return nil
    end
    local clause = action
    if action.clauses then
        clause = action.clauses[tonumber((SecureCmdOptionParse(ClauseOptions(action))))] or action.clauses[1]
    end
    if clause.name == name then
        return 2
    end
    for _, first in ipairs(clause.first or {}) do
        if first == name then
            return 1
        end
    end
    for _, later in ipairs(clause.sequence or {}) do
        if later == name then
            return 1
        end
    end
end

-- How well the icon's key answers a recommendation of `name`, and on which
-- modifier layer: the layer being held counts double, so a key that needs
-- another modifier is only marked when no key casts the spell as it is.
local function HintLevel(icon, name)
    local natural = icon.layers[modifier] or (RoleBindDB.keepEmptyKeys and icon.layers[""]) or nil
    local level = RowLevel(natural, name)
    if level then
        return level + 2
    end
    local best, bestMod
    for mod, row in pairs(icon.layers) do
        if row ~= natural then
            level = RowLevel(row, name)
            if level and level > (best or 0) then
                best, bestMod = level, mod
            end
        end
    end
    return best, bestMod
end

-- How a recommended key is marked. "ring" is RoleBind's own plain border; the
-- others come from LibCustomGlow-1.0 when some addon has loaded it (Hekili
-- Forever ships it). Calls as read in that library (v1.0, MIT):
-- PixelGlow_Start(frame, color, N, frequency, length, thickness, xOffset,
-- yOffset, border, key), ButtonGlow_Start(frame, color, frequency),
-- ProcGlow_Start(frame, { color, key, startAnim }), and their _Stop.
local STYLES = { "pixel", "glow", "proc", "ring" }
local glowFailed = false

local function GlowLib()
    return not glowFailed and LibStub and LibStub("LibCustomGlow-1.0", true) or nil
end

local function HintStyle()
    if not GlowLib() then
        return "ring"
    end
    for _, style in ipairs(STYLES) do
        if style == RoleBindDB.hintStyle then
            return style
        end
    end
    return "pixel"
end

local function NextStyle(current)
    for index, style in ipairs(STYLES) do
        if style == current then
            return STYLES[index % #STYLES + 1]
        end
    end
end

local START = {
    pixel = function(glow, icon, color) glow.PixelGlow_Start(icon.glowBox, color, 8, 0.25, nil, 2, 0, 0, false, "RoleBind") end,
    glow = function(glow, icon, color) glow.ButtonGlow_Start(icon.glowBox, color, 0.125) end,
    proc = function(glow, icon, color)
        glow.ProcGlow_Start(icon.glowBox, { color = color, key = "RoleBind", startAnim = false })
    end,
}
local STOP = {
    pixel = function(glow, icon) glow.PixelGlow_Stop(icon.glowBox, "RoleBind") end,
    glow = function(glow, icon) glow.ButtonGlow_Stop(icon.glowBox) end,
    proc = function(glow, icon) glow.ProcGlow_Stop(icon.glowBox, "RoleBind") end,
}

-- Puts the mark of `hint` (an entry of HINTS, or nil for none) on the icon.
-- Nothing is redrawn while the same mark is already there.
local function ShowHint(icon, hint, style)
    local wanted = hint and (style .. ":" .. hint[1] .. hint[2] .. hint[3] .. hint[4]) or nil
    if icon.hintShown == wanted then
        return
    end
    local glow = GlowLib()
    if icon.hintStyle and STOP[icon.hintStyle] and glow then
        pcall(STOP[icon.hintStyle], glow, icon)
    end
    icon.ring:Hide()
    icon.hintShown, icon.hintStyle = wanted, hint and style or nil
    if not hint then
        return
    end
    if START[style] then
        local ok, message = pcall(START[style], glow, icon, { hint[2], hint[3], hint[4], 1 })
        if ok then
            return
        end
        glowFailed = true -- the plain ring from here on
        ns.ReportError("glow", message)
        icon.hintShown, icon.hintStyle = nil, nil
    end
    icon.ring:SetColorTexture(hint[2], hint[3], hint[4], 1)
    icon.ring:Show()
end

-- The cells of Shift, Ctrl, Alt and Cmd (`modKey`): lit like a pressed key while
-- the modifier is held, and marked like the key it goes with when a
-- recommended spell needs it.
local function LightModifiers()
    for _, cell in ipairs(active) do
        if cell.modKey then
            local held = modifier == cell.modKey
            for _, icon in ipairs(active) do
                if icon.modHint and icon.wantMod == cell.modKey then
                    cell.hintColor = icon.modHint
                end
            end
            if held or cell.hintColor then
                cell.tex:SetColorTexture(0.941, 0.780, 0.369, held and 0.9 or 0.35)
                cell:SetAlpha(1)
            else
                cell.tex:SetColorTexture(0.043, 0.047, 0.063, 1)
                cell:SetAlpha(0.6)
            end
        end
    end
end

-- Marks the keys of each display's recommended spell: those that cast it as
-- their own spell, or failing that those that cast it first. A key that
-- casts it on another modifier layer is not marked, at the player's request
-- (it would look castable as it is): only that modifier's cell is, and the
-- key gets its mark once the modifier is held.
local function ApplyHint()
    for _, icon in ipairs(active) do
        icon.hintColor, icon.wantMod, icon.modHint = nil, nil, nil
    end
    for _, hint in ipairs(HINTS) do
        local name = hintNames[hint[1]]
        local best = 0
        if name then
            for _, icon in ipairs(active) do
                icon.hintLevel, icon.hintMod = HintLevel(icon, name)
                best = math.max(best, icon.hintLevel or 0)
            end
        end
        if best > 0 then
            for _, icon in ipairs(active) do
                if icon.hintLevel == best then
                    if icon.hintMod then
                        icon.wantMod, icon.modHint = icon.hintMod, hint
                    else
                        icon.hintColor = hint -- on the layer being held
                    end
                end
            end
        end
    end
    LightModifiers()
    wipe(hinted)
    local style = HintStyle()
    for _, icon in ipairs(active) do
        ShowHint(icon, icon.hintColor, style)
        if icon.hintColor and style == "ring" then
            hinted[#hinted + 1] = icon
        end
    end
end

-- The mark styles, in the order the General tab cycles them.
function ns.CycleHintStyle()
    RoleBindDB.hintStyle = NextStyle(HintStyle())
    if hud then
        ApplyHint()
    end
end

-- One of STYLES, picked from the list of the Visuals tab.
function ns.SetHintStyle(style)
    RoleBindDB.hintStyle = style
    if hud then
        ApplyHint()
    end
end

ns.HINT_STYLES = STYLES

-- Marks a cell of the Visuals tab's sample (a frame with `ring` and
-- `glowBox`) in the style in use; no colour takes the mark away.
function ns.SampleHint(cell, r, g, b)
    ShowHint(cell, r and { "sample", r, g, b } or nil, HintStyle())
end

-- The style in use, for the General tab.
function ns.HintStyle()
    return HintStyle()
end

local lastTree -- the tree Hekili reported at the last look

local function OnRecommendation(display, payload)
    if display ~= "Primary" and display ~= "Defensives" and display ~= "Interrupts" then
        return
    end
    -- Hekili settles its tree a moment after login and when talents change:
    -- the keys that depend on the tree follow it.
    local tree = ns.DetectSpec()
    if tree ~= lastTree then
        lastTree = tree
        if not RoleBindCharDB.spec then
            ns.RequestApply()
        end
    end
    local id = payload and payload[1] and payload[1].actionID
    -- By name: Hekili's ID may be another rank than the one bound here.
    local name = type(id) == "number" and id > 0 and ns.SpellName(id) or nil
    ns.RecordHint(display, name)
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
-- Hekili:SetSpecChoice was read in its code.
function ns.TellHekiliSpec(index)
    local _, class = UnitClass("player")
    local data = RoleBindClassData[class]
    local name = data and data.specs and data.specs[index]
    if not name or ns.HekiliState() ~= "on" or not Hekili.SetSpecChoice then
        return
    end
    local ok, spec = pcall(Hekili.SetSpecChoice, Hekili, (name:lower():gsub(" ", "_")))
    ns.Say((ok and spec and ns.L["RoleBind: Hekili Forever now uses %s too."]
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
    for index = 1, HEKILI_HINTS do -- the saved colours, now that they are loaded
        local hint = HINTS[index]
        hint[2], hint[3], hint[4] = ns.HUDColor(hint[1])
    end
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
        -- The plain ring breathes, so the eye finds it among forty icons.
        if hinted[1] then
            local alpha = 0.55 + 0.45 * math.abs(math.sin(GetTime() * 4))
            for _, icon in ipairs(hinted) do
                icon.ring:SetAlpha(alpha)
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
            icon.flashFill:SetAlpha(alpha * 0.3)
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
            ForEach(UpdateCooldown) -- SPELL_UPDATE_COOLDOWN, BAG_UPDATE_COOLDOWN
        end
    end)
    pcall(hud.RegisterEvent, hud, "SPELL_UPDATE_COOLDOWN")
    pcall(hud.RegisterEvent, hud, "BAG_UPDATE_COOLDOWN") -- items and trinkets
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
        -- Without its text the label can still be dragged: it is only unseen.
        title:SetText(RoleBindDB.hudHideTitle and "" or "RoleBind")
    end
    for _, icon in ipairs(active) do
        icon:Hide()
    end
    active, byKey, byBase = {}, {}, {}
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
                    local cell = { x = position.x, line = position.row, label = position.label, layers = {}, ghost = true,
                        arrow = ARROWS[command] }
                    byId[id] = cell
                    cells[#cells + 1] = cell
                    minX = math.min(minX or position.x, position.x)
                    maxX = math.max(maxX or position.x, position.x)
                    minRow = math.min(minRow or position.row, position.row)
                end
            end
        end
    end

    -- The mouse buttons RoleBind takes without a role (the ones the mouse
    -- software maps to a key, Apply.lua): empty cells, so the overlay shows
    -- every button it controls.
    if not RoleBindDB.hudHideEmpty and not RoleBindDB.keepEmptyKeys then
        for _, def in ipairs((ns.MICE[RoleBindDB.mouse] or {}).buttons or {}) do
            local id = "m:" .. def.id
            if def.ghub and def.key and def.hud and not byId[id] then
                local cell = { mouse = true, col = def.hud[1], line = def.hud[2], label = def.tag, layers = {}, ghost = true,
                    base = def.key }
                byId[id] = cell
                cells[#cells + 1] = cell
                maxCol = math.max(maxCol or 0, def.hud[1])
            end
        end
    end

    -- A small cell for each modifier the player keeps shown (HUDModShown),
    -- stacked two to a key row in a column left of the keys, bottom up:
    -- it shows which modifier a key takes (LightModifiers).
    local mods, maxRow = {}, minRow or 1
    for _, cell in ipairs(cells) do
        if not cell.mouse then
            maxRow = math.max(maxRow, cell.line)
        end
    end
    for _, def in ipairs(MODIFIER_KEYS) do
        if ns.HUDModShown(def[1]) then
            mods[#mods + 1] = { label = def[2], layers = {}, ghost = true, modKey = def[1] }
        end
    end
    if #mods > 0 then
        minX, minRow = (minX or 1) - 1, minRow or 1
        maxX = maxX or minX
        for index, cell in ipairs(mods) do
            cell.x, cell.modSlot = minX, (maxRow - minRow + 1) * 2 - #mods + index - 1
            cells[#cells + 1] = cell
        end
    end

    -- Each group starts where the other one ends.
    local CELL = ICON + (RoleBindDB.hudGap or 4)
    local mouseWidth = maxCol and (maxCol * CELL + ICON + GROUP_GAP) or 0
    local keyWidth = maxX and ((maxX - minX) * CELL + ICON + GROUP_GAP) or 0
    local mouseLeft = RoleBindDB.hudMouseFirst and 0 or keyWidth
    local keysLeft = RoleBindDB.hudMouseFirst and mouseWidth or 0
    local width, height = 0, 0
    for index, cell in ipairs(cells) do
        local x, y
        if cell.mouse then
            x, y = mouseLeft + cell.col * CELL, cell.line * CELL
        elseif cell.modKey then
            x, y = keysLeft, math.max(cell.modSlot, 0) * CELL / 2
        else
            x, y = keysLeft + (cell.x - minX) * CELL, (cell.line - minRow) * CELL
        end
        -- Two modifier cells and the gap between them are one key high.
        local tall = cell.modKey and (CELL / 2 - (CELL - ICON)) or ICON
        local icon = Icon(index)
        active[index] = icon
        icon:SetSize(ICON, tall)
        icon:ClearAllPoints()
        icon:SetPoint("TOPLEFT", hud, "TOPLEFT", x, -(HEADER + y))
        icon.label:SetText(cell.label or "")
        StyleIcon(icon)
        -- A modifier cell has only its name, in the middle; a key wears it
        -- on the corner of its icon.
        icon.label:ClearAllPoints()
        if cell.modKey then
            icon.label:SetPoint("CENTER")
            icon.label:Show()
        else
            icon.label:SetPoint("TOPLEFT", 1, -1)
        end
        icon.layers = cell.layers
        icon.ghost = cell.ghost
        if cell.base then
            byBase[cell.base] = icon
        end
        SetArrow(icon, cell.arrow)
        icon.modKey = cell.modKey
        for _, row in pairs(cell.layers) do
            if row.key then
                byKey[row.key] = icon
                byBase[ns.BaseKey(row.key)] = icon
            end
        end
        icon.tex:SetVertexColor(1, 1, 1)
        icon.row = false -- never equal to a plan row: forces SelectLayer
        icon.action, icon.spell, icon.options = nil, nil, nil
        width = math.max(width, x + ICON)
        height = math.max(height, y + tall)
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
    local icon = byKey[key] or byBase[key]
    if not icon or RoleBindDB.hudNoFlash then
        return
    end
    if not icon.flashLeft or icon.flashLeft <= 0 then
        flashing[#flashing + 1] = icon
    end
    icon.flashLeft = FLASH
    for _, edge in ipairs(icon.flash) do
        edge:SetAlpha(1)
    end
    icon.flashFill:SetAlpha(0.3)
end

-- One line describing the overlay, for /rolebind debug.
function ns.HUDStatus()
    if not hud then
        return "not created"
    end
    local point, _, relPoint, x, y = hud:GetPoint()
    -- Modifiers a recommended spell needs, and the modifier cells marked
    -- for it.
    local modified, lit = {}, {}
    for _, icon in ipairs(active) do
        modified[#modified + 1] = icon.modHint and icon.wantMod or nil
        lit[#lit + 1] = icon.modKey and icon.hintColor and icon.modKey or nil
    end
    return ("shown=%s visible=%s icons=%d at %s/%s %.0f,%.0f size %.0fx%.0f mods=%s lit=%s"):format(
        tostring(hud:IsShown()), tostring(hud:IsVisible()), #active, tostring(point), tostring(relPoint),
        x or 0, y or 0, hud:GetWidth() or 0, hud:GetHeight() or 0, table.concat(modified, ","), table.concat(lit, ","))
end

-- Every apply rebuilds the overlay, so it always matches the real binds.
local applyBindings = ns.ApplyBindings
function ns.ApplyBindings()
    local rows = applyBindings()
    -- The binds are set by now: an overlay failure must not look like a
    -- failed apply.
    local ok, message = pcall(ns.UpdateHUD, rows)
    if not ok then
        ns.ReportError("overlay", message)
    end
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

-- A colour of the Visuals tab (see DEFAULT_COLORS); no values puts the
-- default back.
function ns.SetHUDColor(name, r, g, b)
    RoleBindDB.hudColors = RoleBindDB.hudColors or {}
    RoleBindDB.hudColors[name] = r and { r, g, b } or nil
    for _, hint in ipairs(HINTS) do
        if hint[1] == name then
            hint[2], hint[3], hint[4] = ns.HUDColor(name)
        end
    end
    ns.UpdateHUD(ns.Plan(), waiting)
end

-- Account-wide look settings of the Visuals tab. `name` is a RoleBindDB key;
-- size and opacity only need the frame restyled, the rest a rebuild.
function ns.SetHUDOption(name, value)
    RoleBindDB[name] = value
    if name == "hudScale" or name == "hudAlpha" then
        ns.ApplyHUDLook()
    else
        ns.UpdateHUD(ns.Plan(), waiting)
    end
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
    if RoleBindDB.keysFollowHUD then
        ns.RequestApply() -- the keys go with the overlay; waits for combat to end
    end
    if ns.RefreshUI then
        ns.RefreshUI() -- the General tab shows this setting
    end
    return RoleBindCharDB.hud.shown
end
