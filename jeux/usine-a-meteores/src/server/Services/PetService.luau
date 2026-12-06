-- Œufs, familiers (bonus de gains) et familiers qui suivent le joueur.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config)
local Regles = require(ReplicatedStorage.Shared.Regles)
local EconomyService = require(script.Parent.EconomyService)
local Meshes = require(script.Parent.Meshes)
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

-- Familiers actifs : les meilleurs, sauf si le joueur a composé son équipe
local function activePets(data): { string }
	local free = Regles.availablePets(data.pets, data.expeditions)
	if data.petManual then
		return Regles.cleanTeam(data.petTeam, free, Config.PetSlots)
	end
	return Config.equippedPets(free)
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
		for _, key in activePets(data) do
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

-- Tire un familier dans l'œuf, l'ajoute au joueur et lance l'animation d'ouverture (œuf acheté ou offert)
function PetService.giveEgg(player: Player, data, eggKey: string)
	local egg = Config.Eggs[eggKey]
	local petKey = rollPet(egg)
	data.pets[petKey] = (data.pets[petKey] or 0) + 1
	StatsService.event(player, "PetHatched", 1, petKey, eggKey)
	remotes.Hatched:FireClient(player, petKey, eggKey)
	if petKey == egg.announce then
		remotes.Announce:FireAllClients("msg_pet_rare", { player.DisplayName }, "legendary")
	end
	rebuildFollowers(player)
	EconomyService.pushState(player)
end

-- count vient du client : seuls les nombres de Config.HatchCounts sont acceptés (1 par défaut)
local function hatch(player: Player, eggKey: any, count: any)
	count = count or 1
	local data = EconomyService.data(player)
	local egg = typeof(eggKey) == "string" and Config.Eggs[eggKey]
	if not data or not egg or not table.find(Config.HatchCounts, count) then
		return
	end
	local cost = Config.eggCost(eggKey, data.rebirths) * count
	if data.rebirths < egg.rebirths or data.cash < cost then
		return
	end
	data.cash -= cost
	EconomyService.progress(player, "hatch", count)
	StatsService.sink(player, cost, data.cash, "Shop", eggKey .. "Egg")
	for _ = 1, count do
		PetService.giveEgg(player, data, eggKey)
	end
end

function PetService.setupPlayer(player: Player, _data)
	rebuildFollowers(player)
end

-- Après un départ ou un retour d'expédition : l'équipe change, donc les familiers affichés aussi
function PetService.refresh(player: Player)
	rebuildFollowers(player)
	EconomyService.pushState(player)
end

local function saveTeam(player: Player, data, manual: boolean, team: { string })
	data.petManual = manual
	data.petTeam = team
	rebuildFollowers(player)
	EconomyService.pushState(player)
end

local function equip(player: Player, key: any)
	local data = EconomyService.data(player)
	if not data or typeof(key) ~= "string" or not Config.Pets[key] then
		return
	end
	local team = activePets(data)
	local wanted = table.clone(team)
	table.insert(wanted, key)
	local clean = Regles.cleanTeam(wanted, Regles.availablePets(data.pets, data.expeditions), Config.PetSlots)
	-- Refusé si les places sont prises ou si toutes les copies sont déjà dans l'équipe
	if #clean > #team then
		saveTeam(player, data, true, clean)
	end
end

local function unequip(player: Player, key: any)
	local data = EconomyService.data(player)
	if not data or typeof(key) ~= "string" then
		return
	end
	local team = activePets(data)
	local index = table.find(team, key)
	if index then
		table.remove(team, index)
		saveTeam(player, data, true, team)
	end
end

-- Revient au choix automatique : les nouveaux familiers meilleurs entrent seuls dans l'équipe
local function selectBest(player: Player)
	local data = EconomyService.data(player)
	if data then
		saveTeam(player, data, false, {})
	end
end

-- Fusionne des exemplaires identiques en une version dorée
local function fuse(player: Player, key: any)
	local data = EconomyService.data(player)
	local info = typeof(key) == "string" and Config.Pets[key]
	if not data or not info or info.golden then
		return
	end
	local golden = "Golden" .. key
	-- Un familier en expédition ne peut pas être fusionné
	if (Regles.availablePets(data.pets, data.expeditions)[key] or 0) < Config.Fusion.count then
		return
	end
	if not Regles.fuse(data.pets, key, golden, Config.Fusion.count) then
		return
	end
	StatsService.event(player, "PetFused", 1, key)
	remotes.Hatched:FireClient(player, golden, "") -- sans œuf : montre directement le familier
	if data.petManual then
		local free = Regles.availablePets(data.pets, data.expeditions)
		saveTeam(player, data, true, Regles.teamAfterFusion(data.petTeam, free, golden, Config.PetSlots))
	else
		saveTeam(player, data, false, {})
	end
end

-- Version dorée d'un mesh : plus grande, sans texture, en métal doré
local function goldenTemplate(mesh: MeshPart): MeshPart
	local golden = mesh:Clone()
	golden.Size *= Config.Fusion.sizeMultiplier
	golden.TextureID = ""
	golden.Color = Config.Fusion.color
	golden.Material = Enum.Material.Foil
	return golden
end

-- Charge les meshes en tâche de fond, puis remplace les boules déjà affichées
local function loadTemplates()
	local models = Instance.new("Folder")
	models.Name = "ModelesFamiliers"
	models.Parent = ReplicatedStorage
	local function add(key: string, mesh: MeshPart)
		templates[key] = mesh
		-- Copie pour les fenêtres des familiers, côté client
		local copy = mesh:Clone()
		copy.Name = key
		copy.Parent = models
	end
	for _, key in Config.PetOrder do
		local info = Config.Pets[key]
		if info.model.mesh == "" then
			continue
		end
		Meshes.load(key, info.model, info.size * Config.PetModelScale, function(mesh)
			add(key, mesh)
			add("Golden" .. key, goldenTemplate(mesh))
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
	EconomyService.registerAction("equipPet", equip)
	EconomyService.registerAction("unequipPet", unequip)
	EconomyService.registerAction("bestPets", selectBest)
	EconomyService.registerAction("fusePet", fuse)
	EconomyService.registerMultiplier(function(_player, data)
		return (1 + Config.teamBonus(activePets(data))) * (1 + indexBonus(data.pets))
	end)
	EconomyService.registerStateExtra(function(_player, data, state)
		state.pets = data.pets
		state.petsFree = Regles.availablePets(data.pets, data.expeditions)
		state.petTeam = activePets(data)
		state.petManual = data.petManual
		state.petBonus = Config.teamBonus(state.petTeam)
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
