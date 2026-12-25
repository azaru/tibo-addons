-- TiboHub: tabs of an addon's own in the auction house's window, beside the
-- game's, from a library some addon has loaded (Providers/LibAHTab.lua
-- today). A tab can be added once the game's window exists
-- (AuctionHouseFrame), and stays until the next /reload.
-- Errors of the provider's API are not caught: a caller that wants them
-- caught wraps the call in pcall.
-- License: GPL-3.0-or-later.
local Hub = TiboHub

local AuctionTabs = {}
Hub.AuctionTabs = AuctionTabs

-- (also AuctionTabs.Status(need), .Ok(need), .Version(), .Statuses(need),
-- .Provider(name): Registry.Surface)
local Live = Hub.Registry.Surface("auctiontabs", AuctionTabs)

-- Adds a tab named `text`, under key `id` (starting with the caller's addon
-- name), that shows `frame` while it is the one picked and hides it
-- otherwise. The caller parents and places `frame`. True when added; false
-- while no provider is loaded, the window doesn't exist yet or `id` has a tab.
function AuctionTabs.Add(id, frame, text)
    local p = Live("Add")
    return p and p.Add(id, frame, text) or false
end
