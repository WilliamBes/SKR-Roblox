-- Météore géant : il apparaît au centre de la carte, tous les joueurs tapent dessus pour le casser.
-- Le client dessine sa barre de vie à partir des attributs HP, MaxHP et EndsAt (heure du serveur).
local CollectionService = game:GetService("CollectionService")
local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Config = require(ReplicatedStorage.Shared.Config)
local Format = require(ReplicatedStorage.Commun.Format)
local Regles = require(ReplicatedStorage.Shared.Regles)
local EconomyService = require(script.Parent.EconomyService)
local Meshes = require(script.Parent.Meshes)

local GiantService = {}

local remotes: any
local template: MeshPart? = nil

local function giantBody(): BasePart
	local settings = Config.Giant
	if template then
		return template:Clone()
	end
	local ball = Instance.new("Part")
	ball.Shape = Enum.PartType.Ball
	ball.Size = Vector3.one * settings.size
	ball.Color = settings.color
	ball.Material = Enum.Material.Neon
	return ball
end

-- Verse à chaque participant sa part de la récompense, selon ses coups
local function reward(hits: { [Player]: number })
	local settings = Config.Giant
	for player, count in hits do
		local data = player.Parent and EconomyService.data(player)
		if data then
			local full = Config.incomeReward(data, settings.incomeMinutes, settings.minimum)
			local amount = math.floor(full * Regles.giantShare(count, settings.fullHits))
			EconomyService.grant(player, amount, "Gameplay", "GiantMeteor")
			EconomyService.notify(player, "msg_giant_reward", { Format.number(amount) }, "reward")
		end
	end
end

-- Fait apparaître le météore et attend qu'il soit détruit ou qu'il reparte
local function run()
	local settings = Config.Giant
	local hits: { [Player]: number } = {}
	local lastHit: { [Player]: number } = {}
	local landing = Vector3.new(0, settings.height, 0)

	local meteor = giantBody()
	meteor.Name = "MeteoreGeant"
	meteor.Anchored = true
	meteor.CanCollide = false
	meteor.CastShadow = false
	meteor.CFrame = CFrame.new(landing + Vector3.new(0, Config.Meteor.fallHeight, 0))
	local maxHealth = Regles.giantHealth(#Players:GetPlayers(), settings.hitsPerPlayer, settings.healthPerDoubling)
	meteor:SetAttribute("MaxHP", maxHealth)
	meteor:SetAttribute("HP", maxHealth)
	meteor:SetAttribute("EndsAt", workspace:GetServerTimeNow() + settings.fallTime + settings.duration)

	local fire = Instance.new("Fire")
	fire.Color = settings.color
	fire.SecondaryColor = Color3.new(1, 1, 1)
	fire.Size = settings.size
	fire.Parent = meteor

	local light = Instance.new("PointLight")
	light.Color = settings.color
	light.Range = settings.size * 3
	light.Brightness = 3
	light.Parent = meteor

	local detector = Instance.new("ClickDetector")
	detector.MaxActivationDistance = settings.range
	detector.Parent = meteor
	-- ClickDetector : le serveur reçoit lui-même le joueur et vérifie la distance, rien ne vient du client
	detector.MouseClick:Connect(function(player: Player)
		local now = os.clock()
		local health = meteor:GetAttribute("HP")
		if health <= 0 or now - (lastHit[player] or -math.huge) < settings.cooldown then
			return
		end
		lastHit[player] = now
		hits[player] = (hits[player] or 0) + 1
		meteor:SetAttribute("HP", health - 1)
	end)

	CollectionService:AddTag(meteor, "MeteoreGeant")
	meteor.Parent = workspace
	remotes.Announce:FireAllClients("msg_giant", {}, "legendary")
	TweenService:Create(meteor, TweenInfo.new(settings.fallTime, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Position = landing,
	}):Play()

	local deadline = os.clock() + settings.fallTime + settings.duration
	while os.clock() < deadline and meteor:GetAttribute("HP") > 0 do
		task.wait(0.1)
	end

	detector:Destroy()
	if meteor:GetAttribute("HP") <= 0 then
		remotes.Impact:FireAllClients(landing, Config.rarity("Légendaire").key)
		remotes.Announce:FireAllClients("msg_giant_destroyed", {}, "legendary")
		meteor:Destroy()
		reward(hits)
	else
		-- Pas assez de coups : il repart dans le ciel, sans récompense
		remotes.Announce:FireAllClients("msg_giant_gone", {}, "legendary")
		CollectionService:RemoveTag(meteor, "MeteoreGeant")
		TweenService:Create(meteor, TweenInfo.new(settings.fallTime), {
			Position = landing + Vector3.new(0, Config.Meteor.fallHeight, 0),
		}):Play()
		Debris:AddItem(meteor, settings.fallTime)
	end
end

function GiantService.init(remoteFolder: any)
	remotes = remoteFolder
	local settings = Config.Giant
	Meshes.load("Géant", Config.rarity("Légendaire").model, settings.size, function(mesh)
		template = mesh
	end)

	local delay = settings.first
	if RunService:IsStudio() and Config.Studio.giantFirst > 0 then
		delay = Config.Studio.giantFirst
	end

	task.spawn(function()
		while true do
			task.wait(math.max(0, delay - settings.warning))
			remotes.Announce:FireAllClients("msg_giant_soon", { settings.warning }, "legendary")
			task.wait(math.min(delay, settings.warning))
			if #Players:GetPlayers() > 0 then
				run()
			end
			delay = settings.interval
		end
	end)
end

return GiantService
