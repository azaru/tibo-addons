-- Profit patch: /surank switches how SkillUp's route picks recipes. SkillUp ranks them by the crafts that make one
-- skill point 95% sure, plus 1 silver of time per craft; switched on, it ranks them as the recipe list's Cheapest
-- skill-up sort does (Model.CostPerSkillUp): the crafts it takes on average (1 / chance, not a whole number) and no
-- time cost. Only calls that pass the route's confidence get the average: the ranking and the route's walk, whose
-- counts the budgets (Model.BudgetSegments) replace before anything shows them; Plan.lua's NextCraft passes none and
-- needs whole crafts for the craft button. Saved in SkillUp's settings. Appended to Core/Model.lua by
-- tools/patch_skillup.py. Checked against SkillUp 1.22.3's code; not tested in game.
do
	local Model = ns.Model
	local covered, TIME = Model.CoveredCrafts, Model.CRAFT_TIME_COST
	function Model.CoveredCrafts(thresholds, from, to, skillUps, confidence)
		-- One skill point at the route's confidence is how SkillUp ranks a recipe at a skill.
		if ns.db and ns.db.profitRankCheapest and to - from <= math.max(skillUps or 1, 1) and to <= thresholds[4]
			and confidence == Model.ROUTE_CONFIDENCE then
			local chance = Model.Chance(thresholds, from)
			if chance and chance > 0 then
				return 1 / chance
			end
		end
		return covered(thresholds, from, to, skillUps, confidence)
	end
	local function Apply()
		Model.CRAFT_TIME_COST = ns.db and ns.db.profitRankCheapest and 0 or TIME
	end
	local events = CreateFrame("Frame")
	events:RegisterEvent("PLAYER_LOGIN")
	events:SetScript("OnEvent", Apply)
	SLASH_PROFITSURANK1 = "/surank"
	SlashCmdList.PROFITSURANK = function()
		ns.db.profitRankCheapest = not ns.db.profitRankCheapest or nil
		Apply()
		ns.Changed("settings")
		print(ns.db.profitRankCheapest
			and "SkillUp (Profit patch): the route picks recipes as the Cheapest skill-up sort orders them. /surank again for SkillUp's own."
			or "SkillUp (Profit patch): the route picks recipes as SkillUp does. /surank again for the Cheapest skill-up order.")
	end
end
