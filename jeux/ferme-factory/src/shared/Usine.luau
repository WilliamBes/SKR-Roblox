-- L'usine vue d'ensemble : l'état de chaque bâtiment, ce qui freine le tout, et ce que chacun produit par minute. Le panneau
-- d'affichage et les voyants s'en servent (voir server/Services/UsineService). Module pur : config = Config, data = sauvegarde.
local Atelier = require("./Atelier")
local Caisses = require("./Caisses")
local Progression = require("./Progression")
local Semences = require("./Semences")

local Usine = {}

-- state : "run" (il tourne), "wait" (il manque lack) ou "full" (plus de place à la sortie).
-- lack : un article, "water" ou "seed"
export type Arret = { state: string, lack: string? }
-- key : le texte ; args : les clés de ce qu'on y écrit
export type Conseil = { key: string, args: { string } }

local RUN: Arret = { state = "run" }

-- Le panneau et les voyants arrivent avec les premières automatisations : le fermier et un premier tapis
function Usine.ouverte(config: any, data: any): boolean
	if not data.owned.farmer then
		return false
	end
	for _, key in config.BeltOrder do
		if data.owned[key] then
			return true
		end
	end
	return false
end

-- Les bâtiments du joueur, dans l'ordre du panneau
function Usine.batiments(config: any, data: any): { string }
	local list = {}
	for _, key in config.Factory.order do
		if data.owned[key] then
			table.insert(list, key)
		end
	end
	return list
end

-- Ce qui arrête un bâtiment en ce moment. fermier : ce qui bloque le fermier, tel que le dit Travail.farmerTask
function Usine.arret(config: any, data: any, building: string, fermier: string?): Arret
	if building == "field" then
		if fermier == "full" then
			return { state = "full" }
		elseif fermier == "noSeed" then
			return { state = "wait", lack = "seed" }
		elseif fermier == "noWater" then
			return { state = "wait", lack = "water" }
		end
		return RUN
	elseif building == "barn" then
		return if #data.barn >= Progression.value(config, data, "barn", "capacity") then { state = "full" } else RUN
	end
	-- Plein d'abord : lui apporter quelque chose n'y changerait rien
	if Progression.outputFree(config, data, building) < 1 then
		return { state = "full" }
	end
	local recipe, input = config.Recipes[building], data.input[building] or {}
	for _, item in config.ItemOrder do
		if recipe.inputs[item] and Caisses.count(input, item) < recipe.inputs[item] then
			return { state = "wait", lack = item }
		end
	end
	if (data.water[building] or 0) < recipe.water and not Atelier.piped(config, data) then
		return { state = "wait", lack = "water" }
	end
	return RUN
end

-- Ce bouton d'achat est-il sous les yeux du joueur, prêt ou verrouillé par un niveau ?
local function visible(config: any, data: any, key: string?): boolean
	local button = if key then Progression.button(config, key) else nil
	if not button or config.Soon.buttons[key] then
		return false
	end
	local state = Progression.buttonState(config, data, button)
	return state == "ready" or state == "locked"
end

local function premier(config: any, data: any, keys: { string }): string?
	for _, key in keys do
		if visible(config, data, key) then
			return key
		end
	end
	return nil
end

-- Le tapis qui va d'un bâtiment à l'autre, s'il existe
local function tapis(config: any, from: string, to: string): string?
	for _, key in config.BeltOrder do
		if config.Belts[key].from == from and config.Belts[key].to == to then
			return key
		end
	end
	return nil
end

local function nom(key: string): string
	return "name_" .. key
end

local function plante(config: any, data: any, crop: string): boolean
	for p = 1, Progression.value(config, data, "field", "plots") do
		if Semences.crop(config, data, p) == crop then
			return true
		end
	end
	return false
end

