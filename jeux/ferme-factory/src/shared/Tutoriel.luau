-- Le tutoriel : le blé, le gyropode, la première vente, le premier sac de graines et la première amélioration, puis le
-- fermier, le premier œuf et le premier tapis roulant, et enfin le vendeur de véhicules. Module pur : config = Config, data = sauvegarde. data.tutorial = dernière étape atteinte (0 : pas
-- commencé). Elle ne recule jamais.
local Atelier = require("./Atelier")
local Caisses = require("./Caisses")
local Champ = require("./Champ")
local Progression = require("./Progression")
local Travail = require("./Travail")

local Tutoriel = {}

-- Étapes de l'entonnoir, dans l'ordre. La première est l'arrivée, chaque autre un objectif réussi.
Tutoriel.STEPS = { "join", "hoe", "plant", "water", "harvest", "take", "ride", "sell", "seeds", "upgrade", "farmer", "coop", "feed", "egg", "belt", "vehicles" }
-- Dernière étape de la première partie (le blé)
Tutoriel.WHEAT_DONE = table.find(Tutoriel.STEPS, "upgrade") :: number
-- L'amélioration proposée au débutant : la houe, la moins chère
Tutoriel.FIRST_UPGRADE = { building = "player", key = "tools" }
-- Les achats de la deuxième partie, dans l'ordre
local PURCHASES = { "farmer", "coop", "beltCoop" }
-- L'outil que demande un objectif au champ : il vient tout seul en main
Tutoriel.TOOL = { hoe = "hoe", plant = "seed", water = "can" } :: { [string]: string }

-- Ce qu'il y a dans le champ et dans les bras
local function survey(data: any, now: number): any
	local field = { tilled = 0, planted = 0, watered = 0, dry = 0, ripe = 0 }
	for _, plot in data.plots do
		for _, cell in plot do
			if cell.s == Champ.TILLED then
				field.tilled += 1
			elseif cell.s == Champ.PLANTED then
				field.planted += 1
				if cell.w then
					field.watered += 1
				end
				if Champ.isRipe(cell, now) then
					field.ripe += 1
				elseif not cell.w then
					field.dry += 1
				end
			end
		end
	end
	field.stock = Caisses.count(data.output.field or {})
	field.carried = #data.carried + #data.cargo
	field.wheat = field.stock
	field.carriedWheat = 0
	field.carriedEggs = 0
	for _, list in { data.carried, data.cargo } do
		for _, crate in list do
			if crate.item == "wheat" then
				field.wheat += crate.n
				field.carriedWheat += crate.n
			elseif crate.item == "egg" then
				field.carriedEggs += crate.n
			end
		end
	end
	return field
end

local function eggs(data: any): number
	return Caisses.count(data.output.coop or {}, "egg")
end

local function coopWheat(data: any): number
	return Caisses.count(data.input.coop or {}, "wheat")
end

-- Le poulailler a-t-il de quoi faire une fournée ?
local function fed(config: any, data: any): boolean
	local recipe = config.Recipes.coop
	local water = Atelier.piped(config, data) or (data.water.coop or 0) >= recipe.water
	return water and coopWheat(data) >= recipe.inputs.wheat
end

-- A-t-il déjà acheté une amélioration, n'importe laquelle ?
local function upgraded(data: any): boolean
	for _, ranks in data.upgrades do
		for _, rank in ranks do
			if rank > 0 then
				return true
			end
		end
	end
	return false
end

-- Indice de l'étape la plus avancée que l'état du jeu montre
local function reached(config: any, data: any, field: any): number
	local cells = config.Tutorial.cells
	local coop = data.owned.coop == true
	local laid = (data.xp.coop or 0) > 0
	local done = {
		true,
		field.tilled + field.planted >= cells,
		field.planted >= cells,
		field.watered >= cells or (field.planted >= cells and field.dry == 0),
		field.wheat >= cells or (field.wheat > 0 and field.planted == 0),
		field.carried > 0,
		field.carried > 0 and data.vehicle ~= "",
		data.sales >= 1,
		data.sales >= 1 and data.bags >= 1,
		data.sales >= 1 and data.bags >= 1 and upgraded(data),
		data.owned.farmer == true,
		coop,
		coop and (laid or fed(config, data)),
		-- Le premier œuf est ramassé
		coop and laid and (field.carriedEggs > 0 or eggs(data) == 0),
		data.owned.beltCoop == true,
		-- Il a parlé au vendeur. Passé le voir plus tôt, il n'y retourne pas, mais finit d'abord le reste.
		data.tutorial >= #Tutoriel.STEPS - 1 and (data.dealer or next(data.vehicles) ~= nil),
	}
	for i = #done, 1, -1 do
		if done[i] then
			return i
		end
	end
	return 1
end

-- Fait avancer data.tutorial. Renvoie les indices des étapes franchies, à signaler aux statistiques.
function Tutoriel.advance(config: any, data: any, now: number): { number }
	local passed = {}
	-- Un joueur qui a déjà vendu avant l'arrivée du tutoriel n'en a plus besoin
	if data.tutorial == 0 and data.sales > 0 then
		data.tutorial = #Tutoriel.STEPS
		return passed
	end
	local target = reached(config, data, survey(data, now))
	while data.tutorial < target do
		data.tutorial += 1
		table.insert(passed, data.tutorial)
	end
	return passed
end

