-- Les familiers qui suivent chaque joueur et l'aura qui tourne autour de lui. Le serveur publie seulement leurs noms,
-- dans les attributs « Pets » et « Aura » du joueur ; chaque écran les dessine.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Icone = require(script.Parent.Icone)
local Pate = require(script.Parent.Pate)

local Compagnons = {}

local SCALE = 0.46
local FAR = 220 -- au-delà, ils ne bougent plus
-- Places derrière le joueur : à droite, à gauche, au milieu, puis plus loin
local PLACES = { Vector3.new(3.2, 0, 3.2), Vector3.new(-3.2, 0, 3.2), Vector3.new(0, 0, 5.4), Vector3.new(4.4, 0, 6.6), Vector3.new(-4.4, 0, 6.6) }

local folder = Instance.new("Folder")
folder.Name = "Compagnons"

type Rider = { root: BasePart, model: Model, at: CFrame }
type Entry = { pets: { Rider }, aura: Rider?, emitter: ParticleEmitter? }
local entries: { [Player]: Entry } = {}

-- Soude toutes les pièces à une seule : bouger le modèle ne coûte plus qu'une position
local function weld(pate: any, scale: number): Rider
	pate:pose(CFrame.identity, scale, 1, 1, 1)
	local root = Instance.new("Part")
	root.Name = "Racine"
	root.Size = Vector3.one * 0.2
	root.Transparency = 1
	root.Anchored = true
	root.CanCollide, root.CanTouch, root.CanQuery = false, false, false
	root.CFrame = CFrame.identity
	root.Parent = pate.model
	for _, piece in pate.pieces do
		local part = piece.part
		part.CastShadow = false
		part.Massless = true
		local link = Instance.new("WeldConstraint")
		link.Part0, link.Part1 = root, part
		link.Parent = part
		part.Anchored = false
	end
	pate.model.Parent = folder
	return { root = root, model = pate.model, at = CFrame.identity }
end

-- Ce qui tourne pour chaque aura : n motifs dessinés en (x, y, z), a = angle du motif ; et ses étincelles
local AURAS: { [string]: { count: number, colors: { string }, rate: number, draw: (any, number, number, number, number, string) -> () } } = {
	bubbles = { count = 9, colors = { "bdf0ff", "8fe3ff" }, rate = 4, draw = function(o, x, y, z, i, color)
		local s = 0.7 + i % 3 * 0.35
		o:ball(x, y + i % 3 * 0.8, z, s, s, s, color, 0, 0, 0, "G")
	end },
	sparkles = { count = 7, colors = { "fff3a0", "ffd43b" }, rate = 10, draw = function(o, x, y, z, i, color)
		o:star(x, y + i % 2 * 1.4, z, 1.1, color, "N")
	end },
	confetti = { count = 16, colors = { "ff4f6d", "ffe14a", "5cf06a", "3ac0ff", "a45bff" }, rate = 8, draw = function(o, x, y, z, i, color)
		o:box(x, y + i * 7 % 5 * 0.7, z, 0.5, 0.3, 0.12, color, i * 40, i * 70, i * 25)
	end },
	hearts = { count = 7, colors = { "ff2f68", "ff8fb8" }, rate = 6, draw = function(o, x, y, z, i, color)
		for _, side in { -1, 1 } do
			o:ball(x + side * 0.2, y + i % 2 * 1.2, z, 0.5, 0.78, 0.4, color, 0, 0, side * -38, "N")
		end
	end },
	flame = { count = 12, colors = { "ff5a1f", "ffb52b" }, rate = 16, draw = function(o, x, y, z, i, color)
		o:cone(x, y - 2.2, z, 1.0, 1.6 + i % 3 * 0.6, color, 0, 0, 0, "N", 4)
	end },
	thunder = { count = 6, colors = { "ffee3f", "b9a8ff" }, rate = 14, draw = function(o, x, y, z, _, color)
		o:box(x - 0.05, y + 0.5, z, 0.3, 0.9, 0.2, color, 0, 0, -24, "N")
		o:box(x, y, z, 0.7, 0.2, 0.2, color, 0, 0, 12, "N")
		o:box(x + 0.05, y - 0.5, z, 0.3, 0.9, 0.2, color, 0, 0, -24, "N")
	end },
	galaxy = { count = 18, colors = { "ff7fe0", "8ff0ff", "a45bff", "ffffff" }, rate = 16, draw = function(o, x, y, z, i, color)
		local s = if i % 6 == 0 then 1.1 else 0.36
		o:ball(x * (0.75 + i / 18 * 0.5), y + math.sin(i * 0.7), z * (0.75 + i / 18 * 0.5), s, s, s, color, 0, 0, 0, "N")
	end },
	rainbow = { count = 24, colors = { "ff4f6d", "ff9a2b", "ffe14a", "5cf06a", "3ac0ff", "a45bff" }, rate = 20, draw = function(o, x, y, z, i, color)
		o:ball(x, y + math.sin(i / 24 * 4 * math.pi) * 0.9, z, 0.62, 0.62, 0.62, color, 0, 0, 0, "N")
	end },
}

