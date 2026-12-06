-- Météores spéciaux (réglages dans Config.Special) : de temps en temps un filant, un cristal ou un instable tombe
-- sur l'usine d'un joueur. Il doit réagir : attraper le filant et l'instable avec l'aimant, casser le cristal à coups
-- (même principe que le météore géant : un ClickDetector, le serveur compte les coups et vérifie tout).
-- Le paiement passe par MeteorService.collect : combo, quêtes et statistiques comptent comme pour un météore normal.
local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Config = require(ReplicatedStorage.Shared.Config)
local Regles = require(ReplicatedStorage.Shared.Regles)
local EconomyService = require(script.Parent.EconomyService)
local MeteorService = require(script.Parent.MeteorService)
local PlotService = require(script.Parent.PlotService)

local SpecialService = {}

local remotes: any
local random = Random.new()
local nextAt: { [Player]: number } = {} -- heure (os.clock) du prochain météore spécial de chaque joueur
local active: { [Player]: BasePart } = {} -- un seul à la fois par joueur
local weights: { [string]: number } = {}

-- Point de l'usine (x, z mesurés depuis son centre) à la hauteur height au-dessus du sol
local function plotPoint(plot, x: number, z: number, height: number): Vector3
	return (plot.base.CFrame * CFrame.new(x, 0, z)).Position + Vector3.new(0, 0.5 + height, 0)
end

-- Étiquette flottante au-dessus du météore : « ×10 » ou le nombre de coups restants
local function addLabel(part: BasePart, text: string, height: number): TextLabel
	local billboard = Instance.new("BillboardGui")
	billboard.Size = UDim2.fromOffset(110, 44)
	billboard.StudsOffset = Vector3.new(0, height, 0)
	billboard.AlwaysOnTop = true
	billboard.Adornee = part
	billboard.Parent = part
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.FredokaOne
	label.TextScaled = true
	label.Text = text
	label.TextColor3 = Color3.new(1, 1, 1)
	label.TextStrokeColor3 = Color3.fromRGB(45, 25, 60)
	label.TextStrokeTransparency = 0
	label.Parent = billboard
	return label
end

-- Corps lumineux du météore, avec ses attributs (lus par MeteorService.collect)
local function makeBody(key: string, data): BasePart
	local settings = Config.Special.types[key]
	local body = Instance.new("Part")
	body.Name = "MeteoreSpecial"
	body.Anchored = true
	body.CanCollide = false
	body.CanQuery = key == "Cristal" -- le ClickDetector du cristal en a besoin
	body.CastShadow = false
	body.Material = Enum.Material.Neon
	body.Color = settings.color
	if key == "Cristal" then
		body.Size = Vector3.one * settings.size
		body.Transparency = 0.1
	else
		body.Shape = Enum.PartType.Ball
		body.Size = Vector3.one * settings.size
		local fire = Instance.new("Fire")
		fire.Color = settings.color
		fire.SecondaryColor = Color3.new(1, 1, 1)
		fire.Size = settings.size * 2
		fire.Heat = 15
		fire.Parent = body
	end
	local light = Instance.new("PointLight")
	light.Color = settings.color
	light.Range = settings.size * 5
	light.Brightness = 3
	light.Parent = body

	local value = Config.meteorValue(data.upgrades.MeteorValue) * Config.averageRarity(data.rebirths) * settings.valueFactor
	body:SetAttribute("Value", value)
	body:SetAttribute("Rarity", settings.rarity)
	body:SetAttribute("Special", key)
	body:SetAttribute("Landed", false)
	return body
end

-- Filant : part d'un bord de l'usine et la traverse en settings.seconds. Il se ramasse en vol.
local function launchShooting(plot, body: BasePart, settings)
	local half = Config.Plot.size / 2 - 4
	local side = if random:NextInteger(0, 1) == 0 then 1 else -1
	local from = random:NextNumber(-half * 0.6, half * 0.6)
	local to = random:NextNumber(-half * 0.6, half * 0.6)
	local height = settings.size / 2 + settings.height
	local startPoint, endPoint
	if random:NextInteger(0, 1) == 0 then
		startPoint, endPoint = plotPoint(plot, -half * side, from, height), plotPoint(plot, half * side, to, height)
	else
		startPoint, endPoint = plotPoint(plot, from, -half * side, height), plotPoint(plot, to, half * side, height)
	end
	body.Position = startPoint
	body:SetAttribute("Landed", true)
	-- Le trajet démarre une fois le météore dans l'usine (un tween hors du jeu ne tourne pas toujours)
	return startPoint, function()
		TweenService:Create(body, TweenInfo.new(settings.seconds, Enum.EasingStyle.Linear), { Position = endPoint }):Play()
	end
end

