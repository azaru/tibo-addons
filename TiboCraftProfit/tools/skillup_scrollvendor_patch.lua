-- Profit patch: a route step that buys a pattern names its nearest vendor when SkillUp's own lookup has none. SkillUp
-- names the vendors of its catalogue's entry for the recipe (Integrations/Sources.lua's NearestScrollVendor), which
-- has them only when QuestieDB or AtlasLoot says which item teaches the recipe; the entry it bundles for a pattern
-- neither says (Integrations/Catalogue.lua's BundledRecipe) has no vendor at all. Here the step falls back to the
-- vendors of the pattern's own item record (ns.Catalogue.ItemSources, read at once, so nothing is queued and no plan
-- is dropped), as tools/skillup_scrolls_patch.lua plans its patterns by. Not with /suscrolls off. Inserted in
-- Integrations/Sources.lua by tools/patch_skillup.py. Checked against SkillUp 1.22.3's code; not tested in game.
do
	local nearest = ns.NearestScrollVendor
	function ns.NearestScrollVendor(recipeID, byTravel)
		local npcID = nearest(recipeID, byTravel)
		if npcID or ns.db.profitScrollsOff then
			return npcID
		end
		local scroll = ns.RecipeScrolls and ns.RecipeScrolls[recipeID]
		local found = scroll and ns.CanUseRecipeItem(scroll[1]) and ns.Catalogue.ItemSources(scroll[1])
		return found and ns.NearestNPC(found.vendors, byTravel) or nil
	end
end
