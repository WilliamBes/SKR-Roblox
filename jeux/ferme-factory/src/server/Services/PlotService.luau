-- Les fermes : une par joueur. Attribue, construit selon la sauvegarde, libère au départ.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Formes = require(ReplicatedStorage.Shared.Formes)
local Palette = require(ReplicatedStorage.Shared.Palette)
local Plan = require(ReplicatedStorage.Shared.Plan)
local Progression = require(ReplicatedStorage.Shared.Progression)
local T = require(ReplicatedStorage.Shared.T)
local Modeles = script.Parent.Parent.Modeles
local Allee = require(Modeles.Allee)
local Batiments = require(Modeles.Batiments)
local Bloc = require(Modeles.Bloc)
local Garage = require(Modeles.Garage)
local Jardin = require(Modeles.Jardin)
local Terre = require(Modeles.Terre)
local Verger = require(Modeles.Verger)
local Voirie = require(Modeles.Voirie)
local BancService = require(script.Parent.BancService)
local Session = require(script.Parent.Session)
local WorldService = require(script.Parent.WorldService)

local PlotService = {}

local C = Palette.couleurs
local STAND = 0.15 -- secondes pour se relever d'un banc
local BREATH = 0.25 -- secondes entre deux fermes refaites d'affilée

export type Farm = {
	index: number,
	cf: CFrame,
	folder: Folder,
	owner: Player?,
	sign: TextLabel,
	spawn: SpawnLocation,
	builds: { [string]: { signature: string, model: Instance } },
}

local farms: { Farm } = {}
local owners: { [Player]: Farm } = {}
local refreshHandlers: { (Farm, any) -> () } = {}
local releaseHandlers: { (Farm) -> () } = {}

function PlotService.get(player: Player): Farm?
	return owners[player]
end

function PlotService.farms(): { Farm }
	return farms
end

-- Point de la ferme dans le monde, orienté comme elle. spot = { x, z } de Config.Farm.
function PlotService.at(farm: Farm, spot: { number }, height: number?): CFrame
	return farm.cf * CFrame.new(spot[1], height or 0, spot[2])
end

-- La zone où un bâtiment pose ses caisses, le fond (côté étagères) vers +Z
function PlotService.outputCFrame(farm: Farm, key: string): CFrame
	local building = Config.Farm.buildings[key]
	return PlotService.at(farm, building.output) * CFrame.Angles(0, math.rad(building.outputTurn or 0), 0)
end

function PlotService.buildingCFrame(farm: Farm, key: string): CFrame
	local building = Config.Farm.buildings[key]
	return PlotService.at(farm, building.at) * CFrame.Angles(0, math.rad(building.turn), 0)
end

-- Arrivée sur la ferme, face au champ
function PlotService.spawnCFrame(farm: Farm): CFrame
	return PlotService.at(farm, Config.Farm.spawn, 3.5) * CFrame.Angles(0, math.pi, 0)
end

-- fn(ferme, sauvegarde) après chaque reconstruction ; la sauvegarde est nil pour une ferme libre
function PlotService.onRefresh(fn: (Farm, any) -> ())
	table.insert(refreshHandlers, fn)
end

function PlotService.onRelease(fn: (Farm) -> ())
	table.insert(releaseHandlers, fn)
end

local function setBuild(farm: Farm, key: string, wanted: string, make: () -> Instance?)
	local current = farm.builds[key]
	if current and current.signature == wanted then
		return
	end
	if current then
		current.model:Destroy()
		farm.builds[key] = nil
	end
	local before = Formes.provisoires()
	local model = make()
	if model then
		-- Des formes encore en route : à refaire quand elles seront là (voir PlotService.finir)
		farm.builds[key] = { signature = if Formes.provisoires() > before then "provisoire" else wanted, model = model }
	end
end

