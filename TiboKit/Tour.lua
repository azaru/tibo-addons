-- TiboKit tour: a few cards, one at a time, that show a player what the
-- parts of an addon's window are for. Each stands beside the part it is
-- about, with a gold outline around that part, and has Back, Next and Skip;
-- the window works as always meanwhile. Some ask the player to try the part:
-- the next card comes by itself once they have (Next is there all the same).
-- It starts by itself when the window opens, until it is finished or
-- skipped: closed or reloaded half way, it goes on from the same card. It
-- hides in combat and comes back after. The window's Look card (Kit.LookCard's
-- Tour row), or its addon through Kit.StartTour, starts it again.
--
-- Account-wide, in TiboKitDB:
--   tours[name], for the window of global name `name`: true once its tour was
--     finished or skipped, else the number of the card it was left at
-- License: GPL-3.0-or-later.
local Kit = TiboKit
local L = select(2, ...).L
local Color, Text = Kit.Color, Kit.Text

local WIDTH, PAD = 330, 14 -- a card's, and its margin inside
local GAP = 8 -- between the card and the part it is about, and the window's edges
local OUT, LINE = 3, 2 -- how far outside the part its outline is, and how thick
local WAIT = 0.3 -- seconds after the window shows: its addon has filled it, and it has faded in
local PRAISE = 1.2 -- seconds a card stays once what it asked for is done
local PULSE = 1.6 -- seconds the outline takes to dim and light again while a card waits for the player

-- Each window's tour: { steps (Kit.Tour's), list (steps()'s answer while it
-- runs), at (the card it is on, nil while it doesn't run), card, outline,
-- before (step.state()'s answer as the card came), tried (seconds since it
-- changed; nil until then) }.
local tours = setmetatable({}, { __mode = "k" })

-- What is kept of the tour of window `name`: true, a card's number or nil.
local function Kept(name)
    local saved = type(TiboKitDB) == "table" and TiboKitDB.tours
    return type(saved) == "table" and saved[name] or nil
end

local function Keep(name, value)
    if type(TiboKitDB) ~= "table" then
        TiboKitDB = {}
    end
    if type(TiboKitDB.tours) ~= "table" then
        TiboKitDB.tours = {}
    end
    TiboKitDB.tours[name] = value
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

local function Hide(tour)
    if tour.card then
        tour.card:Hide()
        tour.outline:Hide()
    end
end

local function Finish(frame)
    local tour = tours[frame]
    tour.at, tour.list = nil, nil
    Hide(tour)
    Keep(frame:GetName(), true)
end

-- Whether `step` has something to show: it is about no part, about one that
-- shows, or opens what its part is in first (`show`).
local function Applies(step)
    return not step.target or step.show ~= nil or Target(step) ~= nil
end

-- Writes what the card asks for, or that it was done, and sets its height.
local function DrawTask(tour, step)
    local card = tour.card
    local text = ""
    if step.task then
        text = tour.tried and L["Well done!"] or L["Try it: %s"]:format(step.task)
    end
    local color = tour.tried and Kit.C_BOUND or Kit.C_GOLD
    card.task:SetText(text)
    card.task:SetTextColor(color[1], color[2], color[3])
    card:SetHeight(PAD + 16 + 8 + (card.body:GetStringHeight() or 12)
        + (step.task and 8 + (card.task:GetStringHeight() or 12) or 0) + 14 + 24 + PAD)
end

-- Shows card `index` of `frame`'s tour, or, when its part doesn't show, the
-- next one that does the way `way` goes (1 or -1); past the last it ends.
local function Go(frame, index, way)
    local tour = tours[frame]
    local list = tour.list
    local step = list[index]
    while step do
        if step.show then
            step.show()
        end
        if not step.target or Target(step) then
            break
        end
        index = index + way
        step = list[index]
    end
    if not step then
        if way < 0 and index < 1 then
            return Go(frame, 1, 1)
        end
        return Finish(frame)
    end
    if not tour.card then
        tour.Create()
    end
    tour.at = index
    Keep(frame:GetName(), index)
    local position, total = 0, 0
    for number, other in ipairs(list) do
        if number == index or Applies(other) then
            total = total + 1
            if number <= index then
                position = total
            end
        end
    end
    tour.before, tour.tried = step.state and step.state(), nil
    local card, outline, target = tour.card, tour.outline, Target(step)
    card.title:SetText(step.title)
    card.body:SetText(step.text)
    card.count:SetText(L["%d of %d"]:format(position, total))
    Kit.SetLabel(card.next, position < total and L["Next"] or L["Done"], 70)
    Kit.SetState(card.back, position > 1 and "normal" or "disabled")
    DrawTask(tour, step)
    outline:ClearAllPoints()
    outline:SetAlpha(1)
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

