-- Les bâtiments qui transforment (poulailler, moulin, boulangerie) : zones de chargement et de
-- déchargement sur chaque ferme, production et caisses à la sortie.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Atelier = require(ReplicatedStorage.Shared.Atelier)
local Caisses = require(ReplicatedStorage.Shared.Caisses)
local Config = require(ReplicatedStorage.Shared.Config)
local Progression = require(ReplicatedStorage.Shared.Progression)
local Travail = require(ReplicatedStorage.Shared.Travail)
local Modeles = script.Parent.Parent.Modeles
local Bloc = require(Modeles.Bloc)
local Marquage = require(Modeles.Marquage)
local Rayonnage = require(Modeles.Rayonnage)
local Appui = require(script.Parent.Appui)
local CarryService = require(script.Parent.CarryService)
local PlotService = require(script.Parent.PlotService)
local Session = require(script.Parent.Session)

local AtelierService = {}

local BUILDINGS = { "coop", "mill", "bakery", "dairy", "pastry" }
local TICK = 0.5

type Site = {
	folder: Folder,
	input: Part,
	store: Rayonnage.Rayonnage,
}

local sites: { [number]: { [string]: Site } } = {}
local random = Random.new()

local function chance(): number
	return random:NextNumber()
end

-- Compteurs des deux zones, caisses et texte de l'invite à la sortie
local function show(site: Site, data: any, building: string)
	local recipe = Config.Recipes[building]
	local stock = Travail.stock(data, building)
	Rayonnage.show(site.store, data, Caisses.list(stock, Config.ItemOrder, Progression.crateSize(Config, data, building), Rayonnage.room(site.store, data)))
	-- Tout ce que la recette demande, même quand il n'y en a pas
	local input = data.input[building] or {}
	local asked: { any } = {}
	for _, item in Config.ItemOrder do
		if recipe.inputs[item] then
			local count = math.floor(Caisses.count(input, item))
			table.insert(asked, { icon = Config.Items[item].icon, n = count, text = count .. " / " .. Progression.value(Config, data, building, "input"), rarities = Caisses.rarities(input, item) })
		end
	end
	if recipe.water > 0 then
		-- Avec les tuyaux, la douche dit que l'eau arrive toute seule du réservoir
		local water = math.floor(data.water[building] or 0)
		table.insert(asked, { icon = if Atelier.piped(Config, data) then "🚿" else "💧", n = water, text = water .. " / " .. Config.BuildingWater })
	end
	Bloc.signItems(site.input, asked)
	local made = { icon = Config.Items[recipe.output].icon, n = 1, text = tostring(math.floor(Caisses.count(stock))), rarities = Caisses.rarities(stock, recipe.output) }
	Rayonnage.count(site.store, { made }, Caisses.crates(stock, Progression.crateSize(Config, data, building)), Progression.value(Config, data, building, "output"))
	site.store.prompt:SetAttribute("TextKey", "prompt_" .. Travail.offer(Config, data, building, recipe.output))
	Appui.proposer(site.store.prompt, if Travail.returnable(Config, data, building, recipe.output) then "prompt_putback" else nil)
end

local function build(farm: PlotService.Farm, building: string): Site
	local folder = Bloc.folder(farm.folder, "Atelier_" .. building)
	local spots = Config.Farm.buildings[building]
	local item = Config.Recipes[building].output
	-- On nourrit les poules, mais on remplit un moulin
	local press = if building == "coop" then "prompt_feed" else "prompt_feed_" .. building
	local input, feed = Marquage.zone(folder, PlotService.at(farm, spots.input), Config.Farm.zone, "sign_" .. building .. "_in", press)
	local store = Rayonnage.zone(folder, PlotService.outputCFrame(farm, building), building, "sign_" .. building .. "_out")
	local site: Site = { folder = folder, input = input, store = store }

	-- La sauvegarde du joueur s'il est chez lui, devant l'invite
	local function owner(player: Player, pad: Part): any
		if farm.owner ~= player or not Session.near(player, pad.Position, Config.PromptReach) then
			return nil
		end
		return Session.data(player)
	end
	local function done(player: Player, data: any)
		show(site, data, building)
		CarryService.show(player)
		Session.changed(player)
	end

	feed.Triggered:Connect(function(player)
		local data = owner(player, input)
		if not data then
			return
		end
		local items, water = Atelier.feed(Config, data, building)
		if items == 0 and water == 0 then
			Session.hint(player, "hint_nothingToFeed")
			return
		end
		Session.notify(player, "msg_fed", { items, water }, "good")
		done(player, data)
	end)

	Appui.ecouter(store.prompt, function(player)
		local data = owner(player, store.pad)
		if not data then
			return
		end
		local wanted, slot = Rayonnage.nearest(store, player)
		local did, why = Travail.answer(Config, data, building, item, wanted)
		if not did then
			Session.hint(player, if why == "hands" then "hint_handsFull" elseif why == "full" then "hint_storageFull" elseif building == "coop" then "hint_noEgg" else "hint_noProduct")
			return
		elseif did == "take" then
			Rayonnage.free(store, slot)
		end
		done(player, data)
	end, function(player)
		local data = owner(player, store.pad)
		if not data then
			return
		elseif Travail.putAll(Config, data, building, item) then
			done(player, data)
		else
			Session.hint(player, "hint_storageFull")
		end
	end)
	return site
end

local function refresh(farm: PlotService.Farm, data: any)
	for _, building in BUILDINGS do
		local owned = data ~= nil and data.owned[building] == true
		local site = sites[farm.index][building]
		if owned and not site then
			site = build(farm, building)
			sites[farm.index][building] = site
		elseif not owned and site then
			site.folder:Destroy()
			sites[farm.index][building] = nil
		end
		if owned then
			show(sites[farm.index][building], data, building)
		end
	end
end

function AtelierService.init()
	for _, farm in PlotService.farms() do
		sites[farm.index] = {}
	end
	PlotService.onRefresh(refresh)
	CarryService.onShow(function(player)
		local farm = PlotService.get(player)
		local data = Session.data(player)
		if farm and data then
			for building, site in sites[farm.index] do
				show(site, data, building)
			end
		end
	end)
	Session.onTick(TICK, function(seconds)
		for player, data in Session.all() do
			local farm = PlotService.get(player)
			if farm then
				for building, site in sites[farm.index] do
					if Atelier.step(Config, data, building, seconds, chance) > 0 then
						Session.changed(player)
					end
					show(site, data, building)
				end
			end
		end
	end)
end

return AtelierService
