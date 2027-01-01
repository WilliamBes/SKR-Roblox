-- Habille le terrain d'une ferme : pelouse nuancée, clôture et haies, fleurs, cailloux, objets près de l'entrée et portail.
-- Les semis évitent les routes, les parcelles, les bâtiments et les zones au sol.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Convoyeurs = require(ReplicatedStorage.Shared.Convoyeurs)
local Palette = require(ReplicatedStorage.Shared.Palette)
local Plan = require(ReplicatedStorage.Shared.Plan)
local Prairie = require(ReplicatedStorage.Shared.Prairie)
local Bloc = require(script.Parent.Bloc)
local Decor = require(script.Parent.Decor)
local Nature = require(script.Parent.Nature)
local Outillage = require(script.Parent.Outillage)
local Terre = require(script.Parent.Terre)
local Voirie = require(script.Parent.Voirie)

local Jardin = {}

local C = Palette.couleurs
local V, CF = Vector3.new, CFrame.new
local clair, sombre = Palette.clair, Palette.sombre
local WOOD = Enum.Material.Wood

-- Sème des plantes de ce rayon là où l'herbe est libre, à l'écart de celles déjà plantées (taken : voir Prairie.plante)
local function sow(cf: CFrame, random: Random, taken: { { number } }, count: number, radius: number, place: (Vector3, number) -> ())
	local sides, halfDepth = Config.Map.farmSides, Config.Map.farmDepth / 2
	local placed = 0
	for _ = 1, count * 5 do
		if placed >= count then
			return
		end
		local x = random:NextNumber(sides[1], sides[2])
		local z = random:NextNumber(-halfDepth, halfDepth)
		if Prairie.free(Config, x, z, radius) and Prairie.plante(taken, x, z, radius) then
			placed += 1
			place((cf * CF(x, Config.Ground.lawn, z)).Position, placed)
		end
	end
end

-- Poteau de bois au coin de la route du garage : une planche en flèche pointée vers -X, lisible des deux côtés, l'emblème
-- du garage au-dessus et quelques fleurs au pied. cf : au sol
local function signpost(parent: Instance, cf: CFrame)
	local tilt = CF(0, 6, 0) * CFrame.Angles(0, 0, math.rad(-3))
	Bloc.moule(parent, "jardin:fleche", cf, function(m)
		for i = 0, 6 do
			local turn = CFrame.Angles(0, i * math.pi * 2 / 7, 0)
			local tint = if i % 3 == 0 then clair(C.pierre, 0.12) elseif i % 3 == 1 then C.pierre else sombre(C.pierre, 0.08)
			m.lisse:pave(V(0.92, 0.7 + i % 2 * 0.16, 0.7), turn * CF(0, 0.32, 0.72), tint, { arete = 0.12, uni = true })
		end
		m.bois:pave(V(0.72, 7.6, 0.72), CF(0, 3.8, 0), C.bois, { arete = 0.1, force = 0.5 })
		m.lisse:pave(V(1, 0.24, 1), CF(0, 7.7, 0), C.fer, { arete = 0.06, uni = true })
		-- Deux épaisseurs : une planche sombre, une rouge plus petite sur chaque face
		local function arrow(grow: number): { Vector2 }
			local w, h = 2.35 + grow, 0.72 + grow
			return { Vector2.new(w, -h), Vector2.new(w - 0.45, 0), Vector2.new(w, h), Vector2.new(-w + 0.3, h), Vector2.new(-w - 0.75 - grow, 0), Vector2.new(-w + 0.3, -h) }
		end
		m.lisse:contour(arrow(0.16), 0.3, tilt * CF(0, 0, -0.5), C.boisSombre, { arete = 0.05, uni = true })
		m.lisse:contour(arrow(0.16), 0.3, tilt * CF(0, 0, 0.5), C.boisSombre, { arete = 0.05, uni = true })
		m.lisse:contour(arrow(0), 0.1, tilt * CF(0, 0, -0.68), C.rouge, { arete = 0.03, uni = true })
		m.lisse:contour(arrow(0), 0.1, tilt * CF(0, 0, 0.68), C.rouge, { arete = 0.03, uni = true })
		for _, x in { -1.75, 1.75 } do
			for _, z in { -0.76, 0.76 } do
				m.lisse:boule(V(0.2, 0.2, 0.12), tilt * CF(x, 0, z), Outillage.LAITON, "boule", { finesse = 0 })
			end
		end
		Outillage.embleme(m, CF(0, 8.75, 0), 0.92)
	end, { fondre = { "metal" } })
	for _, z in { -0.74, 0.74 } do
		local board = Bloc.ghost(Bloc.part(parent, V(3.1, 1.05, 0.05), cf * tilt * CF(0, 0, z), C.rouge))
		Bloc.lettres(board, "sign_garage", if z < 0 then Enum.NormalId.Front else Enum.NormalId.Back, clair(C.creme, 0.3))
	end
	Bloc.mur(parent, V(1.6, 7.6, 1.6), cf * CF(0, 3.8, 0))
	Decor.flowers(parent, (cf * CF(1.5, 0, -0.7)).Position, Random.new(5))
	Decor.flowers(parent, (cf * CF(-1.4, 0, -0.9)).Position, Random.new(9))
