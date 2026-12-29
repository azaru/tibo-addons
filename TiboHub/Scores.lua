-- TiboHub: item scores for the player's specs, from a gear-scoring addon
-- (Providers/ForeverLevelingBiS.lua; Pawn.lua below it, read only while it
-- is not loaded, for SpecLines, Score and Signature alone, with no main spec
-- and no weapon setup: its header). Every function answers nil
-- while no provider is loaded, and passes the provider's answers on whole
-- (every value it returns). Errors of the provider's API are not caught: a
-- caller that wants them caught wraps the call in pcall.
-- Spec lines: the main spec is line 1 (or nil), the off specs set up in the
-- provider are 2, 3...; their order is SpecLines'.
-- Signature() is the text of the provider's settings that change Gain and
-- Score without OnChanged firing or Weights changing: a caller that keeps
-- scores puts it in its cache key.
-- The player's wish lists, as WishList and WishLists give them:
--   { { id, itemString, by }, ... } in the list's order. id: the item ID;
--   itemString: an item wished with a random suffix, its item string with
--   it (nil: any suffix); by: on an account list, the other character who
--   added it (nil: this one).
-- WishLists: { { name, open, account, items }, ... }, the character's own
--   first. open: the list the player has open; account: a list every
--   character of the account sees; items: as WishList's.
-- Totals(line): { worn, best }. worn: the score of what the player wears;
--   best: the score of the provider's best-in-slot list (nil: none).
-- License: GPL-3.0-or-later.
local Hub = TiboHub

local Scores = {}
Hub.Scores = Scores

-- (also Scores.Status(need), Scores.Ok(need), Scores.Version(), Scores.Statuses(need),
-- Scores.Provider(name): Registry.Surface; need = { minVersion = n }, n the
-- provider API's version)
local Live = Hub.Registry.Surface("scores", Scores, { whole = true })

-- The provider API's version number, or nil (none loaded, or it has none).
function Scores.ApiVersion()
    local p = Live()
    if not (p and p.ApiVersion) then return nil end
    return p.ApiVersion(p.Api())
end

-- The main spec: spec, weapon setup ("twohand", "dualwield", "shield",
-- "held", "onehand"), class file.
function Scores.Spec()
    local p = Live("Spec")
    if not p then return nil end
    return p.Spec()
end

-- The spec lines: { { spec, setup, weights (their name), label, ... } }, main
-- spec first; nil before the provider knows the player.
function Scores.SpecLines()
    local p = Live("SpecLines")
    if not p then return nil end
    return p.SpecLines()
end

-- Stat weights of `spec` with `setup` at `level` (nil: the player's), and
-- what they are: weights ({ stat = weight }), info ({ toLevel, hitCaps, ... }).
function Scores.Weights(classFile, spec, level, setup)
    local p = Live("Weights")
    if not p then return nil end
    return p.Weights(classFile, spec, level, setup)
end

-- Stat weights for fighting players: those of `spec`'s PvP build with `setup` at the
-- level cap, the only ones there are; nil for a spec with none. Not tested in game.
function Scores.PvPWeights(classFile, spec, setup)
    local p = Live("PvPWeights")
    if not p then return nil end
    return p.PvPWeights(classFile, spec, setup)
end

-- What enchant spell `spell` is worth to `spec`'s PvP build with `setup`, by the weights of
-- PvPWeights: run speed on boots too, which EnchantScore has no price for. Nil as either.
-- Not tested in game.
function Scores.PvPEnchantScore(classFile, spec, setup, spell)
    local p = Live("PvPEnchantScore")
    if not p then return nil end
    return p.PvPEnchantScore(classFile, spec, setup, spell)
end

-- What item `item` (an ID or link) gains over what spec line `line` wears:
-- gain, loading. gain nil: not an upgrade it can use; loading true: the game
-- is still loading the item. opts: the provider's (e.g. { later = true }).
function Scores.Gain(item, line, opts)
    local p = Live("Gain")
    if not p then return nil end
    return p.Gain(item, line, opts)
end

-- Item `item`'s score for spec line `line` (`offHand`: as an off-hand
-- weapon): score, loading. A nil score with loading true: ask again once the
-- game has the item; without loading: it can't be scored (not gear the line
-- uses).
function Scores.Score(item, offHand, line)
    local p = Live("Score")
    if not p then return nil end
    return p.Score(item, offHand, line)
