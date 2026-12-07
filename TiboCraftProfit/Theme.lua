local addonName, ns = ...

-- TiboCraftProfit's windows are drawn with TiboKit, the shared look of the Tibo addons: its palette, window, header and
-- controls. This file keeps what is TiboCraftProfit's own: the window every TiboCraftProfit window starts from,
-- and the window's dropdown.
local Kit = TiboKit
ns.BAND_HEIGHT = Kit.HEADER -- the kit's header: room for its icon
local ICON = "Interface\\Icons\\INV_Misc_Coin_01" -- the minimap button's

-- A window: the kit's shell (dragged, closed with Escape, fading in as it opens, drawn at the scale of every Tibo
-- window) with its header, the coin and `title`, and a close button in the corner; `strata` is the game's frame
-- strata, `place` where it opens until the player drags it and `status` its status bar (true, or "tall" for two
-- lines; Kit.Shell's). It starts hidden. f.title is the header's text, which the header's tabs line up after
-- (ns.PlaceTabs).
function ns.Window(name, width, height, title, strata, place, status)
  return Kit.Shell(name, { width = width, height = height, title = title, icon = ICON, strata = strata,
    place = place, status = status })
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
