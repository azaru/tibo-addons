-- TiboHub: shopping lists handed over as a line of text the player pastes
-- into another addon, for the addons that take them only so (those with a
-- call to make a list are AuctionHouse.lua's MakeList). Every function
-- answers nil while no provider is loaded.
-- License: GPL-3.0-or-later.
local Hub = TiboHub

local Lists = {}
Hub.Lists = Lists

-- (also Lists.Status(need), .Ok(need), .Version(), .Statuses(need),
-- .Provider(name): Registry.Surface)
-- How is that of the addon the line is for.
local Live = Hub.Registry.Surface("lists", Lists, { with = { How = "Line" } })

-- The line for a list called `name` of `items`, { { itemID, count } }, each
-- item once; nil with none. A name the addon has already may put the new list
-- in the old one's place and keep what it counted as bought: a caller gives
-- each its own.
function Lists.Line(name, items)
    local p = Live("Line")
    if not p or #items == 0 then return nil end
    return p.Line(name, items)
end

-- The command that opens the window the line is pasted into ("/addon import").
function Lists.How()
    local p = Live("How")
    return p and p.How() or nil
end