end

-- The score of the enchant spell `spell` puts on gear for good (an
-- enchanter's, or the one a kit or a scope casts), in Score's units, for a
-- class, spec, level and setup (Weights' arguments, with its defaults), any
-- level: `offHand` for one on what the off hand holds. Nil for one the
-- provider can't price. Not tested in game.
function Scores.EnchantScore(classFile, spec, level, setup, spell, offHand)
    local p = Live("EnchantScore")
    if not p then return nil end
    return p.EnchantScore(classFile, spec, level, setup, spell, offHand)
end

-- How often item `item` (an ID or link) drops, by who drops it as the
-- provider's data names it in English: { [name] = percent }, a dungeon's ordinary
-- enemies as Dungeons.TRASH; nil when it isn't known. Not tested in game.
function Scores.DropChances(item)
    local p = Live("DropChances")
    if not p then return nil end
    return p.DropChances(item)
end

-- Calls func() whenever scores may have changed (gear, level, spec,
-- weights). Several addons may subscribe. True if subscribed (a provider is
-- loaded and can tell): subscribe at PLAYER_LOGIN or later.
function Scores.OnChanged(func)
    local p = Live("OnChanged")
    return p and p.OnChanged(func) or false
end

-- Whether GainAnyArmor can score both ways (the provider has an armor
-- filter it can flip for the player now).
function Scores.BothArmorTypes()
    local p = Live("BothArmorTypes")
    return p and p.BothArmorTypes() or false
end

-- The main spec's gain for item `item` with any armor type: gain, whether
-- only lighter armor than the class's makes it one, loading. Scored with the
-- provider's armor filter off and on the class's armor type, whatever the
-- player set it to, the player's setting put back right after (errors
-- caught, so that it always is).
function Scores.GainAnyArmor(item)
    local p = Live("GainAnyArmor")
    if not p then return nil, false, false end
    return p.GainAnyArmor(item)
end

-- The provider's settings that change Gain and Score without OnChanged firing
-- or Weights changing, as one string (the character, its level, its enemy
-- type and biome, its blacklist, typed talent hit and defense); nil when they
-- can't be read. Build it once per pass, not per item.
function Scores.Signature()
    local p = Live("Signature")
    if not p then return nil end
    return p.Signature()
end

-- The open wish list's items (shape in the header); nil before the provider
-- knows the player, or from a provider without wish lists.
function Scores.WishList()
    local p = Live("WishList")
    if not p then return nil end
    return p.WishList()
end

-- Every wish list the character sees (shape in the header); nil as
-- WishList.
function Scores.WishLists()
    local p = Live("WishLists")
    if not p then return nil end
    return p.WishLists()
end

-- Calls func() after the wish lists change (an item starred, taken off or
-- got; a list made, renamed, deleted or switched to; lines reordered).
-- True if subscribed, as OnChanged.
function Scores.OnWishListChanged(func)
    local p = Live("OnWishListChanged")
    return p and p.OnWishListChanged(func) or false
end

-- Spec line `line`'s two totals (shape in the header). best follows the
-- provider's own filters (sources, blacklist, armor types, professions,
-- quests done) and changes with them without OnChanged. worn / best: how
-- close the player is to that gear.
-- Nil before the provider knows the player, for a line that doesn't exist,
-- or from a provider without totals. It ranks every item: ask when
-- OnChanged fires, not per item.
function Scores.Totals(line)
    local p = Live("Totals")
    if not p then return nil end
    return p.Totals(line)
end
