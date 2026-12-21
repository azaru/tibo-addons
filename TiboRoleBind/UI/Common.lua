-- Shared state, theme, widgets and template edits of the window. The look
-- and the widgets are TiboKit's; this file wires them to TiboRoleBind's window.
-- License: GPL-3.0-or-later.
local _, ns = ...
local L = ns.L
local Kit = TiboKit
local UI = {}
ns.UI = UI

local WIDTH, HEIGHT = 960, 680 -- the window's base size, and its smallest
local HEADER = Kit.HEADER
local FOOTER = Kit.FOOTER  -- status bar at the bottom of the window
local UNIT = 46            -- size of a 1u keyboard key
local GAP = 3
local AREA_W = 15 * UNIT   -- width of the keyboard / mouse drawing area
local SIDE_W = WIDTH - 40 - AREA_W - 12 -- inspector width, at the base size
local UNKNOWN_ICON = 134400 -- question mark

local NOT_BINDABLE = {
    LSHIFT = true, RSHIFT = true, LCTRL = true, RCTRL = true,
    LALT = true, RALT = true, ESCAPE = true,
}

-- One colour per group of roles: the palette, the keys and the role list
-- all wear it. None is red, blue or gold, which mean something else.
local GROUP_COLORS = {
    ["Rotation"] = { 0.961, 0.565, 0.259 },
    ["Reaction"] = { 0.678, 0.498, 0.969 },
    ["Defense and utility"] = { 0.290, 0.741, 0.490 },
    ["Free slots"] = { 0.345, 0.722, 0.816 },
    ["Pet"] = { 0.784, 0.627, 0.431 },
}

UI.WIDTH, UI.HEIGHT, UI.HEADER, UI.FOOTER, UI.UNIT, UI.GAP = WIDTH, HEIGHT, HEADER, FOOTER, UNIT, GAP
UI.AREA_W, UI.SIDE_W, UI.UNKNOWN_ICON, UI.NOT_BINDABLE = AREA_W, SIDE_W, UNKNOWN_ICON, NOT_BINDABLE
-- The palette is TiboKit's (the same tables, not copies).
UI.C_WINDOW, UI.C_HEADER, UI.C_PANEL, UI.C_CONTROL, UI.C_HOVER, UI.C_DISABLED, UI.C_EDGE =
    Kit.C_WINDOW, Kit.C_HEADER, Kit.C_PANEL, Kit.C_CONTROL, Kit.C_HOVER, Kit.C_DISABLED, Kit.C_EDGE
UI.C_EDGE_STRONG, UI.C_GOLD, UI.C_GOLD_BG, UI.C_BOUND, UI.C_EMPTY, UI.C_TEXT, UI.C_MUTED =
    Kit.C_EDGE_STRONG, Kit.C_GOLD, Kit.C_GOLD_BG, Kit.C_BOUND, Kit.C_EMPTY, Kit.C_TEXT, Kit.C_MUTED
UI.C_DIFF, UI.C_FAINT, UI.C_WHITE, UI.C_BLACK = Kit.C_DIFF, Kit.C_FAINT, Kit.C_WHITE, Kit.C_BLACK
UI.GROUP_COLORS = GROUP_COLORS
UI.roleColor = {} -- role -> the colour of its group (filled by Binding.lua)

-- State of the window. Scalars are read and written as UI.<name> from every
-- file; the tables are created once.
UI.tab = "Keyboard"
UI.layer = ""           -- modifier prefix of the layer being edited
UI.detailRole = ns.ROLES[1] -- role shown in the Roles tab
UI.calibrating = false
UI.templateArmed = false -- the template reset asks for a second click
-- Also on UI, set later: frame, selected (diagram button being edited),
-- capture (calibration keyboard frame), hint (one-off text, cleared by the
-- next refresh), keyButtons, bindBar, palette, inspector, hintText (the
-- status bar), calibrateButton, keyboardButton, mouseButton, setupText,
-- shareBox, combatNotice.
UI.pages, UI.tabButtons = {}, {}
UI.keyButtons, UI.mouseButtons, UI.mouseMarks, UI.mouseLines = {}, {}, {}, {}
UI.keyPool = {} -- every key button ever created; keyButtons holds the ones in use
UI.chips, UI.layerButtons, UI.roleRows, UI.gridButtons, UI.gearButtons = {}, {}, {}, {}, {}
UI.settingRows = {} -- one function per settings control: it redraws the control
-- One function per part of the window that follows its size, called with
-- the window's width and height (Window.lua's Layout).
UI.resizers = {}
UI.layerRoles = {}  -- roles with a key on the layer being edited
UI.detail = {}

local function RoleName(role)
    return L["role." .. role]
end
UI.RoleName = RoleName

