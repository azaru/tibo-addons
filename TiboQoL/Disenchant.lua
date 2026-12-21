-- The disenchant module: a button on the screen that disenchants the copies
-- of one item in the bags, one click each. The player gives it the item by
-- dropping it on the button (dragged from the bags, or picked up and
-- clicked on it); each left click then disenchants the first copy left in
-- the bags, and a right click forgets the item. Shift-drag moves it. Shown
-- only while the character knows Disenchant.
--
-- The button is a secure action button running a macro (`/cast` the spell,
-- `/use` the copy's bag and slot), as TiboRoleBind's macro buttons are: only
-- such a click may cast a spell (not tested in game: this macro on this
-- client, nor the attributes type1 and useOnKeyDown). The bag and slot, not
-- the item's ID, so a worn copy is never the one taken. Its attributes cannot change in combat,
-- so the macro does nothing in combat ([nocombat], the slot could be stale),
-- and the button is built, shown, hidden and given its slot out of combat,
-- what came up in combat done as it ends. A click when the /cast would be
-- refused casts nothing, since the /use alone would equip or use the copy:
-- Busy lists the causes known, not every one the game has.
-- A key the player sets on its page clicks it, as TiboRoleBind's keys click
-- its buttons: an override binding (SetOverrideBindingClick), owned by the
-- module's event frame, made while the button shows and cleared otherwise,
-- out of combat as the rest.
-- When a gear plan has a character wear the item chosen (TiboHub.GearPlan.Item,
-- an optional dependency looked up on each refresh while the button shows),
-- its tooltip says so first, in red, one line per character and level; the
-- click is not blocked. Read out of combat only, as the rest of the refresh.
-- Not tested in game.
--
-- Settings, in TiboQoLDB.modules.disenchant (Core.lua):
--   enabled = whether the module is on (default true)
--   place = { point, relativePoint, x, y }: where the player dragged the
--     button, anchored to UIParent (nil: DEFAULT_PLACE)
--   key = the key that clicks it, as the game names keys ("SHIFT-F"; nil:
--     none)
-- Per character, in TiboQoLCharDB:
--   disenchant = the item ID of the item to disenchant (nil: none chosen)
-- License: GPL-3.0-or-later.
local _, ns = ...
local Kit, L = TiboKit, ns.L

local DISENCHANT = 13262 -- the spell's ID
local SIZE, INSET = 40, 2
local DEFAULT_PLACE = { "CENTER", "CENTER", 0, -180 }

local module = { key = "disenchant", defaults = { enabled = true } }
module.title = L["Disenchant button"]
module.summary = L["One click per item"]
module.description = L["A button that disenchants the copies of one item in your bags, one click each. Drop an "
    .. "item on it to choose it, right-click it to forget it, Shift-drag it to move it. Shown only to a character "
    .. "who knows Disenchant."]

local settings, active, button, events
local capture -- the frame that takes the next key while one is being set
local boundKey -- the key last bound to click the button (nil: none)
-- Keys never bound alone: the modifiers (a key name takes them as prefixes).
local MODIFIERS = { LSHIFT = true, RSHIFT = true, LCTRL = true, RCTRL = true, LALT = true, RALT = true,
    LMETA = true, RMETA = true, UNKNOWN = true }

-- The game ----------------------------------------------------------------------

local function InCombat()
    return InCombatLockdown and InCombatLockdown() and true or false
end

-- fn(...)'s first answer, or nil when fn is missing or fails.
local function Ask(fn, ...)
    if not fn then
        return nil
    end
    local ok, value = pcall(fn, ...)
    return ok and value or nil
end

-- The spell's name in the player's language, for the macro's /cast.
local function SpellName()
    local info = C_Spell and Ask(C_Spell.GetSpellInfo, DISENCHANT)
    if type(info) == "table" and type(info.name) == "string" then
        return info.name
    end
    return Ask(GetSpellInfo, DISENCHANT)
end

local function SpellIcon()
    return C_Spell and Ask(C_Spell.GetSpellTexture, DISENCHANT) or Ask(GetSpellTexture, DISENCHANT)
end

-- Whether this character knows Disenchant: FindSpellBookSlotForSpell, read
-- by shipped Forever addons (TiboRoleBind/Apply.lua), else IsPlayerSpell;
-- yes when the client has neither. Not tested in game for a profession's
-- spell.
local function Knows()
    local find = C_SpellBook and C_SpellBook.FindSpellBookSlotForSpell
    if Ask(find, DISENCHANT) then
        return true
    end
    if IsPlayerSpell then
        return Ask(IsPlayerSpell, DISENCHANT) and true or false
    end
    return not find
end

local function ItemAt(bag, slot)
    local at = C_Container and C_Container.GetContainerItemID or GetContainerItemID
    return Ask(at, bag, slot)
end

-- Whether the macro must not run now (see the header): a cast under way
-- (UnitCastingInfo as Sparkles_Forever reads it on this client,
-- Minimap/ResourceMap.lua:82), a spell awaiting its target, the player
-- mounted, on a taxi or dead, Disenchant not usable or cooling down (a
-- secret cooldown read as none), or the copy at `bag`, `slot` locked
-- (C_Container.GetContainerItemInfo's isLocked). Not tested in game.
local function Busy(bag, slot)
    if Ask(UnitCastingInfo, "player") or Ask(SpellIsTargeting) or Ask(IsMounted) or Ask(UnitOnTaxi, "player")
            or Ask(UnitIsDeadOrGhost, "player") then
        return true
    end
    if C_Spell and C_Spell.IsSpellUsable then
        local ok, usable = pcall(C_Spell.IsSpellUsable, DISENCHANT)
        if ok and usable == false then
            return true
        end
    end
    local cooldown = C_Spell and Ask(C_Spell.GetSpellCooldown, DISENCHANT)
    local duration = type(cooldown) == "table" and cooldown.duration
    if type(issecretvalue) == "function" and issecretvalue(duration) then
        duration = nil
    end
    if type(duration) == "number" and duration > 0 then
        return true
    end
    local info = C_Container and Ask(C_Container.GetContainerItemInfo, bag, slot)
    return type(info) == "table" and info.isLocked and true or false
end

-- The bag and slot of the first copy of item `id` in the bags (the backpack,
-- then each bag in turn), and how many copies there are.
local function Find(id)
    local slots = C_Container and C_Container.GetContainerNumSlots or GetContainerNumSlots
    local firstBag, firstSlot, count = nil, nil, 0
    if not (id and slots) then
        return nil, nil, 0
    end
    for bag = 0, NUM_BAG_SLOTS or 4 do
        for slot = 1, tonumber(Ask(slots, bag)) or 0 do
            if ItemAt(bag, slot) == id then
                count = count + 1
                if not firstBag then
                    firstBag, firstSlot = bag, slot
                end
            end
        end
    end
    return firstBag, firstSlot, count
end

local function ItemName(id)
    return C_Item and Ask(C_Item.GetItemNameByID, id) or Ask(GetItemInfo, id)
end

local function ItemIcon(id)
    return C_Item and Ask(C_Item.GetItemIconByID, id) or Ask(GetItemIcon, id)
end

-- The lines that warn that item `id` is in a gear plan (who wears it, from
-- which level), each ending in a line break; "" when nobody, or TiboHub has
-- no gear plan or no provider.
local function PlanWarning(id)
    local hub = TiboHub
    local plan = id and type(hub) == "table" and hub.GearPlan
    local wearers = type(plan) == "table" and Ask(plan.Item, id)
    if type(wearers) ~= "table" then
        return ""
    end
    local lines = {}
    for _, wearer in ipairs(wearers) do
        local who = type(wearer) == "table" and wearer.character
        if type(who) == "string" then
            local level = tonumber(wearer.level)
            lines[#lines + 1] = Kit.Hex(Kit.C_EMPTY) .. (level and L["In a gear plan: %s wears it from level %d."]
                :format(who, level) or L["In a gear plan: %s wears it."]:format(who)) .. "|r\n"
        end
    end
    return table.concat(lines)
end

-- The button ----------------------------------------------------------------------

local Refresh

local function Place()
    local at = settings and settings.place
    if not (type(at) == "table" and type(at[1]) == "string" and type(at[2]) == "string"
            and type(at[3]) == "number" and type(at[4]) == "number") then
        at = DEFAULT_PLACE
    end
    button:ClearAllPoints()
    button:SetPoint(at[1], UIParent, at[2], at[3], at[4])
end

-- Not tested in game: GetPoint after a drag, as the flight bar's.
local function SavePlace()
    local point, _, relativePoint, x, y = button:GetPoint()
    if settings and point and relativePoint and x and y then
        settings.place = { point, relativePoint, x, y }
    end
end

-- The item on the cursor becomes the one to disenchant; whether there was
-- one.
local function TakeCursor()
    if not GetCursorInfo then
        return false
    end
    local ok, kind, id = pcall(GetCursorInfo)
    if not (ok and kind == "item" and type(id) == "number") then
        return false
    end
    if ClearCursor then
        ClearCursor()
    end
    ns.Character().disenchant = id
    Refresh()
    return true
end

-- A square of the item's icon on a flat rim (rims around icons stay flat in
-- both themes, docs/style-ui.md), the copies left in its corner.
local function Build()
    button = CreateFrame("Button", "TiboQoLDisenchantButton", UIParent, "SecureActionButtonTemplate")
    button:SetSize(SIZE, SIZE)
    button:SetFrameStrata("MEDIUM")
    button:SetClampedToScreen(true)
    button:SetMovable(true)
    Kit.Skin(button, Kit.C_WINDOW, Kit.C_EDGE_STRONG)
    button.icon = button:CreateTexture(nil, "ARTWORK")
    button.icon:SetPoint("TOPLEFT", INSET, -INSET)
    button.icon:SetPoint("BOTTOMRIGHT", -INSET, INSET)
    button.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    button.count = Kit.Text(button, "GameFontHighlightSmall", Kit.C_WHITE, 12, true)
    button.count:SetPoint("BOTTOMRIGHT", -3, 3)
    -- On the mouse's release only, as ForeverFishing's secure buttons on this
    -- client (FishingControls.lua:1070): one cast per click whatever
    -- ActionButtonUseKeyDown says.
    button:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    button:SetAttribute("useOnKeyDown", false)
    button:RegisterForDrag("LeftButton")
    -- Runs before the macro: a click holding an item only chooses it, a
    -- slot that no longer holds the item is looked for again, and a click
    -- while busy (Busy) casts nothing.
    button:SetScript("PreClick", function(self, mouse)
        self.chose = false
        if InCombat() then
            return
        end
        if TakeCursor() then
            self.chose = true
            self:SetAttribute("type1", nil)
            return
        end
        if mouse == "LeftButton" and self.bag and ItemAt(self.bag, self.slot) ~= ns.Character().disenchant then
            Refresh()
        end
        if mouse == "LeftButton" and self.bag and Busy(self.bag, self.slot) then
            self:SetAttribute("type1", nil) -- for this click only: PostClick gives it back
        end
    end)
    button:SetScript("PostClick", function(self, mouse)
        if mouse == "RightButton" and not self.chose and not InCombat() then
            ns.Character().disenchant = nil
        end
        Refresh()
    end)
    button:SetScript("OnReceiveDrag", function()
        if not InCombat() then
            TakeCursor()
        end
    end)
    -- Not tested in game: that a drag sends no click, as the action bars'.
    button:SetScript("OnDragStart", function(self)
        if IsShiftKeyDown and IsShiftKeyDown() and not InCombat() then
            self:StartMoving()
        end
    end)
    -- (pcall: combat may have begun mid-drag, and the button is protected)
    button:SetScript("OnDragStop", function(self)
        pcall(self.StopMovingOrSizing, self)
        SavePlace()
    end)
    button:SetScript("OnEnter", Kit.ShowTip)
    button:SetScript("OnLeave", Kit.HideTip)
    button:Hide()
    module.button = button
    Place()
end

-- Shows or hides the button and gives its macro the first copy left (a
-- hidden button no macro); in combat, waits for it to end.
function Refresh()
    if InCombat() then
        if button or active then
            events:RegisterEvent("PLAYER_REGEN_ENABLED")
        end
        return
    end
    if not button then
        if not active then
            return
        end
        Build()
    end
    local shown = active and Knows() or false
    if shown then
        local id = ns.Character().disenchant
        local bag, slot, count = Find(id)
        local spell = SpellName()
        if bag and spell then
            button:SetAttribute("type1", "macro")
            button:SetAttribute("macrotext", ("/cast [nocombat] %s\n/use [nocombat] %d %d"):format(spell, bag, slot))
        else
            button:SetAttribute("type1", nil)
            button:SetAttribute("macrotext", nil)
        end
        button.bag, button.slot = bag, slot
        button.icon:SetTexture(id and ItemIcon(id) or SpellIcon())
        button.icon:SetDesaturated(not bag)
        button.count:SetText(id and tostring(count) or "")
        button.tipTitle = id and (ItemName(id) or L["Item %d"]:format(id)) or module.title
        button.tipText = PlanWarning(id)
            .. (id and L["%d left in your bags."]:format(count) or L["No item chosen."]) .. "\n"
            .. L["Drop an item on the button to choose it. Left-click: disenchant the next one. Right-click: forget "
            .. "it. Shift-drag: move the button."]
    else
        -- No bag scan for a button nobody sees (every bag update comes
        -- here); no macro left on a slot that may go stale meanwhile.
        button:SetAttribute("type1", nil)
        button:SetAttribute("macrotext", nil)
        button.bag, button.slot = nil, nil
    end
    button:SetShown(shown)
    -- The key, bound while the button shows: changed only when it differs
    -- from the one bound, not on every bag update. A key name the game
    -- refuses must not stop the rest (pcall).
    local key = settings and settings.key
    key = shown and type(key) == "string" and key or nil
    if key ~= boundKey then
        if ClearOverrideBindings then
            ClearOverrideBindings(events)
        end
        -- (only a key the game took counts as bound: a refused one is tried again)
        local ok = key and SetOverrideBindingClick
            and pcall(SetOverrideBindingClick, events, false, key, button:GetName(), "LeftButton")
        boundKey = ok and key or nil
    end
end

local function OnEvent(_, event)
    if event == "PLAYER_REGEN_ENABLED" and not active then
        events:UnregisterEvent("PLAYER_REGEN_ENABLED")
    end
    Refresh()
end

-- The module ------------------------------------------------------------------

function module.Enable(moduleSettings)
    settings, active = moduleSettings, true
    if not events then
        events = CreateFrame("Frame")
        events:SetScript("OnEvent", OnEvent)
    end
    -- Registered on this client by ForeverLevelingBiS (Tooltip.lua:3662).
    events:RegisterEvent("BAG_UPDATE_DELAYED")
    events:RegisterEvent("SPELLS_CHANGED") -- Disenchant learned, or the spellbook read at login
    events:RegisterEvent("PLAYER_REGEN_ENABLED")
    if button and not InCombat() then
        Place()
    end
    Refresh()
end

-- Setting the key ----------------------------------------------------------------

-- `key` as the game shows it in its key bindings (GetBindingText), else as
-- named.
local function KeyText(key)
    local text = Ask(GetBindingText, key)
    return type(text) == "string" and text ~= "" and text or key
end

local function Settings()
    return ns.Settings(module.key)
end

-- Starts or stops taking the next key for the button. A full-screen frame
-- of its own takes the keyboard meanwhile, as ForeverLevelingBiS's weights
-- editor does on this client (WeightsEditor.lua:294) and TiboRoleBind's
-- calibration (UI/Keyboard.lua); it lets go of it as combat starts. Keys
-- only, no mouse buttons. Not tested in game.
local function SetCapturing(on)
    if on and InCombat() then
        on = false
    end
    if on and not capture then
        capture = CreateFrame("Frame", nil, UIParent)
        capture:SetAllPoints(UIParent) -- (no mouse: clicks go through it)
        capture:SetFrameStrata("DIALOG")
        capture:EnableKeyboard(true)
        capture:Hide()
        capture:SetScript("OnEvent", function() SetCapturing(false) end)
        capture:SetScript("OnKeyDown", function(_, key)
            if MODIFIERS[key] then
                return -- a modifier alone: the key with it is still to come
            end
            if key ~= "ESCAPE" then
                Settings().key = (Ask(IsAltKeyDown) and "ALT-" or "") .. (Ask(IsControlKeyDown) and "CTRL-" or "")
                    .. (Ask(IsShiftKeyDown) and "SHIFT-" or "") .. key
                Refresh()
            end
            SetCapturing(false)
        end)
        module.capture = capture
    end
    if capture then
        capture:SetShown(on)
        if on then
            capture:RegisterEvent("PLAYER_REGEN_DISABLED")
        else
            capture:UnregisterEvent("PLAYER_REGEN_DISABLED")
        end
    end
    if ns.Redraw then
        ns.Redraw()
    end
end

local function Capturing()
    return capture ~= nil and capture:IsShown() and true or false
end

function module.Rows()
    return {
        { L["Key"], L["The key that disenchants the next one, as a left click on the button does. Click, then press "
            .. "the key, with Shift, Ctrl or Alt if you like; Esc cancels. While the button shows it takes the "
            .. "place of what the game binds to that key."],
            function()
                if Capturing() then
                    return L["Press a key..."], true
                end
                local key = Settings().key
                return type(key) == "string" and KeyText(key) or L["No key"], false
            end,
            function() SetCapturing(not Capturing()) end, action = true },
        { L["Remove the key"], L["The key goes back to what the game binds it to."],
            function() return L["Remove"], false end,
            function()
                Settings().key = nil
                SetCapturing(false)
                Refresh()
            end, action = true },
    }
end

function module.WindowHidden()
    if Capturing() then
        SetCapturing(false)
    end
end

function module.Disable()
    active = false
    if Capturing() then
        SetCapturing(false)
    end
    if events then
        events:UnregisterEvent("BAG_UPDATE_DELAYED")
        events:UnregisterEvent("SPELLS_CHANGED")
        events:UnregisterEvent("PLAYER_REGEN_ENABLED")
        Refresh() -- hides it now, or registers for combat's end to hide it then
    end
end

ns.AddModule(module)
