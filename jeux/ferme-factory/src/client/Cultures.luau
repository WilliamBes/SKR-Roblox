-- Les sillons et les plants, dessinés sur chaque appareil d'après les attributs des cases : la pousse se voit sans que le
-- serveur envoie quoi que ce soit. Chaque image ne revoit qu'une partie des cases, et n'y remplace que les pièces changées.
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Champ = require(ReplicatedStorage.Shared.Champ)
local Config = require(ReplicatedStorage.Shared.Config)
local Palette = require(ReplicatedStorage.Shared.Palette)
local Plants = require(script.Parent.Plants)
local UI = require(script.Parent.Composants)

local Cultures = {}

local FIELD = Config.Field
local INTERVAL = 0.2 -- secondes pour revoir toutes les cases
local BUILDS = 8 -- cases redessinées par image, au plus : arriver sur un grand champ ne fige pas le jeu
local HIDDEN = -2 -- stade d'une case trop loin
local FLIGHT = 0.8 -- secondes de vol du « +1 » d'une récolte

-- state, rarity, wet, ripe (heure de la récolte) : lus sur la case, à relire quand stale. names, parts : les pièces posées,
-- par rôle
type Case = {
	tile: BasePart,
	at: number, -- place dans la liste
	stale: boolean,
	position: Vector3,
	top: CFrame,
	seed: number,
	state: number,
	crop: string?, -- sa culture, rien pour du blé
	rarity: number,
	wet: boolean,
	ripe: number,
	grow: number, -- secondes de sa pousse entière
	height: number, -- part de sa hauteur montrée
	stage: number, -- le dernier dessiné
	names: { [string]: string },
	parts: { [string]: { BasePart } },
	shownWet: boolean,
	watch: RBXScriptConnection?,
}

local function read(case: Case)
	local seen: any = case.tile:GetAttributes()
	case.stale = false
	case.state = seen.S or 0
	case.crop = seen.C
	case.rarity = seen.R or 1
	case.wet = seen.W == true
	case.ripe = seen.T or 0
	case.grow = seen.G or FIELD.growSeconds
end

-- Stade à dessiner : -1 terre brute, 0 sillons, 1 à 5 pousse du plant ; puis la part de sa hauteur, par petits crans
local function stageOf(case: Case, now: number): (number, number)
	if case.state == Champ.TILLED then
		return 0, 1
	elseif case.state ~= Champ.PLANTED then
		return -1, 1
	end
	local stage, part = Champ.stage(FIELD.stages, Champ.grown(case.ripe, case.wet, case.grow, FIELD.drySlowdown, now))
	local from = FIELD.growFrom[stage] or 1
	return stage, from + (1 - from) * math.floor(part * FIELD.growSteps) / FIELD.growSteps
end

-- Remplace la pièce de ce rôle si elle a changé
local function show(folder: Instance, case: Case, role: string, name: string?): boolean
	if case.names[role] == name then
		return false
	end
	local old = case.parts[role]
	if old then
		for _, part in old do
			part:Destroy()
		end
	end
	case.names[role] = name :: any
	case.parts[role] = if name then Plants.poser(folder, name, case.top) else nil :: any
	return true
end

-- Hauteur du plus grand plant posé, en studs ; 0 sans plant
local function tallest(case: Case): number
	local tall = 0
	if case.parts.plants then
		for _, part in case.parts.plants do
			tall = math.max(tall, part.Size.Y)
		end
	end
	return tall
end

-- Met les plants à cette part de leur hauteur, le pied dans la terre. from : hauteur d'avant, en studs, d'où part un petit
-- rebond (0 : il sort de terre) ; nil sans rebond
local function stretch(case: Case, height: number, from: number?)
	if not case.parts.plants then
		return
	end
	-- Jamais plus bas que le plant d'avant : il ne se tasse pas en grandissant
	local first = if not from or from == 0 then height * 0.6 else math.min(from / math.max(tallest(case), 0.01), height)
	for _, part in case.parts.plants do
		local whole: Vector3 = part:GetAttribute("Entier") or part.Size
		part:SetAttribute("Entier", whole)
		local centre = part.PivotOffset:Inverse()
		local function at(share: number): (Vector3, CFrame)
			return Vector3.new(whole.X, whole.Y * share, whole.Z), case.top * (centre - Vector3.new(0, centre.Y * (1 - share), 0))
		end
		local size, place = at(height)
		if from then
			part.Size, part.CFrame = at(first)
			TweenService:Create(part, TweenInfo.new(FIELD.growPop, Enum.EasingStyle.Back), { Size = size, CFrame = place }):Play()
		else
			part.Size, part.CFrame = size, place
		end
	end
