-- La fontaine de la place : un bassin de pierre bordé de fleurs, gardé par quatre canards qui crachent de l'eau, et
-- trois vasques d'où elle descend d'étage en étage sous une gerbe de blé dorée. Mesures : Config.Fountain. Chaque
-- appareil fait couler les filets d'eau (voir client/Eaux) et entend le clapotis (tag « Fontaine », voir client/Sons).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Palette = require(ReplicatedStorage.Shared.Palette)
local Bloc = require(script.Parent.Bloc)
local Jardins = require(script.Parent.Jardins)

local Fontaine = {}

local C = Palette.couleurs
local V, CF = Vector3.new, CFrame.new
local clair, sombre = Palette.clair, Palette.sombre
local UP = Vector3.yAxis
local LOOK = Config.Fountain
local BASIN, BOWLS = LOOK.basin, LOOK.bowls

local PIERRE = C.pierre:Lerp(C.creme, 0.35)
local MARGELLE = { clair(PIERRE, 0.2), clair(PIERRE, 0.08), clair(PIERRE, 0.28), PIERRE }
local OR, FOND = C.jaune:Lerp(C.orange, 0.25), sombre(C.eau, 0.3)
local ECUME = clair(C.eau, 0.75)

-- Direction horizontale à t degrés, comme les volumes tournés de Moule
local function dir(t: number): Vector3
	return V(math.cos(math.rad(t)), 0, -math.sin(math.rad(t)))
end

-- Repère posé à r du centre dans la direction t, tourné vers l'extérieur (-Z)
local function out(t: number, r: number, y: number): CFrame
	local at = dir(t) * r + V(0, y, 0)
	return CFrame.lookAt(at, at + dir(t))
end

-- Canard de pierre assis, tourné vers -Z
local function canard(m: any, cf: CFrame)
	local stone = clair(PIERRE, 0.3)
	m.pierre:boule(V(1.5, 1.2, 2.1), cf * CF(0, 0.6, 0.1), stone, "boule", { finesse = 1 })
	m.pierre:pave(V(0.7, 0.22, 0.8), cf * CF(0, 0.92, 1.2) * CFrame.Angles(math.rad(28), 0, 0), stone, { arete = 0.08, haut = { 0.6, 0.8 } })
	m.pierre:tube({ cf * V(0, 0.9, -0.55), cf * V(0, 1.5, -0.8), cf * V(0, 1.95, -0.7) }, 0.62, stone, { pans = 7, bout = 0.5 })
	m.pierre:boule(V(0.82, 0.78, 0.86), cf * CF(0, 2.12, -0.8), stone, "boule", { finesse = 1 })
	m.lisse:pave(V(0.46, 0.18, 0.5), cf * CF(0, 2.06, -1.34) * CFrame.Angles(math.rad(6), 0, 0), OR, { arete = 0.05, uni = true })
	for _, s in { -1, 1 } do
		m.pierre:boule(V(0.3, 0.8, 1.35), cf * CF(s * 0.74, 0.74, 0.25) * CFrame.Angles(math.rad(-12), 0, 0), clair(PIERRE, 0.16), "boule", { finesse = 0 })
		m.lisse:losange(V(0.1, 0.16, 0.16), cf * CF(s * 0.37, 2.24, -1.02), C.encre, { uni = true })
	end
end

