-- Le stockage de chaque ferme : une zone pour ranger les caisses portées, une pour les reprendre, et la
-- pile de ce qui est rangé.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Progression = require(ReplicatedStorage.Shared.Progression)
local Transport = require(ReplicatedStorage.Shared.Transport)
local Modeles = script.Parent.Parent.Modeles
local Bloc = require(Modeles.Bloc)
local Caisse = require(Modeles.Caisse)
local Marquage = require(Modeles.Marquage)
local CarryService = require(script.Parent.CarryService)
local PlotService = require(script.Parent.PlotService)
local Session = require(script.Parent.Session)

local StockageService = {}

local BUILDING = "barn"
local TICK = 0.5

type Site = {
	folder: Folder,
	input: Part,
	output: Part,
	crates: { [number]: { key: string, model: Model } },
}

local sites: { [number]: Site } = {}

-- Compteurs des deux zones et pile des caisses rangées
local function show(site: Site, data: any)
	Caisse.pile(site.folder, site.crates, data.barn, site.output, Config.ShownCrates)
	local capacity = Progression.value(Config, data, BUILDING, "capacity")
	site.input:SetAttribute("SignValue", #data.barn .. " / " .. capacity)
	local held = {}
	for _, item in Config.ItemOrder do
		local n = Transport.count(data, BUILDING, item)
		if n >= 1 then
			table.insert(held, Config.Items[item].icon .. " " .. math.floor(n))
		end
	end
	site.output:SetAttribute("SignValue", table.concat(held, "  "))
end

local function build(farm: PlotService.Farm): Site
	local folder = Bloc.folder(farm.folder, "Stockage")
	local spots = Config.Farm.buildings[BUILDING]
	local size = Config.Farm.zone
	local icon = Config.BuildingIcons[BUILDING]
	local input, store = Marquage.zone(folder, PlotService.at(farm, spots.input), size, "sign_barn_in", icon, "prompt_store")
	local output, take = Marquage.zone(folder, PlotService.at(farm, spots.output), size, "sign_barn_out", icon, "prompt_take")
	local site: Site = { folder = folder, input = input, output = output, crates = {} }

	-- La sauvegarde du joueur s'il est chez lui, devant l'invite
	local function owner(player: Player, pad: Part): any
		if farm.owner ~= player or not Session.near(player, pad.Position, Config.PromptReach) then
			return nil
		end
		return Session.data(player)
	end
	local function done(player: Player, data: any)
		show(site, data)
		CarryService.show(player)
		Session.changed(player)
	end

	store.Triggered:Connect(function(player)
		local data = owner(player, input)
		if not data then
			return
		end
		if #data.carried == 0 then
			Session.hint(player, "hint_nothingToStore")
		elseif Transport.store(Config, data) == 0 then
			Session.hint(player, "hint_barnFull")
		else
			done(player, data)
		end
	end)

	take.Triggered:Connect(function(player)
		local data = owner(player, output)
		if not data then
			return
		end
		local crate, why = Transport.take(Config, data)
		if not crate then
			Session.hint(player, if why == "hands" then "hint_handsFull" else "hint_barnEmpty")
			return
		end
		done(player, data)
	end)
	return site
end

local function refresh(farm: PlotService.Farm, data: any)
	local owned = data ~= nil and data.owned[BUILDING] == true
	local site = sites[farm.index]
	if owned and not site then
		site = build(farm)
		sites[farm.index] = site
	elseif not owned and site then
		site.folder:Destroy()
		sites[farm.index] = nil
	end
	if owned then
		show(sites[farm.index], data)
	end
end

function StockageService.init()
	PlotService.onRefresh(refresh)
	Session.onTick(TICK, function()
		for player, data in Session.all() do
			local farm = PlotService.get(player)
			local site = farm and sites[farm.index]
			if site then
				show(site, data)
			end
		end
	end)
end

return StockageService
