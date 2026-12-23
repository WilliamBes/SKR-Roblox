-- Les employés des bâtiments qui transforment (éleveur, artisan, boulanger) : chacun va chercher ce qui manque au
-- sien, le dépose, puis ramasse ce qui est prêt. Comme pour le fermier, le serveur ne pose qu'un repère avec le but
-- et le geste : chaque appareil dessine le personnage.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Atelier = require(ReplicatedStorage.Shared.Atelier)
local Config = require(ReplicatedStorage.Shared.Config)
local Progression = require(ReplicatedStorage.Shared.Progression)
local Modeles = script.Parent.Parent.Modeles
local Bloc = require(Modeles.Bloc)
local FieldService = require(script.Parent.FieldService)
local PlotService = require(script.Parent.PlotService)
local Session = require(script.Parent.Session)

local KeeperService = {}

local GESTURES = { wheat = "plant", water = "water" } -- geste en rapportant sa charge ; sinon il la pose

-- Une étape : aller à spot, puis faire action pendant seconds en regardant vers face
type Step = { spot: { number }, face: { number }, action: string, seconds: number?, speed: number?, status: string?, errand: string? }
type Keeper = { building: string, anchor: Part, wait: number, steps: { Step }, at: { number }, delivering: string? }

local keepers: { [number]: { [string]: Keeper } } = {}
local folders: { [number]: Folder } = {}

local function distance(a: { number }, b: { number }): number
	return math.sqrt((a[1] - b[1]) ^ 2 + (a[2] - b[2]) ^ 2)
end

-- Les étapes d'une course : aller prendre, rapporter au bâtiment, puis ramasser ce qui est prêt
local function plan(data: any, building: string, errand: string): { Step }
	local spots = Config.Farm.staff[building]
	local route = spots.routes[errand]
	local worker = Config.Workers[Config.Keepers[building]]
	-- Vitesse qui fait tenir l'aller-retour dans la durée prévue
	local length = distance(spots.home, route[1])
	for i = 2, #route do
		length += distance(route[i - 1], route[i])
	end
	local speed = 2 * length / worker.tripSeconds * Progression.staffSpeed(Config, data, building, "worker")
	local action = GESTURES[errand] or "take"
	local front = Config.Farm.buildings[building].at
	local steps: { Step } = {}
	for i, spot in route do
		local last = i == #route
		table.insert(steps, { spot = spot, face = route[i + 1] or spot, action = "take", speed = speed, seconds = if last then worker.gesture / 2 else 0 })
	end
	for i = #route - 1, 1, -1 do
		table.insert(steps, { spot = route[i], face = route[i - 1] or spots.feed, action = action, speed = speed, seconds = 0 })
	end
	table.insert(steps, { spot = spots.feed, face = front, action = action, speed = speed, seconds = worker.gesture, errand = errand })
	table.insert(steps, { spot = spots.collect, face = front, action = "take", speed = speed, seconds = worker.gesture })
	return steps
end

local function start(farm: PlotService.Farm, keeper: Keeper, step: Step)
	local ground = PlotService.at(farm, step.spot, 0.3).Position
	local face = PlotService.at(farm, step.face, 0.3).Position
	local look = if (face - ground).Magnitude > 0.1 then CFrame.lookAt(ground, face) else CFrame.new(ground) * farm.cf.Rotation
	local travel = distance(keeper.at, step.spot) / (step.speed or Config.Workers.farmer.walkSpeed)
	keeper.at = step.spot
	keeper.wait += travel + (step.seconds or 0)
	keeper.delivering = step.errand
	keeper.anchor:SetAttribute("Speed", step.speed or Config.Workers.farmer.walkSpeed)
	keeper.anchor:SetAttribute("Status", step.status or "")
	keeper.anchor:SetAttribute("Action", step.action)
	keeper.anchor:SetAttribute("Goal", look)
end

local function advance(player: Player, data: any, farm: PlotService.Farm, keeper: Keeper)
	local building = keeper.building
	if keeper.delivering then
		local amount = Atelier.deliver(Config, data, building, keeper.delivering)
		if amount > 0 then
			if keeper.delivering == "wheat" then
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
			keeper.steps = plan(data, building, errand)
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
			}
		end
	end
	start(farm, keeper, step :: Step)
end

local function appear(farm: PlotService.Farm, building: string): Keeper
	local home = Config.Farm.staff[building].home
	local anchor = Bloc.ghost(Bloc.part(folders[farm.index], Vector3.one, PlotService.at(farm, home, 0.3), Color3.new()))
	anchor.Name = "Employe_" .. building
	anchor.Transparency = 1
	anchor:SetAttribute("Owner", (farm.owner :: Player).UserId)
	anchor:SetAttribute("Kind", Config.Keepers[building])
	anchor:SetAttribute("Goal", anchor.CFrame * CFrame.Angles(0, math.pi, 0))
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