-- Quart de bassin, de 0 à 90 degrés : marche, mur à panneaux, margelle, canard au milieu et fleurs au pied
local function quart(m: any)
	local wall, top = BASIN.radius - 0.4, BASIN.height
	m.pierre:tour({ { wall + 1.1, 0 }, { wall + 1.1, 0.3 }, { wall, 0.34 } }, CFrame.identity, sombre(PIERRE, 0.04), { pans = 4, de = 0, a = 90, ouvert = true, tranches = false })
	m.pierre:tour({ { wall + 0.22, 0.34 }, { wall + 0.22, 0.62 }, { wall, 0.76 }, { wall, top - 0.5 } }, CFrame.identity, PIERRE, { pans = 4, de = 0, a = 90, ouvert = true, tranches = false })
	m.lisse:tour({ { wall - 0.75, top - 0.3 }, { wall - 0.75, 0.9 }, { 0, 0.9 } }, CFrame.identity, FOND, { pans = 4, de = 0, a = 90, ouvert = true, tranches = false, uni = true })
	for i = 0, 3 do
		local t = i * 22.5
		-- Pierres de la margelle, une par une
		m.pierre:tour({ { wall - 0.9, top - 0.52 }, { wall + 0.4, top - 0.52 }, { wall + 0.4, top - 0.14 }, { wall + 0.24, top }, { wall - 0.76, top }, { wall - 0.9, top - 0.14 } }, CFrame.identity, MARGELLE[(i * 3) % 4 + 1], { pans = 1, de = t + 0.35, a = t + 22.15, boucle = true, force = 0.25 })
		if i == 0 or i == 3 then
			-- Panneau sculpté : un cadre et un épi
			local cf = out(t + 11.25, (wall + 0.02) * math.cos(math.rad(11.25)), (top + 0.26) / 2)
			m.pierre:carreau(V(2.6, 0.95, 0.14), cf * CF(0, 0, -0.04), clair(PIERRE, 0.14), { arete = 0.1, uni = true })
			m.lisse:tube({ cf * V(0, -0.36, -0.16), cf * V(0, 0.2, -0.16) }, 0.1, OR, { pans = 4, uni = true })
			for k = 0, 2 do
				for _, s in { -1, 1 } do
					m.lisse:losange(V(0.26, 0.17, 0.12), cf * CF(s * 0.14, -0.04 + k * 0.17, -0.16) * CFrame.Angles(0, 0, s * 0.7), OR, { uni = true })
				end
			end
			for _, s in { -1, 1 } do
				m.pierre:losange(V(0.5, 0.5, 0.16), cf * CF(s * 0.85, 0, -0.12), clair(PIERRE, 0.32), { uni = true })
			end
		end
	end
	-- Socle du canard, qui dépasse du mur
	local base = out(45, wall - 0.15, 0)
	m.pierre:pave(V(2.5, top + 0.1, 2.2), base * CF(0, (top + 0.1) / 2, 0), clair(PIERRE, 0.05), { arete = 0.14 })
	m.pierre:pave(V(2.9, 0.36, 2.6), base * CF(0, top + 0.22, 0), clair(PIERRE, 0.26), { arete = 0.12, uni = true })
	m.pierre:pave(V(2.8, 0.42, 2.5), base * CF(0, 0.34, 0), sombre(PIERRE, 0.06), { arete = 0.12, uni = true })
	m.pierre:losange(V(0.9, 0.9, 0.3), base * CF(0, 1.42, -1.1), clair(PIERRE, 0.32), { uni = true })
	canard(m, base * CF(0, top + 0.38, 0) * CFrame.Angles(0, math.pi, 0))
	-- Parterres en arc, de chaque côté du socle
	for _, arc in { { 13, 36 }, { 54, 77 } } do
		m.lisse:tour({ { wall + 1, 0 }, { wall + 2.3, 0 }, { wall + 2.3, 0.4 }, { wall + 1, 0.46 } }, CFrame.identity, sombre(C.terre, 0.12), { pans = 2, de = arc[1], a = arc[2], boucle = true, uni = true })
		for i = 0, 3 do
			local a = arc[1] + i * (arc[2] - arc[1]) / 4
			m.pierre:tour({ { wall + 2.2, 0 }, { wall + 2.55, 0 }, { wall + 2.55, 0.42 }, { wall + 2.2, 0.5 } }, CFrame.identity, MARGELLE[i % 4 + 1], { pans = 1, de = a + 0.25, a = a + 5.5, boucle = true, uni = true })
		end
		for i, a in arc do
			m.pierre:pave(V(0.36, 0.52, 1.75), out(a, wall + 1.65, 0.26), MARGELLE[i + 1], { axe = 3, arete = 0.08, uni = true })
		end
		Jardins.semer(m.lisse, 9, function(i)
			return dir(arc[1] + (i + 0.5) * (arc[2] - arc[1]) / 9) * (wall + 1.35 + (i * 2 % 3) * 0.32) + V(0, 0.42, 0)
		end, arc[1])
	end
