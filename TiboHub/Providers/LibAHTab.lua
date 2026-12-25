-- TiboHub: LibAHTab-1-0 as the provider of AuctionTabs (AuctionTabs.lua). A
-- library, not an addon: it is there when some addon that carries it has
-- loaded it (Auctionator, TradeSkillMaster), so AuctionTabs.Version() is nil.
-- Calls as read in that library (minor 5, the copy in Auctionator):
-- CreateTab(id, frame, text) asserts that AuctionHouseFrame exists, raises an
-- error for an ID in use and hides the frame; DoesIDExist(id). Picking one of
-- its tabs sets the game window's display mode to none.
-- Not tested in game.
-- License: GPL-3.0-or-later.
local Hub = TiboHub

local T = { key = "LibAHTab-1-0", name = "LibAHTab" }

function T.Api()
    return LibStub and LibStub("LibAHTab-1-0", true) or nil
end

function T.Add(id, frame, text)
    local lib = T.Api()
    if not AuctionHouseFrame or lib:DoesIDExist(id) then return false end
    lib:CreateTab(id, frame, text)
    return true
end

Hub.Registry.Add("auctiontabs", T)
