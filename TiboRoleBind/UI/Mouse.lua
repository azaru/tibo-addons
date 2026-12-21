-- Mouse tab: silhouette, callouts and mouse switch.
-- License: GPL-3.0-or-later.
local _, ns = ...
local L = ns.L
local UI = ns.UI
local AREA_W, C_EDGE, C_EDGE_STRONG, C_MUTED = UI.AREA_W, UI.C_EDGE, UI.C_EDGE_STRONG, UI.C_MUTED
local C_PANEL, C_WINDOW, UNIT = UI.C_PANEL, UI.C_WINDOW, UI.UNIT
local mouseButtons, mouseLines, mouseMarks = UI.mouseButtons, UI.mouseLines, UI.mouseMarks
local Color, CreateDiagramButton = UI.Color, UI.CreateDiagramButton
local MouseLabel, Text = UI.MouseLabel, UI.Text
local UpdateDiagramButton = UI.UpdateDiagramButton

-- Mouse tab geometry (see Devices/Mouse/G502X.lua).
local SIL_X, SIL_Y, SIL_W, SIL_H = 255, 0, 180, 272
local CALL_W, CALL_H, CALL_STEP = 150, 40, 46

-- Mouse tab ------------------------------------------------------------------

-- Half width of the mouse silhouette at height fraction t (0 = front).
local function HalfWidth(t)
    return (SIL_W / 2) * (1 - math.abs(2 * t - 1) ^ 2.6) ^ (1 / 2.6) * (0.9 + 0.1 * t)
end

-- The silhouette is built from thin horizontal slices: an outline pass with
-- slightly larger slices behind a fill pass.
local function CreateSilhouette(page)
    local STEP = 2 -- height of a slice: thin, so the outline reads as a curve
    local slices = SIL_H / STEP
    local middle = SIL_X + SIL_W / 2
    for index = 0, slices - 1 do
        local half = HalfWidth((index + 0.5) / slices)
        local outline = page:CreateTexture(nil, "BACKGROUND")
        Color(outline, C_EDGE_STRONG)
        outline:SetPoint("TOPLEFT", page, "TOPLEFT", middle - half - 1.5, -(SIL_Y + index * STEP - 1.5))
        outline:SetSize(half * 2 + 3, STEP + 3)
        local fill = page:CreateTexture(nil, "BORDER")
        Color(fill, C_PANEL)
        -- One pixel taller than the step, so no hairline shows between slices
        -- at fractional UI scales.
        fill:SetPoint("TOPLEFT", page, "TOPLEFT", middle - half, -(SIL_Y + index * STEP))
        fill:SetSize(half * 2, STEP + 1)
    end
    -- Split between the two main buttons, and where they end.
    local buttonsEnd = SIL_H * 0.4
    local split = page:CreateTexture(nil, "ARTWORK")
    Color(split, C_EDGE_STRONG)
    split:SetPoint("TOPLEFT", page, "TOPLEFT", middle, -(SIL_Y + 4))
    split:SetSize(1, buttonsEnd - 4)
    local across = page:CreateTexture(nil, "ARTWORK")
    Color(across, C_EDGE_STRONG)
    local half = HalfWidth(buttonsEnd / SIL_H) - 4
    across:SetPoint("TOPLEFT", page, "TOPLEFT", middle - half, -(SIL_Y + buttonsEnd))
    across:SetSize(half * 2, 1)
    -- Wheel well, behind the wheel markers.
    local well = page:CreateTexture(nil, "ARTWORK")
    Color(well, C_WINDOW)
    well:SetPoint("TOPLEFT", page, "TOPLEFT", SIL_X + 80, -(SIL_Y + 44))
    well:SetSize(20, 52)
end

-- One axis-aligned 1px segment from the pool.
local function Segment(page, index, x1, y1, x2, y2)
    local line = mouseLines[index]
    if not line then
        line = page:CreateTexture(nil, "ARTWORK")
        Color(line, C_EDGE_STRONG)
        mouseLines[index] = line
    end
    line:ClearAllPoints()
    line:SetPoint("TOPLEFT", page, "TOPLEFT", math.min(x1, x2), -math.min(y1, y2))
    line:SetSize(math.max(1, math.abs(x2 - x1)), math.max(1, math.abs(y2 - y1)))
    line:Show()
end