-- Instable : surgit près du joueur (dans l'usine) et disparaît au bout de settings.seconds
local function dropUnstable(plot, body: BasePart, settings, player: Player)
	local half = Config.Plot.size / 2 - 4
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	local x, z = random:NextNumber(-half, half), random:NextNumber(-half, half)
	if root and root:IsA("BasePart") then
		local rootOnPlot = plot.base.CFrame:PointToObjectSpace(root.Position)
		local angle = random:NextNumber(0, math.pi * 2)
		local distance = random:NextNumber(settings.nearPlayer * 0.4, settings.nearPlayer)
		x = math.clamp(rootOnPlot.X + math.cos(angle) * distance, -half, half)
		z = math.clamp(rootOnPlot.Z + math.sin(angle) * distance, -half, half)
	end
	body.Position = plotPoint(plot, x, z, settings.size / 2)
	body:SetAttribute("Landed", true)
	-- Il clignote pour montrer qu'il va s'éteindre
	return body.Position, function()
		TweenService:Create(body, TweenInfo.new(0.2, Enum.EasingStyle.Linear, Enum.EasingDirection.InOut, -1, true), { Transparency = 0.7 }):Play()
	end
end

-- Cristal : posé dans l'usine, il se casse à coups. Seul le propriétaire de l'usine peut le frapper.
local function placeCrystal(plot, body: BasePart, settings, player: Player)
	local half = Config.Plot.size / 2 - 10
	body.CFrame = CFrame.new(plotPoint(plot, random:NextNumber(-half, half), random:NextNumber(-half, half), settings.size / 2 + 1))
		* CFrame.Angles(math.rad(45), 0, math.rad(45))
	body:SetAttribute("HP", settings.hits)
	local label = addLabel(body, "💎 " .. settings.hits, settings.size * 0.9)

	local detector = Instance.new("ClickDetector")
	detector.MaxActivationDistance = settings.range
	detector.Parent = body
	local lastHit = -math.huge
	-- ClickDetector : le serveur reçoit lui-même le joueur et vérifie la distance, rien ne vient du client
	detector.MouseClick:Connect(function(clicker: Player)
		local now = os.clock()
		local health = body:GetAttribute("HP")
		if clicker ~= player or plot.owner ~= player or health <= 0 or now - lastHit < settings.cooldown then
			return
		end
		lastHit = now
		health -= 1
		body:SetAttribute("HP", health)
		if health > 0 then
			label.Text = "💎 " .. health
			-- Petit sursaut à chaque coup
			body.Size = Vector3.one * settings.size * 1.15
			TweenService:Create(body, TweenInfo.new(0.12), { Size = Vector3.one * settings.size }):Play()
		else
			detector:Destroy()
			remotes.Impact:FireClient(player, body.Position, settings.rarity)
			MeteorService.collect(player, body)
		end
	end)
	return body.Position
end

-- Fait tomber le météore spécial key sur l'usine de player. Renvoie false si ce n'est pas possible.
function SpecialService.spawn(player: Player, key: string): boolean
	local plot = PlotService.get(player)
	local data = EconomyService.data(player)
	local settings = Config.Special.types[key]
	if not plot or not data or not settings or (active[player] and active[player].Parent) then
		return false
	end

	local body = makeBody(key, data)
	local position: Vector3
	local animate: (() -> ())? = nil -- animation à lancer une fois le météore dans l'usine
	if key == "Filant" then
		position, animate = launchShooting(plot, body, settings)
	elseif key == "Instable" then
		position, animate = dropUnstable(plot, body, settings, player)
	else
		position = placeCrystal(plot, body, settings, player)
	end
	if key ~= "Cristal" then
		addLabel(body, "×" .. settings.valueFactor, settings.size * 0.9 + 1)
	end
	body.Parent = plot.meteors
	if animate then
		animate()
	end
	active[player] = body
	body.Destroying:Connect(function()
		if active[player] == body then
			active[player] = nil
		end
	end)
	Debris:AddItem(body, settings.seconds)

	remotes.Impact:FireClient(player, position, settings.rarity)
	local detail = if key == "Cristal" then settings.hits else settings.seconds
	EconomyService.notify(player, "msg_special_" .. string.lower(key), { settings.valueFactor, detail }, "info")
	return true
end

local function nextDelay(): number
	return Regles.specialDelay(Config.Special.minSeconds, Config.Special.maxSeconds, random:NextNumber())
end

function SpecialService.init(remoteFolder: Folder)
	remotes = remoteFolder
	for key, info in Config.Special.types do
		weights[key] = info.weight
	end

	Players.PlayerRemoving:Connect(function(player)
		nextAt[player] = nil
		active[player] = nil
	end)

	task.spawn(function()
		while true do
			task.wait(1)
			local now = os.clock()
			for _, plot in PlotService.all() do
				local player = plot.owner
				if player and EconomyService.data(player) then
					local due = nextAt[player]
					if not due then
						nextAt[player] = now + nextDelay()
					elseif now >= due then
						nextAt[player] = now + nextDelay()
						if player.Character then
							SpecialService.spawn(player, Regles.pickWeighted(Config.Special.order, weights, random:NextNumber()))
						end
					end
				end
			end
		end
	end)
end

return SpecialService
