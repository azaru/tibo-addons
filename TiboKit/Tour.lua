-- TiboKit tour: a few cards, one at a time, that show a player what the
-- parts of an addon's window are for. Each stands beside the part it is
-- about, with a gold outline around that part, and has Back, Next and Skip;
-- the window works as always meanwhile. It starts by itself the first time
-- the window opens, out of combat, and again from the window's Look card
-- (Kit.LookCard's Tour row) or wherever its addon calls Kit.StartTour.
--
-- Account-wide, in TiboKitDB:
--   tours[name] = true: the tour of the window of global name `name` was
--     shown, so it doesn't start by itself again
-- License: GPL-3.0-or-later.
local Kit = TiboKit
local L = select(2, ...).L
local Color, Text = Kit.Color, Kit.Text

local WIDTH, PAD = 330, 14 -- a card's, and its margin inside
local GAP = 8 -- between the card and the part it is about, and the window's edges
local OUT, LINE = 3, 2 -- how far outside the part its outline is, and how thick
local WAIT = 0.3 -- seconds after the window shows: its addon has filled it, and it has faded in

-- Each window's tour: { steps (Kit.Tour's), list (steps()'s answer while it
-- runs), at (the step shown, nil while none is), card, outline }.
local tours = setmetatable({}, { __mode = "k" })

local function Seen(name)
    local saved = type(TiboKitDB) == "table" and TiboKitDB.tours
    return type(saved) == "table" and saved[name] == true
end

local function MarkSeen(name)
    if type(TiboKitDB) ~= "table" then
        TiboKitDB = {}
    end
    if type(TiboKitDB.tours) ~= "table" then
        TiboKitDB.tours = {}
    end
    TiboKitDB.tours[name] = true
end

local function Clamp(value, low, high)
    return math.max(low, math.min(high, value))
end

-- Puts `card` in `frame` under `target`, else over it, right or left of it,
-- wherever there is room, else over its lower part; in the middle of the
-- window without a target. Not tested in game.
local function Place(frame, card, target)
    card:ClearAllPoints()
    local left, right, top, bottom = frame:GetLeft(), frame:GetRight(), frame:GetTop(), frame:GetBottom()
    local from, to, over, under
    if target then
        from, to, over, under = target:GetLeft(), target:GetRight(), target:GetTop(), target:GetBottom()
    end
    if not (left and right and top and bottom and from and to and over and under) then
        card:SetPoint("CENTER", frame, "CENTER")
        return
    end
    local width, height = card:GetWidth(), card:GetHeight()
    local x, y = from - left, top - over -- from the window's top left corner, y down
    if under - bottom >= height + 2 * GAP then
        y = top - under + GAP
    elseif top - over >= height + 2 * GAP then
        y = y - GAP - height
    elseif right - to >= width + 2 * GAP then
        x = to - left + GAP
    elseif from - left >= width + 2 * GAP then
        x = x - GAP - width
    else
        x, y = (from + to - width) / 2 - left, top - under - GAP - height
    end
    card:SetPoint("TOPLEFT", frame, "TOPLEFT", Clamp(x, GAP, right - left - width - GAP),
        -Clamp(y, GAP, top - bottom - height - GAP))
end

-- The part of the window `step` is about, when it shows.
local function Target(step)
    local target = step.target and step.target()
    return target and target:IsVisible() and target or nil
end

local function Stop(tour)
    tour.at, tour.list = nil, nil
    tour.card:Hide()
    tour.outline:Hide()
end

