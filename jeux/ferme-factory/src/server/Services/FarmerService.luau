-- Le fermier de chaque ferme : il choisit un geste, va jusqu'à la case puis le fait. Le serveur ne
-- déplace aucun personnage : il pose un repère avec le but et le geste, et chaque appareil dessine
-- le fermier qui s'y rend (voir client/Fermier).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Progression = require(ReplicatedStorage.Shared.Progression)
local Travail = require(ReplicatedStorage.Shared.Travail)
local Modeles = script.Parent.Parent.Modeles
local Bloc = require(Modeles.Bloc)
local Outils = require(Modeles.Outils)
local FieldService = require(script.Parent.FieldService)
local PlotService = require(script.Parent.PlotService)
local Session = require(script.Parent.Session)

local FarmerService = {}

local TOOLS = { "hoe", "seed", "can", "sickle" }

type Farmer = {
	anchor: Part,
	wait: number, -- secondes avant la fin du geste en cours
	task: any, -- geste choisi : { p, index, action }
	parcel: number?, -- parcelle où il se trouve
	last: any, -- dernier geste fait
}

local farmers: { [number]: Farmer } = {}
local folders: { [number]: Folder } = {}
local random = Random.new()

local function chance(): number
	return random:NextNumber()
end

-- Les outils du fermier sont les mêmes modèles que ceux du joueur : chaque appareil les copie
local function toolTemplates()
	local folder = Instance.new("Folder")
	folder.Name = "OutilsFermier"
	for _, kind in TOOLS do
		local tool = Outils.build(kind)
		local model = Bloc.model(folder, kind)
		for _, part in tool:GetChildren() do
			if part:IsA("BasePart") and part.Name ~= "Handle" then
				local weld = part:FindFirstChildOfClass("Weld")
				if weld then
					weld:Destroy()
				end
				part.Anchored = true
				part.Parent = model
			end
		end
		tool:Destroy()
	end
	folder.Parent = ReplicatedStorage
end

-- Là où il se tient pour travailler : juste derrière le milieu des cases de son geste, tourné vers le fond
local function standAt(farm: PlotService.Farm, first: Part, last: Part): CFrame
	local ground = (first.Position + last.Position) / 2 + Vector3.new(0, first.Size.Y / 2, 0)
	local position = ground - farm.cf.LookVector * -(Config.Farm.tile * 0.55)
	return CFrame.lookAt(position, Vector3.new(ground.X, position.Y, ground.Z))
end

local function appear(farm: PlotService.Farm): Farmer
	local anchor = Bloc.ghost(Bloc.part(folders[farm.index], Vector3.one, PlotService.at(farm, Config.Farm.buttons.farmer, 0.3), Color3.new()))
	anchor.Name = "Fermier"
	anchor.Transparency = 1
	anchor:SetAttribute("Owner", (farm.owner :: Player).UserId)
	-- Il part de son bouton d'achat, tourné vers le champ
	anchor:SetAttribute("Goal", anchor.CFrame * CFrame.Angles(0, math.pi, 0))
	anchor:SetAttribute("Action", "idle")
	anchor:SetAttribute("Status", "")
	anchor:AddTag("Fermier")
	return { anchor = anchor, wait = 1, task = nil, parcel = nil, last = nil }
end

local function remove(index: number)
	local farmer = farmers[index]
	if farmer then
		farmer.anchor:Destroy()
		farmers[index] = nil
	end
end

local function refresh(farm: PlotService.Farm, data: any)
	if not data or not data.owned.farmer then
		remove(farm.index)
	elseif not farmers[farm.index] then
		farmers[farm.index] = appear(farm)
	end
end

-- Fait le geste en cours, puis choisit le suivant et dit combien de temps il prendra
local function step(player: Player, data: any, farm: PlotService.Farm, farmer: Farmer)
	local now = workspace:GetServerTimeNow()
	local task = farmer.task
	if task then
		farmer.task = nil
		farmer.last = task
		local result = Travail.farmerWork(Config, data, task, now, chance)
		if #result.cells > 0 then
			FieldService.repaint(farm, data, task.p, result.cells)
			if #result.harvests > 0 then
				FieldService.refreshOutput(player)
			end
			for _, harvest in result.harvests do
				local tile = FieldService.tile(farm, task.p, harvest.index)
				if tile then
					Session.send(player, "harvest", tile.Position, harvest.rarity)
				end
			end
			Session.changed(player)
		end
	end

	local nextTask, reason = Travail.farmerTask(Config, data, now, farmer.parcel, farmer.last)
	local cells = if nextTask then Travail.farmerCells(Config, data, nextTask) else {}
	local first = nextTask and FieldService.tile(farm, nextTask.p, cells[1])
	local last = nextTask and FieldService.tile(farm, nextTask.p, cells[#cells])
	if not nextTask or not first or not last then
		farmer.anchor:SetAttribute("Action", "idle")
		farmer.anchor:SetAttribute("Status", reason or "")
		farmer.wait += Config.Workers.farmer.retry
		return
	end
	local goal = standAt(farm, first, last)
	local seconds = Config.Workers.farmer.actionSeconds / Progression.staffSpeed(Config, data, "field", "worker")
	-- D'une parcelle à l'autre, le trajet prend du temps
	if nextTask.p ~= farmer.parcel then
		local from = farmer.anchor:GetAttribute("Goal") :: CFrame
		seconds += (goal.Position - from.Position).Magnitude / Config.Workers.farmer.runSpeed
		farmer.parcel = nextTask.p
	end
	farmer.task = nextTask
	farmer.wait += seconds
	farmer.anchor:SetAttribute("Status", "")
	farmer.anchor:SetAttribute("Action", nextTask.action)
	farmer.anchor:SetAttribute("Goal", goal)
end

function FarmerService.init()
	toolTemplates()
	for _, farm in PlotService.farms() do
		folders[farm.index] = Bloc.folder(farm.folder, "Employes")
	end
	PlotService.onRefresh(refresh)
	Session.onTick(0.1, function(elapsed)
		for player, data in Session.all() do
			local farm = PlotService.get(player)
			local farmer = farm and farmers[farm.index]
			if farm and farmer then
				farmer.wait -= elapsed
				-- Plusieurs gestes par passage quand il est très rapide
				for _ = 1, 4 do
					if farmer.wait > 0 then
						break
					end
					step(player, data, farm, farmer)
				end
				farmer.wait = math.max(farmer.wait, -0.2)
			end
		end
	end)
end

return FarmerService
