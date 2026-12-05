local addonName, ns = ...

-- TiboCraftProfit's windows are drawn with TiboKit, the shared look of the Tibo addons: its palette, window, header and
-- controls. This file keeps what is TiboCraftProfit's own: the header's height, the window every TiboCraftProfit window starts from,
-- and the dropdown the window and Options share.
local Kit = TiboKit
ns.BAND_HEIGHT = 52 -- the kit's header: room for its icon
local ICON = "Interface\\Icons\\INV_Misc_Coin_01" -- the minimap button's

-- A window: the kit's (dragged, closed with Escape, fading in as it opens) with its header, the coin and `title`, and
-- a close button in the corner; `strata` is the game's frame strata. It starts hidden. f.title is the header's text,
-- which the header's tabs line up after (ns.PlaceTabs).
function ns.Window(name, width, height, title, strata)
  local f = Kit.Window(name, width, height)
  f:SetFrameStrata(strata)
  f:Hide()
  f.title = Kit.Header(f, title, ICON, ns.BAND_HEIGHT)
  f.close = Kit.FlatButton(f, 26, "X", function() f:Hide() end, "danger")
  f.close:SetPoint("TOPRIGHT", -14, -14)
  return f
end

-- Lays the header's tabs (Kit.Tab) out after the title, the shown ones only; tab.on is the one in gold.
function ns.PlaceTabs(f, tabs)
  local x = 46 + 10 + (f.title:GetStringWidth() or 80) + 28 -- past the icon and the title
  for _, tab in ipairs(tabs) do
    if tab:IsShown() then
      tab:ClearAllPoints()
      tab:SetPoint("TOPLEFT", x, -2)
      x = x + tab:GetWidth() + 2
    end
    Kit.PaintTab(tab, false)
  end
end

-- A dropdown of choices, each { value, label }: the kit's, which lists choices() and marks the one selected() returns.
-- Call :Refresh(label) after the selection or the choices change.
function ns.CreateDropdown(parent, width, choices, selected, onSelect)
  local d = Kit.Dropdown(parent, width, function()
    local items = {}
    for _, c in ipairs(choices()) do table.insert(items, { c[1], c[2], selected() == c[1] }) end
    return items
  end, onSelect)
  function d:Refresh(label) self.text:SetText(label) end
  return d
end
