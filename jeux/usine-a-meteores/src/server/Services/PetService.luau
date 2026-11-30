-- Œufs, familiers (bonus de gains) et familiers qui suivent le joueur.
local AssetService = game:GetService("AssetService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config)
local Regles = require(ReplicatedStorage.Shared.Regles)
local EconomyService = require(script.Parent.EconomyService)
local StatsService = require(script.Parent.StatsService)

local PetService = {}

local remotes: Folder
local random = Random.new()
local folder: Folder
local followers: { [Player]: { BasePart } } = {}
local templates: { [string]: MeshPart } = {} -- meshes déjà chargés, par familier

local function rollPet(egg): string
	local total = 0
	for _, weight in egg.weights do
		total += weight
	end
	local roll = random:NextNumber() * total
	-- Parcours dans un ordre fixe pour un tirage reproductible
	for _, key in Config.PetOrder do
		local weight = egg.weights[key]
		if weight then
			if roll < weight then
				return key
			end
			roll -= weight
		end
	end
	return Config.PetOrder[1]
end

local function indexBonus(pets): number
	local total = #Config.PetOrder
	local found = Regles.discoveredPets(pets, Config.PetOrder)
	return Regles.indexBonus(found, total, Config.PetIndex.bonusPerPet, Config.PetIndex.completeBonus)
end

-- Corps du familier : son mesh s'il est chargé, sinon une boule lumineuse
local function petBody(key: string): BasePart
	local info = Config.Pets[key]
	local template = templates[key]
	if template then
		return template:Clone()
	end
	local ball = Instance.new("Part")
	ball.Shape = Enum.PartType.Ball
	ball.Size = Vector3.one * info.size
	ball.Color = info.color
	ball.Material = Enum.Material.Neon
	return ball
end

local function rebuildFollowers(player: Player)
	for _, part in ipairs(followers[player] or {}) do
		part:Destroy()
	end
	local list = {}
	local data = EconomyService.data(player)
	if data then
		for _, key in Config.equippedPets(data.pets) do
			local info = Config.Pets[key]
			local pet = petBody(key)
			pet.Name = "Familier_" .. key
			pet.Anchored = true
			pet.CanCollide = false
			pet.CanQuery = false
			pet.CastShadow = false
			local light = Instance.new("PointLight")
			light.Color = info.color
			light.Range = 8
			light.Parent = pet
			local trail = Instance.new("ParticleEmitter")
			trail.Color = ColorSequence.new(info.color)
			trail.Size = NumberSequence.new(0.5, 0)
			trail.Lifetime = NumberRange.new(0.4)
			trail.Rate = 12
			trail.Speed = NumberRange.new(0)
			trail.LightEmission = 1
			trail.Parent = pet
			local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
			if root then
				pet:PivotTo(root.CFrame)
			else
				pet.Position = Vector3.new(0, -500, 0) -- caché sous la carte jusqu'à l'arrivée du personnage
			end
			pet.Parent = folder
			table.insert(list, pet)
		end
	end
	followers[player] = list
end

local function hatch(player: Player, eggKey: any)
	local data = EconomyService.data(player)
	local egg = typeof(eggKey) == "string" and Config.Eggs[eggKey]
	local cost = egg and Config.eggCost(eggKey, data and data.rebirths or 0)
	if not data or not egg or data.rebirths < egg.rebirths or data.cash < cost then
		return
	end
	data.cash -= cost
	local petKey = rollPet(egg)
	data.pets[petKey] = (data.pets[petKey] or 0) + 1
	StatsService.sink(player, cost, data.cash, "Shop", eggKey .. "Egg")
	StatsService.event(player, "PetHatched", 1, petKey, eggKey)
	remotes.Hatched:FireClient(player, petKey)
	if petKey == egg.announce then
		remotes.Announce:FireAllClients("msg_pet_rare", { player.DisplayName }, "legendary")
	end
	rebuildFollowers(player)
	EconomyService.pushState(player)
end

function PetService.setupPlayer(player: Player, _data)
	rebuildFollowers(player)
end

-- Charge les meshes en tâche de fond, puis remplace les boules déjà affichées
local function loadTemplates()
	for key, info in Config.Pets do
		local model = (info :: any).model
		if not model then
			continue
		end
		task.spawn(function()
			local ok, result = pcall(function()
				return AssetService:CreateMeshPartAsync(Content.fromUri(model.mesh))
			end)
			if not ok then
				warn(`Mesh du familier {key} non chargé : {result}`)
				return
			end
			local mesh = result :: MeshPart
			mesh.TextureID = model.texture
			local longest = math.max(mesh.Size.X, mesh.Size.Y, mesh.Size.Z)
			mesh.Size *= info.size * Config.PetModelScale / longest
			mesh.PivotOffset = CFrame.Angles(0, math.rad(model.yaw), 0):Inverse()
			templates[key] = mesh
			for player in followers do
				rebuildFollowers(player)
			end
		end)
	end
end

function PetService.init(remoteFolder: Folder)
	remotes = remoteFolder
	folder = Instance.new("Folder")
	folder.Name = "Familiers"
	folder.Parent = workspace
	loadTemplates()

	EconomyService.registerAction("hatch", hatch)
	EconomyService.registerMultiplier(function(_player, data)
		return (1 + Config.petBonus(data.pets)) * (1 + indexBonus(data.pets))
	end)
	EconomyService.registerStateExtra(function(_player, data, state)
		state.pets = data.pets
		state.petBonus = Config.petBonus(data.pets)
		state.indexBonus = indexBonus(data.pets)
	end)

	Players.PlayerRemoving:Connect(function(player)
		for _, part in ipairs(followers[player] or {}) do
			part:Destroy()
		end
		followers[player] = nil
	end)

	-- Les familiers flottent derrière leur propriétaire
	RunService.Heartbeat:Connect(function(dt)
		local alpha = math.min(1, dt * 8)
		local t = os.clock()
		for player, list in followers do
			local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
			if root then
				for i, pet in list do
					local side = (i - (#list + 1) / 2) * Config.PetSpacing
					local target = root.CFrame * CFrame.new(side, 1.5 + math.sin(t * 2 + i) * 0.4, 3.5)
					pet:PivotTo(pet:GetPivot():Lerp(target, alpha))
				end
			end
		end
	end)
end

return PetService
