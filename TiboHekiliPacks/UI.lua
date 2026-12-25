-- The window, in TiboKit's look: one card per managed priority, with what
-- the last rebuild did to it, the player's edits that could not go back by
-- themselves, each with its answers, and a way to discard the priority's
-- edits; the kit's status bar says how many edits wait. It opens by itself
-- when there is something new (out of combat) and with /tibo hekili.
-- Resizable on both axes with the kit's grip (`resize`): WIDTH by HEIGHT until
-- the player drags it, never under MIN_W by MIN_H, the size kept by the kit;
-- the column of cards takes the window's width (drawn again when it changes)
-- and scrolls in its height.
-- License: GPL-3.0-or-later.
local _, ns = ...
local Kit, L = TiboKit, ns.L
local WIDTH, HEIGHT, PAD = 640, 480, 14
-- The least size: Spanish's widest pair of answer buttons on one row, and the
-- status bar's count beside its notice; the cards scroll under it.
local MIN_W, MIN_H = 400, 300
local MAX = 4000 -- past any screen: the kit keeps the window within it
local column = WIDTH - 2 * PAD - 14 -- the cards' width, clear of the scroll bar (Refresh's, from the window's)
local INSET, TOP = 14, 42 -- a card's side margin, and where its lines start under its title
local LONGEST = 260 -- characters of a line shown

local frame, Refresh

-- A line of a list as text.
local function LineText(entry)
    local text = tostring(entry.action)
    if entry.list_name then
        text = text .. " " .. entry.list_name
    end
    if entry.criteria and entry.criteria ~= "" then
        text = text .. ", if " .. entry.criteria
    end
    if #text > LONGEST then
        text = text:sub(1, LONGEST) .. "..."
    end
    if entry.enabled == false then
        text = "[" .. L["off"] .. "] " .. text
    end
    -- A pipe starts an escape code in the game's text.
    return (text:gsub("|", "||"))
end