end

-- Pièces de bois d'un pilier du portail : socle maçonné, poteau, ferrures, contrefiche et lanterne. s : côté
local function pillar(m: any, x: number, s: number)
	-- Socle de pierres appareillées
	for row = 0, 1 do
		for i = 0, 3 do
			local turn = CFrame.Angles(0, i * math.pi / 2, 0)
			local tint = if (i + row) % 2 == 0 then clair(C.pierre, 0.08) else sombre(C.pierre, 0.06)
			m.pierre:pave(V(1.55, 0.78, 1.3), CF(x, 0.4 + row * 0.8, 0) * turn * CF((row * 2 - 1) * 0.42, 0, -0.62), tint, { arete = 0.1, force = 0.6 })
		end
	end
	m.pierre:pave(V(2.9, 0.34, 2.9), CF(x, 1.76, 0), clair(C.pierre, 0.25), { arete = 0.08 })
	m.bois:pave(V(1.55, 12.6, 1.55), CF(x, 8.1, 0), C.bois, { arete = 0.16, force = 0.5 })
	for _, y in { 2.35, 10.2 } do
		m.metal:pave(V(1.75, 0.34, 1.75), CF(x, y, 0), C.fer, { uni = true })
	end
	-- Contrefiches vers l'intérieur, sous la poutre
	m.bois:pave(V(0.62, 4.4, 0.62), CF(x - s * 1.55, 11.9, 0) * CFrame.Angles(0, 0, s * math.rad(45)), C.boisSombre, { uni = true })
	for _, z in { -1.45, 1.45 } do
		m.metal:tube({ V(x, 8.6, z * 0.5), V(x, 8.75, z), V(x, 8.2, z * 1.05) }, 0.13, C.fer, { pans = 5, uni = true, rayon = 0.2, segments = 2 })
		local lamp = CF(x, 7.4, z * 1.05)
		m.metal:tour({ { 0.62, 0.45 }, { 0.56, 0.58 }, { 0.12, 0.85 }, { 0, 0.88 } }, lamp, C.fer, { pans = 6, uni = true })
		m.metal:tour({ { 0.3, -0.62 }, { 0.42, -0.45 } }, lamp, C.fer, { pans = 6, uni = true })
		m.lumiere:tour({ { 0.36, -0.45 }, { 0.44, 0.45 } }, lamp, C.lampe, { pans = 6, uni = true })
	end
end

