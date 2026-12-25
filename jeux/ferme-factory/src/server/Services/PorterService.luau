-- Les transporteurs de chaque ferme : ils portent les caisses d'un bâtiment à l'autre selon les parts
-- réglées par le joueur. Comme pour les autres employés, le serveur ne pose qu'un repère avec le but,
-- le geste et la charge : chaque appareil dessine le personnage.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Progression = require(ReplicatedStorage.Shared.Progression)
local Trajets = require(ReplicatedStorage.Shared.Trajets)
local Transport = require(ReplicatedStorage.Shared.Transport)
local Modeles = script.Parent.Parent.Modeles
local Bloc = require(Modeles.Bloc)
local Deplacement = require(script.Parent.Deplacement)
local FieldService = require(script.Parent.FieldService)
local PlotService = require(script.Parent.PlotService)
local Session = require(script.Parent.Session)

local PorterService = {}

local BUILDING = "barn"

-- Une étape : aller à spot par les chemins, puis faire action pendant seconds en regardant vers face. event : ce qui
-- se passe à la fin de l'étape ("load" ou "drop").
type Step = { spot: { number }, face: { number }, action: string, seconds: number, speed: number, status: string?, event: string? }
-- post : où il est, ou va, travailler
type Porter = { anchor: Part, key: string, wait: number, steps: { Step }, at: { number }, event: string?, job: any, post: Transport.Poste? }

local porters: { [number]: { Porter } } = {}
local folders: { [number]: Folder } = {}
local sent: { [Player]: any } = {} -- sent[joueur][source][destination] : objets partis, pour les parts

local function counts(player: Player): any
	local entry = sent[player]
	if not entry then
		entry = {}
		sent[player] = entry
	end
	return entry
end

-- Les étapes d'un voyage : aller à la sortie, charger, porter jusqu'à l'entrée, déposer
local function plan(data: any, porter: Porter, job: any): { Step }
	local places = Config.Farm.porter
	local worker = Config.Workers.porter
	local take, drop = places.take[job.from], places.drop[job.to]
	local paved = Progression.lanePaved(Config, data)
	local length = Trajets.longueur(Config, Trajets.marche(Config, paved, porter.at, take)) + Trajets.longueur(Config, Trajets.marche(Config, paved, take, drop))
	local speed = math.max(worker.minSpeed, length / worker.tripSeconds) * Progression.staffSpeed(Config, data, BUILDING, "speed")
	return {
		{ spot = take, face = Config.Farm.buildings[job.from].output, action = "take", seconds = worker.gesture, speed = speed, event = "load" },
		{ spot = drop, face = Config.Farm.buildings[job.to].input, action = "take", seconds = worker.gesture, speed = speed, event = "drop" },
	}
end

-- Le met en route, une fois libre l'endroit où il va : en attendant son tour, il reste où il est
local function start(farm: PlotService.Farm, data: any, porter: Porter, step: Step)
	local paved = Progression.lanePaved(Config, data)
	local others: { Transport.Poste } = {}
	for _, other in porters[farm.index] do
		if other ~= porter and other.post then
			table.insert(others, other.post)
		end
	end
	local arrival = os.clock() + Trajets.longueur(Config, Trajets.marche(Config, paved, porter.at, step.spot)) / step.speed
	local late = Transport.patience(others, step.spot, arrival, step.seconds)
	if late > 0 then
		table.insert(porter.steps, 1, step)
		porter.anchor:SetAttribute("Action", "idle")
		porter.wait += late
		if porter.post then
			porter.post.to = os.clock() + late
		end
		return
	end
	porter.anchor:SetAttribute("Status", step.status or "")
	porter.anchor:SetAttribute("Action", step.action)
	porter.wait += Deplacement.marcher(farm, porter.anchor, paved, porter.at, step.spot, step.speed, step.face) + step.seconds
	porter.at = step.spot
	porter.event = step.event
	porter.post = { spot = step.spot, from = arrival, to = arrival + step.seconds }
end

local function showLoad(porter: Porter, crates: { any })
	local names = {}
	for _, crate in crates do
		table.insert(names, crate.item .. "." .. crate.rarity .. "." .. math.floor(crate.n) .. "." .. crate.cap)
	end
	porter.anchor:SetAttribute("Load", table.concat(names, ","))
end

-- La sortie où il a pris montre ce qui reste
local function refreshSource(player: Player, from: string)
	if from == "field" then
		FieldService.refreshOutput(player)
	end
end