local function buildAura(key: string): (Rider?, ParticleEmitter?)
	local spec = AURAS[key]
	if not spec then
		return nil, nil
	end
	local pate = Pate.new("Aura")
	for i = 1, spec.count do
		local a = i / spec.count * 2 * math.pi
		spec.draw(pate, math.sin(a) * 3, 0, math.cos(a) * 3, i, spec.colors[(i - 1) % #spec.colors + 1])
	end
	local rider = weld(pate, 1)
	local emitter = Instance.new("ParticleEmitter")
	emitter.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	emitter.Color = ColorSequence.new(Color3.fromHex(spec.colors[1]), Color3.fromHex(spec.colors[2]))
	emitter.Size = NumberSequence.new(0.7, 0)
	emitter.Lifetime = NumberRange.new(0.6, 1.3)
	emitter.Speed = NumberRange.new(1, 4)
	emitter.SpreadAngle = Vector2.new(180, 180)
	emitter.Rate = spec.rate
	emitter.LightEmission = 0.8
	emitter.LightInfluence = 0
	local area = Instance.new("Attachment")
	area.Parent = rider.root
	emitter.Parent = area
	return rider, emitter
end

local function setPets(player: Player)
	local entry = entries[player]
	for _, pet in entry.pets do
		pet.model:Destroy()
	end
	entry.pets = {}
	for key in string.gmatch(tostring(player:GetAttribute("Pets") or ""), "%w+") do
		if #entry.pets < #PLACES then
			table.insert(entry.pets, weld(Icone.item(key, player ~= Players.LocalPlayer), SCALE))
		end
	end
end

local function setAura(player: Player)
	local entry = entries[player]
	if entry.aura then
		entry.aura.model:Destroy()
	end
	entry.aura, entry.emitter = buildAura(tostring(player:GetAttribute("Aura") or ""))
end

local function watch(player: Player)
	entries[player] = { pets = {} }
	player:GetAttributeChangedSignal("Pets"):Connect(function()
		setPets(player)
	end)
	player:GetAttributeChangedSignal("Aura"):Connect(function()
		setAura(player)
	end)
	setPets(player)
	setAura(player)
end

local function forget(player: Player)
	local entry = entries[player]
	entries[player] = nil
	if entry then
		for _, pet in entry.pets do
			pet.model:Destroy()
		end
		if entry.aura then
			entry.aura.model:Destroy()
		end
	end
end

local function update(player: Player, entry: Entry, dt: number, eye: Vector3)
	local character = player.Character
	local root = character and character.PrimaryPart
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local near = root ~= nil and (root.Position - eye).Magnitude < FAR
	if entry.emitter then
		entry.emitter.Enabled = near
	end
	if not root or not humanoid or not near then
		return
	end
	local now = os.clock()
	local feet = root.Position.Y - root.Size.Y / 2 - humanoid.HipHeight
	local _, yaw = root.CFrame:ToOrientation()
	local base = CFrame.new(root.Position.X, feet, root.Position.Z) * CFrame.Angles(0, yaw, 0)
	for i, pet in entry.pets do
		local target = base * CFrame.new(PLACES[i])
		if (target.Position - pet.at.Position).Magnitude > 40 then
			pet.at = target
		end
		local before = pet.at.Position
		pet.at = pet.at:Lerp(target, 1 - math.exp(-dt * 7))
		local moving = math.min(1, (pet.at.Position - before).Magnitude / math.max(dt, 0.001) / 8)
		local hop = math.abs(math.sin(now * 9 + i)) * 0.9 * moving + math.abs(math.sin(now * 2 + i * 1.3)) * 0.15
		pet.root.CFrame = pet.at * CFrame.new(0, hop, 0) * CFrame.Angles(math.sin(now * 9 + i) * 0.12 * moving, 0, 0)
	end
	if entry.aura then
		entry.aura.root.CFrame = CFrame.new(root.Position + Vector3.new(0, math.sin(now * 1.6) * 0.25, 0)) * CFrame.Angles(0, now * 1.5, 0)
	end
end

function Compagnons.start(_: any)
	folder.Parent = workspace
	Players.PlayerAdded:Connect(watch)
	Players.PlayerRemoving:Connect(forget)
	for _, player in Players:GetPlayers() do
		task.spawn(watch, player)
	end
	RunService.Heartbeat:Connect(function(dt)
		local eye = workspace.CurrentCamera.CFrame.Position
		for player, entry in entries do
			update(player, entry, dt, eye)
		end
	end)
end

return Compagnons
