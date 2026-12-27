-- Les employés des bâtiments qui transforment (éleveur, artisan, boulanger, vacher) : chacun va chercher ce qui manque au
-- sien, le dépose, puis ramasse ce qui est prêt. Comme pour le fermier, le serveur ne pose qu'un repère avec le but
-- et le geste : chaque appareil dessine le personnage.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Atelier = require(ReplicatedStorage.Shared.Atelier)
local Config = require(ReplicatedStorage.Shared.Config)
local Progression = require(ReplicatedStorage.Shared.Progression)
local Trajets = require(ReplicatedStorage.Shared.Trajets)
local Modeles = script.Parent.Parent.Modeles
local Bloc = require(Modeles.Bloc)
local Deplacement = require(script.Parent.Deplacement)
local FieldService = require(script.Parent.FieldService)
local PlotService = require(script.Parent.PlotService)
local Session = require(script.Parent.Session)
local StatsService = require(script.Parent.StatsService)

local KeeperService = {}

local GESTURES = { wheat = "plant", corn = "plant", water = "water" } -- geste en rapportant sa charge ; sinon il la pose

-- Une étape : aller à spot par les chemins, puis faire action pendant seconds en regardant vers face
type Step = { spot: { number }, face: { number }, action: string, seconds: number, speed: number, status: string?, errand: string? }
type Keeper = { building: string, anchor: Part, wait: number, steps: { Step }, at: { number }, delivering: string? }

local keepers: { [number]: { [string]: Keeper } } = {}
local folders: { [number]: Folder } = {}

-- Les étapes d'une course : aller prendre, rapporter au bâtiment, puis ramasser ce qui est prêt
local function plan(data: any, keeper: Keeper, errand: string): { Step }
	local building = keeper.building
	local spots = Config.Farm.staff[building]
	local source = spots.from[errand]
	local worker = Config.Workers[Config.Keepers[building]]
	local paved = Progression.lanePaved(Config, data)
	-- Allure qui fait tenir l'aller-retour dans la durée prévue
	local length = Trajets.longueur(Config, Trajets.marche(Config, paved, keeper.at, source)) + Trajets.longueur(Config, Trajets.marche(Config, paved, source, spots.feed))
	local speed = length / worker.tripSeconds * Progression.staffSpeed(Config, data, building, "worker")
	local front = Config.Farm.buildings[building].at
	-- Il se penche vers ce qu'il prend : le réservoir est derrière, le reste devant lui
	local beyond = { source[1], source[2] + (if errand == "water" then 6 else -6) }
	return {
		{ spot = source, face = beyond, action = "take", speed = speed, seconds = worker.gesture / 2 },
		{ spot = spots.feed, face = front, action = GESTURES[errand] or "take", speed = speed, seconds = worker.gesture, errand = errand },
		{ spot = spots.collect, face = front, action = "take", speed = speed, seconds = worker.gesture },
	}
end

local function start(farm: PlotService.Farm, data: any, keeper: Keeper, step: Step)
	keeper.anchor:SetAttribute("Status", step.status or "")
	keeper.anchor:SetAttribute("Action", step.action)
	keeper.wait += Deplacement.marcher(farm, keeper.anchor, Progression.lanePaved(Config, data), keeper.at, step.spot, step.speed, step.face) + step.seconds
	keeper.at = step.spot
	keeper.delivering = step.errand
end

local function advance(player: Player, data: any, farm: PlotService.Farm, keeper: Keeper)
	local building = keeper.building
	if keeper.delivering then
		local before = data.money
		local amount = Atelier.deliver(Config, data, building, keeper.delivering)
		StatsService.shop(player, data, before, "Water") -- il paie l'eau quand la réserve est vide
		if amount > 0 then
			if keeper.delivering == "wheat" or keeper.delivering == "corn" then
				FieldService.refreshOutput(player)
			end
			Session.changed(player)
		end
		keeper.delivering = nil
	end
	local step = table.remove(keeper.steps, 1)
	if not step then
		local errand, lack = Atelier.errand(Config, data, building)
		if errand then
			keeper.steps = plan(data, keeper, errand)
			step = table.remove(keeper.steps, 1)
		else
			-- Rien à porter : il s'occupe devant son bâtiment, ou attend ce qui lui manque
			if not lack and Progression.outputFree(Config, data, building) < 1 then
				lack = "full"
			end
			local worker = Config.Workers[Config.Keepers[building]]
			step = {
				spot = Config.Farm.staff[building].home,
				face = Config.Farm.buildings[building].at,
				action = if lack then "idle" else worker.idle,
				status = lack,
				seconds = worker.rest,
				speed = Config.Workers.farmer.walkSpeed,
			}
		end
	end
	start(farm, data, keeper, step :: Step)
end

local function appear(farm: PlotService.Farm, building: string): Keeper
	local home = Config.Farm.staff[building].home
	local place = Deplacement.but(farm, home, Config.Farm.buildings[building].at, true)
	local anchor = Bloc.ghost(Bloc.part(folders[farm.index], Vector3.one, place, Color3.new()))
	anchor.Name = "Employe_" .. building
	anchor.Transparency = 1
	anchor:SetAttribute("Owner", (farm.owner :: Player).UserId)
	anchor:SetAttribute("Kind", Config.Keepers[building])
	anchor:SetAttribute("Trajet", "")
	anchor:SetAttribute("Goal", place)
	anchor:SetAttribute("Action", "idle")
	anchor:SetAttribute("Status", "")
	anchor:AddTag("Fermier")
	return { building = building, anchor = anchor, wait = 1, steps = {}, at = home, delivering = nil }
end

local function refresh(farm: PlotService.Farm, data: any)
	local staff = keepers[farm.index]
	for building, employee in Config.Keepers do
		local keeper = staff[building]
		if not data or not data.owned[employee] or not data.owned[building] then
			if keeper then
				keeper.anchor:Destroy()
				staff[building] = nil
			end
		elseif not keeper then
			staff[building] = appear(farm, building)
		end
	end
end

function KeeperService.init()
	for _, farm in PlotService.farms() do
		keepers[farm.index] = {}
		folders[farm.index] = farm.folder:FindFirstChild("Employes") :: Folder
	end
	PlotService.onRefresh(refresh)
	Session.onTick(0.1, function(elapsed)
		for player, data in Session.all() do
			local farm = PlotService.get(player)
			if farm then
				for _, keeper in keepers[farm.index] do
					keeper.wait -= elapsed
					if keeper.wait <= 0 then
						advance(player, data, farm, keeper)
					end
					keeper.wait = math.max(keeper.wait, -0.2)
				end
			end
		end
	end)
end

return KeeperService
