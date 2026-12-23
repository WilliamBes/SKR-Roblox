-- Les transporteurs de chaque ferme : ils portent les caisses d'un bâtiment à l'autre selon les parts
-- réglées par le joueur. Comme pour les autres employés, le serveur ne pose qu'un repère avec le but,
-- le geste et la charge : chaque appareil dessine le personnage.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Progression = require(ReplicatedStorage.Shared.Progression)
local Transport = require(ReplicatedStorage.Shared.Transport)
local Modeles = script.Parent.Parent.Modeles
local Bloc = require(Modeles.Bloc)
local Portage = require(Modeles.Portage)
local FieldService = require(script.Parent.FieldService)
local PlotService = require(script.Parent.PlotService)
local Session = require(script.Parent.Session)

local PorterService = {}

local BUILDING = "barn"

-- Une étape : aller à spot, puis faire action pendant seconds en regardant vers face. event : ce qui
-- se passe à la fin de l'étape ("load" ou "drop").
type Step = { spot: { number }, face: { number }, action: string, seconds: number, speed: number, status: string?, event: string? }
type Porter = { anchor: Part, key: string, wait: number, steps: { Step }, at: { number }, event: string?, job: any }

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

local function length(from: { number }, path: { { number } }): number
	local total = 0
	for _, spot in path do
		total += math.sqrt((spot[1] - from[1]) ^ 2 + (spot[2] - from[2]) ^ 2)
		from = spot
	end
	return total
end

-- Les étapes d'un voyage : aller à la sortie, charger, porter jusqu'à l'entrée, déposer
local function plan(data: any, porter: Porter, job: any): { Step }
	local places = Config.Farm.porter
	local worker = Config.Workers.porter
	local take, drop = places.take[job.from], places.drop[job.to]
	local there = Transport.route(places.lane, porter.at, take)
	local back = Transport.route(places.lane, take, drop)
	local speed = math.max(worker.minSpeed, (length(porter.at, there) + length(take, back)) / worker.tripSeconds)
	speed *= Progression.staffSpeed(Config, data, BUILDING, "speed")

	local steps: { Step } = {}
	local function walk(path: { { number } }, face: { number }, event: string)
		for i, spot in path do
			local last = i == #path
			table.insert(steps, {
				spot = spot,
				face = if last then face else path[i + 1],
				action = if last then "take" else "idle",
				seconds = if last then worker.gesture else 0,
				speed = speed,
				event = if last then event else nil,
			})
		end
	end
	walk(there, Config.Farm.buildings[job.from].output, "load")
	walk(back, Config.Farm.buildings[job.to].input, "drop")
	return steps
end

local function start(farm: PlotService.Farm, porter: Porter, step: Step)
	local ground = PlotService.at(farm, step.spot, 0.3).Position
	local face = PlotService.at(farm, step.face, 0.3).Position
	local look = if (face - ground).Magnitude > 0.1 then CFrame.lookAt(ground, face) else CFrame.new(ground) * farm.cf.Rotation
	porter.wait += length(porter.at, { step.spot }) / step.speed + step.seconds
	porter.at = step.spot
	porter.event = step.event
	porter.anchor:SetAttribute("Speed", step.speed)
	porter.anchor:SetAttribute("Status", step.status or "")
	porter.anchor:SetAttribute("Action", step.action)
	porter.anchor:SetAttribute("Goal", look)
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
			local path = Transport.route(Config.Farm.porter.lane, porter.at, home)
			local moving = length(porter.at, path) > 0.1
			step = {
				spot = path[1],
				face = if moving and #path > 1 then path[2] else { path[1][1], path[1][2] - 10 },
				action = "idle",
				status = if full then "full" else nil,
				seconds = if #path > 1 then 0 else worker.rest,
				speed = worker.minSpeed,
			}
		end
	end
	start(farm, porter, step :: Step)
end

local function appear(farm: PlotService.Farm, number: number): Porter
	local home = Config.Farm.porter.homes[number]
	local anchor = Bloc.ghost(Bloc.part(folders[farm.index], Vector3.one, PlotService.at(farm, home, 0.3), Color3.new()))
	anchor.Name = "Porteur" .. number
	anchor.Transparency = 1
	anchor:SetAttribute("Owner", (farm.owner :: Player).UserId)
	anchor:SetAttribute("Kind", "porter")
	anchor:SetAttribute("Goal", anchor.CFrame)
	anchor:SetAttribute("Action", "idle")
	anchor:SetAttribute("Status", "")
	anchor:SetAttribute("Load", "")
	anchor:SetAttribute("Cart", 1)
	anchor:AddTag("Fermier")
	return { anchor = anchor, key = "p" .. number, wait = number * 0.7, steps = {}, at = home, event = nil, job = nil }
end

-- Autant de porteurs que le joueur en a engagé, avec leur charrette
local function refresh(farm: PlotService.Farm, data: any)
	local list = porters[farm.index]
	local wanted = 0
	if data and data.owned.porter and data.owned[BUILDING] then
		wanted = Progression.value(Config, data, BUILDING, "porters")
	end
	while #list > wanted do
		(table.remove(list) :: Porter).anchor:Destroy()
	end
	while #list < wanted do
		table.insert(list, appear(farm, #list + 1))
	end
	for _, porter in list do
		porter.anchor:SetAttribute("Cart", Progression.value(Config, data, BUILDING, "cart"))
	end
end

function PorterService.init()
	Portage.templates(ReplicatedStorage)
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
