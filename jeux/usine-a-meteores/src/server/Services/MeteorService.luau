-- Fait tomber les météores sur chaque usine et gère leur ramassage.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")

local Config = require(ReplicatedStorage.Shared.Config)
local Regles = require(ReplicatedStorage.Shared.Regles)
local EconomyService = require(script.Parent.EconomyService)
local Meshes = require(script.Parent.Meshes)
local PassService = require(script.Parent.PassService)
local PlotService = require(script.Parent.PlotService)
local StormService = require(script.Parent.StormService)

local MeteorService = {}

local remotes: Folder
local timers: { [number]: number } = {}
local random = Random.new()
local lastAnnounce: { [Player]: { [string]: number } } = {}
local combos: { [Player]: { count: number, last: number } } = {}
local templates: { [string]: MeshPart } = {} -- meshes déjà chargés, par rareté

local function indexBonus(found: { [string]: number }): number
	local count = Regles.discoveredPets(found, Config.RarityOrder) -- compte les clés présentes
	return Regles.indexBonus(count, #Config.RarityOrder, Config.MeteorIndex.bonusPerRarity, Config.MeteorIndex.completeBonus)
end

-- Corps du météore : son mesh s'il est chargé, sinon une boule lumineuse
local function meteorBody(rarity): BasePart
	local template = templates[rarity.key]
	if template then
		return template:Clone()
	end
	local ball = Instance.new("Part")
	ball.Shape = Enum.PartType.Ball
	ball.Size = Vector3.one * rarity.size
	ball.Color = rarity.color
	ball.Material = Enum.Material.Neon
	return ball
end

local function rollRarity(player: Player, rebirths: number, forceLegendary: boolean?)
	if forceLegendary then
		return Config.rarity("Légendaire")
	end
	local lucky = PassService.owns(player, "LuckyMeteors")
	local luck = Regles.meteorLuck(lucky, StormService.active(), Config.LuckyMultiplier, Config.Storm.luck)
	return Regles.rollRarity(Config.Rarities, random:NextNumber(), luck, rebirths)
end

local function collect(player: Player, meteor: BasePart)
	if meteor:GetAttribute("Collected") then
		return
	end
	meteor:SetAttribute("Collected", true)
	local data = EconomyService.data(player)
	if data then
		data.meteorsCollected += 1
		-- Les météores spéciaux ne font pas avancer l'index : il compte les raretés des météores normaux
		if not meteor:GetAttribute("Special") then
			local rarity = meteor:GetAttribute("Rarity")
			data.meteorsFound[rarity] = (data.meteorsFound[rarity] or 0) + 1
		end
	end
	local now = os.clock()
	local combo = combos[player] or { count = 0, last = -math.huge }
	combos[player] = combo
	combo.count = Regles.combo(combo.count, combo.last, now, Config.Combo.window)
	combo.last = now
	local comboMult = Regles.comboMultiplier(combo.count, Config.Combo.step, Config.Combo.max)
	local earned = EconomyService.earn(player, (meteor:GetAttribute("Value") or 0) * comboMult)
	EconomyService.progress(player, "collect", 1)
	if meteor:GetAttribute("Rarity") ~= Config.Rarities[1].key then
		EconomyService.progress(player, "rare", 1)
	end
	EconomyService.progress(player, "combo", combo.count)
	remotes.Collected:FireClient(player, earned, meteor.Position, meteor:GetAttribute("Rarity"), comboMult)
	meteor:Destroy()
end

-- Utilisé aussi par SpecialService pour payer un cristal cassé
function MeteorService.collect(player: Player, meteor: BasePart)
	collect(player, meteor)
end

-- purchased : météore acheté. Il tombe même si l’usine est pleine et survit à un rebirth.
-- valueScale : facteur de valeur du météore (pluie de météores, 1 par défaut).
function MeteorService.spawn(plot, forceLegendary: boolean?, purchased: boolean?, valueScale: number?)
	local player = plot.owner
	if not player then
		return
	end
	local maxOnPlot = if StormService.active() then Config.Storm.maxOnPlot else Config.Meteor.maxOnPlot
	if #plot.meteors:GetChildren() >= maxOnPlot and not forceLegendary and not purchased then
		return
	end
	local data = EconomyService.data(player)
	if not data then
		return
	end

	local rarity = rollRarity(player, data.rebirths, forceLegendary)
	local half = Config.Plot.size / 2 - 6
	local landing = (plot.base.CFrame * CFrame.new(random:NextNumber(-half, half), 0, random:NextNumber(-half, half))).Position
	landing += Vector3.new(0, 0.5 + rarity.size / 2, 0)

	local meteor = meteorBody(rarity)
	meteor.Name = "Meteore"
	meteor.Anchored = true
	meteor.CanCollide = false
	meteor.CanQuery = false
	meteor.CastShadow = false
	-- Orientation au hasard : les météores d'une même rareté ne se ressemblent pas tous
	local start = landing + Vector3.new(random:NextNumber(-30, 30), Config.Meteor.fallHeight, random:NextNumber(-30, 30))
	meteor.CFrame = CFrame.new(start) * CFrame.Angles(0, random:NextNumber(0, math.pi * 2), 0)
	meteor:SetAttribute("Value", Config.meteorValue(data.upgrades.MeteorValue) * rarity.multiplier * (valueScale or 1))
	meteor:SetAttribute("Rarity", rarity.key)
	meteor:SetAttribute("Purchased", purchased == true)
	meteor:SetAttribute("Landed", false)

	local fire = Instance.new("Fire")
	fire.Color = rarity.color
	fire.SecondaryColor = Color3.new(1, 1, 1)
	fire.Size = rarity.size * 2
	fire.Heat = 15
	fire.Parent = meteor

	local light = Instance.new("PointLight")
	light.Color = rarity.color
	light.Range = rarity.size * 4
	light.Brightness = 2
	light.Parent = meteor

	meteor.Parent = plot.meteors

	local tween = TweenService:Create(meteor, TweenInfo.new(Config.Meteor.fallTime, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
		Position = landing,
	})
	tween.Completed:Connect(function()
		if meteor.Parent == nil then
			return
		end
		fire.Enabled = false
		meteor:SetAttribute("Landed", true)
		remotes.Impact:FireAllClients(landing, rarity.key)
		-- Limite par joueur et par rareté, pour ne pas spammer le serveur
		local announced = lastAnnounce[player] or {}
		lastAnnounce[player] = announced
		if rarity.announce and os.clock() - (announced[rarity.key] or -math.huge) >= Config.Meteor.announceCooldown then
			announced[rarity.key] = os.clock()
			remotes.Announce:FireAllClients(rarity.announce, { player.DisplayName }, "legendary")
		end
		if PassService.owns(player, "AutoCollect") then
			task.delay(Config.Meteor.autoCollectDelay, function()
				if meteor.Parent and plot.owner == player then
					collect(player, meteor)
				end
			end)
		end
	end)
	tween:Play()
	Debris:AddItem(meteor, Config.Meteor.fallTime + Config.Meteor.lifetime)
end

-- Pluie de météores (produit Robux). Renvoie false si elle ne peut pas tomber.
function MeteorService.shower(player: Player, count: number, legendaries: number): boolean
	local plot = PlotService.get(player)
	local data = EconomyService.data(player)
	if not plot or not data then
		return false
	end
	-- Les météores de la pluie valent ensemble Config.MeteorShower.incomeMinutes minutes de revenu
	local scale = Regles.shower(
		count,
		legendaries,
		Config.rarity("Légendaire").multiplier,
		Config.averageRarity(data.rebirths),
		Config.meteorValue(data.upgrades.MeteorValue),
		Config.MeteorShower.incomeMinutes,
		Config.estimatedIncome(data.upgrades, data.rebirths)
	)
	task.spawn(function()
		for i = 1, count do
			-- Le joueur est parti : l'usine peut déjà être à un autre
			if plot.owner ~= player then
				break
			end
			MeteorService.spawn(plot, i <= legendaries, true, scale)
			task.wait(Config.MeteorShower.interval)
		end
	end)
	return true
end

function MeteorService.init(remoteFolder: Folder)
	remotes = remoteFolder

	-- Copies des meshes pour l'index des météores, côté client
	local models = Instance.new("Folder")
	models.Name = "ModelesMeteores"
	models.Parent = ReplicatedStorage
	for _, rarity in Config.Rarities do
		if rarity.model.mesh == "" then
			continue
		end
		Meshes.load(rarity.key, rarity.model, rarity.size * Config.MeteorModelScale, function(mesh)
			templates[rarity.key] = mesh
			local copy = mesh:Clone()
			copy.Name = rarity.key
			copy.Parent = models
		end)
	end

	EconomyService.registerMultiplier(function(_player, data)
		return 1 + indexBonus(data.meteorsFound)
	end)
	EconomyService.registerStateExtra(function(_player, data, state)
		state.meteorsFound = data.meteorsFound
		state.meteorIndexBonus = indexBonus(data.meteorsFound)
	end)

	Players.PlayerRemoving:Connect(function(player)
		lastAnnounce[player] = nil
		combos[player] = nil
	end)

	-- Apparition des météores
	RunService.Heartbeat:Connect(function(dt)
		for _, plot in PlotService.all() do
			local player = plot.owner
			local data = player and EconomyService.data(player)
			if data then
				timers[plot.index] = (timers[plot.index] or 0) + dt
				local interval = Config.meteorInterval(data.upgrades.SpawnRate)
				if StormService.active() then
					interval = math.max(Config.Storm.minInterval, interval / Config.Storm.rateFactor)
				end
				if timers[plot.index] >= interval then
					timers[plot.index] = 0
					MeteorService.spawn(plot)
				end
			else
				timers[plot.index] = 0
			end
		end
	end)

	-- Ramassage : il suffit de passer à côté d'un météore posé
	task.spawn(function()
		while true do
			task.wait(0.15)
			for _, plot in PlotService.all() do
				local player = plot.owner
				local character = player and player.Character
				local root = character and character:FindFirstChild("HumanoidRootPart")
				local data = player and EconomyService.data(player)
				if root and data then
					local radius = Config.magnetRadius(data.upgrades.Magnet)
					for _, meteor in plot.meteors:GetChildren() do
						if meteor:GetAttribute("Landed") and (meteor.Position - root.Position).Magnitude <= radius then
							collect(player :: Player, meteor)
						end
					end
				end
			end
		end
	end)
end

return MeteorService