local function advance(player: Player, data: any, farm: PlotService.Farm, porter: Porter)
	if porter.event == "load" then
		local trips = Progression.value(Config, data, BUILDING, "cart")
		local crates = Transport.load(Config, data, porter.key, porter.job, trips, counts(player))
		if #crates > 0 then
			showLoad(porter, crates)
			refreshSource(player, porter.job.from)
			Session.changed(player)
		else
			porter.steps = {} -- plus rien à prendre : il cherche autre chose
		end
	elseif porter.event == "drop" then
		Transport.unload(Config, data, porter.key)
		showLoad(porter, {})
		refreshSource(player, porter.job.from)
		Session.changed(player)
	end
	porter.event = nil

	local step = table.remove(porter.steps, 1)
	if not step then
		local job, full = Transport.choose(Config, data, counts(player))
		if job then
			porter.job = job
			porter.steps = plan(data, porter, job)
			step = table.remove(porter.steps, 1)
		else
			-- Rien à porter : il attend devant le stockage
			local worker = Config.Workers.porter
			local home = Config.Farm.porter.homes[tonumber(string.sub(porter.key, 2))]
			step = { spot = home, face = { home[1], home[2] - 10 }, action = "idle", status = if full then "full" else nil, seconds = worker.rest, speed = worker.minSpeed * 2 }
		end
	end
	start(farm, data, porter, step :: Step)
end

local function appear(farm: PlotService.Farm, number: number): Porter
	local home = Config.Farm.porter.homes[number]
	local place = Deplacement.but(farm, home, { home[1], home[2] - 10 }, true)
	local anchor = Bloc.ghost(Bloc.part(folders[farm.index], Vector3.one, place, Color3.new()))
	anchor.Name = "Porteur" .. number
	anchor.Transparency = 1
	anchor:SetAttribute("Owner", (farm.owner :: Player).UserId)
	anchor:SetAttribute("Kind", "porter")
	anchor:SetAttribute("Trajet", "")
	anchor:SetAttribute("Goal", place)
	anchor:SetAttribute("Action", "idle")
	anchor:SetAttribute("Status", "")
	anchor:SetAttribute("Load", "")
	anchor:SetAttribute("Cart", 1)
	anchor:AddTag("Fermier")
	return { anchor = anchor, key = "p" .. number, wait = number * 0.7, steps = {}, at = home, event = nil, job = nil, post = nil }
end

-- Autant de porteurs que le joueur en a engagé, avec leur charrette
local function refresh(farm: PlotService.Farm, data: any)
	local list = porters[farm.index]
	local wanted = 0
	if data and data.owned.porter and data.owned[BUILDING] then
		wanted = Progression.value(Config, data, BUILDING, "porters")
	end
	while #list > wanted do
		local porter = table.remove(list) :: Porter
		porter.anchor:Destroy()
		-- Un porteur de moins en service rend sa charge
		local load = data and data.hauling[porter.key]
		if load then
			Transport.recover(data, porter.key)
			refreshSource(farm.owner :: Player, load.from)
		end
	end
	while #list < wanted do
		table.insert(list, appear(farm, #list + 1))
	end
	for _, porter in list do
		porter.anchor:SetAttribute("Cart", Progression.value(Config, data, BUILDING, "cart"))
	end
end

function PorterService.init()
	for _, farm in PlotService.farms() do
		porters[farm.index] = {}
		folders[farm.index] = farm.folder:FindFirstChild("Employes") :: Folder
	end
	PlotService.onRefresh(refresh)
	Session.onJoin(function(player, data)
		-- Ce que les porteurs avaient sur le dos à la dernière partie
		Transport.recover(data)
		FieldService.refreshOutput(player)
	end)
	Session.onLeave(function(player)
		sent[player] = nil
	end)
	Session.onReset(function(player)
		sent[player] = nil
	end)
	Session.onAction("flow", function(player, data, source, dest, value)
		if data.owned.porter and Transport.setShare(Config, data, source, dest, value) then
			sent[player] = nil -- les parts repartent de zéro
			Session.changed(player)
		end
	end)
	Session.onAction("flowEven", function(player, data)
		if data.owned.porter then
			Transport.even(Config, data)
			sent[player] = nil
			Session.changed(player)
		end
	end)
	-- Les voyants « plein » du menu
	Session.onState(function(_player, data, state)
		local full = {}
		for _, source in Config.FlowOrder do
			for _, dest in Transport.destinations(Config, data, source) do
				full[source .. "_" .. dest] = Transport.full(Config, data, dest, Config.Flows[source].item)
			end
		end
		state.flowFull = full
	end)
	Session.onTick(0.1, function(elapsed)
		for player, data in Session.all() do
			local farm = PlotService.get(player)
			if farm then
				for _, porter in porters[farm.index] do
					porter.wait -= elapsed
					if porter.wait <= 0 then
						advance(player, data, farm, porter)
					end
					porter.wait = math.max(porter.wait, -0.2)
				end
			end
		end
	end)
end

return PorterService