-- While a card waits for the player to try something: its outline pulses,
-- and once step.state() answers something else, the next card comes.
local function Watch(frame, elapsed)
    local tour = tours[frame]
    local step = tour.at and tour.list[tour.at]
    if not (step and step.state) then
        return
    end
    if tour.tried then
        tour.tried = tour.tried + elapsed
        if tour.tried >= PRAISE then
            Go(frame, tour.at + 1, 1)
        end
    elseif step.state() ~= tour.before then
        tour.tried = 0
        tour.outline:SetAlpha(1)
        DrawTask(tour, step)
    else
        tour.phase = ((tour.phase or 0) + elapsed / PULSE) % 1
        tour.outline:SetAlpha(0.7 + 0.3 * math.cos(2 * math.pi * tour.phase))
    end
end

local function Create(frame)
    local tour = tours[frame]
    local function Step(way)
        if tour.at then
            Go(frame, tour.at + way, way)
        end
    end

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
    card.task = Text(card, "GameFontHighlightSmall", Kit.C_GOLD, 12)
    card.task:SetPoint("TOPLEFT", card.body, "BOTTOMLEFT", 0, -8)
    card.task:SetWidth(WIDTH - 2 * PAD)
    card.task:SetJustifyH("LEFT")
    card.next = Kit.FlatButton(card, 70, "", function() Step(1) end, "primary")
    card.next:SetPoint("BOTTOMRIGHT", -PAD, PAD)
    card.back = Kit.FlatButton(card, 60, "", function() Step(-1) end)
    Kit.SetLabel(card.back, L["Back"], 60)
    card.back:SetPoint("RIGHT", card.next, "LEFT", -6, 0)
    card.skip = Kit.FlatButton(card, 60, "", function() Finish(frame) end)
    Kit.SetLabel(card.skip, L["Skip"], 60)
    card.skip:SetPoint("BOTTOMLEFT", PAD, PAD)
    card.count = Text(card, "GameFontHighlightSmall", Kit.C_MUTED)
    card.count:SetPoint("LEFT", card.skip, "RIGHT", 10, 0)
    card:SetScript("OnUpdate", function(_, elapsed) Watch(frame, elapsed) end)
    tour.card, tour.outline = card, outline
end

-- Shows the tour of `frame` (Kit.Tour's) from its first card, or from `at`.
function Kit.StartTour(frame, at)
    local tour = tours[frame]
    tour.list = tour.steps()
    Go(frame, tour.list[at or 1] and at or 1, 1)
end

-- Shows the tour of `frame` from where it was left, a moment from now, when
-- it isn't finished, the window is open and the player out of combat.
local function Resume(frame)
    C_Timer.After(WAIT, function()
        local tour, kept = tours[frame], Kept(frame:GetName())
        if kept == true or not frame:IsShown() or InCombatLockdown() or (tour.at and tour.card:IsShown()) then
            return
        end
        Kit.StartTour(frame, tour.at or kept)
    end)
end

-- Gives `frame`, a kit window, a tour. `steps()` returns its cards in
-- order, each { title =, text =, target =, show =, task =, state = }:
--   target()  the region it is about; the card is left out while that
--             doesn't show. Without it, the card stands in the middle
--   show()    runs before, to open the tab the part is on
--   task      what the player can try ("click a module."): something that
--             changes no setting and nothing of theirs
--   state()   what trying it changes: the next card comes once it answers
--             something else than as this one came
-- Titles are one line of a card WIDTH wide. Call it right after the window is
-- made, before its settings: the Look card reads whether there is a tour as
-- it is built.
function Kit.Tour(frame, steps)
    tours[frame] = { steps = steps, Create = function() Create(frame) end }
    frame:HookScript("OnShow", function() Resume(frame) end)
    frame:HookScript("OnSizeChanged", function()
        local tour = tours[frame]
        if tour.at then
            Place(frame, tour.card, Target(tour.list[tour.at]))
        end
    end)
end

local fights = CreateFrame("Frame")
fights:RegisterEvent("PLAYER_REGEN_DISABLED")
fights:RegisterEvent("PLAYER_REGEN_ENABLED")
fights:SetScript("OnEvent", function(_, event)
    for frame, tour in pairs(tours) do
        if event == "PLAYER_REGEN_DISABLED" then
            Hide(tour)
        elseif frame:IsShown() then
            Resume(frame)
        end
    end
end)

-- The window with a tour that `region` is in, itself included, or nil.
function Kit.TourOf(region)
    while region and not tours[region] do
        region = region:GetParent()
    end
    return region
end
