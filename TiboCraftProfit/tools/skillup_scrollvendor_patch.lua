-- Profit patch: a route step that buys a pattern names its nearest vendor when SkillUp's own lookup has none. SkillUp
-- goes by which pattern teaches the recipe, which QuestieDB doesn't say, so without AtlasLoot it names no vendor; here
-- the step falls back to the vendors of the pattern's own item record, which tools/skillup_scrolls_patch.lua has
-- already read to plan the step (so nothing is queued and no plan is dropped). Not with /suscrolls off.
-- Inserted in Integrations/Sources.lua by tools/patch_skillup.py.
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