-- Reconstruit ce qui a changé sur la ferme
function PlotService.refresh(farm: Farm, data: any)
	local buildings = farm.folder:FindFirstChild("Batiments") :: Folder
	for _, key in Config.BuildingOrder do
		setBuild(farm, key, Batiments.signature(key, data), function()
			return Batiments.build(buildings, key, PlotService.buildingCFrame(farm, key), data)
		end)
	end
	local decor = farm.folder:FindFirstChild("Decor") :: Folder
	local paved = Progression.lanePaved(Config, data)
	setBuild(farm, "allee", if paved then "goudron" else "terre", function()
		return Allee.build(decor, farm.cf, -Config.Map.farmDepth / 2, Config.Farm.laneEnd, paved)
	end)
	-- La terre est battue devant les bâtiments qui servent
	for key, yard in Config.Farm.yards do
		local used = data ~= nil and data.owned[key] == true
		setBuild(farm, "cour" .. key, if used then "cour" else "herbe", function()
			if not used then
				return nil
			end
			local model = Bloc.model(decor, "Cour")
			Terre.cour(model, PlotService.at(farm, yard), yard[3], yard[4])
			return model
		end)
	end
	local plots = if data then Progression.value(Config, data, "field", "plots") else 0
	for i, spot in Config.Farm.parcels do
		setBuild(farm, "friche" .. i, if i > plots then "friche" else "defrichee", function()
			if i > plots then
				return Batiments.fallow(buildings, PlotService.at(farm, spot), farm.index * 5 + i)
			end
			return nil
		end)
	end
	for _, handler in refreshHandlers do
		handler(farm, data)
	end
end

-- Toutes les formes sont prêtes : refait ce qui a été acheté pendant leur fabrication (voir Chantier), une ferme après l'autre
function PlotService.finir()
	for _, farm in farms do
		local data = farm.owner and Session.data(farm.owner)
		if data or not farm.owner then
			PlotService.refresh(farm, data)
		end
		task.wait(BREATH)
	end
end

