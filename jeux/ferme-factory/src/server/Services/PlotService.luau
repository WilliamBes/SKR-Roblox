-- Les fermes : une par joueur. Attribue, construit selon la sauvegarde, libère au départ.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Progression = require(ReplicatedStorage.Shared.Progression)
local T = require(ReplicatedStorage.Shared.T)
local Modeles = script.Parent.Parent.Modeles
local Batiments = require(Modeles.Batiments)
local Bloc = require(Modeles.Bloc)
local Nature = require(Modeles.Nature)
local Session = require(script.Parent.Session)
local WorldService = require(script.Parent.WorldService)

local PlotService = {}

export type Farm = {
	index: number,
	cf: CFrame,
	folder: Folder,
	owner: Player?,
	sign: TextLabel,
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
				return Batiments.ruin(buildings, key, base)
			end
			return Batiments.build(buildings, key, base, data.upgrades[key] or {}, data.owned)
		end)
	end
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
	local half = Config.Map.farmSize / 2
	local function at(x: number, z: number): Vector3
		return (cf * CFrame.new(x, 0, z)).Position
	end
	local ground = Bloc.part(decor, Vector3.new(half * 2, 0.1, half * 2), cf * CFrame.new(0, 0.02, 0), Color3.fromRGB(128, 172, 78), Enum.Material.LeafyGrass)
	ground.CastShadow = false
	-- Clôture, avec l'entrée côté village
	Nature.fence(decor, at(-half, -half), at(-8, -half))
	Nature.fence(decor, at(8, -half), at(half, -half))
	Nature.fence(decor, at(-half, -half), at(-half, half))
	Nature.fence(decor, at(half, -half), at(half, half))
	Nature.fence(decor, at(-half, half), at(half, half))
	-- Allées
	Nature.path(decor, at(0, -half), at(0, -1), 9, 0.1)
	Nature.path(decor, at(-48, -4), at(48, -4), 6, 0.09)
	Nature.path(decor, at(-40, -36), at(40, -36), 5, 0.08)
	Nature.path(decor, at(-40, -66), at(40, -66), 5, 0.07)
	local random = Random.new(index)
	for _ = 1, 24 do
		local side = if random:NextNumber() < 0.5 then -1 else 1
		Nature.bush(decor, at(side * (half - 2.5), random:NextNumber(-half + 4, half - 4)), random)
	end
	-- Portail avec le nom du propriétaire
	local wood = Color3.fromRGB(120, 82, 52)
	for _, x in { -8, 8 } do
		Bloc.part(decor, Vector3.new(1.4, 11, 1.4), cf * CFrame.new(x, 5.5, -half), wood, Enum.Material.Wood)
	end
	local board = Bloc.part(decor, Vector3.new(17.4, 2.8, 0.8), cf * CFrame.new(0, 10, -half), Color3.fromRGB(240, 222, 180), Enum.Material.Wood)
	local front = Bloc.paint(board, "🌿 🌿 🌿", Enum.NormalId.Front, Color3.fromRGB(80, 52, 30))
	local back = Bloc.paint(board, "🌿 🌿 🌿", Enum.NormalId.Back, Color3.fromRGB(80, 52, 30))
	front:GetPropertyChangedSignal("Text"):Connect(function()
		back.Text = front.Text
	end)
	return { index = index, cf = cf, folder = folder, owner = nil, sign = front, builds = {} }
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
		local function place(character: Model)
			if character:WaitForChild("HumanoidRootPart", 10) and farm.owner == player then
				task.wait() -- laisse Roblox finir de placer le personnage
				character:PivotTo(PlotService.spawnCFrame(farm))
			end
		end
		player.CharacterAdded:Connect(place)
		if player.Character then
			task.spawn(place, player.Character)
		end
	end)
	Session.onLeave(function(player)
		local farm = owners[player]
		if farm then
			owners[player] = nil
			release(farm)
		end
	end)
	Session.onAction("home", function(player)
		PlotService.home(player)
	end)
end

return PlotService
