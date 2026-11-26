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
    end
    return icon
end

-- The modifier layer being held: "SHIFT-", "CTRL-", "ALT-", or "" for none
-- (also "" when several are held: the window only edits single modifiers).
-- TODO: IsShiftKeyDown / IsControlKeyDown / IsAltKeyDown were not looked up
-- for Forever.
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

local function UpdateState(icon)
    local action = icon.action
    if not action then
        return
    end
    if action.kind == "item" then
        icon.tex:SetTexture(C_Item.GetItemIconByID(action.id) or UNKNOWN_ICON)
        icon.tex:SetDesaturated(false) -- the pooled icon may have been grey
        return
    end
    if action.kind == "macro" then
        -- The spell the macro would cast now, e.g. Riposte once it lights up.
        local name = ns.MacroSpell(action.text)
        icon.tex:SetTexture(name and C_Spell.GetSpellTexture(name) or UNKNOWN_ICON)
        if icon.spell ~= name then
            icon.spell = name
            icon.dirty = true
        end
        if name and C_Spell.IsSpellUsable(name) and not waiting then
            icon.tex:SetDesaturated(false)
        else
            icon.tex:SetDesaturated(true)
        end
        return
    end
    local clause, applies = CurrentClause(icon)
    icon.tex:SetTexture(C_Spell.GetSpellTexture(clause.id) or UNKNOWN_ICON)
    -- By name: the ID is rank 1 and the character may have a higher rank.
    if icon.spell ~= clause.name then
        icon.spell = clause.name
        icon.dirty = true
    end
    local usable = C_Spell.IsSpellUsable(clause.name)
    if applies and usable and not waiting then
        icon.tex:SetDesaturated(false)
    else
        icon.tex:SetDesaturated(true)
    end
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

-- Layer, icon and usability of every icon, then the cooldowns that changed.
local function Tick()
    modifier = HeldModifier()
    ForEach(SelectLayer)
    ForEach(UpdateState)
    ForEach(UpdateDirtyCooldown)
end

local function CreateHUD()
    hud = CreateFrame("Frame", "RoleBindHUD", UIParent)
    hud:SetMovable(true)
    -- A saved position can never end up off-screen.
    -- TODO: SetClampedToScreen was not looked up for Forever.
    hud:SetClampedToScreen(true)
    local saved = RoleBindCharDB.hud
    hud:SetPoint(saved.point or "CENTER", UIParent, saved.relPoint or saved.point or "CENTER",
        saved.x or 0, saved.y or -220)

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
    end)
    title = handle:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    title:SetPoint("LEFT")

    hud:SetScript("OnUpdate", function(_, delta)
        elapsed = elapsed + delta
        if elapsed >= PERIOD then
            elapsed = 0
            Tick()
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
        else
            ForEach(UpdateCooldown)
        end
    end)
    pcall(hud.RegisterEvent, hud, "SPELL_UPDATE_COOLDOWN")
    pcall(hud.RegisterEvent, hud, "MODIFIER_STATE_CHANGED")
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
        icon.row = false -- never equal to a plan row: forces SelectLayer
        icon.action, icon.spell, icon.options = nil, nil, nil
        width = math.max(width, x + ICON)
        height = math.max(height, y + ICON)
    end

    hud:SetSize(math.max(width, 70), HEADER + height)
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
    saved.point, saved.relPoint, saved.x, saved.y = nil, nil, nil, nil
    if hud then
        hud:ClearAllPoints()
        hud:SetPoint("CENTER", UIParent, "CENTER", 0, -220)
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

function ns.ToggleHUD()
    RoleBindCharDB.hud.shown = not RoleBindCharDB.hud.shown
    -- Plan() touches no binding, so this is safe in combat.
    ns.UpdateHUD(ns.Plan(), waiting)
    if ns.RefreshUI then
        ns.RefreshUI() -- the General tab shows this setting
    end
    return RoleBindCharDB.hud.shown
end