-- Ce qui ne change jamais sur une ferme : garage (ses deux stations : voir GarageService), chemins, verger, pelouse, clôture,
-- objets et portail. Renvoie la planche du portail. cf : centre de la ferme au sol
function PlotService.terrain(decor: Instance, cf: CFrame, index: number): Part
	local function at(spot: { number }): Vector3
		return (cf * CFrame.new(spot[1], 0, spot[2])).Position
	end
	-- Garage, allées de terre entre les rangées, petits chemins (l'allée principale et la route du garage : voir refresh)
	Garage.build(decor, cf * CFrame.new(Config.Farm.garage.at[1], 0, Config.Farm.garage.at[2]))
	Terre.poser(decor, cf, Plan.chemins(Config), false)
	for _, slab in Config.Farm.slabs do
		Voirie.dalles(decor, at(slab.from), at(slab.to), slab.width)
	end
	Verger.build(decor, cf, index)
	return Jardin.build(decor, cf, index, Config.Farm.gate)
end

local function buildFarm(index: number): Farm
	local cf = WorldService.farmCFrame(index)
	local folder = Bloc.folder(workspace, "Ferme" .. index)
	local decor = Bloc.folder(folder, "Decor")
	Bloc.folder(folder, "Batiments")
	-- Le sol qui porte et où pousse la prairie ; la pelouse qu'on voit est posée par Jardin
	local ground = Bloc.mur(decor, Vector3.new(Config.Map.farmWidth, 0.1, Config.Map.farmDepth), cf * CFrame.new(0, Config.Ground.lawn - 0.05, 0))
	ground.Name = "Pelouse"
	ground:AddTag("Herbe")
	-- Le nom du propriétaire, sur la planche du portail
	local board = PlotService.terrain(decor, cf, index)
	local front = Bloc.paint(board, "🌿 🌿 🌿", Enum.NormalId.Front, C.encre)
	local back = Bloc.paint(board, "🌿 🌿 🌿", Enum.NormalId.Back, C.encre)
	front:GetPropertyChangedSignal("Text"):Connect(function()
		back.Text = front.Text
	end)
	-- Point d'apparition du propriétaire : il naît sur sa ferme, sans passer par le village
	local spawn = Instance.new("SpawnLocation")
	spawn.Name = "Arrivee"
	spawn.Anchored = true
	spawn.Neutral = true
	spawn.Duration = 0
	spawn.Size = Vector3.new(4, 1, 4)
	spawn.CFrame = CFrame.new((cf * CFrame.new(Config.Farm.spawn[1], 0.5, Config.Farm.spawn[2])).Position) * CFrame.Angles(0, math.pi, 0)
	spawn.Transparency = 1
	spawn.CanCollide = false
	spawn.CanQuery = false
	spawn.CanTouch = false
	spawn.Parent = folder
	return { index = index, cf = cf, folder = folder, owner = nil, sign = front, spawn = spawn, builds = {} }
end

local function assign(player: Player): Farm?
	for _, farm in farms do
		if not farm.owner then
			farm.owner = player
			owners[player] = farm
			farm.folder:SetAttribute("Owner", player.UserId)
			farm.sign.Text = "🌻 " .. player.DisplayName
			return farm
		end
	end
	return nil
end

local function release(farm: Farm)
	for _, handler in releaseHandlers do
		handler(farm)
	end
	farm.owner = nil
	farm.folder:SetAttribute("Owner", nil)
	farm.sign.Text = "🌿 🌿 🌿"
	PlotService.refresh(farm, nil)
end

-- Amène le personnage sur sa ferme
function PlotService.home(player: Player)
	local farm = owners[player]
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if farm and character and humanoid and humanoid.Health > 0 then
		if BancService.lever(humanoid) then
			task.wait(STAND)
			if owners[player] ~= farm or player.Character ~= character then
				return
			end
		end
		character:PivotTo(PlotService.spawnCFrame(farm))
	end
end

function PlotService.init()
	for i = 1, Config.MaxPlayers do
		farms[i] = buildFarm(i)
		PlotService.refresh(farms[i], nil)
	end
	Session.onJoin(function(player, data)
		local farm = assign(player)
		if not farm then
			player:Kick(T:get(player.LocaleId, "kick_full"))
			return
		end
		require(ReplicatedStorage.Shared.Chrono).dire("ferme attribuee") -- ESSAI_CHRONO
		PlotService.refresh(farm, data)
		require(ReplicatedStorage.Shared.Chrono).dire("ferme du joueur construite") -- ESSAI_CHRONO
		-- Le joueur naît directement sur sa ferme (RespawnLocation) : pas de saut depuis le village
		player.RespawnLocation = farm.spawn
		local function place(character: Model)
			require(ReplicatedStorage.Shared.Chrono).dire("personnage cree") -- ESSAI_CHRONO
			local root = character:WaitForChild("HumanoidRootPart", 10)
			if root and farm.owner == player and (root :: BasePart).Position.Y > -50 then
				local wanted = PlotService.spawnCFrame(farm)
				if ((root :: BasePart).Position - wanted.Position).Magnitude > 20 then
					task.wait() -- laisse Roblox finir de placer le personnage
					character:PivotTo(wanted)
				end
			end
			local humanoid = character:FindFirstChildOfClass("Humanoid")
			if humanoid then
				humanoid.Died:Once(function()
					task.wait(Players.RespawnTime)
					if farm.owner == player and player.Parent then
						player:LoadCharacter()
					end
				end)
			end
		end
		player.CharacterAdded:Connect(place)
	end)
	Session.onLeave(function(player)
		local farm = owners[player]
		if farm then
			owners[player] = nil
			release(farm)
		end
	end)
	-- Progression remise à zéro : la ferme est rasée puis refaite d'après la sauvegarde neuve
	Session.onReset(function(player, data)
		local farm = owners[player]
		if farm then
			PlotService.refresh(farm, nil)
			PlotService.refresh(farm, data)
		end
	end)
	-- Le repère de sa ferme, pour guider le joueur (voir client/GuideTutoriel)
	Session.onState(function(player, _, state)
		local farm = owners[player]
		state.farm = if farm then farm.cf else nil
	end)
	Session.onAction("home", function(player)
		PlotService.home(player)
	end)
end

return PlotService
