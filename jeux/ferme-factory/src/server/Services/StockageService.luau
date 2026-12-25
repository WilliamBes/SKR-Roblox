-- Le stockage de chaque ferme : une zone pour ranger les caisses portées, une pour les reprendre, et la
-- pile de ce qui est rangé.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Progression = require(ReplicatedStorage.Shared.Progression)
local Transport = require(ReplicatedStorage.Shared.Transport)
local Modeles = script.Parent.Parent.Modeles

local Bloc = require(Modeles.Bloc)
local Marquage = require(Modeles.Marquage)
local Rayonnage = require(Modeles.Rayonnage)
local Appui = require(script.Parent.Appui)
local CarryService = require(script.Parent.CarryService)
local PlotService = require(script.Parent.PlotService)
local Session = require(script.Parent.Session)

local StockageService = {}

local BUILDING = "barn"
local TICK = 0.5

type Site = {
	folder: Folder,
	input: Part,
	store: Rayonnage.Rayonnage,
}

local sites: { [number]: Site } = {}

-- Compteurs des deux zones et pile des caisses rangées
local function show(site: Site, data: any)
	Rayonnage.show(site.store, data, data.barn)
	local capacity = Progression.value(Config, data, BUILDING, "capacity")
	site.input:SetAttribute("SignValue", #data.barn .. " / " .. capacity)
	-- Chaque produit que la ferme sait faire, même quand il n'y en a pas de rangé
	local held = {}
	for _, item in Config.ItemOrder do
		local n = math.floor(Transport.count(data, BUILDING, item))
		if n >= 1 or Transport.produced(Config, data, item) then
			table.insert(held, { icon = Config.Items[item].icon, n = n, text = tostring(n), rarities = Transport.rarities(data, item) })
		end
	end
	Rayonnage.count(site.store, held, #data.barn, capacity)
	local offer = Transport.offer(Config, data)
	site.store.prompt:SetAttribute("TextKey", "prompt_" .. offer)
	Appui.proposer(site.store.prompt, if #data.carried > 0 and offer ~= "store" then "prompt_store" else nil)
end

local function build(farm: PlotService.Farm): Site
	local folder = Bloc.folder(farm.folder, "Stockage")
	local spots = Config.Farm.buildings[BUILDING]
	local input, putDown = Marquage.zone(folder, PlotService.at(farm, spots.input), Config.Farm.zone, "sign_barn_in", "prompt_store")
	local store = Rayonnage.zone(folder, PlotService.outputCFrame(farm, BUILDING), BUILDING, "sign_barn_out")
	local site: Site = { folder = folder, input = input, store = store }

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

	-- Range ce que porte le joueur, depuis l'une ou l'autre zone
	local function put(player: Player, pad: Part)
		local data = owner(player, pad)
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
	end
	putDown.Triggered:Connect(function(player)
		put(player, input)
	end)

	Appui.ecouter(store.prompt, function(player)
		local data = owner(player, store.pad)
		if not data then
			return
		elseif Transport.offer(Config, data) == "store" then
			put(player, store.pad)
			return
		end
		local wanted, slot = Rayonnage.nearest(store, player)
		local taken, why = Transport.takeAll(Config, data, wanted)
		if why then
			Session.hint(player, if why == "hands" then "hint_handsFull" else "hint_barnEmpty")
			return
		elseif taken > 0 then
			Rayonnage.free(store, slot)
		end
		done(player, data)
	end, function(player)
		put(player, store.pad)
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
