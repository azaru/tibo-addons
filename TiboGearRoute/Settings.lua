local _, ns = ...

-- The settings panel, docked beside the window: what is set once, in
-- folding sections, one open at a time (ns.db.settingsOpen), then TiboKit's
-- Look card (every Tibo window's size and theme), which folds with them
-- ("look"). The filters are on the
-- window's bar (UI.lua). Each row has a tooltip saying what it does; a
-- change works the route out again (Display's, and Swapping's "Show skipped
-- upgrades", only redraw the list).
-- Above the sections, a switch: whether this character uses its own copy of
-- the bar's filters and these sections' settings, the minimap button's
-- aside (Core.Own, Core.SetOwn); turning it works the route out again.
--   Addons     the addons it reads, and what is lost without each
--   Swapping   how eagerly to swap, and how far to plan; whether the list
--              shows what the levels rule skips now
--   Display    the minimap button, and what the list's lines and tooltips show
-- "Reset to defaults" (the footer) puts these sections' settings back
-- (Settings.KEYS) in the settings in use; the bar's filters, the specs,
-- vetoes, the Look and the switch stay.
-- Its texts are in the player's language (ns.L, Locale.lua).
-- License: GPL-3.0-or-later.

local Settings = {}
ns.Settings = Settings

local Core, W, L = ns.Core, ns.W, ns.L
local Name = ns.Sources.Name
local Kit = TiboKit
local C_EMPTY = Kit.C_EMPTY

local WIDTH, PAD = 380, 12
local INNER = WIDTH - 2 * PAD - 10 -- the sections' width (the scroll bar takes 10)
local HEAD = 28

-- The settings of the sections: what "Reset to defaults" puts back.
Settings.KEYS = { "tolerance", "jewelryTolerance", "weaponTolerance", "minGain", "minLast", "showSkipped", "ahead",
    "minimap", "showScores", "showPerPoint", "auctionHint", "auctionTab" }
-- (a character may keep its own, but not the minimap button: Core.lua)
for _, key in ipairs(Settings.KEYS) do
    if key ~= "minimap" then Core.OWN[key] = true end
end

local panel
local sections = {}
local section -- the one being built

local function Apply(displayOnly)
    Settings.Update()
    if displayOnly then ns.UI.Update() else ns.UI.UpdateSettings() Core.Refresh(nil, "setting") end
end

---------------------------------------------------------------- building blocks

-- A folding section `key` titled `title` (a function, for one that
-- changes); its rows go on section.form (a W.Form).
local function Section(key, title)
    local box = Kit.Card(panel.scroll.content, INNER, HEAD)
    local head = CreateFrame("Button", nil, box)
    head:SetPoint("TOPLEFT")
    head:SetPoint("TOPRIGHT")
    head:SetHeight(HEAD)
    if box.look then
        -- A classic card (`look`): no band, an open section is ruled off
        -- below as a card's title is, and the light stays inside the border
        -- (5 in, as the kit's own rows).
        local light = W.Highlight(head)
        light:ClearAllPoints()
        light:SetPoint("TOPLEFT", 5, -5)
        light:SetPoint("BOTTOMRIGHT", -5, 5)
    else
        local band = W.Fill(head, "BACKGROUND", Kit.C_WHITE, 0.05)
        band:SetAllPoints()
        W.Highlight(head)
    end
    local text = W.Text(head, "body")
    text:SetPoint("LEFT", 8, 0)
    local sign = W.Text(head, "header")
    sign:SetPoint("RIGHT", -10, 0)
    sign:SetTextColor(Kit.C_MUTED[1], Kit.C_MUTED[2], Kit.C_MUTED[3])
    local body = CreateFrame("Frame", nil, box)
    body:SetPoint("TOPLEFT", 0, -HEAD)
    body:SetPoint("TOPRIGHT", 0, -HEAD)
    if box.look then
        Kit.Divider(body:CreateTexture(nil, "ARTWORK"), "TOP", 8, 0) -- (shown with the body)
    end
    section = { key = key, box = box, body = body, sign = sign, text = text, title = title,
        form = W.Form(body, INNER, Apply) }
    W.On(head, "OnClick", function()
        ns.db.settingsOpen = ns.db.settingsOpen ~= key and key or ""
        Settings.Update()
    end)
    sections[#sections + 1] = section
end

---------------------------------------------------------------- the sections

local function Build()
    Section("addons", function()
        local missing = 0
        for _, a in ipairs(ns.Sources.Addons()) do
            if a.missing then missing = missing + 1 end
        end
        return missing == 0 and L["Addons"] or L["Addons  %s%d missing|r"]:format(W.Hex(C_EMPTY), missing)
    end)
    local F = section.form
    F:Note(L["The addons the route is read from. It needs the first, and uses whichever of the others are there."])
    for i = 1, #ns.Sources.Addons() do
        F:Note(function()
            local a = ns.Sources.Addons()[i]
            local ok = a.state == "ok"
            local name = W.Hex(ok and Kit.C_BOUND or a.missing and C_EMPTY or Kit.C_MUTED) .. a.name .. "|r"
            if not ok then
                return L["%s %s.\nIt gives %s: without it %s."]:format(name, ns.Sources.STATE[a.state], a.gives, a.without)
            end
            return L["%s %s%s.\nGives %s."]:format(name, ns.Sources.STATE[a.state], a.version and (" (" .. a.version .. ")") or "",
                a.gives)
        end)
    end

    Section("swapping", L["Swapping"])
    F = section.form
    F:Note(L["Keep an item until the best one you can get scores this much more:"])
    F:Stepper("tolerance", L["Armor: +%d%%"], L["Armor: any gain"], L["For armor pieces and cloaks. Higher: fewer swaps, further from the best."], 0, 100, 5)
    F:Stepper("jewelryTolerance", L["Jewelry: +%d%%"], L["Jewelry: any gain"], L["For necks, rings and trinkets."], 0, 100, 5)
    F:Stepper("weaponTolerance", L["Weapons: +%d%%"], L["Weapons: any gain"], L["For weapons, shields, off-hand items and ranged weapons. The two hands count together, as %s's tooltip counts them: a new main hand has to add this share of both hands' score, and a two-hander has to beat both hands."]:format(Name("scores.Spec")), 0, 100, 5)
    F:Stepper("minGain", L["Ignore gains under %d points"], L["No minimum gain"],
        L["Whatever the percentages, a swap worth fewer score points than this is left out. It stops slots with tiny scores (trinkets) from filling the route."], 0, 20, 1)
    F:Stepper("minLast", L["Skip items replaced within %d levels"], L["Take items however briefly they last"],
        L["An item that a clearly better one would replace this soon is skipped: you keep what you wear and wait for the better one. Empty slots take what there is, unless it is bought or crafted from priced materials."], 0, 20, 1)
    -- (only redraws: the route always notes what it skips; shown while a levels rule applies)
    F:Switch("showSkipped", L["Show skipped upgrades"], L["Under Now, a group of the upgrades you could get now, from any source, that the route skips because a better one comes within these levels (or those of the Auction chip's \"Bought gear lasts\"), each with the level the better one comes at."],
        { display = true, needs = function()
            local db = ns.db
            return db.minLast > 0 or (db.auction and db.auctionMinLast > 0)
        end })
    F:Stepper("ahead", L["Plan %d levels ahead"], nil,
        L["How far the route goes, up to the level cap. Steps past your current stat-weight range are marked * (scored with today's weights)."], 1, 60, 1)

    Section("display", L["Display"])
    F = section.form
    F:Switch("minimap", L["Minimap button"], L["The button on the minimap's edge that opens this window. /tgr opens it too."], {
        set = function(on) ns.db.minimap = on ns.Minimap.Update() end, display = true })
    F:Switch("showScores", L["Show scores"], L["Each step's score beside its gain, as %s scores it."]:format(Name("scores.Spec")), { display = true })
    F:Switch("showPerPoint", L["Show gold per point"], L["A step bought at the auction house, or crafted from materials with a known price, says what each score point it adds costs: its price split over its gain. Its tooltip always says it."], { display = true })
    F:Switch("auctionHint", L["Show auction prices"], L["A step from a quest, a dungeon, a recipe or a vendor says in its tooltip what the item cost at the auction house, if it was seen there in the last three weeks."], { display = true })
    F:Switch("auctionTab", L["Tab in the auction house"], L["A \"Route\" tab in the auction house's window: what the route buys there, and for each slot the best buy for its price. It needs %s, which auction house addons bring. Turned off, it goes after a /reload."]:format(Name("auctiontabs.Add")),
        { set = function(on) ns.db.auctionTab = on ns.AuctionTab.Attach() end, display = true })
end

---------------------------------------------------------------- the panel

-- Redraws the Look card from what the kit keeps: /tibo scale, /tibo theme
-- or another addon's card may have changed it.
local function RedrawLook()
    for _, redraw in ipairs(panel.lookRedraws) do redraw() end
end

local function Create()
    local frame = ns.UI.Frame()
    -- (the kit's side panel: the window's surface and header, docked beside
    -- it and counted when the window is fitted to the screen)
    panel = Kit.SidePanel(frame, WIDTH, L["Route settings"], W.ICON, Kit.HEADER, W.Safe(function() Settings.Hide() end))
    panel.scroll = Kit.Scroll(panel, 60)
    panel.scroll:SetPoint("TOPLEFT", PAD, -(Kit.HEADER + 10))
    panel.scroll:SetPoint("BOTTOMRIGHT", -(PAD + 10), 40)
    panel.scroll.content:SetWidth(INNER)
    local defaults = W.Button(panel, L["Reset to defaults"], nil, 22, function()
        Core.Defaults(Settings.KEYS)
        ns.Minimap.Update()
        Apply()
        ns.UI.Update()
    end)
    defaults:SetPoint("BOTTOMLEFT", PAD, 9)
    W.Tip(defaults, L["Reset to defaults"], L["Puts the settings of these sections back to their defaults."],
        L["The filters, the specs, the Look, vetoed items and saved scores stay."])
    panel.defaults = defaults
    -- (above the sections: whose settings the panel and the bar show)
    panel.own = W.Form(panel.scroll.content, INNER, Apply)
    panel.own:Switch("own", L["This character uses its own settings"],
        L["On: this character keeps its own copy of the window's filters and of the Swapping and Display settings, started from the account's, and changing them leaves your other characters' as they are. The minimap button and the Look stay the same for every character. Off: back to the account's settings; the copy is kept for next time."],
        { get = Core.Own, set = Core.SetOwn })
    Build()
    -- (the kit's card, under the sections: moved by Settings.Update)
    panel.look = CreateFrame("Frame", nil, panel.scroll.content)
    panel.look:SetSize(INNER, 1)
    panel.lookRedraws = {}
    local _, card = Kit.LookCard(panel.look, 0, 0, INNER, { redraws = panel.lookRedraws, onChanged = W.Safe(RedrawLook),
        fold = { open = function() return ns.db.settingsOpen == "look" end, toggle = W.Safe(function()
            ns.db.settingsOpen = ns.db.settingsOpen ~= "look" and "look" or ""
            Settings.Update()
        end) } })
    panel.lookCard = card
end

-- Redraws every control from its setting and lays the sections out again.
-- A saved open section that is gone (an older version's) opens Swapping.
function Settings.Update()
    if not (panel and panel:IsShown()) then return end
    local known = ns.db.settingsOpen == "" or ns.db.settingsOpen == "look"
    for _, s in ipairs(sections) do known = known or ns.db.settingsOpen == s.key end
    if not known then ns.db.settingsOpen = Core.DEFAULTS.settingsOpen end
    local y = panel.own:Layout(0) + 6
    for _, s in ipairs(sections) do
        local open = ns.db.settingsOpen == s.key
        s.sign:SetText(open and "-" or "+")
        s.text:SetText(type(s.title) == "function" and s.title() or s.title)
        local c = open and Kit.C_GOLD or Kit.C_TEXT
        s.text:SetTextColor(c[1], c[2], c[3])
        s.box:ClearAllPoints()
        s.box:SetPoint("TOPLEFT", 0, -y)
        local height = HEAD
        s.body:SetShown(open)
        if open then
            local at = s.form:Layout(8)
            s.body:SetHeight(at + 6)
            height = height + at + 6
        end
        s.box:SetHeight(height)
        y = y + height + 8
    end
    panel.look:ClearAllPoints()
    panel.look:SetPoint("TOPLEFT", 0, -y)
    RedrawLook()
    panel.scroll:Fit(y + panel.lookCard:GetHeight())
end

function Settings.Show()
    if not ns.UI.Frame() then return end
    if not panel then Create() end
    panel:Dock() -- (on the window's right, or its left with no room there)
    panel:Show()
    ns.db.panelOpen = true -- (open again next time)
    ns.UI.Frame().settings:SetActive(true)
    Settings.Update()
end

-- Closes the panel (its close button).
function Settings.Hide()
    if panel and panel:IsShown() then Settings.Toggle() end
end

function Settings.Toggle()
    if panel and panel:IsShown() then
        panel:Hide()
        ns.db.panelOpen = false
        ns.UI.Frame().settings:SetActive(false)
    else
        Settings.Show()
    end
end
