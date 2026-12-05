-- Profit patch: /suscrolls lets the route plan patterns it has no merchant price for (/suscrolls again switches it off). SkillUp
-- plans a vendor's pattern only once its price was seen at a merchant's window, and never one from the auction house.
-- Here a pattern a vendor of your faction sells (as Questie names them) costs the client's buy price, and any
-- pattern costs its auction price when a price addon has one; the cheaper of the two wins, and a price seen at a
-- merchant still comes first. Each plan takes the MOST cheapest of them only: SkillUp plans again on every bag and
-- price change and prices every candidate first, so all of a profession's patterns made the game stutter.
-- /suscrolls stats says what the plans cost. Saved in SkillUp's settings. Inserted in Core/Plan.lua by
-- tools/patch_skillup.py.
do
	-- [pattern item] = copper: ItemSparse.BuyPrice (wago.tools, build 1.60.1.71139) of SkillUp's ns.RecipeScrolls items
	-- that ask for no reputation and that QuestieDB names a vendor for. A seen price is this, or 10% less with
	-- reputation.
	-- stylua: ignore
	local BUY = {
		[728]=200, [2697]=400, [2698]=400, [2699]=800, [2700]=400, [2701]=1600, [2889]=240, [3678]=400, [3679]=400,
		[3680]=1600, [3681]=1600, [3682]=1600, [3683]=1600, [3734]=1600, [3735]=1800, [4355]=1500, [4609]=1000,
		[5483]=140, [5484]=240, [5485]=400, [5486]=440, [5488]=400, [5489]=1200, [5528]=800, [5640]=100, [5642]=1800,
		[5643]=2000, [5771]=200, [5772]=500, [5786]=550, [5787]=600, [5788]=650, [5789]=2800, [5973]=650, [6039]=5000,
		[6047]=4400, [6053]=800, [6054]=900, [6055]=1500, [6056]=2000, [6057]=2000, [6068]=1500, [6270]=200,
		[6272]=300, [6274]=400, [6275]=800, [6325]=40, [6326]=40, [6328]=400, [6329]=400, [6330]=1200, [6342]=300,
		[6346]=400, [6349]=500, [6368]=400, [6369]=2200, [6377]=1000, [6401]=1100, [6474]=550, [6475]=1500, [6892]=250,
		[7087]=1200, [7088]=5000, [7089]=1500, [7114]=1000, [7289]=650, [7290]=1600, [7361]=1800, [7362]=2000,
		[7451]=2800, [7560]=1200, [7561]=2000, [7613]=2000, [7742]=2400, [7995]=6000, [8030]=10000, [8385]=3500,
		[8409]=4000, [9300]=10000, [9301]=10000, [9302]=9000, [9303]=8000, [9304]=8000, [9305]=8000, [10311]=3000,
		[10314]=4000, [10317]=4000, [10318]=7000, [10321]=4500, [10323]=4500, [10325]=10000, [10326]=5000,
		[10602]=3000, [10607]=3600, [10609]=4000, [10728]=1500, [10858]=3000, [11039]=800, [11101]=2500, [11163]=3000,
		[11223]=5800, [12162]=3000, [12163]=4400, [12164]=4400, [12226]=25, [12227]=1600, [12228]=5000, [12229]=5000,
		[12231]=3000, [12232]=5000, [12233]=3000, [12239]=7000, [12240]=7000, [12703]=40000, [12819]=16000,
		[12823]=20000, [12958]=50000, [13287]=2500, [13288]=2500, [13308]=1800, [13309]=1000, [13310]=2000,
		[13311]=10000, [13477]=12000, [13478]=13000, [13483]=15000, [13485]=15000, [13501]=30000, [13939]=16000,
		[13940]=16000, [13941]=16000, [13942]=16000, [13943]=16000, [13945]=20000, [13946]=20000, [13947]=20000,
		[13948]=20000, [13949]=20000, [14468]=12000, [14469]=12000, [14472]=12000, [14481]=16000, [14483]=16000,
		[14488]=20000, [14526]=20000, [14627]=800, [14630]=1000, [14634]=2500, [14635]=3000, [14639]=1500,
		[15724]=12000, [15725]=12000, [15726]=12000, [15729]=12000, [15734]=14000, [15735]=14000, [15740]=16000,
		[15741]=16000, [15751]=20000, [15756]=22000, [15758]=22000, [15759]=22000, [15762]=25000, [16041]=12000,
		[16042]=12000, [16046]=16000, [16047]=16000, [16050]=20000, [16110]=12000, [16111]=12000, [16112]=2200,
		[16113]=5000, [16217]=12000, [16221]=16000, [16224]=20000, [16243]=22000, [16767]=3000, [17062]=2200,
		[17200]=25, [17201]=240, [18046]=12000, [18160]=200, [18239]=3500, [18487]=40000, [18647]=1800, [18648]=1800,
		[18649]=1800, [18650]=5000, [18651]=12000, [18652]=12000, [18656]=16000, [18731]=2000, [18949]=2000,
		[19027]=5000, [20075]=2000, [20576]=1400, [20752]=3000, [20753]=4000, [20754]=10000, [20755]=20000,
		[20758]=500, [21099]=500, [21219]=5000, [21358]=12000, [22307]=6000, [22308]=20000, [210709]=100,
		[210779]=75000, [211247]=75000, [212230]=20000, [215129]=50000, [215138]=50000, [215141]=50000, [215149]=50000,
		[215152]=50000, [215153]=50000, [215155]=50000, [215156]=50000, [215163]=50000, [215367]=25000, [215368]=25000,
		[215369]=700, [215370]=700, [215383]=50000, [215384]=25000, [215422]=50000, [215423]=50000, [215424]=50000,
		[215429]=25000, [215431]=50000, [215432]=50000, [215433]=25000, [217244]=5000, [217258]=1000, [217271]=3500,
		[217280]=4400, [217282]=4400, [217399]=20000, [227898]=20000, [227902]=22000, [228303]=40000, [228309]=12000,
		[228313]=40000, [232434]=110000, [232437]=20000, [232443]=16000, [249476]=3250, [249477]=3250, [249478]=3250,
		[249479]=3500, [249480]=3500, [249481]=3500, [249482]=3500, [249483]=3500, [249484]=3500, [249485]=3500,
		[249486]=10000, [249489]=10000, [249493]=5250, [249494]=5250, [249495]=5250, [249496]=5250, [249502]=5250,
		[249503]=5250, [249504]=5250, [249505]=5250, [249506]=5500, [249507]=5500, [249508]=5500, [249509]=5500,
		[249510]=5500, [249525]=7500, [249526]=7500, [249529]=7500, [249530]=7500, [249532]=7500, [249534]=7500,
		[249535]=7500, [249536]=7500, [249537]=6875, [249538]=7500, [249539]=7500, [249885]=625, [249886]=2500,
		[249887]=3125, [249888]=4500, [249889]=5000, [249890]=6250, [250364]=6875, [250365]=6250, [250367]=2375,
		[250369]=4875, [250371]=5000, [250372]=7125, [250373]=7000, [250374]=6875, [250376]=1875, [250377]=4375,
		[250378]=3000, [250379]=7125, [250381]=1625, [250383]=4125, [250384]=6875, [250386]=6875, [250387]=7500,
		[250388]=2375, [250978]=3375, [250981]=7125, [250984]=3500, [250987]=7250, [250990]=3250, [250993]=7000,
		[250994]=6875, [250995]=6625, [250997]=6125, [250998]=7000, [251355]=2125, [251356]=2125, [251357]=2125,
		[251358]=2125, [251359]=2125, [251360]=2000, [251361]=2000, [251362]=2000, [251363]=2000, [251364]=2000,
		[251365]=1125, [251366]=1125, [251367]=1125, [251368]=1125, [251369]=1125, [251370]=2750, [251371]=2750,
		[251372]=2750, [251373]=2750, [251374]=2750, [251375]=3125, [251376]=3125, [251377]=3125, [251378]=3125,
		[251379]=3125, [251380]=2375, [251381]=2375, [251382]=2375, [251383]=2375, [251384]=2375, [251390]=6250,
		[251413]=6000, [251414]=6000, [251415]=6000, [251416]=6000, [251417]=6000, [251418]=4375, [251419]=4375,
		[251420]=4375, [251421]=4375, [251422]=4375, [251423]=6250, [251424]=6250, [251425]=6250, [251426]=6250,
		[251427]=6250, [251428]=5250, [251429]=5250, [251430]=5250, [251431]=5250, [251432]=5250, [251433]=5625,
		[251434]=5625, [251435]=5625, [251436]=5625, [251437]=5625, [251447]=7500, [251448]=7500, [251449]=7500,
		[251458]=6000, [251460]=7500, [251465]=6250, [251466]=6250, [251468]=100000, [251471]=7500, [252761]=500,
		[252762]=500, [252763]=500, [252764]=500, [252765]=1500, [252766]=1500, [252767]=1500, [252768]=1500,
		[252769]=1500, [252770]=1500, [252777]=1875, [252778]=1875, [252779]=1875, [252780]=1875, [252781]=1875,
		[252782]=1875, [252783]=500, [252784]=500, [252786]=2125, [252787]=2125, [252788]=2125, [252789]=2125,
		[252790]=2125, [252791]=2125, [252798]=2500, [252799]=2500, [252800]=2500, [252801]=2500, [252802]=2500,
		[252803]=2500, [252805]=2750, [252806]=2750, [252807]=2750, [252808]=2750, [252809]=2750, [252810]=2750,
		[252811]=2000, [252812]=2000, [252820]=3125, [252821]=3125, [252822]=3125, [252823]=3125, [252824]=3125,
		[252825]=3125, [252826]=2000, [252827]=2000, [252828]=2000, [252829]=2000, [252830]=2000, [252831]=2000,
		[252832]=2000, [252833]=3500, [252834]=4625, [252836]=4375, [252837]=4375, [252838]=4375, [252839]=4375,
		[252840]=4375, [252841]=4375, [252842]=4375, [252848]=5250, [252849]=5250, [252850]=5250, [252851]=5250,
		[252852]=5250, [252853]=5625, [252854]=5625, [252855]=5625, [252856]=5625, [252857]=5625, [252860]=5875,
		[252861]=5875, [252862]=5875, [252863]=5875, [252864]=5875, [252872]=6250, [252873]=6250, [252874]=6250,
		[252875]=6250, [252876]=6250, [252877]=100000, [252900]=5250, [252901]=5250, [252902]=5250, [252903]=5250,
		[252904]=5625, [252905]=5625, [252906]=5625, [252907]=5625, [252910]=5875, [252911]=5875, [252912]=5875,
		[252913]=5875, [252922]=6250, [252923]=6250, [252924]=6250, [252925]=6250, [252933]=100000, [252941]=5875,
		[252942]=5500, [253665]=150, [253668]=250, [253890]=1500, [253892]=1500, [253894]=1500, [253896]=1500,
		[253898]=1500, [253900]=1500, [253914]=1875, [253916]=1875, [253918]=1875, [253920]=1875, [253922]=1875,
		[253924]=1875, [253926]=2125, [253928]=2125, [253930]=2125, [253932]=2125, [253934]=2125, [253936]=2125,
		[253950]=2500, [253952]=2500, [253954]=2500, [253956]=2500, [253958]=2500, [253960]=2500, [253962]=2750,
		[253964]=2750, [253966]=2750, [253968]=2750, [253970]=2750, [253972]=2750, [253974]=1000, [253988]=3125,
		[253990]=3125, [253992]=3125, [253994]=3125, [253996]=3125, [253998]=3125, [254024]=4125, [254026]=4125,
		[254028]=4125, [254030]=4125, [254032]=4125, [254036]=4750, [254050]=4875, [254052]=4875, [254054]=4875,
		[254056]=4875, [254058]=4875, [254060]=4875, [254062]=5125, [254064]=5125, [254066]=5125, [254068]=5125,
		[254070]=5125, [254072]=5125, [254080]=5375, [254082]=5375, [254084]=5375, [254086]=5375, [254088]=5375,
		[254090]=5375, [254092]=5375, [254108]=5875, [254110]=5875, [254112]=5875, [254114]=5875, [254116]=5875,
		[254118]=5875, [254124]=100000, [254682]=6875, [255729]=80000, [264201]=625, [264202]=625, [264203]=1375,
		[264204]=2500, [264205]=3250, [264206]=3625, [264209]=4375, [264211]=4750, [264216]=5625, [264217]=5625,
		[264220]=6250, [264221]=6250, [264222]=6875, [264232]=7500, [264233]=100000, [264234]=7500, [264235]=7500,
		[264237]=7500, [269901]=3000, [269903]=3000, [274393]=7500, [274394]=7500, [274398]=7500, [274399]=7500,
		[274401]=7500, [274491]=5000, [274972]=2000, [274977]=2000, [277716]=150, [280321]=4375, [280322]=4375,
		[280323]=4375, [280325]=5000, [280326]=5000, [280327]=5000, [280328]=5000, [285285]=5000, [285286]=5000,
		[285287]=5000, [285288]=5000, [285289]=5000, [289560]=6200,
	}
	local MOST = 8
	-- Since the last /suscrolls stats: candidate searches, the milliseconds they took and the slowest, and the patterns
	-- the last one added.
	local stats = { plans = 0, ms = 0, worst = 0, added = 0 }
	-- Whether a vendor this character can trade with sells the pattern, by Questie's record of the item and the merchant
	-- windows seen. Not by SkillUp's recipe sources (ns.Catalogue.Recipe): those need to know which pattern teaches the
	-- recipe, which QuestieDB doesn't say, so without AtlasLoot they name no vendor. Nothing is found before Questie is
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
	-- What a pattern costs to buy, nil when nobody is known to sell it.
	local function Fee(item)
		local fee = BUY[item] and Sold(item) and BUY[item] or nil
		-- An auction observation only: SkillUp's "vendor" is a seen price (SkillUp's own rule) and "gather" isn't a purchase.
		local price = ns.Price(item)
		if price and not price.unknown and price.source ~= "vendor" and price.source ~= "gather" then
			local copper = price.copper or 0
			if copper > 0 and (not fee or copper < fee) then
				fee = copper
			end
		end
		return fee
	end
	-- [recipe] = true: the patterns the candidate search under way may add.
	local allowed
	local seen = VendorTraining
	VendorTraining = function(recipeID, targetBase)
		local training = seen(recipeID, targetBase)
		-- A candidate search (it gives a target) takes the allowed ones only; a step of a route already planned
		-- resolves whatever it was planned with, so a followed route keeps its steps.
		if training or ns.db.profitScrollsOff or (targetBase and not (allowed and allowed[recipeID])) then
			return training
		end
		local scroll = ns.RecipeScrolls and ns.RecipeScrolls[recipeID]
		local item = scroll and scroll[1]
		if not item or not ns.CanUseRecipeItem(item) or (targetBase and scroll[2] >= targetBase) then
			return nil
		end
		local fee = Fee(item)
		return fee and { fee, scroll[2] } or nil
	end
	local trainable = Trainable
	Trainable = function(profession, snapshot)
		if ns.db.profitScrollsOff then
			return trainable(profession, snapshot)
		end
		local started = debugprofilestop()
		local targetBase = snapshot.target - profession.modifier
		-- The patterns SkillUp's own search would pass over, chosen before it prices anything: cheapest first.
		local found = {}
		for _, recipeID in ipairs(RecipesOf(profession.skillLine)) do
			local scroll = ns.RecipeScrolls and ns.RecipeScrolls[recipeID]
			if
				scroll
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
			or "SkillUp (Profit patch): the route also plans patterns to buy from vendors and the auction house. /suscrolls again to switch it off, /suscrolls stats for what it costs.")
	end
end