-- Remonte d'un bâtiment arrêté jusqu'à la vraie cause, et dit quoi faire
local function remonter(config: any, data: any, arrets: { [string]: Arret }, building: string): Conseil
	local arret = arrets[building]
	if arret.state == "full" then
		local buy = premier(config, data, if building == "barn" then { "stall", "courier" } else { "barn", "porter" })
		if buy then
			return { key = "factory_fullBuy", args = { nom(building), nom(buy) } }
		end
		return { key = if building == "barn" then "factory_sell" else "factory_empty", args = { nom(building) } }
	end
	local lack = arret.lack :: string
	if building == "field" then
		return { key = if lack == "seed" then "factory_seeds" else "factory_bucket", args = {} }
	end
	local keeper = config.Keepers[building]
	if lack == "water" then
		if visible(config, data, keeper) then
			return { key = "factory_buy", args = { nom(building), "factory_water", nom(keeper) } }
		end
		return { key = "factory_bring", args = { nom(building), "factory_water" } }
	end

	local item, source = "item_" .. lack, Atelier.maker(config, lack) :: string
	if not data.owned[source] then
		if visible(config, data, source) then
			return { key = "factory_buy", args = { nom(building), item, nom(source) } }
		end
		return { key = "factory_bring", args = { nom(building), item } }
	end
	-- Il y en a à la sortie : c'est le transport qui manque
	if Caisses.count(data.output[source] or {}, lack) >= config.Factory.stock then
		local belt = tapis(config, source, building)
		local buy = premier(config, data, { belt or "", keeper })
		if buy then
			return { key = "factory_buy", args = { nom(building), item, nom(buy) } }
		end
		return { key = "factory_bring", args = { nom(building), item } }
	end
	if source == "field" and not plante(config, data, lack) then
		return { key = "factory_plant", args = { nom(building), item } }
	end
	-- Il n'y en a pas assez : sa source est arrêtée, ou trop petite. Les recettes ne tournent jamais en rond
	local before = arrets[source]
	if before and before.state == "wait" then
		return remonter(config, data, arrets, source)
	end
	-- Plus rien à améliorer chez elle : le joueur peut encore en apporter lui-même
	local bought, total = Progression.count(config, data, source)
	if bought >= total then
		return { key = "factory_bring", args = { nom(building), item } }
	end
	return { key = "factory_more", args = { nom(building), item, nom(source) } }
end

-- Ce qui freine le plus l'usine et quoi faire. arrets : l'état de chaque bâtiment du joueur. On part du produit le plus cher.
-- Quand tout tourne : le prochain achat qui l'agrandit.
function Usine.conseil(config: any, data: any, arrets: { [string]: Arret }): Conseil
	-- Une grange pleine finit par arrêter tout le reste
	for _, key in { "barn", table.unpack(config.Factory.chain) } do
		if arrets[key] and arrets[key].state ~= "run" then
			return remonter(config, data, arrets, key)
		end
	end
	for _, button in config.Buttons do
		if visible(config, data, button.key) then
			return { key = "factory_next", args = { nom(button.key) } }
		end
	end
	return { key = "factory_ok", args = {} }
end

-- Ce que chaque bâtiment produit par minute, sur les dernières secondes. releves : du plus ancien au plus récent,
-- { at = seconde, made = copie de data.made } ; celui de maintenant s'y ajoute et les trop vieux s'en vont.
-- Renvoie nil tant qu'il n'y a pas assez de recul.
function Usine.cadence(config: any, releves: { any }, made: { [string]: number }, now: number): { [string]: number }?
	table.insert(releves, { at = now, made = table.clone(made) })
	while #releves > 2 and releves[2].at <= now - config.Factory.window do
		table.remove(releves, 1)
	end
	local first = releves[1]
	local elapsed = now - first.at
	if elapsed < config.Factory.least then
		return nil
	end
	local rates = {}
	for key, total in made do
		rates[key] = math.max(0, math.floor((total - (first.made[key] or 0)) * 60 / elapsed + 0.5))
	end
	return rates
end

return Usine