-- The texts and the answers of a pending edit: headline, the player's line,
-- Hekili's line (or nil), the label of "mine" (nil: there is nothing of the
-- player's to put back) and of "not mine".
local function Describe(item)
    local edit = item.edit
    if edit.kind == "list" then
        return L["%s: Hekili now has a list with the name of yours."]:format(edit.list),
            L["Yours: %s"]:format(L["%d lines"]:format(#edit.entries)), nil, L["Keep mine"], L["Use Hekili's"]
    end
    if edit.kind == "remove" then
        return L["%s, %s: you had deleted a line, and which of Hekili's it is now cannot be told. Nothing was deleted."]
            :format(edit.list, tostring(edit.base.action)), L["It was: %s"]:format(LineText(edit.base)), nil, nil, L["Got it"]
    end
    local action = tostring(edit.entry.action)
    local mine = L["Yours: %s"]:format(LineText(edit.entry))
    if item.reason == "changed" then
        return L["%s, %s: Hekili changed this line after you edited it."]:format(edit.list, action), mine,
            L["Hekili's now: %s"]:format(LineText(item.theirs)), L["Keep mine"], L["Use Hekili's"]
    elseif edit.kind == "insert" then
        return L["%s, %s: the line your added line followed is gone."]:format(edit.list, action), mine, nil,
            L["Add mine at the end"], L["Drop it"]
    elseif item.reason == "unsure" then
        return L["%s, %s: which of Hekili's lines is the one you edited cannot be told."]:format(edit.list, action), mine, nil,
            L["Add mine at the end"], L["Drop it"]
    end
    return L["%s, %s: the line you edited is no longer in Hekili's list."]:format(edit.list, action), mine, nil,
        L["Add mine at the end"], L["Drop it"]
end

local function Build()
    frame = Kit.Shell("TiboHekiliPacksFrame", {
        width = WIDTH,
        height = HEIGHT,
        title = L["Hekili priorities"],
        icon = "Interface\\Icons\\INV_Misc_Book_09",
        status = true,
        resize = { minWidth = MIN_W, minHeight = MIN_H, maxWidth = MAX, maxHeight = MAX,
            -- (the scroll follows the height by its anchors; a new width wraps the cards' lines anew)
            onResize = function(_, width)
                if width - 2 * PAD - 14 ~= column then
                    Refresh()
                end
            end },
    })
    Kit.Tour(frame, function() return ns.TourSteps(frame) end)
    -- (this window has no settings, so no Look card to see it again from)
    frame.tour = Kit.FlatButton(frame, 60, "", function() Kit.StartTour(frame) end)
    Kit.SetLabel(frame.tour, L["Tour"], 60)
    frame.tour.tipTitle, frame.tour.tipText = L["Tour"], L["What each part of this window is for."]
    frame.tour:SetPoint("RIGHT", frame.close, "LEFT", -6, 0)
    Kit.TitleBefore(frame.title, frame.tour)
    frame.line, frame.notice = frame.statusLine, frame.statusNotice
    local scroll = Kit.Scroll(frame, 48)
    scroll:SetPoint("TOPLEFT", PAD, -Kit.HEADER - PAD)
    scroll:SetPoint("BOTTOMRIGHT", -PAD - 10, Kit.FOOTER + PAD)
    frame.scroll = scroll
    frame.empty = Kit.Text(frame, "GameFontHighlight", Kit.C_MUTED)
    frame.empty:SetPoint("CENTER", scroll, "CENTER")
    frame.empty:SetText(L["No priority of this character is managed here."])
    -- Closing it, with Esc too, is having seen the reports.
    frame:SetScript("OnHide", function()
        local _, store = ns.Context()
        if store then
            ns.Seen(store)
        end
    end)
    frame.cards = {}
end

-- A change the player asked for in the window: Hekili reloads, the window redraws.
local function Changed()
    ns.Reload()
    Refresh()
end

-- The card `index` of the column, made on first use, with its lines and
-- buttons of the last time hidden.
local function Card(index)
    local card = frame.cards[index]
    if not card then
        card = Kit.Card(frame.scroll.content, column, 60, " ")
        card.texts, card.buttons = {}, {}
        frame.cards[index] = card
    end
    for _, text in ipairs(card.texts) do text:Hide() end
    for _, button in ipairs(card.buttons) do button:Hide() end
    card.usedTexts, card.usedButtons, card.y = 0, 0, TOP
    card:SetWidth(column)
    card:Show()
    return card
end

-- A line of text in `card`, under what it already has.
local function Write(card, line, color, indent)
    card.usedTexts = card.usedTexts + 1
    local text = card.texts[card.usedTexts]
    if not text then
        text = Kit.Text(card)
        text:SetJustifyH("LEFT")
        text:SetWordWrap(true)
        text:SetNonSpaceWrap(true) -- conditions have no spaces
        card.texts[card.usedTexts] = text
    end
    indent = INSET + (indent or 0)
    text:SetTextColor(color[1], color[2], color[3])
    text:ClearAllPoints()
    text:SetPoint("TOPLEFT", indent, -card.y)
    text:SetWidth(column - indent - INSET)
    text:SetText(line)
    text:Show()
    card.y = card.y + (text:GetStringHeight() or 12) + 5
end

-- A button on the current row of `card`, `x` from its left margin; returns where the next one goes.
local function Button(card, label, x, kind, tip, onClick)
    card.usedButtons = card.usedButtons + 1
    local button = card.buttons[card.usedButtons]
    if not button then
        button = Kit.FlatButton(card, 80, label)
        card.buttons[card.usedButtons] = button
    end
    button.kind, button.tipTitle, button.tipText = kind, tip and label, tip
    button:SetScript("OnClick", onClick)
    local width = Kit.SetLabel(button, label, 80)
    Kit.PaintButton(button, false)
    button:ClearAllPoints()
    button:SetPoint("TOPLEFT", INSET + x, -card.y)
    button:Show()
    return x + width + 8
end

Refresh = function()
    column = frame:GetWidth() - 2 * PAD - 14
    frame.scroll.content:SetWidth(column)
    for _, card in ipairs(frame.cards) do card:Hide() end
    local profile, store, class, specs = ns.Context()
    local status = profile and ns.Status(profile, store, class, specs) or {}
    local y, waiting = 0, 0
    for at, item in ipairs(status) do
        local name, memory = item.name, item.memory
        local pending = memory.pending or {}
        local card = Card(at)
        card.title:SetText(name)
        if memory.error then
            Write(card, L["Not rebuilt on %s: %s. The previous one stays."]:format(item.source, tostring(memory.error)), Kit.C_EMPTY)
        end
        local report = memory.report
        if report then
            if report.from and report.from ~= report.to then
                Write(card, L["Rebuilt on %s, version %s (was %s)."]:format(item.source, tostring(report.to), tostring(report.from)),
                    Kit.C_TEXT)
            else
                Write(card, L["Rebuilt on %s, version %s."]:format(item.source, tostring(report.to)), Kit.C_TEXT)
            end
            if report.copy then
                Write(card, L["The earlier %s is kept as %s: delete it in Hekili's options once you have compared them."]
                    :format(name, report.copy), Kit.C_DIFF)
            end
            if #report.added > 0 then
                Write(card, L["Hekili added: %s"]:format(table.concat(report.added, ", ")), Kit.C_DIFF)
            end
            if #report.dropped > 0 then
                Write(card, L["Hekili dropped: %s"]:format(table.concat(report.dropped, ", ")), Kit.C_DIFF)
            end
            if report.kept > 0 then
                Write(card, L["Your edits put back: %d"]:format(report.kept), Kit.C_BOUND)
            end
        end
        Write(card, L["Your edits in this priority: %d"]:format(#item.edits), Kit.C_MUTED)
        for index, wait in ipairs(pending) do
            local headline, mine, theirs, yes, no = Describe(wait)
            waiting = waiting + 1
            card.y = card.y + 6
            Write(card, headline, Kit.C_EMPTY, 10)
            Write(card, mine, Kit.C_TEXT, 10)
            if theirs then
                Write(card, theirs, Kit.C_MUTED, 10)
            end
            card.y = card.y + 2
            local x = 10
            if yes then
                x = Button(card, yes, x, nil, nil, function()
                    ns.Answer(profile, store, name, index, true)
                    Changed()
                end)
            end
            Button(card, no, x, nil, nil, function()
                ns.Answer(profile, store, name, index, false)
                Changed()
            end)
            card.y = card.y + 30
        end
        if #item.edits > 0 or #pending > 0 then
            card.y = card.y + 4
            Button(card, L["Discard my edits"], 0, "danger", L["Leaves this priority as generated: your edits to it are lost."],
                function()
                    ns.Discard(profile, store, name)
                    Changed()
                end)
            card.y = card.y + 28
        end
        card:SetHeight(card.y + 8)
        card:ClearAllPoints()
        card:SetPoint("TOPLEFT", 0, -y)
        y = y + card.y + 8 + 10
    end
    -- The targets seen immune to a bleed (Immune.lua), each with a button to forget it.
    local immune = ns.Immune.List(ns.Immune.Store())
    if #immune > 0 then
        local card = Card(#status + 1)
        card.title:SetText(L["Immune targets"])
        Write(card, L["No bleed is recommended on a target that was immune to it. A name leaves this list when the bleed lands on it."],
            Kit.C_MUTED)
        for _, row in ipairs(immune) do
            card.y = card.y + 4
            Write(card, ("%s: %s"):format(ns.Immune.SpellName(row.spell), row.name), Kit.C_TEXT, 10)
            Button(card, L["Forget"], 10, nil, nil, function()
                ns.Immune.Forget(row.spell, row.name)
                Refresh()
            end)
            card.y = card.y + 28
        end
        card:SetHeight(card.y + 8)
        card:ClearAllPoints()
        card:SetPoint("TOPLEFT", 0, -y)
        y = y + card.y + 8 + 10
    end
    if #status == 0 and #immune == 0 then
        frame.empty:Show()
    else
        frame.empty:Hide()
    end
    frame.line:SetText(L["%d managed priorities"]:format(#status))
    frame.notice:SetText(waiting > 0 and L["Waiting for you: %d"]:format(waiting) or "")
    frame.scroll:Fit(y)
end

local function Open()
    if not frame then
        Build()
    end
    Refresh()
    frame:Show()
end

-- Something new to see: the window opens, after the fight if there is one.
local waiter = CreateFrame("Frame")
waiter:SetScript("OnEvent", function(self)
    self:UnregisterEvent("PLAYER_REGEN_ENABLED")
    xpcall(Open, geterrorhandler())
end)
function ns.Notify()
    if InCombatLockdown() then
        waiter:RegisterEvent("PLAYER_REGEN_ENABLED")
    else
        xpcall(Open, geterrorhandler())
    end
end

Kit.AddCommand("hekili", "", L["Shows the Hekili priorities TiboHekiliPacks keeps up to date"], Open)