-- Shows step `index` of `frame`'s tour, or ends it past the last.
local function Go(frame, index)
    local tour = tours[frame]
    local step = tour.list[index]
    if not step then
        return Stop(tour)
    end
    tour.at = index
    if step.show then
        step.show()
    end
    local card, outline, target = tour.card, tour.outline, Target(step)
    card.title:SetText(step.title)
    card.body:SetText(step.text)
    card.count:SetText(L["%d of %d"]:format(index, #tour.list))
    Kit.SetLabel(card.next, index < #tour.list and L["Next"] or L["Done"], 70)
    Kit.SetState(card.back, index > 1 and "normal" or "disabled")
    card:SetHeight(PAD + 16 + 8 + (card.body:GetStringHeight() or 12) + 14 + 24 + PAD)
    outline:ClearAllPoints()
    if target then
        outline:SetPoint("TOPLEFT", target, "TOPLEFT", -OUT, OUT)
        outline:SetPoint("BOTTOMRIGHT", target, "BOTTOMRIGHT", OUT, -OUT)
        outline:Show()
    else
        outline:Hide()
    end
    Place(frame, card, target)
    card:Show()
end

local function Create(frame)
    local tour = tours[frame]

    -- (both over everything in the window, whatever its strata)
    local outline = CreateFrame("Frame", nil, frame)
    outline:SetFrameStrata("DIALOG")
    for _, side in ipairs({ { "TOPLEFT", "TOPRIGHT", "SetHeight" }, { "BOTTOMLEFT", "BOTTOMRIGHT", "SetHeight" },
        { "TOPLEFT", "BOTTOMLEFT", "SetWidth" }, { "TOPRIGHT", "BOTTOMRIGHT", "SetWidth" } }) do
        local line = outline:CreateTexture(nil, "OVERLAY")
        Color(line, Kit.C_GOLD)
        line:SetPoint(side[1])
        line:SetPoint(side[2])
        line[side[3]](line, LINE)
    end

    local card = CreateFrame("Frame", nil, frame)
    card:SetFrameStrata("DIALOG")
    card:SetFrameLevel(outline:GetFrameLevel() + 10)
    card:SetWidth(WIDTH)
    card:EnableMouse(true)
    if Kit.Theme() == "classic" then
        Kit.Framed(card, "tooltip", Kit.C_HEADER)
    else
        Kit.Skin(card, Kit.C_HEADER, Kit.C_GOLD)
        Kit.Shadow(card, 6)
    end
    card.title = Text(card, "GameFontNormal", Kit.C_GOLD)
    card.title:SetPoint("TOPLEFT", PAD, -PAD)
    card.title:SetWidth(WIDTH - 2 * PAD)
    card.title:SetJustifyH("LEFT")
    card.title:SetWordWrap(false)
    card.body = Text(card, "GameFontHighlightSmall", Kit.C_TEXT, 12)
    card.body:SetPoint("TOPLEFT", PAD, -(PAD + 16 + 8))
    card.body:SetWidth(WIDTH - 2 * PAD)
    card.body:SetJustifyH("LEFT")
    card.body:SetSpacing(2)
    card.next = Kit.FlatButton(card, 70, "", function() Go(frame, tour.at + 1) end, "primary")
    card.next:SetPoint("BOTTOMRIGHT", -PAD, PAD)
    card.back = Kit.FlatButton(card, 60, "", function() Go(frame, tour.at - 1) end)
    Kit.SetLabel(card.back, L["Back"], 60)
    card.back:SetPoint("RIGHT", card.next, "LEFT", -6, 0)
    card.skip = Kit.FlatButton(card, 60, "", function() Stop(tour) end)
    Kit.SetLabel(card.skip, L["Skip"], 60)
    card.skip:SetPoint("BOTTOMLEFT", PAD, PAD)
    card.count = Text(card, "GameFontHighlightSmall", Kit.C_MUTED)
    card.count:SetPoint("LEFT", card.skip, "RIGHT", 10, 0)
    tour.card, tour.outline = card, outline
end

-- Shows the tour of `frame` (Kit.Tour's) from its first step.
function Kit.StartTour(frame)
    local tour = tours[frame]
    if not tour.card then
        Create(frame)
    end
    MarkSeen(frame:GetName())
    tour.list = tour.steps()
    Go(frame, 1)
end

-- Gives `frame`, a kit window, a tour. `steps()` returns its cards in
-- order, each { title =, text =, target =, show = }: `target()` returns the
-- region it is about (none, or a hidden one: the card stands in the middle
-- of the window, with no outline), and `show()`, if any, runs before, to
-- open the tab it is on. Titles are one line of a card WIDTH wide. Call it
-- right after the window is made, before its settings: the Look card reads
-- whether there is a tour as it is built. Closing the window half way keeps
-- the step, shown again with the window until the interface reloads.
function Kit.Tour(frame, steps)
    tours[frame] = { steps = steps }
    local name = frame:GetName()
    frame:HookScript("OnShow", function()
        if Seen(name) or InCombatLockdown() then
            return
        end
        C_Timer.After(WAIT, function()
            if frame:IsShown() and not Seen(name) then
                Kit.StartTour(frame)
            end
        end)
    end)
    frame:HookScript("OnSizeChanged", function()
        local tour = tours[frame]
        if tour.at then
            Place(frame, tour.card, Target(tour.list[tour.at]))
        end
    end)
end

-- The window with a tour that `region` is in, itself included, or nil.
function Kit.TourOf(region)
    while region and not tours[region] do
        region = region:GetParent()
    end
    return region
end
