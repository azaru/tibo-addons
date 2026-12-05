local addonName, ns = ...

-- Profit's own look, in place of the game's window art: flat fills with 1px edges. Colors are { r, g, b, a }.
local C = {
  window = { 0.09, 0.10, 0.11, 0.97 },
  band = { 0.12, 0.13, 0.15, 1 }, -- the title band
  edge = { 0.23, 0.24, 0.28, 1 },
  line = { 0.16, 0.18, 0.20, 1 }, -- between two areas
  text = { 0.85, 0.86, 0.89 },
  dim = { 0.56, 0.58, 0.64 },
  accent = { 0.89, 0.73, 0.32 }, -- titles and what's selected
  hover = { 1, 1, 1, 0.08 }, -- over the row under the mouse
  selected = { 0.89, 0.73, 0.32, 0.10 }, -- the accent, behind the selected row
  good = { 0.25, 0.75, 0.25, 0.15 }, -- behind a gain, in the green its text is
}
ns.Theme = C
ns.BAND_HEIGHT = 26 -- room for an input box

-- A texture of one color: the white square tinted, which every client has.
local function Fill(frame, layer, color)
  local t = frame:CreateTexture(nil, layer)
  t:SetTexture("Interface\\Buttons\\WHITE8X8")
  t:SetVertexColor(color[1], color[2], color[3], color[4] or 1)
  return t
end
ns.Fill = Fill

-- 1px edges around `region`: `f`, or a texture of its.
local function Edges(f, region)
  for _, side in ipairs({ { "TOPLEFT", "TOPRIGHT" }, { "BOTTOMLEFT", "BOTTOMRIGHT" }, { "TOPLEFT", "BOTTOMLEFT" },
    { "TOPRIGHT", "BOTTOMRIGHT" } }) do
    local edge = Fill(f, "ARTWORK", C.edge)
    edge:SetPoint(side[1], region, side[1])
    edge:SetPoint(side[2], region, side[2])
    edge:SetSize(1, 1) -- the two points stretch the other way
  end
end

-- A card in a window, painted on it under what it holds: the band's fill, with edges. Returns the fill, to place.
function ns.Card(f)
  local fill = Fill(f, "BORDER", C.band)
  Edges(f, fill)
  return fill
end

-- Paints a window: its fill and edges, and a title band with the coin, the title and a close button. Returns the
-- title, which the band's tabs line up after.
function ns.SkinWindow(f, text)
  Fill(f, "BACKGROUND", C.window):SetAllPoints()
  local band = Fill(f, "BORDER", C.band)
  band:SetPoint("TOPLEFT")
  band:SetPoint("TOPRIGHT")
  band:SetHeight(ns.BAND_HEIGHT)
  local line = Fill(f, "ARTWORK", C.line)
  line:SetPoint("TOPLEFT", 0, -ns.BAND_HEIGHT)
  line:SetPoint("TOPRIGHT", 0, -ns.BAND_HEIGHT)
  line:SetHeight(1)
  Edges(f, f)

  local icon = f:CreateTexture(nil, "ARTWORK")
  icon:SetTexture("Interface\\Icons\\INV_Misc_Coin_01") -- the minimap button's
  icon:SetTexCoord(0.08, 0.92, 0.08, 0.92) -- without the icon's own border
  icon:SetSize(14, 14)
  icon:SetPoint("TOPLEFT", 7, -(ns.BAND_HEIGHT - 14) / 2)
  local title = f:CreateFontString(nil, "OVERLAY", "GameFontNormal")
  title:SetPoint("LEFT", icon, "RIGHT", 6, 0)
  title:SetText(text)
  title:SetTextColor(C.accent[1], C.accent[2], C.accent[3])

  local close = CreateFrame("Button", nil, f)
  close:SetSize(ns.BAND_HEIGHT, ns.BAND_HEIGHT)
  close:SetPoint("TOPRIGHT")
  local x = close:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
  x:SetPoint("CENTER", 0, 1)
  x:SetText("x")
  x:SetTextColor(C.dim[1], C.dim[2], C.dim[3])
  close:SetScript("OnEnter", function() x:SetTextColor(C.text[1], C.text[2], C.text[3]) end)
  close:SetScript("OnLeave", function() x:SetTextColor(C.dim[1], C.dim[2], C.dim[3]) end)
  close:SetScript("OnClick", function() f:Hide() end)
  return title
end

-- A tab or a switch for a title band: its name, in the accent color over a line when selected
-- (tab:SetSelected(on)). tab:SetLabel(text) changes the name, in the width it was made with.
function ns.CreateTab(parent, text, onClick)
  local tab = CreateFrame("Button", nil, parent)
  local label = tab:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
  label:SetPoint("CENTER")
  label:SetText(text)
  tab:SetSize(label:GetStringWidth() + 18, ns.BAND_HEIGHT)
  local line = Fill(tab, "OVERLAY", C.accent)
  line:SetPoint("BOTTOMLEFT", 5, 0)
  line:SetPoint("BOTTOMRIGHT", -5, 0)
  line:SetHeight(2)
  local selected = false
  local function Paint(over)
    local color = selected and C.accent or over and C.text or C.dim
    label:SetTextColor(color[1], color[2], color[3])
    line:SetShown(selected)
  end
  function tab:SetSelected(on)
    selected = on and true or false
    Paint(false)
  end
  function tab:SetLabel(name) label:SetText(name) end
  tab:SetScript("OnEnter", function() Paint(true) end)
  tab:SetScript("OnLeave", function() Paint(false) end)
  tab:SetScript("OnClick", onClick)
  Paint(false)
  return tab
end