local function TargetName(target)
    return L["target." .. (target or "default")]
end
UI.TargetName = TargetName

-- Widgets --------------------------------------------------------------------
-- TiboKit's, under the names the window code uses.

UI.Color, UI.Text, UI.SetSkin, UI.Skin, UI.Card = Kit.Color, Kit.Text, Kit.SetSkin, Kit.Skin, Kit.Card
UI.PaintButton, UI.SetState, UI.FlatButton, UI.SetLabel = Kit.PaintButton, Kit.SetState, Kit.FlatButton, Kit.SetLabel
UI.Switch, UI.Dropdown, UI.CloseMenu = Kit.Switch, Kit.Dropdown, Kit.CloseMenu
UI.Hex = Kit.Hex -- a palette colour as "|cffrrggbb", for text

-- Help on hover --------------------------------------------------------------

-- The status bar shows `text` while the mouse is on a control; nil puts the
-- window's own line back.
local function SetStatus(text)
    if UI.hintText then
        UI.hintText:SetText(text or UI.statusText or "")
    end
end
UI.SetStatus = SetStatus

-- The help panel of each settings tab, by tab.
UI.helpCards = {}

-- Where the tip of a control in this window also goes (the kit's onTip):
-- the name and the whole help of the setting to the help panel of the tab,
-- and the help to the status bar where the tab has none. nil puts both back.
local function ShowHelp(title, text)
    local card = UI.helpCards[UI.tab]
    if not title then
        SetStatus(nil)
        if card then
            Kit.SetHelp(card, nil)
        end
    elseif card then
        Kit.SetHelp(card, title, text)
    elseif text then
        SetStatus(text)
    end
end
UI.ShowHelp = ShowHelp

-- The help panel of the tab `tab`, across the page at `y`.
-- `height` at the base size; at any size it takes the page's width, as the
-- settings cards above it, and the rest of the page down to its foot.
function UI.HelpCard(page, tab, y, height)
    local card = Kit.HelpCard(page, WIDTH - 40, height, L["Point at a setting to read what it does."])
    card:SetPoint("TOPLEFT", 0, -y)
    UI.helpCards[tab] = card
    UI.resizers[#UI.resizers + 1] = function()
        card:SetSize(page:GetWidth(), page:GetHeight() - y)
        card.body:SetWidth(page:GetWidth() - 32)
    end
end

-- Settings cards --------------------------------------------------------------

-- The kit's settings card (see TiboKit's Widgets.lua for the rows), with
-- the title, labels, help and swatch tips given as locale keys. Controls
-- are redrawn with the window (UI.settingRows) and a change redraws it.
local CARD_OPTIONS = {
    onTip = ShowHelp,
    onChanged = function() UI.Refresh() end,
    redraws = UI.settingRows,
    swatchHelp = L["Click: choose a colour. Right-click: the default colour."],
}

local function SettingsCard(page, x, y, width, title, rows)
    local shown = {}
    for index, def in ipairs(rows) do
        local row = {}
        for key, value in pairs(def) do
            row[key] = value
        end
        row[1], row[2] = L[def[1]], L[def[2]]
        if def.swatches then
            row.swatches = {}
            for number, swatch in ipairs(def.swatches) do
                row.swatches[number] = { L[swatch[1]], swatch[2], swatch[3] }
            end
        end
        shown[index] = row
    end
    return Kit.SettingsCard(page, x, y, width, L[title], shown, CARD_OPTIONS)
end
UI.SettingsCard = SettingsCard

-- The kit's look card (the size and theme of every Tibo window, its texts
-- the kit's), wired as the settings cards are. Returns its height.
function UI.LookCard(page, x, y, width)
    return Kit.LookCard(page, x, y, width, CARD_OPTIONS)
end

-- Template helpers -----------------------------------------------------------

local function Calibration()
    local id = TiboRoleBindDB.keyboard
    TiboRoleBindDB.calibration[id] = TiboRoleBindDB.calibration[id] or {}
    return TiboRoleBindDB.calibration[id]
end
UI.Calibration = Calibration

-- The template slot a diagram button edits on the current layer, or nil.
local function SlotOf(button)
    if button.mouseDef then
        if not button.mouseDef.key then
            return nil
        end
        return { mouse = button.mouseDef.id, mod = UI.layer ~= "" and UI.layer or nil }
    end
    local wowKey = Calibration()[button.keyDef[1]] or button.keyDef[2]
    if not wowKey or NOT_BINDABLE[wowKey] then
        return nil
    end
    return { key = UI.layer .. wowKey }
end
UI.SlotOf = SlotOf

-- Matches on the resolved WoW key, so a mouse button that sends F10 and the
-- keyboard's F10 are the same slot.
local function FindEntry(slot)
    if not slot then
        return nil
    end
    local wanted = ns.ResolvedKey(slot)
    for index, entry in ipairs(ns.Template()) do
        if ns.ResolvedKey(entry) == wanted then
            return index, entry
        end
    end
end
UI.FindEntry = FindEntry

-- Per-character choice for a role: "spell:<id>", "item:<id>" or nil. It
-- also drops the role's custom macro: one choice at a time.
local function SetOverride(role, value)
    if UI.detail.macro then
        UI.detail.macro:ClearFocus() -- or its old text would survive the refresh
    end
    TiboRoleBindCharDB.overrides[role] = value
    TiboRoleBindCharDB.macros[role] = nil
    ns.RequestApply()
    UI.Refresh()
end
UI.SetOverride = SetOverride

-- The spell or item the cursor is holding, as an override value
-- ("spell:<id>" / "item:<id>"), or nil.
local function CursorValue()
    if not GetCursorInfo then
        return nil
    end
    local kind, id, _, spellID = GetCursorInfo()
    if kind == "spell" and spellID then
        return "spell:" .. spellID
    elseif kind == "item" and id then
        return "item:" .. id
    end
end
UI.CursorValue = CursorValue

-- The name of the mount the cursor is holding, dragged from the game's mount
-- collection, or nil. The spell's name when the game gives it, else the
-- collection's. Not tested in game: the two forms are the documented ones
-- ("mount", mountID on clients with the mount journal; "companion", index,
-- "MOUNT" on older ones); /trb check shows which this client gives.
local function CursorMount()
    if not GetCursorInfo then
        return nil
    end
    local kind, id, subtype = GetCursorInfo()
    local ok, name, spellID
    if kind == "mount" and C_MountJournal and C_MountJournal.GetMountInfoByID then
        ok, name, spellID = pcall(C_MountJournal.GetMountInfoByID, id)
    elseif kind == "companion" and subtype == "MOUNT" and GetCompanionInfo then
        local _
        ok, _, name, spellID = pcall(GetCompanionInfo, "MOUNT", id)
    end
    if not ok then
        return nil
    end
    local spellOk, spellName = pcall(ns.SpellName, spellID)
    name = spellID and spellOk and spellName or name
    return type(name) == "string" and name ~= "" and name or nil
end
UI.CursorMount = CursorMount

-- Per-character macro for a role, or nil for an empty text.
local function SetMacro(role, text)
    text = text:gsub("^%s+", ""):gsub("%s+$", "")
    TiboRoleBindCharDB.macros[role] = text ~= "" and text or nil
    TiboRoleBindCharDB.overrides[role] = nil
    ns.RequestApply()
    UI.Refresh()
end
UI.SetMacro = SetMacro

-- Actions --------------------------------------------------------------------

local function ActionIcon(action)
    if action.kind == "item" then
        return C_Item and C_Item.GetItemIconByID and C_Item.GetItemIconByID(action.id) or UNKNOWN_ICON
    end
    if action.kind == "macro" then
        local spell = ns.MacroSpell(action.text)
        return spell and C_Spell.GetSpellTexture(spell) or action.icon or UNKNOWN_ICON
    end
    return C_Spell.GetSpellTexture(action.id) or UNKNOWN_ICON
end
UI.ActionIcon = ActionIcon

local function ActionName(action)
    if action.kind == "item" then
        -- The name is nil until the client has loaded the item.
        return C_Item and C_Item.GetItemNameByID and C_Item.GetItemNameByID(action.id) or ("item:" .. action.id)
    end
    if action.label then
        return L[action.label] -- a pet command
    end
    if action.kind == "macro" then
        local spell = ns.MacroSpell(action.text)
        return L["Your macro"] .. (spell and (": " .. spell) or "")
    end
    return action.name
end
UI.ActionName = ActionName

-- Why a role resolves to nothing on this character.
local function EmptyReason(role)
    if TiboRoleBindCharDB.overrides[role] then
        return L["The chosen spell is not known by this character."]
    end
    local _, class = UnitClass("player")
    local data = TiboRoleBindClassData[class]
    if not (data and data.roles[role]) then
        return L["No default for this class: choose a spell or an item in the Roles tab."]
    end
    local spec = ns.NeedsSpec(role)
    if spec then
        return L["Needs: %s."]:format(L["Talent tree"] .. ": " .. ns.SpecName(spec))
    end
    for _, candidate in ipairs(data.roles[role]) do
        if type(candidate) == "table" and candidate.gear and not ns.HasGear(candidate.gear)
            and ns.IsKnown(data.spells[candidate.spell].id) then
            return L["Needs: %s."]:format(L["gear." .. candidate.gear])
        end
    end
    return L["None of the class spells for this role is learned yet."]
end
UI.EmptyReason = EmptyReason
