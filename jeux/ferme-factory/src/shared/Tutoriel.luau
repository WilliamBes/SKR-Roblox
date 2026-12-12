-- Le tutoriel, jusqu'à la première vente de blé. Module pur : config = Config, data = sauvegarde.
-- data.tutorial = dernière étape atteinte (0 : pas commencé). Elle ne recule jamais.
local Caisses = require("./Caisses")
local Champ = require("./Champ")
local Travail = require("./Travail")

local Tutoriel = {}

-- Étapes de l'entonnoir, dans l'ordre. La première est l'arrivée, chaque autre un objectif réussi.
Tutoriel.STEPS = { "join", "hoe", "plant", "water", "harvest", "take", "sell" }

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
	field.carried = #data.carried
	field.wheat = field.stock
	for _, crate in data.carried do
		field.wheat += crate.n
	end
	return field
end

-- Indice de l'étape la plus avancée que l'état du jeu montre
local function reached(config: any, data: any, field: any): number
	local cells = config.Tutorial.cells
	local done = {
		true,
		field.tilled + field.planted >= cells,
		field.planted >= cells,
		field.watered >= cells or (field.planted >= cells and field.dry == 0),
		field.wheat >= cells or (field.wheat > 0 and field.planted == 0),
		field.carried > 0,
		data.sales >= 1,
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

-- Ce qu'il faut faire maintenant : { goal, done, total }, ou nil quand le tutoriel est fini.
-- goal : "hoe", "plant", "water", "fill", "harvest", "wait", "take", "sell" ou "seeds" (en acheter).
-- done et total : l'avancée de l'objectif, quand il se compte.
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
	-- Obtenir du blé : récolter ce qui est mûr, attendre ce qui pousse, sinon semer
	local function reap(): any
		if field.ripe > 0 then
			return goal("harvest", field.wheat)
		elseif field.planted > 0 then
			return goal("wait", field.wheat)
		end
		return sow()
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
	end
	if field.carried > 0 then
		return goal("sell")
	end
	return if field.stock > 0 then goal("take") else reap()
end

return Tutoriel
