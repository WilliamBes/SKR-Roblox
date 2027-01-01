-- Le fermier de chaque ferme : il choisit un geste, va jusqu'à la case puis le fait. Le serveur ne
-- déplace aucun personnage : il pose un repère avec le but et le geste, et chaque appareil dessine
-- le fermier qui s'y rend (voir client/Fermier).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Progression = require(ReplicatedStorage.Shared.Progression)
local Trajets = require(ReplicatedStorage.Shared.Trajets)
local Travail = require(ReplicatedStorage.Shared.Travail)
local Modeles = script.Parent.Parent.Modeles
local Bloc = require(Modeles.Bloc)
local Outils = require(Modeles.Outils)
local Deplacement = require(script.Parent.Deplacement)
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

-- Les outils du fermier sont les mêmes modèles que ceux du joueur : chaque appareil les copie (voir Chantier)
function FarmerService.outils(parent: Instance)
	local folder = Instance.new("Folder")
	folder.Name = "OutilsFermier"
	for _, kind in TOOLS do
		Outils.employe(Bloc.model(folder, kind), kind)
	end
	Bloc.mobile(folder)
	folder.Parent = parent
end

-- Là où il se tient pour travailler : juste derrière le milieu des cases de son geste, tourné vers le fond
local function standAt(farm: PlotService.Farm, first: Part, last: Part): CFrame
	local ground = (first.Position + last.Position) / 2 + Vector3.new(0, first.Size.Y / 2, 0)
	local position = ground - farm.cf.LookVector * -(Config.Farm.tile * 0.55)
	return CFrame.lookAt(position, Vector3.new(ground.X, position.Y, ground.Z))
end

-- D'une parcelle à l'autre : il remonte le rang jusqu'à l'allée de terre qui sépare les deux, la suit, puis entre dans
-- l'autre. À travers champ s'il reste sur la même rangée, ou s'il arrive tout juste (a est nil). Il passe à côté des panneaux de
-- graine. L'herbe d'une parcelle est à la hauteur de ses cases.
local function change(farm: PlotService.Farm, data: any, from: CFrame, to: CFrame, a: number?, b: number): { Trajets.Point }
	local start, finish = farm.cf:PointToObjectSpace(from.Position), farm.cf:PointToObjectSpace(to.Position)
	local rowA, rowB = if a then Config.Farm.parcels[a] else nil, Config.Farm.parcels[b]
	local corners = { { start.X, start.Z } }
	if rowA and rowA[2] ~= rowB[2] then
		local lane = Config.Farm.paths[1]
		for _, z in Config.Farm.paths do
			if (z - rowA[2]) * (z - rowB[2]) < 0 then
				lane = z
			end
		end
		table.insert(corners, { start.X, lane })
		table.insert(corners, { finish.X, lane })
	elseif rowA then
		table.insert(corners, { finish.X, start.Z })
	end
	table.insert(corners, { finish.X, finish.Z })
	return Trajets.libre(Config, Progression.lanePaved(Config, data), Trajets.contourner(Config, corners), finish.Y)
end

local function appear(farm: PlotService.Farm): Farmer
	local anchor = Bloc.ghost(Bloc.part(folders[farm.index], Vector3.one, PlotService.at(farm, Config.Farm.buttons.farmer, 0.3), Color3.new()))
	anchor.Name = "Fermier"
	anchor.Transparency = 1
	anchor:SetAttribute("Owner", (farm.owner :: Player).UserId)
	anchor:SetAttribute("Trajet", "")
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
			if result.piped then
				FieldService.sprinkle(farm, task.p)
			end
			if #result.harvests > 0 then
				FieldService.refreshOutput(player)
				FieldService.reaped(player, farm, task.p, result.harvests)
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
	local seconds = Config.Workers.farmer.actionSeconds * Travail.farmerShare(Config, data, nextTask, now) / Progression.staffSpeed(Config, data, "field", "worker")
	-- D'une parcelle à l'autre, le trajet prend du temps
	local travel, points = 0, {} :: { Trajets.Point }
	if nextTask.p ~= farmer.parcel then
		local from = farmer.anchor:GetAttribute("Goal") :: CFrame
		travel = (goal.Position - from.Position).Magnitude / Config.Workers.farmer.runSpeed
		points = change(farm, data, from, goal, farmer.parcel, nextTask.p)
		farmer.parcel = nextTask.p
	end
	farmer.task = nextTask
	farmer.wait += travel + seconds
	farmer.anchor:SetAttribute("Status", "")
	farmer.anchor:SetAttribute("Action", nextTask.action)
	Deplacement.suivre(farm, farmer.anchor, points, travel, Config.Paths.ease.walk, goal)
end

-- Ce qui empêche le fermier de travailler : "full", "noSeed", "noWater", ou nil s'il travaille ou attend que ses plants poussent
function FarmerService.blocage(farm: PlotService.Farm): string?
	local farmer = farmers[farm.index]
	local status = if farmer then farmer.anchor:GetAttribute("Status") else nil
	return if type(status) == "string" and status ~= "" then status else nil
end

function FarmerService.init()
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
