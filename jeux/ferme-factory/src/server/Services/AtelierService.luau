-- Les bâtiments qui transforment (le poulailler pour l'instant) : zones de chargement et de
-- déchargement sur chaque ferme, production et caisses à la sortie.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Atelier = require(ReplicatedStorage.Shared.Atelier)
local Caisses = require(ReplicatedStorage.Shared.Caisses)
local Config = require(ReplicatedStorage.Shared.Config)
local Progression = require(ReplicatedStorage.Shared.Progression)
local Travail = require(ReplicatedStorage.Shared.Travail)
local Modeles = script.Parent.Parent.Modeles
local Bloc = require(Modeles.Bloc)
local Caisse = require(Modeles.Caisse)
local Marquage = require(Modeles.Marquage)
local CarryService = require(script.Parent.CarryService)
local PlotService = require(script.Parent.PlotService)
local Session = require(script.Parent.Session)

local AtelierService = {}

local BUILDINGS = { "coop" } -- le moulin et la boulangerie viendront s'ajouter ici
local TICK = 0.5

type Site = {
	folder: Folder,
	input: Part,
	output: Part,
	take: ProximityPrompt,
	crates: { [number]: { key: string, model: Model } },
}

local sites: { [number]: { [string]: Site } } = {}
local random = Random.new()

local function chance(): number
	return random:NextNumber()
end

-- Compteurs des deux zones, pile d'œufs et texte de l'invite à la sortie
local function show(site: Site, data: any, building: string)
	local recipe = Config.Recipes[building]
	local stock = Travail.stock(data, building)
	local list = Caisses.list(stock, Config.ItemOrder, Progression.crateSize(Config, data, building), Config.ShownCrates)
	Caisse.pile(site.folder, site.crates, list, site.output, Config.ShownCrates)
	local input = data.input[building] or {}
	local lines = {}
	for item in recipe.inputs do
		table.insert(lines, Config.Items[item].icon .. " " .. Caisses.count(input, item) .. " / " .. Progression.value(Config, data, building, "input"))
	end
	table.sort(lines)
	if recipe.water > 0 and not Atelier.freeWater(Config, data) then
		table.insert(lines, "💧 " .. math.floor(data.water[building] or 0))
	end
	site.input:SetAttribute("SignValue", table.concat(lines, "  "))
	site.output:SetAttribute("SignValue", math.floor(Caisses.count(stock)) .. " / " .. Progression.value(Config, data, building, "output"))
	local top = data.carried[#data.carried]
	local putBack = #data.carried >= Progression.carrySlots(Config, data) and top.item == recipe.output
	site.take:SetAttribute("TextKey", if putBack then "prompt_putback" else "prompt_take")
end

local function build(farm: PlotService.Farm, building: string): Site
	local folder = Bloc.folder(farm.folder, "Atelier_" .. building)
	local spots = Config.Farm.buildings[building]
	local item = Config.Recipes[building].output
	local size = Config.Farm.zone
	local input, feed = Marquage.zone(folder, PlotService.at(farm, spots.input), size, "sign_" .. building .. "_in", Config.BuildingIcons[building], "prompt_feed")
	local output, take = Marquage.zone(folder, PlotService.at(farm, spots.output), size, "sign_" .. building .. "_out", Config.Items[item].icon, "prompt_take")
	local site: Site = { folder = folder, input = input, output = output, take = take, crates = {} }

	-- La sauvegarde du joueur s'il est chez lui, devant l'invite
	local function owner(player: Player, pad: Part): any
		if farm.owner ~= player or not Session.near(player, pad.Position, Config.PromptReach) then
			return nil
		end
		return Session.data(player)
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
		show(site, data, building)
		CarryService.show(player)
		Session.changed(player)
	end)

	take.Triggered:Connect(function(player)
		local data = owner(player, output)
		if not data then
			return
		end
		if #data.carried >= Progression.carrySlots(Config, data) then
			if not Travail.putBack(Config, data, building, item) then
				Session.hint(player, "hint_handsFull")
				return
			end
		elseif not Travail.takeCrate(Config, data, building) then
			Session.hint(player, "hint_noEgg")
			return
		end
		show(site, data, building)
		CarryService.show(player)
		Session.changed(player)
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