local function UpdateMouse(page)
    local mouse = ns.MICE[TiboRoleBindDB.mouse]
    local lines = 0
    for index, def in ipairs(mouse.buttons) do
        local mark = mouseMarks[index]
        if not mark then
            mark = page:CreateTexture(nil, "OVERLAY")
            mouseMarks[index] = mark
        end
        local x, y, width, height, lineY = unpack(def.mark)
        mark:ClearAllPoints()
        mark:SetPoint("TOPLEFT", page, "TOPLEFT", SIL_X + x, -(SIL_Y + y))
        mark:SetSize(width, height)
        mark:Show()

        local button = mouseButtons[index]
        if not button then
            button = CreateDiagramButton(page, CALL_W, CALL_H)
            button.icon:SetSize(28, 28)
            button.icon:SetPoint("LEFT", 6, 1)
            button.label:SetPoint("TOPLEFT", 40, -6)
            button.tag:SetPoint("TOPRIGHT", -9, -5)
            button.role:SetPoint("TOPLEFT", 40, -19)
            button.role:SetWidth(CALL_W - 46)
            button.role:SetWordWrap(false)
            mouseButtons[index] = button
        end
        button.mouseDef = def
        if def.side then
            local left = def.side == "L"
            local cx = left and 0 or (AREA_W - CALL_W)
            local cy = SIL_Y + def.slot * CALL_STEP
            button:ClearAllPoints()
            button:SetPoint("TOPLEFT", page, "TOPLEFT", cx, -cy)
            button.label:SetText(MouseLabel(def, def.short))
            button:Show()
            Color(mark, UpdateDiagramButton(button))

            -- Marker -> elbow -> callout, in three axis-aligned segments.
            local startX = SIL_X + x + (left and 0 or width)
            local startY = SIL_Y + (lineY or (y + height / 2))
            local endX = left and CALL_W or (AREA_W - CALL_W)
            local endY = cy + CALL_H / 2
            local elbow = left and (CALL_W + 30 + def.slot * 10) or (AREA_W - CALL_W - 30 - def.slot * 10)
            Segment(page, lines + 1, startX, startY, elbow, startY)
            Segment(page, lines + 2, elbow, startY, elbow, endY)
            Segment(page, lines + 3, elbow, endY, endX, endY)
            lines = lines + 3
        else
            button:Hide() -- a button WoW cannot see: marker only
            Color(mark, C_EDGE)
        end
    end
    for index = #mouse.buttons + 1, #mouseButtons do
        mouseButtons[index]:Hide()
        mouseMarks[index]:Hide()
    end
    for index = lines + 1, #mouseLines do
        mouseLines[index]:Hide()
    end

    local setup = {}
    for _, def in ipairs(mouse.buttons) do
        if def.ghub then
            setup[#setup + 1] = MouseLabel(def, def.short) .. " -> " .. def.key
        end
    end
    if #setup == 0 then
        UI.setupText:SetText(L["External setup: none needed for this mouse."])
    else
        UI.setupText:SetText(L["Assign in %s:"]:format(mouse.software or L["the mouse software"])
            .. "  " .. table.concat(setup, ",  "))
    end
    UI.mouseButton.text:SetText(L["Mouse: %s"]:format(L[mouse.name]))
end
UI.UpdateMouse = UpdateMouse

-- The mice, by name, for the list of the tab.
local function MouseItems()
    local items = {}
    for id, mouse in pairs(ns.MICE) do
        items[#items + 1] = { id, L[mouse.name], id == TiboRoleBindDB.mouse }
    end
    table.sort(items, function(a, b) return a[1] < b[1] end)
    return items
end

local function PickMouse(id)
    if id == TiboRoleBindDB.mouse then
        return
    end
    TiboRoleBindDB.mouse = id
    UI.selected = nil
    ns.RequestApply()
    UI.Refresh()
end

local function CreateMousePage(page)
    CreateSilhouette(page)

    UI.mouseButton = UI.Dropdown(page, UI.SIDE_W, MouseItems, PickMouse)
    UI.mouseButton:SetPoint("TOPRIGHT", UI.bindBar, "TOPRIGHT", 0, 0)

    -- What the mouse software must send, under the legend.
    UI.setupText = Text(page, "GameFontHighlightSmall", C_MUTED)
    UI.setupText:SetPoint("TOPLEFT", UI.legend, "BOTTOMLEFT", 2, -6)
    UI.setupText:SetWidth(UI.WIDTH - 44)
    UI.setupText:SetJustifyH("LEFT")
    -- The list as wide as the inspector under it (Binding.lua), the text
    -- as the window.
    UI.resizers[#UI.resizers + 1] = function(windowWidth)
        UI.mouseButton:SetWidth(windowWidth - 40 - AREA_W - 12)
        UI.setupText:SetWidth(windowWidth - 44)
    end
end
UI.CreateMousePage = CreateMousePage
