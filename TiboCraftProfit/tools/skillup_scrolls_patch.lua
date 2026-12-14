-- Profit patch: /suscrolls lets the route plan vendor patterns SkillUp has no price for (/suscrolls again switches it
-- off). SkillUp (VendorTraining) plans a pattern at a price seen at a merchant's window, at its bundled vendor price
-- (Data/Vendor.lua) or at its auction price, the vendor's first; its bundle leaves out WoW Forever's own patterns.
-- Here a pattern in BUY that a vendor of your faction sells (as Questie names them) costs the client's buy price, as
-- a Vendor step, when SkillUp has no price for it or only an auction price above it. Each plan adds the MOST
-- cheapest of those it had no price for only: SkillUp plans again on every bag and price change and prices every
-- candidate first, so all of a profession's patterns made the game stutter. /suscrolls stats says what the plans
-- cost. Saved in SkillUp's settings. Inserted in Core/Plan.lua by tools/patch_skillup.py. Checked against
-- SkillUp 1.22.3's code; not tested in game.
do
	-- [pattern item] = copper: ItemSparse.BuyPrice (wago.tools, build 1.60.1.71139) of SkillUp's ns.RecipeScrolls items
	-- that ask for no reputation and that QuestieDB names a vendor for, less those SkillUp 1.22.3's Data/Vendor.lua
	-- prices at the same copper. A seen price is this, or 10% less with reputation.
	-- stylua: ignore
	local BUY = {
		[12227]=1600, [210709]=100, [210779]=75000, [211247]=75000, [212230]=20000, [215129]=50000, [215138]=50000,
		[215141]=50000, [215149]=50000, [215152]=50000, [215153]=50000, [215155]=50000, [215156]=50000, [215163]=50000,
		[215367]=25000, [215368]=25000, [215369]=700, [215370]=700, [215383]=50000, [215384]=25000, [215422]=50000,
		[215423]=50000, [215424]=50000, [215429]=25000, [215431]=50000, [215432]=50000, [215433]=25000, [217244]=5000,
		[217258]=1000, [217271]=3500, [217280]=4400, [217282]=4400, [217399]=20000, [227898]=20000, [227902]=22000,
		[228303]=40000, [228309]=12000, [228313]=40000, [232434]=110000, [232437]=20000, [232443]=16000, [249476]=3250,
		[249477]=3250, [249478]=3250, [249479]=3500, [249480]=3500, [249481]=3500, [249482]=3500, [249483]=3500,
		[249484]=3500, [249485]=3500, [249486]=10000, [249489]=10000, [249493]=5250, [249494]=5250, [249495]=5250,
		[249496]=5250, [249502]=5250, [249503]=5250, [249504]=5250, [249505]=5250, [249506]=5500, [249507]=5500,
		[249508]=5500, [249509]=5500, [249510]=5500, [249525]=7500, [249526]=7500, [249529]=7500, [249530]=7500,
		[249532]=7500, [249534]=7500, [249535]=7500, [249536]=7500, [249537]=6875, [249538]=7500, [249539]=7500,
		[249885]=625, [249886]=2500, [249887]=3125, [249888]=4500, [249889]=5000, [249890]=6250, [250364]=6875,
		[250365]=6250, [250367]=2375, [250369]=4875, [250371]=5000, [250372]=7125, [250373]=7000, [250374]=6875,
		[250376]=1875, [250377]=4375, [250378]=3000, [250379]=7125, [250381]=1625, [250383]=4125, [250384]=6875,
		[250386]=6875, [250387]=7500, [250388]=2375, [250978]=3375, [250981]=7125, [250984]=3500, [250987]=7250,
		[250990]=3250, [250993]=7000, [250994]=6875, [250995]=6625, [250997]=6125, [250998]=7000, [251355]=2125,
		[251356]=2125, [251357]=2125, [251358]=2125, [251359]=2125, [251360]=2000, [251361]=2000, [251362]=2000,
		[251363]=2000, [251364]=2000, [251365]=1125, [251366]=1125, [251367]=1125, [251368]=1125, [251369]=1125,
		[251370]=2750, [251371]=2750, [251372]=2750, [251373]=2750, [251374]=2750, [251375]=3125, [251376]=3125,
		[251377]=3125, [251378]=3125, [251379]=3125, [251380]=2375, [251381]=2375, [251382]=2375, [251383]=2375,
		[251384]=2375, [251390]=6250, [251413]=6000, [251414]=6000, [251415]=6000, [251416]=6000, [251417]=6000,
		[251418]=4375, [251419]=4375, [251420]=4375, [251421]=4375, [251422]=4375, [251423]=6250, [251424]=6250,
		[251425]=6250, [251426]=6250, [251427]=6250, [251428]=5250, [251429]=5250, [251430]=5250, [251431]=5250,
		[251432]=5250, [251433]=5625, [251434]=5625, [251435]=5625, [251436]=5625, [251437]=5625, [251447]=7500,
		[251448]=7500, [251449]=7500, [251458]=6000, [251460]=7500, [251465]=6250, [251466]=6250, [251468]=100000,
		[251471]=7500, [252761]=500, [252762]=500, [252763]=500, [252764]=500, [252765]=1500, [252766]=1500,
		[252767]=1500, [252768]=1500, [252769]=1500, [252770]=1500, [252777]=1875, [252778]=1875, [252779]=1875,
		[252780]=1875, [252781]=1875, [252782]=1875, [252783]=500, [252784]=500, [252786]=2125, [252787]=2125,
		[252788]=2125, [252789]=2125, [252790]=2125, [252791]=2125, [252798]=2500, [252799]=2500, [252800]=2500,
		[252801]=2500, [252802]=2500, [252803]=2500, [252805]=2750, [252806]=2750, [252807]=2750, [252808]=2750,
		[252809]=2750, [252810]=2750, [252811]=2000, [252812]=2000, [252820]=3125, [252821]=3125, [252822]=3125,
		[252823]=3125, [252824]=3125, [252825]=3125, [252826]=2000, [252827]=2000, [252828]=2000, [252829]=2000,
		[252830]=2000, [252831]=2000, [252832]=2000, [252833]=3500, [252834]=4625, [252836]=4375, [252837]=4375,
		[252838]=4375, [252839]=4375, [252840]=4375, [252841]=4375, [252842]=4375, [252848]=5250, [252849]=5250,
		[252850]=5250, [252851]=5250, [252852]=5250, [252853]=5625, [252854]=5625, [252855]=5625, [252856]=5625,
		[252857]=5625, [252860]=5875, [252861]=5875, [252862]=5875, [252863]=5875, [252864]=5875, [252872]=6250,
		[252873]=6250, [252874]=6250, [252875]=6250, [252876]=6250, [252877]=100000, [252900]=5250, [252901]=5250,
		[252902]=5250, [252903]=5250, [252904]=5625, [252905]=5625, [252906]=5625, [252907]=5625, [252910]=5875,
		[252911]=5875, [252912]=5875, [252913]=5875, [252922]=6250, [252923]=6250, [252924]=6250, [252925]=6250,
		[252933]=100000, [252941]=5875, [252942]=5500, [253665]=150, [253668]=250, [253890]=1500, [253892]=1500,
		[253894]=1500, [253896]=1500, [253898]=1500, [253900]=1500, [253914]=1875, [253916]=1875, [253918]=1875,
		[253920]=1875, [253922]=1875, [253924]=1875, [253926]=2125, [253928]=2125, [253930]=2125, [253932]=2125,
		[253934]=2125, [253936]=2125, [253950]=2500, [253952]=2500, [253954]=2500, [253956]=2500, [253958]=2500,
		[253960]=2500, [253962]=2750, [253964]=2750, [253966]=2750, [253968]=2750, [253970]=2750, [253972]=2750,
		[253974]=1000, [253988]=3125, [253990]=3125, [253992]=3125, [253994]=3125, [253996]=3125, [253998]=3125,
		[254024]=4125, [254026]=4125, [254028]=4125, [254030]=4125, [254032]=4125, [254036]=4750, [254050]=4875,
		[254052]=4875, [254054]=4875, [254056]=4875, [254058]=4875, [254060]=4875, [254062]=5125, [254064]=5125,
		[254066]=5125, [254068]=5125, [254070]=5125, [254072]=5125, [254080]=5375, [254082]=5375, [254084]=5375,
		[254086]=5375, [254088]=5375, [254090]=5375, [254092]=5375, [254108]=5875, [254110]=5875, [254112]=5875,
		[254114]=5875, [254116]=5875, [254118]=5875, [254124]=100000, [254682]=6875, [255729]=80000, [264201]=625,
		[264202]=625, [264203]=1375, [264204]=2500, [264205]=3250, [264206]=3625, [264209]=4375, [264211]=4750,
		[264216]=5625, [264217]=5625, [264220]=6250, [264221]=6250, [264222]=6875, [264232]=7500, [264233]=100000,
		[264234]=7500, [264235]=7500, [264237]=7500, [269901]=3000, [269903]=3000, [274393]=7500, [274394]=7500,
		[274398]=7500, [274399]=7500, [274401]=7500, [274491]=5000, [274972]=2000, [274977]=2000, [277716]=150,
		[280321]=4375, [280322]=4375, [280323]=4375, [280325]=5000, [280326]=5000, [280327]=5000, [280328]=5000,
		[285285]=5000, [285286]=5000, [285287]=5000, [285288]=5000, [285289]=5000, [289560]=6200,
	}
	local MOST = 8
	-- Since the last /suscrolls stats: candidate searches, the milliseconds they took and the slowest, and the patterns
	-- the last one added.
	local stats = { plans = 0, ms = 0, worst = 0, added = 0 }
	-- Whether a vendor this character can trade with sells the pattern, by Questie's record of the item and the merchant
	-- windows seen. Not by SkillUp's recipe sources (ns.Catalogue.Recipe): those name a vendor only once QuestieDB or
	-- AtlasLoot says which recipe the item teaches, read a few records a frame. Nothing is found before Questie is
	-- ready; SkillUp drops what it read and plans again when it is.
	local function Sold(item)
		local C = ns.Catalogue
		local found = C and C.ItemSources and C.NPC and C.ItemSources(item)
		for _, npcID in ipairs(found and found.vendors or {}) do
			local npc = C.NPC(npcID)
			if npc and ns.SourceFactionUsable(npc.side) then
				return true
			end
		end
		return false
	end
	-- What a pattern costs at a vendor, nil when it isn't in BUY or nobody here is known to sell it.
	local function Fee(item)
		return BUY[item] and Sold(item) and BUY[item] or nil
	end
	-- [recipe] = true: the patterns the candidate search under way may add.
	local allowed
	local seen = VendorTraining
	VendorTraining = function(recipeID, targetBase)
		local training = seen(recipeID, targetBase)
		if (training and training.source ~= "auction") or ns.db.profitScrollsOff then
			return training
		end
		local scroll = ns.RecipeScrolls and ns.RecipeScrolls[recipeID]
		local item = scroll and scroll[1]
		if not (item and BUY[item]) or not ns.CanUseRecipeItem(item) or (targetBase and scroll[2] >= targetBase) then
			return training
		end
		-- SkillUp plans it at its auction price already: the vendor's wins when it isn't dearer.
		if training then
			local fee = Fee(item)
			return fee and fee <= training[1] and { fee, scroll[2], source = "vendor" } or training
		end
		-- A candidate search (it gives a target) takes the allowed ones only; a step of a route already planned
		-- resolves whatever it was planned with, so a followed route keeps its steps.
		if targetBase and not (allowed and allowed[recipeID]) then
			return nil
		end
		local fee = Fee(item)
		return fee and { fee, scroll[2], source = "vendor" } or nil
	end
	local trainable = Trainable
	Trainable = function(profession, snapshot)
		if ns.db.profitScrollsOff then
			return trainable(profession, snapshot)
		end
		local started = debugprofilestop()
		local targetBase = snapshot.target - profession.modifier
		-- The patterns SkillUp's own search has no price for, chosen before it prices anything: cheapest first.
		local found = {}
		for _, recipeID in ipairs(RecipesOf(profession.skillLine)) do
			local scroll = ns.RecipeScrolls and ns.RecipeScrolls[recipeID]
			if
				scroll
				and BUY[scroll[1]]
				and scroll[2] < targetBase
				and RouteThresholds(recipeID, snapshot)
				and not ns.IsLearned(recipeID) and not Skipped(recipeID) and ns.CanUseRecipeItem(scroll[1])
				and not ns.TrainingFor(profession, recipeID)
				and not seen(recipeID, targetBase)
			then
				local fee = Fee(scroll[1])
				if fee then
					found[#found + 1] = { recipeID, fee }
				end
			end
		end
		table.sort(found, function(a, b)
			return a[2] < b[2] or (a[2] == b[2] and a[1] < b[1])
		end)
		allowed = {}
		for index = 1, math.min(#found, MOST) do
			allowed[found[index][1]] = true
		end
		local services = trainable(profession, snapshot)
		allowed = nil
		local ms = debugprofilestop() - started
		stats.plans, stats.ms, stats.worst = stats.plans + 1, stats.ms + ms, math.max(stats.worst, ms)
		stats.added = math.min(#found, MOST)
		return services
	end
	SLASH_PROFITSUSCROLLS1 = "/suscrolls"
	SlashCmdList.PROFITSUSCROLLS = function(text)
		if text and text:find("stats") then
			print(string.format(
				"SkillUp (Profit patch): %s. %d candidate searches, %.0f ms in all, %.1f ms the slowest; the last added %d patterns.",
				ns.db.profitScrollsOff and "patterns to buy are off" or "patterns to buy are on",
				stats.plans, stats.ms, stats.worst, stats.added
			))
			stats = { plans = 0, ms = 0, worst = 0, added = 0 }
			return
		end
		ns.db.profitScrollsOff = not ns.db.profitScrollsOff or nil
		ns.Changed("settings")
		print(ns.db.profitScrollsOff
			and "SkillUp (Profit patch): the route plans patterns as SkillUp does. /suscrolls again for patterns to buy."
			or "SkillUp (Profit patch): the route also plans patterns to buy from vendors SkillUp has no price for. /suscrolls again to switch it off, /suscrolls stats for what it costs.")
	end
end