-- Ce qu'il faut faire maintenant : { goal, done, total, save }, ou nil quand le tutoriel est fini.
-- goal : "hoe", "plant", "water", "fill", "harvest", "wait" (le blé pousse) ou "refill" (en attendant,
-- compléter le seau au réservoir), "take", "ride" (le gyropode), "sell",
-- "seeds" (en acheter), "upgrade" (la première amélioration), "earn" (vendre pour le prix du prochain achat) ou
-- "topup" (compléter ce qui manque pour cet achat ou pour l'amélioration), "buyfarmer", "buycoop", "feed",
-- "hatch" (l'œuf arrive), "egg" (le ramasser), "lay" (il en faut encore quelques-uns), "buybelt" ou "vehicles" (aller voir le vendeur de véhicules).
-- done et total : l'avancée de l'objectif, quand il se compte. save : { money, price } quand il faut
-- réunir une somme.
function Tutoriel.guide(config: any, data: any, now: number): any
	local objective = Tutoriel.STEPS[data.tutorial + 1]
	if data.tutorial < 1 or not objective then
		return nil
	end
	local field = survey(data, now)
	local cells = config.Tutorial.cells

	local function goal(name: string, done: number?): any
		return { goal = name, done = done and math.min(math.floor(done), cells), total = done and cells }
	end
	-- Planter demande une case labourée et une graine
	local function sow(): any
		if Travail.seedCount(data) == 0 then
			return goal("seeds")
		elseif field.tilled == 0 then
			return goal("hoe")
		end
		return goal("plant", field.planted)
	end
	-- Reste-t-il des parcelles que les tuyaux n'arrosent pas ?
	local byHand = Travail.piped(config, data) < #data.plots
	-- Le seau peut-il se remplir un peu ? Pas de seau à remplir avec les tuyaux, ni d'eau à tirer sans eau pompée ni argent.
	local function canTopUp(): boolean
		if not byHand or data.can >= Travail.tools(config, data).can then
			return false
		end
		return data.tankWater >= 1 or data.money >= config.Field.waterPrice
	end
	-- Obtenir du blé : récolter ce qui est mûr, arroser ou attendre ce qui pousse, sinon semer
	local function reap(): any
		if field.ripe > 0 then
			return goal("harvest", field.wheat)
		elseif field.dry > 0 and byHand then
			return if data.can < 1 then goal("fill") else goal("water", field.watered)
		elseif field.planted > 0 then
			-- Le blé pousse : plutôt qu'attendre, le seau (vidé en arrosant) retourne au réservoir
			return if canTopUp() then goal("refill") else goal("wait", field.wheat)
		end
		return sow()
	end
	-- Remplir le poulailler : de l'eau dans le seau, une caisse de blé dans les bras, puis y aller
	local function feed(): any
		local recipe = config.Recipes.coop
		local thirsty = not Atelier.piped(config, data) and (data.water.coop or 0) < recipe.water
		local hungry = coopWheat(data) < recipe.inputs.wheat
		if thirsty and data.can < 1 then
			return goal("fill")
		elseif hungry and field.carriedWheat == 0 then
			local nextStep = if field.stock > 0 then goal("take") else reap()
			nextStep.done, nextStep.total = nil, nil
			return nextStep
		end
		return goal("feed")
	end

	-- Réunir le prix d'un achat, puis l'acheter. Un seul but, sans aller-retour imposé : le joueur sait déjà cultiver et
	-- vendre, il s'organise. Ce qu'il a gagné se compte sans les achats précédents ; les graines achetées entre-temps peuvent
	-- laisser un petit reste à gagner. locked : quoi faire quand il ne manque plus que le niveau.
	local function purchase(key: string, buy: string, locked: () -> any): any
		local button = Progression.button(config, key)
		if data.money + 1e-9 >= button.price then
			return if Progression.buttonState(config, data, button) == "locked" then locked() else goal(buy)
		end
		local earned = data.earned
		for _, other in PURCHASES do
			if other ~= key and data.owned[other] then
				earned -= Progression.button(config, other).price
			end
		end
		local sold = earned + 1e-9 >= button.price
		return { goal = if sold then "topup" else "earn", save = { money = if sold then data.money else math.max(0, earned), price = button.price } }
	end

	if objective == "hoe" then
		return goal("hoe", field.tilled + field.planted)
	elseif objective == "plant" then
		return sow()
	elseif objective == "water" then
		if field.dry > 0 then
			return if data.can < 1 then goal("fill") else goal("water", field.watered)
		elseif field.planted == 0 then
			return sow()
		end
		return goal("plant", field.planted)
	elseif objective == "harvest" then
		return reap()
	elseif objective == "take" then
		return if field.stock > 0 then goal("take") else reap()
	elseif objective == "ride" then
		if field.carried > 0 then
			return goal("ride")
		end
		return if field.stock > 0 then goal("take") else reap()
	elseif objective == "seeds" then
		return goal("seeds")
	elseif objective == "upgrade" then
		local first = Tutoriel.FIRST_UPGRADE
		local price = Progression.branch(config, first.building, first.key).costs[1]
		if data.money + 1e-9 >= price then
			return goal("upgrade")
		end
		-- Il a tout dépensé en graines : une vente de plus suffit
		return { goal = "topup", save = { money = data.money, price = price } }
	elseif objective == "farmer" then
		return purchase("farmer", "buyfarmer", function()
			-- Encore un peu de blé pour le niveau du champ
			local nextStep = reap()
			nextStep.done, nextStep.total = nil, nil
			return nextStep
		end)
	elseif objective == "coop" then
		return purchase("coop", "buycoop", reap)
	elseif objective == "belt" then
		return purchase("beltCoop", "buybelt", function()
			return if fed(config, data) then goal("lay") else feed()
		end)
	elseif objective == "feed" then
		return feed()
	elseif objective == "egg" then
		if eggs(data) > 0 then
			return goal("egg")
		elseif fed(config, data) then
			return goal("hatch")
		end
		return feed()
	elseif objective == "vehicles" then
		return goal("vehicles")
	end
	if field.carried > 0 then
		return goal("sell")
	end
	return if field.stock > 0 then goal("take") else reap()
end

return Tutoriel