end

local function draw(folder: Instance, case: Case, stage: number, detail: number, height: number): boolean
	local ground: string?, crop: string? = nil, nil
	if stage ~= HIDDEN then
		ground, crop = Plants.noms(stage, detail, case.seed, case.crop)
	end
	local fresh = show(folder, case, "terre", ground)
	if case.parts.terre and stage >= 0 and (fresh or case.shownWet ~= case.wet) then
		case.shownWet = case.wet
		Plants.teinter(case.parts.terre, if case.wet then Palette.sols.sillonMouille else Palette.sols.sillonSec)
	end
	local before, tall = case.stage, tallest(case)
	local planted = show(folder, case, "plants", crop)
	if crop and (planted or case.height ~= height) then
		-- Il rebondit quand il vient de grandir d'un stade, pas quand le joueur s'approche
		stretch(case, height, if planted and detail > 0 and stage == before + 1 then tall else nil)
	end
	case.stage, case.height = stage, height
	local changed = planted or fresh
	local rare = crop ~= nil and case.rarity > 1
	if show(folder, case, "lisere", if rare then "lisere" else nil) and rare then
		Plants.teinter(case.parts.lisere, UI.rgb(Config.Rarities[case.rarity].color))
	end
	return changed
end

-- « +1 🌾 » qui s'envole d'une case récoltée, ou le total d'une grande zone, un peu plus gros. Dessiner l'icône coûte cher : une
-- étiquette au bout de son vol attend la prochaine récolte pareille
type Pop = { anchor: Part, gui: BillboardGui, count: TextLabel }
local pops: { [string]: { Pop } } = {}
-- row : la ligne d'un total, en partant du haut. En lignes d'écran, deux totaux ne se couvrent jamais, même de loin ; vers le
-- bas, ils ne passent pas derrière le nom et le niveau du champ
local function popHarvest(parent: Instance, position: Vector3, item: string, rarity: number, n: number, row: number)
	local key = item .. rarity
	local resting = pops[key] or {}
	pops[key] = resting
	local pop = table.remove(resting)
	if not pop then
		local anchor = Instance.new("Part")
		anchor.Anchored = true
		anchor.CanCollide = false
		anchor.CanQuery = false
		anchor.CanTouch = false
		anchor.Transparency = 1
		anchor.Size = Vector3.one
		anchor.Parent = parent
		local gui = UI.make("BillboardGui", { AlwaysOnTop = true, Parent = anchor })
		local color = if rarity > 1 then UI.rgb(Config.Rarities[rarity].color) else Palette.couleurs.creme
		local count = UI.text({ Size = UDim2.fromScale(0.6, 1), Text = "", TextColor3 = color, Parent = gui })
		local stroke = count:FindFirstChildOfClass("UIStroke") :: UIStroke
		stroke.Enabled = true -- posé sur le monde, il garde son contour, même dans une couleur foncée
		UI.emoji(gui, Config.Items[item].icon, UDim2.fromScale(0.78, 0.5), 32)
		pop = { anchor = anchor, gui = gui, count = count }
	end
	pop.gui.Size = if n > 1 then UDim2.fromOffset(120, 44) else UDim2.fromOffset(90, 34)
	pop.gui.SizeOffset = Vector2.new(0, -row)
	pop.count.Text = "+" .. n
	local start = position + Vector3.new(0, 2.5, 0)
	pop.anchor.Position = start
	pop.gui.Enabled = true
	TweenService:Create(pop.anchor, TweenInfo.new(FLIGHT), { Position = start + Vector3.new(0, 3, 0) }):Play()
	task.delay(FLIGHT, function()
		pop.gui.Enabled = false
		table.insert(resting, pop)
	end)
end