-- Portail : deux piliers, double poutre, petit toit de bardeaux, gerbes de blé, planche suspendue à des chaînes.
-- « Planche » porte le nom du propriétaire (voir PlotService). half : du milieu à chaque pilier
local function gate(parent: Instance, cf: CFrame, half: number)
	local parts = Bloc.moule(parent, "portail", cf, function(m)
		for _, s in { -1, 1 } do
			pillar(m, s * half, s)
			-- Gerbe de blé de part et d'autre de la planche
			for i = -2, 2 do
				local foot = V(s * (half - 2.5), 11, -0.85)
				local tip = foot + V(i * 0.34, 1.9 - math.abs(i) * 0.18, -0.05)
				m.lisse:tube({ foot, tip }, 0.09, C.paille, { pans = 3, uni = true })
				m.lisse:tronc(0.72, 0.3, 0.35, CFrame.lookAt(tip, tip + (tip - foot)) * CFrame.Angles(math.rad(-90), 0, 0), C.ble, 5, { uni = true })
			end
			m.lisse:pave(V(0.62, 0.26, 0.3), CF(s * (half - 2.5), 11.35, -0.87), C.rouge, { uni = true })
			m.lisse:tube({ V(s * (half - 2.5), 13.2, -0.35), V(s * (half - 2.5), 13, -0.78), V(s * (half - 2.5), 11.4, -0.8) }, 0.11, C.fer, { pans = 4, uni = true })
		end
		-- Double poutre et chevrons
		local width = half * 2 + 3.4
		m.bois:pave(V(width, 0.95, 1.15), CF(0, 14.2, 0), C.bois, { arete = 0.12, force = 0.5 })
		m.bois:pave(V(width - 5, 0.6, 0.8), CF(0, 13.3, 0), C.boisSombre, { uni = true })
		for i = -5, 5 do
			m.bois:pave(V(0.42, 0.42, 4.4), CF(i * width / 11, 14.85, 0), C.boisSombre, { uni = true })
		end
		-- Toit : trois rangs de bardeaux par pente, faîtage
		for _, s in { -1, 1 } do
			local slope = CF(0, 16.35, 0) * CFrame.Angles(0, if s > 0 then 0 else math.pi, 0) * CFrame.Angles(math.rad(33), 0, 0)
			for row = 0, 2 do
				local n = 15
				for i = 0, n - 1 do
					local x = -width / 2 + (i + 0.5) * width / n + (row % 2 - 0.5) * 0.5
					local tint = if (i * 3 + row) % 4 == 0 then clair(C.rouge, 0.08) elseif (i + row) % 3 == 0 then sombre(C.rouge, 0.08) else C.rouge
					m.bois:pave(V(width / n - 0.06, 0.2, 1.15), slope * CF(x, 0.1 - row * 0.05, 0.5 + row * 0.92) * CFrame.Angles(math.rad(-6), 0, 0), tint, { uni = true })
				end
			end
		end
		m.bois:pave(V(width + 0.7, 0.36, 0.5), CF(0, 16.45, 0), C.creme, { arete = 0.08, uni = true })
		-- Chaînes de la planche
		for _, x in { -6.6, 6.6 } do
			for i = 0, 3 do
				m.metal:anneau(0.17, 0.09, CF(x, 13.15 - i * 0.24, 0) * CFrame.Angles(math.rad(90), 0, (i % 2) * math.rad(90)), C.fer, 6, 3, { uni = true })
			end
		end
	end, { fondre = { "metal" } })
	if parts.lumiere then
		parts.lumiere:AddTag("Lampe")
	end
	for _, s in { -1, 1 } do
		Bloc.mur(parent, V(2.6, 14, 2.6), cf * CF(s * half, 7, 0), WOOD)
	end
	-- La planche : encadrée, assez haute pour laisser passer le plus grand camion chargé
	local board = Bloc.part(parent, V(16.4, 2.5, 0.5), cf * CF(0, 11.15, 0), clair(C.boisClair, 0.45), WOOD)
	board.Name = "Planche"
	Bloc.moule(parent, "portail:cadre", cf * CF(0, 11.15, 0), function(m)
		for _, y in { -1.32, 1.32 } do
			m.bois:pave(V(17.2, 0.34, 0.8), CF(0, y, 0), C.boisSombre, { arete = 0.05, uni = true })
		end
		for _, x in { -8.35, 8.35 } do
			m.bois:pave(V(0.42, 2.9, 0.8), CF(x, 0, 0), C.boisSombre, { arete = 0.05, uni = true })
			for _, y in { -0.95, 0.95 } do
				m.metal:pave(V(0.2, 0.2, 0.9), CF(x, y, 0), C.jaune, { uni = true })
			end
		end
	end, { ombre = false })
end