end

-- Colonne et vasques : une grosse, une moyenne, une petite, et la gerbe dorée
local function colonne(m: any)
	local light = clair(PIERRE, 0.16)
	m.pierre:tour({ { 2.9, 0.9 }, { 2.9, 1.5 }, { 2.3, 1.9 }, { 1.6, 2.4 }, { 1.3, 3.3 }, { 1.7, 3.8 } }, CFrame.identity, PIERRE, { pans = 8, ouvert = true })
	for i = 0, 7 do
		-- Feuilles d'acanthe au pied et sous la vasque
		local a = i * 45 + 22.5
		m.pierre:losange(V(0.95, 1.5, 0.4), out(a, 2.02, 2.2) * CFrame.Angles(math.rad(-34), 0, 0), clair(PIERRE, 0.26), { uni = true })
		m.pierre:losange(V(0.8, 1, 0.34), out(a, 1.62, 3.5) * CFrame.Angles(math.rad(24), 0, 0), clair(PIERRE, 0.26), { uni = true })
	end
	local sides = { 16, 12, 10 }
	for i, bowl in BOWLS do
		local r, y = bowl.radius, bowl.height
		local depth = ({ 1.35, 1.2, 0.85 })[i]
		-- Vasque : dessous galbé, lèvre, puis l'intérieur
		m.pierre:tour({ { r * 0.26, y - depth }, { r * 0.56, y - depth * 0.84 }, { r * 0.86, y - depth * 0.46 }, { r, y - depth * 0.16 }, { r, y }, { r - 0.32, y }, { r - 0.46, y - 0.3 }, { 0, y - 0.36, FOND } }, CFrame.identity, if i == 2 then PIERRE else light, { pans = sides[i], ouvert = true, force = 0.45 })
		for k = 0, bowl.falls - 1 do
			-- Bec de pierre au départ de chaque ruban
			local cf = out(k * 360 / bowl.falls, r * math.cos(math.pi / sides[i]) + 0.02, y - 0.1)
			m.pierre:pave(V(1.25 - i * 0.18, 0.3, 0.5), cf, clair(PIERRE, 0.36), { arete = 0.08, uni = true })
		end
		local next = BOWLS[i + 1]
		if next then
			-- Fût jusqu'à la vasque suivante, avec une bague
			local w, floor, roof = r * 0.24, y - 0.4, next.height - ({ 1.2, 0.85 })[i] :: number
			m.pierre:tour({ { w * 1.5, floor }, { w * 1.5, floor + 0.7 }, { w, floor + 1 }, { w * 0.82, (floor + roof) / 2 }, { w, roof - 0.3 }, { next.radius * 0.36, roof + 0.05 } }, CFrame.identity, PIERRE, { pans = 8, ouvert = true })
			m.lisse:anneau(w * 0.95, 0.22, CF(0, (floor + roof) / 2 + 0.1, 0), OR, 8, 4, { uni = true })
		end
	end
	-- Gerbe de blé dorée
	local y = BOWLS[#BOWLS].height
	m.pierre:tour({ { 0.62, y - 0.4 }, { 0.62, y + 0.1 }, { 0.36, y + 0.35 }, { 0.3, y + 0.6 } }, CFrame.identity, light, { pans = 8 })
	for i = 0, 8 do
		local a = i * 40
		local lean = if i % 2 == 0 then 0.75 else 0.42
		local foot, head = dir(a) * 0.24 + V(0, y + 0.55, 0), dir(a) * lean + V(0, y + 1.9 + i % 2 * 0.4, 0)
		m.lisse:tube({ foot, dir(a) * 0.12 + V(0, y + 1.05, 0), head }, 0.14, OR, { pans = 4, uni = true })
		-- Épi : trois paires de grains et une pointe
		local up = CFrame.lookAt(head, head + (head - foot).Unit) * CFrame.Angles(math.rad(-90), 0, 0)
		for k = 0, 2 do
			for _, s in { -1, 1 } do
				m.lisse:losange(V(0.24, 0.42, 0.26), up * CF(s * 0.12, k * 0.24, 0) * CFrame.Angles(0, 0, -s * 0.5), clair(OR, 0.1 + k * 0.06), { uni = true })
			end
		end
		m.lisse:losange(V(0.2, 0.44, 0.2), up * CF(0, 0.78, 0), clair(OR, 0.25), { uni = true })
	end
	m.lisse:anneau(0.2, 0.2, CF(0, y + 1.05, 0), C.rouge, 8, 4, { uni = true })
end

-- Position d'un filet d'eau sur un ruban : u de 0 (bec) à 1 (surface du dessous)
function Fontaine.chute(tier: number, u: number): (number, number)
	local bowl = BOWLS[tier]
	local below = if tier == 1 then BASIN.water else BOWLS[tier - 1].water
	return bowl.radius + 0.26 + bowl.reach * u, bowl.height - 0.02 - (bowl.height - below) * u * u
end

-- Demi-largeur d'un ruban à son départ
function Fontaine.largeur(tier: number): number
	return 0.72 - tier * 0.13
end

-- La surface de l'eau à chaque étage
local function surfaces(m: any)
	m.eau:tour({ { BASIN.radius - 1.1, BASIN.water }, { 0, BASIN.water } }, CFrame.identity, C.eau, { pans = 16, uni = true, ouvert = true })
	for _, bowl in BOWLS do
		m.eau:tour({ { bowl.radius - 0.34, bowl.water }, { 0, bowl.water } }, CFrame.identity, clair(C.eau, 0.12), { pans = 16, uni = true, ouvert = true })
	end
end

-- Les rubans d'eau d'un étage à l'autre
local function rubans(m: any)
	local steps = 6
	for tier, bowl in BOWLS do
		local wide = Fontaine.largeur(tier)
		for k = 0, bowl.falls - 1 do
			local t = k * 360 / bowl.falls
			local side = dir(t + 90)
			local points = { { dir(t) * (bowl.radius - 0.5) + V(0, bowl.height + 0.03, 0), wide * 0.9 } }
			for i = 0, steps do
				local r, y = Fontaine.chute(tier, i / steps)
				table.insert(points, { dir(t) * r + V(0, y + (if i == 0 then 0.05 else 0), 0), wide * (1 + i / steps * 0.3) })
			end
			for i = 1, #points - 1 do
				local a, b = points[i], points[i + 1]
				local wa, wb = side * (a[2] :: number), side * (b[2] :: number)
				local pa, pb = a[1] :: Vector3, b[1] :: Vector3
				local normal = dir(t) + UP * 0.6
				-- Trois bandes : les bords du ruban moussent, son milieu reste bleu
				for _, band in { { -1, -0.5, 0.86 }, { -0.5, 0.45, 0.4 }, { 0.45, 1, 0.8 } } do
					local face = { pa + wa * band[1], pa + wa * band[2], pb + wb * band[2], pb + wb * band[1] }
					local color = clair(C.eau, band[3] + (i % 2) * 0.1)
					m.eau:face(face, normal, color)
					m.eau:face(face, -normal, color)
				end
			end
		end
	end
end

-- Gouttes : un jet lancé depuis cf (vers -Z), une écume en anneau ou une bruine
local function gouttes(parent: Instance, name: string, size: Vector3, cf: CFrame, setup: { [string]: any })
	local part = Bloc.ghost(Bloc.part(parent, size, cf, C.eau))
	part.Name = name
	part.Transparency = 1
	local emitter = Instance.new("ParticleEmitter")
	emitter.Texture = "rbxasset://textures/particles/smoke_main.dds"
	emitter.Color = ColorSequence.new(ECUME)
	emitter.LightInfluence = 1
	for key, value in setup do
		(emitter :: any)[key] = value
	end
	emitter.Parent = part
end

-- La fontaine, cf au milieu de la place
function Fontaine.build(parent: Instance, cf: CFrame)
	local model = Bloc.model(parent, "Fontaine")
	for i = 0, 3 do
		Bloc.moule(model, "fontaine:quart", cf * CFrame.Angles(0, i * math.pi / 2, 0), quart)
	end
	Bloc.moule(model, "fontaine:colonne", cf, colonne)
	Bloc.moule(model, "fontaine:eau", cf, surfaces, { ombre = false })
	-- Le verre cache les gouttes qui passent derrière lui : les rubans sont d'une matière simple
	local falls = Bloc.moule(model, "fontaine:rubans", cf, rubans, { ombre = false }).eau
	if falls then -- absents de l'essai de démarrage, le temps que leur forme se fabrique
		falls.Material = Enum.Material.SmoothPlastic
		falls.Transparency = 0.22
		falls.Reflectance = 0
	end
	-- Ce qui arrête le joueur : le bord du bassin, son fond, la colonne et la grande vasque
	for i = 0, 15 do
		local t = 11.25 + i * 22.5
		Bloc.mur(model, V(3.8, BASIN.height, 1.3), cf * out(t, BASIN.radius - 0.75, BASIN.height / 2), Enum.Material.Slate)
	end
	for _, disc in { { 0.9, BASIN.radius * 2 - 1, 0.45 }, { 6, 2.8, 3 }, { 0.6, BOWLS[1].radius * 1.9, BOWLS[1].height - 0.3 } } do
		local wall = Bloc.mur(model, V(disc[1], disc[2], disc[2]), cf * CF(0, disc[3], 0) * CFrame.Angles(0, 0, math.pi / 2), Enum.Material.Slate)
		wall.Shape = Enum.PartType.Cylinder
	end

	-- Le jet de chaque canard, la gerbe du sommet, l'écume au pied des chutes
	local round = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.34), NumberSequenceKeypoint.new(1, 0.5) })
	local fade = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.15), NumberSequenceKeypoint.new(0.8, 0.35), NumberSequenceKeypoint.new(1, 1) })
	for i = 0, 3 do
		local beak = cf * CFrame.Angles(0, i * math.pi / 2, 0) * out(45, BASIN.radius - 0.55, 0) * CF(0, BASIN.height + 2.44, 1.6) * CFrame.Angles(0, math.pi, 0)
		gouttes(model, "Jet", V(0.2, 0.2, 0.2), beak * CFrame.Angles(math.rad(24), 0, 0), {
			EmissionDirection = Enum.NormalId.Front,
			Speed = NumberRange.new(5, 5.6),
			SpreadAngle = Vector2.new(3, 3),
			Acceleration = V(0, -26, 0),
			Lifetime = NumberRange.new(0.62),
			Rate = 30,
			Size = round,
			Transparency = fade,
		})
	end
	local crown = BOWLS[#BOWLS].height + 2.3
	gouttes(model, "Gerbe", V(0.3, 0.2, 0.3), cf * CF(0, crown, 0), {
		EmissionDirection = Enum.NormalId.Top,
		Speed = NumberRange.new(6, 8),
		SpreadAngle = Vector2.new(16, 16),
		Acceleration = V(0, -24, 0),
		Lifetime = NumberRange.new(0.8, 1),
		Rate = 34,
		Size = round,
		Transparency = fade,
	})
	for tier, bowl in BOWLS do
		local r, y = Fontaine.chute(tier, 1)
		gouttes(model, "Ecume", V(r * 2 + 0.8, 0.1, r * 2 + 0.8), cf * CF(0, y + 0.1, 0), {
			Shape = Enum.ParticleEmitterShape.Disc,
			ShapePartial = 0.86,
			EmissionDirection = Enum.NormalId.Top,
			Speed = NumberRange.new(0.8, 2),
			SpreadAngle = Vector2.new(30, 30),
			Acceleration = V(0, -5, 0),
			Lifetime = NumberRange.new(0.4, 0.75),
			Rate = 12 + bowl.falls * 4,
			Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.3), NumberSequenceKeypoint.new(1, 0.95) }),
			Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.35), NumberSequenceKeypoint.new(1, 1) }),
		})
	end
	model.WorldPivot = cf -- d'où chaque appareil calcule ses filets d'eau
	model:AddTag("Fontaine")
	return model
end

return Fontaine