-- L'éclat de la récolte dorée : une gerbe d'étoiles qui jaillit des plants. La même source sert à chaque fois.
local spark: Part? = nil
local function sparkle(parent: Instance, position: Vector3)
	local source = spark
	if not source then
		local made = Instance.new("Part")
		made.Name = "RecolteDoree"
		made.Anchored = true
		made.CanCollide, made.CanQuery, made.CanTouch, made.CastShadow = false, false, false, false
		made.Transparency = 1
		made.Size = Vector3.new(4, 1, 4)
		UI.make("ParticleEmitter", {
			Texture = "rbxasset://textures/particles/sparkles_main.dds",
			Color = ColorSequence.new(Color3.fromRGB(255, 226, 120), Color3.fromRGB(255, 176, 40)),
			LightEmission = 0.8,
			LightInfluence = 0,
			Rate = 0,
			Speed = NumberRange.new(14, 24),
			SpreadAngle = Vector2.new(40, 40),
			Acceleration = Vector3.new(0, -26, 0),
			Drag = 1,
			Lifetime = NumberRange.new(0.8, 1.4),
			Rotation = NumberRange.new(0, 360),
			RotSpeed = NumberRange.new(-180, 180),
			Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1.3), NumberSequenceKeypoint.new(0.7, 0.9), NumberSequenceKeypoint.new(1, 0) }),
			Parent = made,
		})
		made.Parent = parent
		spark, source = made, made
	end
	local part = source :: Part
	part.Position = position + Vector3.new(0, 1.5, 0);
	(part:FindFirstChildOfClass("ParticleEmitter") :: ParticleEmitter):Emit(45)
end

function Cultures.start(ctx: any)
	local folder = Instance.new("Folder")
	folder.Name = "Cultures"
	folder.Parent = workspace
	local camera = workspace.CurrentCamera
	local list: { Case } = {}
	local cases: { [Instance]: Case } = {}

	local function track(tile: Instance)
		if not tile:IsA("BasePart") or cases[tile] then
			return
		end
		local seed = tile:GetAttribute("Index") or 0
		-- Un demi-tour une case sur deux : les sillons restent alignés
		local turn = CFrame.Angles(0, if seed % 2 == 0 then 0 else math.pi, 0)
		local case = {
			tile = tile,
			at = #list + 1,
			stale = true,
			position = tile.Position,
			top = tile.CFrame * CFrame.new(0, tile.Size.Y / 2, 0) * turn,
			seed = seed,
			stage = HIDDEN,
			height = 1,
			names = {},
			parts = {},
			shownWet = false,
		} :: any
		case.watch = tile.AttributeChanged:Connect(function()
			case.stale = true
		end)
		cases[tile] = case
		table.insert(list, case)
	end
	local function forget(tile: Instance)
		local case = cases[tile]
		if not case then
			return
		end
		draw(folder, case, HIDDEN, 0, 1)
		if case.watch then
			case.watch:Disconnect()
		end
		-- La dernière prend sa place
		local last = list[#list]
		list[case.at], last.at = last, case.at
		table.remove(list)
		cases[tile] = nil
	end
	CollectionService:GetInstanceAddedSignal("Case"):Connect(track)
	CollectionService:GetInstanceRemovedSignal("Case"):Connect(forget)
	for _, tile in CollectionService:GetTagged("Case") do
		track(tile)
	end

	local nextOne = 1
	RunService.Heartbeat:Connect(function(dt)
		local now = workspace:GetServerTimeNow()
		local eye = camera.CFrame.Position
		local built = 0
		for _ = 1, math.min(#list, math.ceil(#list * dt / INTERVAL)) do
			nextOne = if nextOne < #list then nextOne + 1 else 1
			local case = list[nextOne]
			if case.stale then
				read(case)
			end
			local distance = (case.position - eye).Magnitude
			local detail = if distance < FIELD.fineDistance then 2 elseif distance < FIELD.detailDistance then 1 else 0
			local stage, height = HIDDEN, 1
			if distance < FIELD.drawDistance then
				stage, height = stageOf(case, now)
			end
			if draw(folder, case, stage, detail, height) then
				built += 1
				if built == BUILDS then
					break
				end
			end
		end
	end)

	ctx.onEvent("harvest", function(labels: { { at: Vector3, item: string, rarity: number, n: number, row: number } }, _, golden: number?)
		if golden and labels[1] then
			local middle = Vector3.zero
			for _, label in labels do
				middle += label.at / #labels
			end
			sparkle(folder, middle)
		end
		for _, label in labels do
			-- Les fermiers récoltent aussi quand le joueur est au village : là où les plants ne se voient plus, rien ne s'envole
			if (label.at - camera.CFrame.Position).Magnitude < FIELD.drawDistance then
				popHarvest(folder, label.at, label.item, label.rarity, label.n, label.row)
			end
		end
	end)
end

return Cultures