-- cf : centre de la ferme au sol
function Jardin.build(parent: Instance, cf: CFrame, seed: number, halfGate: number): Folder
	local settings, map = Config.Farm.decor, Config.Map
	local halfDepth, middle = map.farmDepth / 2, Plan.milieu(Config)
	local left, right = map.farmSides[1], map.farmSides[2]
	local random = Random.new(seed * 131)
	local garden = Bloc.folder(parent, "Jardin")
	local function at(x: number, z: number, turn: number?): CFrame
		return cf * CF(x, Config.Ground.lawn, z) * CFrame.Angles(0, math.rad(turn or 0), 0)
	end
	local holes = {}
	for i, hole in Convoyeurs.trous(Config) do
		holes[i] = { hole[1] - middle, hole[2] - middle, hole[3], hole[4] }
	end
	Voirie.pelouse(garden, at(middle, 0), right - left, map.farmDepth, clair(C.herbe, 0.07), holes)

	-- Clôture, ouverte à l'entrée, et haies vives tout du long
	local function corner(x: number, z: number): Vector3
		return (cf * CF(x, 0, z)).Position
	end
	Nature.fence(garden, corner(left, -halfDepth), corner(-halfGate, -halfDepth))
	Nature.fence(garden, corner(halfGate, -halfDepth), corner(right, -halfDepth))
	Nature.fence(garden, corner(left, -halfDepth), corner(left, halfDepth))
	Nature.fence(garden, corner(right, -halfDepth), corner(right, halfDepth))
	Nature.fence(garden, corner(left, halfDepth), corner(right, halfDepth))
	local taken: { { number } } = {}
	for i = 1, settings.hedges do
		local x = if i % 2 == 0 then left + 2.9 else right - 2.9
		local z = -halfDepth + 5 + (i - 0.5 + random:NextNumber(-0.7, 0.7)) * (map.farmDepth - 10) / settings.hedges
		Nature.bush(garden, corner(x, z), random, random:NextNumber(0.75, 1.05))
		table.insert(taken, { x, z, 1.9 })
	end
	-- Le fond, encore sauvage par endroits
	for i = 1, settings.wild do
		local x, z = random:NextNumber(left + 6, right - 6), random:NextNumber(halfDepth - 24, halfDepth - 4)
		if Prairie.free(Config, x, z, 1) and Prairie.plante(taken, x, z, 1) then
			if i % 2 == 0 then
				Nature.weeds(garden, corner(x, z), random)
			else
				Decor.flowers(garden, corner(x, z), random)
			end
		end
	end
	sow(cf, random, taken, settings.flowerPatches, 1.6, function(position)
		Decor.flowers(garden, position, random)
	end)
	sow(cf, random, taken, settings.pebbles, 1, function(position)
		Decor.pebble(garden, position, random)
	end)

	-- Coin de travail de part et d'autre de l'entrée
	for _, pad in Config.Farm.pads do
		Terre.cour(garden, cf * CF(pad[1], 0, pad[2]), pad[3], pad[4])
	end
	Decor.mailbox(garden, at(Config.Farm.mailbox[1], Config.Farm.mailbox[2]))
	-- Entre les deux, la place du panneau de l'usine
	Decor.hayBale(garden, at(14.6, -152.2, 82))
	Decor.hayBale(garden, at(14.4, -156.2, 96))
	Decor.hayBale(garden, at(14.5, -154.2, 88) * CF(0, 1.9, 0))
	Decor.barrel(garden, at(36.6, -156.6))
	Decor.barrel(garden, at(37, -153.6, 20))
	Decor.wheelbarrow(garden, at(33.6, -149.6, 115))
	for i, spot in { { 29, -150.2, 1.8 }, { 27.2, -149.4, 1.4 }, { 35.2, -151.8, 1.6 } } do
		Decor.pumpkin(garden, at(spot[1], spot[2], i * 50), spot[3])
	end
	signpost(garden, cf * CF(Config.Farm.signpost[1], Config.Ground.lawn, Config.Farm.signpost[2]))

	gate(garden, cf * CF(0, 0, -halfDepth), halfGate)
	return garden
end

return Jardin
