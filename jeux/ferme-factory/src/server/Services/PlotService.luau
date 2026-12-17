-- Les fermes : une par joueur. Attribue, construit selon la sauvegarde, libère au départ.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Palette = require(ReplicatedStorage.Shared.Palette)
local Progression = require(ReplicatedStorage.Shared.Progression)
local T = require(ReplicatedStorage.Shared.T)
local Modeles = script.Parent.Parent.Modeles
local Allee = require(Modeles.Allee)
local Batiments = require(Modeles.Batiments)
local Bloc = require(Modeles.Bloc)
local Jardin = require(Modeles.Jardin)
local Nature = require(Modeles.Nature)
local Routes = require(Modeles.Routes)
local Session = require(script.Parent.Session)
local WorldService = require(script.Parent.WorldService)

local PlotService = {}

local C = Palette.couleurs
local PETALS = { C.creme, C.jaune, C.rose, C.violet, C.orange, C.bleuClair }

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

local function signature(key: string, data: any): string
	if not data or not data.owned[key] then
		return "ruine"
	end
	local parts: { any } = {}
	for _, branch in Config.Trees[key] do
		table.insert(parts, Progression.rank(data, key, branch.key))
	end
	if key == "field" and data.owned.farmer then
		table.insert(parts, "fermier")
	end
	return table.concat(parts, ".")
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
	local model = make()
	if model then
		farm.builds[key] = { signature = wanted, model = model }
	end
end

-- Reconstruit ce qui a changé sur la ferme
function PlotService.refresh(farm: Farm, data: any)
	local buildings = farm.folder:FindFirstChild("Batiments") :: Folder
	for _, key in Config.BuildingOrder do
		local wanted = signature(key, data)
		setBuild(farm, key, wanted, function()
			local base = PlotService.buildingCFrame(farm, key)
			if wanted == "ruine" then
				if key == "field" then
					return nil
				end
				return Batiments.ruin(buildings, key, base, Config.Farm.buildings[key].scale)
			end
			return Batiments.build(buildings, key, base, data.upgrades[key] or {}, data.owned, Config.Farm.buildings[key].scale)
		end)
	end
	local paved = Progression.lanePaved(Config, data)
	setBuild(farm, "allee", if paved then "goudron" else "terre", function()
		return Allee.build(farm.folder:FindFirstChild("Decor") :: Folder, farm.cf, -Config.Map.farmDepth / 2, Config.Farm.laneEnd, paved)
	end)
	local plots = if data then Progression.value(Config, data, "field", "plots") else 0
	for i, spot in Config.Farm.parcels do
		setBuild(farm, "friche" .. i, if i > plots then "friche" else "defrichee", function()
			if i > plots then
				return Batiments.fallow(buildings, PlotService.at(farm, spot), Config.Field.size * Config.Farm.tile, farm.index * 10 + i)
			end
			return nil
		end)
	end
	for _, handler in refreshHandlers do
		handler(farm, data)
	end
end

local function buildFarm(index: number): Farm
	local cf = WorldService.farmCFrame(index)
	local folder = Bloc.folder(workspace, "Ferme" .. index)
	local decor = Bloc.folder(folder, "Decor")
	Bloc.folder(folder, "Batiments")
	local halfWidth = Config.Map.farmWidth / 2
	local halfDepth = Config.Map.farmDepth / 2
	local lane = Config.Farm.laneWidth / 2
	local gate = lane + 2
	local function at(x: number, z: number): Vector3
		return (cf * CFrame.new(x, 0, z)).Position
	end
	local ground = Bloc.part(decor, Vector3.new(halfWidth * 2, 0.1, halfDepth * 2), cf * CFrame.new(0, 0.02, 0), C.herbe)
	ground.CastShadow = false
	ground.Name = "Pelouse"
	ground:AddTag("Herbe")
	-- Clôture, avec l'entrée côté route
	Nature.fence(decor, at(-halfWidth, -halfDepth), at(-gate, -halfDepth))
	Nature.fence(decor, at(gate, -halfDepth), at(halfWidth, -halfDepth))
	Nature.fence(decor, at(-halfWidth, -halfDepth), at(-halfWidth, halfDepth))
	Nature.fence(decor, at(halfWidth, -halfDepth), at(halfWidth, halfDepth))
	Nature.fence(decor, at(-halfWidth, halfDepth), at(halfWidth, halfDepth))
	-- Accès au garage, puis allées de terre entre les rangées (l'allée principale est posée par refresh)
	local garage = Config.Farm.garage
	Routes.road(decor, at(-lane, garage[2] - 21), at(garage[1] + 16, garage[2] - 21), 10)
	Batiments.garage(decor, cf * CFrame.new(garage[1], 0, garage[2]))
	for _, z in Config.Farm.paths do
		Nature.path(decor, at(-halfWidth + 6, z), at(-lane, z), Config.Farm.pathWidth, 0.1)
		Nature.path(decor, at(lane, z), at(halfWidth - 6, z), Config.Farm.pathWidth, 0.1)
	end
	local random = Random.new(index)
	for _ = 1, 60 do
		local side = if random:NextNumber() < 0.5 then -1 else 1
		Nature.bush(decor, at(side * (halfWidth - 2.5), random:NextNumber(-halfDepth + 4, halfDepth - 4)), random)
	end
	-- Le fond, encore sauvage : la place des futurs bâtiments
	for _ = 1, 60 do
		local spot = at(random:NextNumber(-halfWidth + 8, halfWidth - 8), random:NextNumber(Config.Farm.laneEnd + 28, halfDepth - 6))
		if random:NextNumber() < 0.5 then
			Nature.weeds(decor, spot, random)
		else
			Nature.flower(decor, spot, PETALS[random:NextInteger(1, #PETALS)])
		end
	end
	-- Pelouse, objets et portail avec le nom du propriétaire
	local board = Jardin.build(decor, cf, index, gate)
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
	spawn.CFrame = CFrame.new(at(Config.Farm.spawn[1], Config.Farm.spawn[2])) * CFrame.new(0, 0.5, 0) * CFrame.Angles(0, math.pi, 0)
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
		humanoid.Sit = false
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
		PlotService.refresh(farm, data)
		-- Le joueur naît directement sur sa ferme (RespawnLocation) : pas de saut depuis le village
		player.RespawnLocation = farm.spawn
		local function place(character: Model)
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
	Session.onAction("home", function(player)
		PlotService.home(player)
	end)
end

return PlotService
