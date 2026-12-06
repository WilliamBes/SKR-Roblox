-- Météores spéciaux (réglages dans Config.Special) : de temps en temps un filant, un cristal ou un instable tombe
-- sur l'usine d'un joueur. Il doit réagir : attraper le filant et l'instable avec l'aimant, casser le cristal à coups
-- (même principe que le météore géant : un ClickDetector, le serveur compte les coups et vérifie tout).
-- Le serveur ne garde que l'objet de jeu : une pièce invisible (position, ClickDetector, attributs), taguée
-- « MeteoreSpecial ». Le client dessine le modèle et l'anime lui-même (MeteoresSpeciaux.luau), ce qui évite le lag
-- d'un déplacement répliqué image par image.
-- Le paiement passe par MeteorService.collect : combo, quêtes et statistiques comptent comme pour un météore normal.
local CollectionService = game:GetService("CollectionService")
local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Config = require(ReplicatedStorage.Shared.Config)
local Regles = require(ReplicatedStorage.Shared.Regles)
local EconomyService = require(script.Parent.EconomyService)
local Meshes = require(script.Parent.Meshes)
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

-- Pièce invisible du météore, avec ses attributs (lus par MeteorService.collect et par le client)
local function makeBody(key: string, data, lifetime: number): BasePart
	local settings = Config.Special.types[key]
	local body = Instance.new("Part")
	body.Name = "MeteoreSpecial"
	body.Anchored = true
	body.CanCollide = false
	body.CanQuery = key == "Cristal" -- le ClickDetector du cristal en a besoin
	body.CanTouch = false
	body.CastShadow = false
	body.Transparency = 1
	body.Size = if key == "Cristal" then Vector3.one * settings.size * 0.8 else Vector3.one

	local value = Config.meteorValue(data.upgrades.MeteorValue) * Config.averageRarity(data.rebirths) * settings.valueFactor
	body:SetAttribute("Value", value)
	body:SetAttribute("Rarity", settings.rarity)
	body:SetAttribute("Special", key)
	body:SetAttribute("Factor", settings.valueFactor)
	body:SetAttribute("Landed", false)
	body:SetAttribute("EndsAt", workspace:GetServerTimeNow() + lifetime)
	CollectionService:AddTag(body, "MeteoreSpecial")
	return body
end

-- Durée de vie du météore, en secondes
local function lifetimeOf(key: string): number
	local settings = Config.Special.types[key]
	if key == "Filant" then
		return Regles.shootingDuration(Config.Plot.size, settings.margin, settings.seconds)
	end
	return settings.seconds
end

-- Filant : part d'au-delà d'un bord de l'usine et finit au-delà du bord opposé, à vitesse constante.
-- Le client lit From, To, StartAt et Duration pour l'animer ; le serveur déplace la pièce pour le ramassage.
local function launchShooting(plot, body: BasePart, settings, duration: number)
	local reach = Config.Plot.size / 2 + settings.margin
	local lateral = Config.Plot.size / 2 * 0.6
	local side = if random:NextInteger(0, 1) == 0 then 1 else -1
	local from = random:NextNumber(-lateral, lateral)
	local to = random:NextNumber(-lateral, lateral)
	local height = settings.height
	local startPoint, endPoint
	if random:NextInteger(0, 1) == 0 then
		startPoint, endPoint = plotPoint(plot, -reach * side, from, height), plotPoint(plot, reach * side, to, height)
	else
		startPoint, endPoint = plotPoint(plot, from, -reach * side, height), plotPoint(plot, to, reach * side, height)
	end
	body.Position = startPoint
	body:SetAttribute("Landed", true)
	body:SetAttribute("From", startPoint)
	body:SetAttribute("To", endPoint)
	body:SetAttribute("StartAt", workspace:GetServerTimeNow())
	body:SetAttribute("Duration", duration)
	-- Le trajet démarre une fois la pièce dans l'usine (un tween hors du jeu ne tourne pas toujours)
	return startPoint, function()
		TweenService:Create(body, TweenInfo.new(duration, Enum.EasingStyle.Linear), { Position = endPoint }):Play()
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
	return body.Position
end

-- Cristal : posé dans l'usine, il se casse à coups. Seul le propriétaire de l'usine peut le frapper.
local function placeCrystal(plot, body: BasePart, settings, player: Player)
	local half = Config.Plot.size / 2 - 10
	body.Position = plotPoint(plot, random:NextNumber(-half, half), random:NextNumber(-half, half), settings.size / 2)
	body:SetAttribute("HP", settings.hits)
	body:SetAttribute("MaxHP", settings.hits)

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
		if health <= 0 then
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

	local lifetime = lifetimeOf(key)
	local body = makeBody(key, data, lifetime)
	local position: Vector3
	local animate: (() -> ())? = nil -- animation à lancer une fois la pièce dans l'usine
	if key == "Filant" then
		position, animate = launchShooting(plot, body, settings, lifetime)
	elseif key == "Instable" then
		position = dropUnstable(plot, body, settings, player)
	else
		position = placeCrystal(plot, body, settings, player)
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
	Debris:AddItem(body, lifetime)

	-- Le filant arrive de loin : pas d'onde de choc à son point de départ, hors de l'usine
	if key ~= "Filant" then
		remotes.Impact:FireClient(player, position, settings.rarity)
	end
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

	-- Modèles 3D copiés pour le client, qui dessine les météores spéciaux (sans mesh, il dessine une forme simple)
	local models = Instance.new("Folder")
	models.Name = "ModelesSpeciaux"
	models.Parent = ReplicatedStorage
	for key, info in Config.Special.types do
		if info.model.mesh ~= "" then
			Meshes.load(key, info.model, info.size, function(mesh)
				mesh.Name = key
				mesh.Parent = models
			end)
		end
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
