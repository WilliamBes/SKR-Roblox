-- Fleurs et jardins du village : parterres, bacs et pots, haies, murets et arches, et ce que chacun garde derrière sa
-- maison (potager, ruches, linge, balançoire…). Rien n'arrête le joueur, sauf le puits et les bacs de pierre.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Palette = require(ReplicatedStorage.Shared.Palette)
local Bloc = require(script.Parent.Bloc)
local Nature = require(script.Parent.Nature)
local Voirie = require(script.Parent.Voirie)

local Jardins = {}

local C = Palette.couleurs
local V, CF = Vector3.new, CFrame.new
local clair, sombre = Palette.clair, Palette.sombre
local UP = Vector3.yAxis
local PETALES = { C.rose, C.jaune, C.creme, C.violet, C.rouge, C.orange, C.bleuClair }
local PIERRES = { clair(C.pierre, 0.18), C.pierre, clair(C.pierre, 0.08), sombre(C.pierre, 0.06) }
local TERREAU = sombre(C.terre, 0.12)
local FEUILLES = { C.feuille, sombre(C.feuille, 0.12), clair(C.feuille, 0.1), C.sapin }

local function tourne(x: number, y: number, z: number): CFrame
	return CFrame.Angles(math.rad(x), math.rad(y), math.rad(z))
end

local function choix<T>(list: { T }, i: number): T
	return list[i % #list + 1]
end

----------------------------------------------------------------------------------------------------
-- Plantes

-- Fleur : tige, corolle et cœur. at : le pied ; seed : son port
local function fleur(couche: any, at: Vector3, tall: number, color: Color3, seed: number)
	local head = at + V(math.sin(seed * 2.4) * 0.09, tall, math.cos(seed * 1.7) * 0.09)
	couche:tube({ at, head }, 0.09, C.feuille, { pans = 3, uni = true, ouvert = true })
	couche:tour({ { 0.08, -0.04 }, { 0.32, 0.08 }, { 0.24, 0.18 }, { 0, 0.22, if color == C.jaune then C.orange else C.jaune } }, CF(head) * tourne(math.sin(seed) * 12, seed * 40, math.cos(seed) * 12), color, { pans = 5, uni = true, ouvert = true })
end

-- Boule de feuillage basse, deux ou trois losanges qui se mêlent
local function buisson(couche: any, at: Vector3, size: number, seed: number)
	for i = 0, 2 do
		local angle = seed + i * 2.1
		couche:losange(V(size, size * 0.95, size), CF(at + V(math.cos(angle) * size * 0.24, size * (0.3 + i * 0.08), math.sin(angle) * size * 0.24)) * CFrame.Angles(0, angle, 0.2), choix(FEUILLES, seed + i), { force = 0.4 })
	end
end

-- Rangée de fleurs mêlées dans un rectangle w × d, à la hauteur y
local function massif(couche: any, w: number, d: number, y: number, count: number, seed: number, colors: { Color3 }?)
	local list = colors or PETALES
	for i = 0, count - 1 do
		local x = ((i + 0.5) / count - 0.5) * w
		local z = ((i * 5 + seed) % 4 / 3 - 0.5) * d
		fleur(couche, V(x, y, z), 0.55 + ((i * 3 + seed) % 4) * 0.13, choix(list, i + seed), i + seed)
	end
	local tufts = math.max(2, count // 3)
	for i = 0, tufts - 1 do
		buisson(couche, V(((i + 0.5) / tufts - 0.5) * w * 0.96, y - 0.05, (i % 2 - 0.5) * d * 0.7), 0.62, i + seed)
	end
end

-- Fleurs et feuillages mêlés, à semer dans un autre moule. place(i) : le pied de la fleur i
function Jardins.semer(couche: any, count: number, place: (number) -> Vector3, seed: number)
	for i = 0, count - 1 do
		fleur(couche, place(i), 0.5 + ((i * 3 + seed) % 4) * 0.12, choix(PETALES, i + seed), i + seed)
		if i % 2 == 0 then
			buisson(couche, place(i) + V(0, -0.05, 0), 0.6, i + seed)
		end
	end
end

-- Parterre bordé de pierres, 5 × 2 studs
local function parterre(seed: number): (any) -> ()
	return function(m)
		m.lisse:pave(V(4.7, 0.3, 1.7), CF(0, 0.15, 0), TERREAU, { uni = true })
		for i = 0, 5 do
			for _, s in { -1, 1 } do
				m.pierre:pave(V(0.78, 0.4 + (i + seed) % 2 * 0.06, 0.34), CF((i - 2.5) * 0.83, 0.18, s * 0.94) * tourne(0, (i * 7 % 5 - 2) * 2, 0), choix(PIERRES, i * 3 + s + 1), { arete = 0.1, axe = 1, force = 0.4 })
			end
		end
		for _, s in { -1, 1 } do
			for i = 0, 1 do
				m.pierre:pave(V(0.34, 0.42, 0.8), CF(s * 2.42, 0.18, (i - 0.5) * 0.84), choix(PIERRES, i + s + 2), { arete = 0.1, axe = 3, force = 0.4 })
			end
		end
		massif(m.lisse, 4.4, 1.1, 0.3, 11, seed)
	end
end

function Jardins.parterre(parent: Instance, cf: CFrame, seed: number)
	local variant = seed % 2
	Bloc.moule(parent, `jardin:parterre{variant}`, cf, parterre(variant * 3 + 1), { ombre = false })
end

-- Pot de terre cuite garni. kind : 1 fleurs, 2 petit cyprès, 3 grande plante. at : au sol, dans le repère du moule
local function pot(m: any, at: CFrame, size: number, kind: number, seed: number)
	local clay = choix({ C.brique, clair(C.brique, 0.12), sombre(C.brique, 0.1) }, seed)
	m.lisse:tour({ { 0.32 * size, 0 }, { 0.5 * size, 0.7 * size }, { 0.6 * size, 0.72 * size }, { 0.6 * size, 0.92 * size }, { 0.46 * size, 0.92 * size, TERREAU }, { 0, 0.86 * size, TERREAU } }, at, clay, { pans = 8 })
	local top = (at * V(0, 0.86 * size, 0))
	if kind == 1 then
		buisson(m.lisse, top - V(0, 0.1, 0), 0.95 * size, seed)
		for i = 0, 4 do
			local angle = i * 1.26 + seed
			fleur(m.lisse, top + V(math.cos(angle), 0, math.sin(angle)) * 0.3 * size, (0.55 + i % 2 * 0.16) * size, choix(PETALES, seed + i % 2 * 2), i + seed)
		end
	elseif kind == 2 then
		for i = 0, 2 do
			m.lisse:tronc(0.95 * size, (1.15 - i * 0.24) * size, 0.12, CF(top + V(0, (0.42 + i * 0.6) * size, 0)) * tourne(0, i * 30, 0), choix({ C.sapin, clair(C.sapin, 0.08), C.feuille }, i), 6, { force = 0.6 })
		end
	else
		for i = 0, 5 do
			local angle = i * 1.05 + seed
			local out = V(math.cos(angle), 0, math.sin(angle))
			m.lisse:face({ top + out * 0.08, top + out * 0.5 * size + V(-out.Z, 0, out.X) * 0.2 * size + V(0, 0.75 * size, 0), top + out * 0.72 * size + V(0, 1.25 * size, 0), top + out * 0.5 * size - V(-out.Z, 0, out.X) * 0.2 * size + V(0, 0.75 * size, 0) }, out * -0.6 + UP, choix(FEUILLES, i))
			m.lisse:face({ top + out * 0.08, top + out * 0.5 * size + V(-out.Z, 0, out.X) * 0.2 * size + V(0, 0.75 * size, 0), top + out * 0.72 * size + V(0, 1.25 * size, 0), top + out * 0.5 * size - V(-out.Z, 0, out.X) * 0.2 * size + V(0, 0.75 * size, 0) }, out * 0.6 - UP, sombre(choix(FEUILLES, i), 0.2))
		end
	end
end

-- Trois pots de tailles différentes, à poser contre un mur ou un étal
function Jardins.pots(parent: Instance, cf: CFrame)
	Bloc.moule(parent, "jardin:pots", cf, function(m)
		pot(m, CF(-0.75, 0, 0.1), 1, 1, 1)
		pot(m, CF(0.6, 0, 0.25), 1.15, 2, 2)
		pot(m, CF(0.1, 0, -0.75), 0.72, 1, 4)
	end)
end

function Jardins.pot(parent: Instance, cf: CFrame, kind: number)
	Bloc.moule(parent, `jardin:pot{kind}`, cf, function(m)
		pot(m, CFrame.identity, 1.2, kind, kind)
	end)
end

-- Grand bac de pierre à huit pans, garni d'un arbuste rond et d'une couronne de fleurs : il borde la place
function Jardins.bac(parent: Instance, cf: CFrame)
	local model = Bloc.model(parent, "Bac")
	Bloc.moule(model, "jardin:bac", cf, function(m)
		m.pierre:tour({ { 1.55, 0 }, { 1.55, 0.3 }, { 1.3, 0.42 }, { 1.42, 1.3 }, { 1.66, 1.38 }, { 1.66, 1.66 }, { 1.36, 1.66 }, { 1.36, 1.5 } }, CFrame.identity, clair(C.pierre, 0.16), { pans = 8, ouvert = true })
		m.lisse:tour({ { 1.38, 1.5 }, { 0, 1.62 } }, CFrame.identity, TERREAU, { pans = 8, uni = true, ouvert = true })
		for i = 0, 7 do
			local angle = i * math.pi / 4 + 0.39
			local out = V(math.cos(angle), 0, math.sin(angle))
			m.pierre:losange(V(0.34, 0.34, 0.2), CFrame.lookAt(out * 1.34 + V(0, 0.86, 0), out * 3 + V(0, 0.86, 0)), clair(C.pierre, 0.3), { uni = true })
		end
		m.lisse:cylindre(0.7, 0.3, CF(0, 1.9, 0), C.tronc, 5, { uni = true })
		m.lisse:boule(V(2, 1.9, 2), CF(0, 2.95, 0), C.feuille, "feuillage", { finesse = 1, graine = 3 })
		for i = 0, 11 do
			local angle = i * math.pi / 6
			fleur(m.lisse, V(math.cos(angle) * 1.08, 1.5, math.sin(angle) * 1.08), 0.42 + i % 2 * 0.16, choix({ C.rose, C.creme, C.violet }, i), i)
		end
	end)
	Bloc.mur(model, V(2.8, 3, 2.8), cf * CF(0, 1.5, 0), Enum.Material.Slate)
	return model
end

----------------------------------------------------------------------------------------------------
-- Clôtures. from, to : au sol

local function longue(parent: Instance, key: string, from: Vector3, to: Vector3, unit: number, make: (any) -> (), tint: { [string]: Color3 }?)
	Voirie.repeter(from, to, unit, function(at, stretch)
		Bloc.moule(parent, key, at * tourne(0, 90, 0), make, { etire = V(stretch.Z, 1, 1), ombre = false, teinte = tint })
	end)
end

-- Haie taillée, piquée de petites fleurs
function Jardins.haie(parent: Instance, from: Vector3, to: Vector3)
	longue(parent, "jardin:haie", from, to, 5, function(m)
		m.lisse:pave(V(5, 1.5, 1.05), CF(0, 0.72, 0), C.feuille, { axe = 1, arete = 0.22, bouts = true })
		for i = 0, 9 do
			local x = -2.25 + i * 0.5
			local s = if i % 2 == 0 then 1 else -1
			m.lisse:losange(V(0.62, 0.5, 0.4), CF(x, 0.5 + (i * 7 % 5) * 0.18, s * 0.5) * tourne(0, i * 31, 14), choix(FEUILLES, i), { uni = true })
			if i % 3 ~= 1 then
				m.lisse:losange(V(0.7, 0.36, 0.62), CF(x, 1.46, (i % 3 - 1) * 0.24) * tourne(0, i * 47, 0), choix(FEUILLES, i + 1), { uni = true })
			end
			if i % 4 == 0 then
				m.lisse:losange(V(0.24, 0.24, 0.24), CF(x + 0.2, 1.1, -s * 0.56), choix({ C.creme, C.rose }, i // 4), { uni = true })
			end
		end
	end)
end

-- Muret de pierres sèches, coiffé de dalles
function Jardins.muret(parent: Instance, from: Vector3, to: Vector3)
	longue(parent, "jardin:muret", from, to, 5, function(m)
		m.pierre:pave(V(5, 1, 0.62), CF(0, 0.5, 0), sombre(C.pierre, 0.28), { axe = 1, uni = true })
		for _, s in { -1, 1 } do
			for row = 0, 1 do
				local cuts = if (row == 0) == (s > 0) then { -2.5, -1.3, 0.2, 1.4, 2.5 } else { -2.5, -0.9, 0.7, 2.5 }
				for i = 1, #cuts - 1 do
					local a, b = cuts[i], cuts[i + 1]
					m.pierre:carreau(V(b - a - 0.07, 0.46, 0.14), CF((a + b) / 2, 0.26 + row * 0.5, s * 0.34) * tourne(0, if s > 0 then 180 else 0, 0), choix(PIERRES, i * 3 + row + s + 1), { arete = 0.08, uni = true })
				end
			end
		end
		for i = 0, 2 do
			m.pierre:pave(V(1.6, 0.24, 0.92), CF((i - 1) * 1.667, 1.1, 0) * tourne(0, (i - 1) * 1.5, 0), choix(PIERRES, i * 2), { axe = 1, arete = 0.08, uni = true })
		end
	end)
end

-- Petite palissade teintée
function Jardins.palissade(parent: Instance, from: Vector3, to: Vector3, color: Color3?)
	Nature.palissade(parent, from, to, color)
end

-- Arche de rosiers au-dessus d'un sentier large de 2.6 ; on passe dessous. cf : au sol, au milieu, le sentier le long de Z
function Jardins.arche(parent: Instance, cf: CFrame)
	Bloc.moule(parent, "jardin:arche", cf, function(m)
		for _, z in { -0.55, 0.55 } do
			for _, s in { -1, 1 } do
				m.bois:pave(V(0.22, 5.2, 0.22), CF(s * 1.75, 2.6, z), C.creme, { axe = 2, arete = 0.05, uni = true })
			end
			local points = {}
			for i = 0, 6 do
				local angle = math.pi * i / 6
				table.insert(points, V(-math.cos(angle) * 1.75, 5.1 + math.sin(angle) * 1.15, z))
			end
			m.bois:tube(points, 0.24, C.creme, { pans = 4, uni = true })
		end
		for _, s in { -1, 1 } do
			for i = 0, 3 do
				m.bois:pave(V(0.12, 0.14, 1.2), CF(s * 1.75, 0.8 + i * 1.2, 0), C.creme, { uni = true })
			end
		end
		for i = 0, 17 do
			local t = i / 17
			-- Le rosier monte un poteau, passe l'arc et redescend
			local at
			if t < 0.3 then
				at = V(-1.75, t / 0.3 * 5, 0)
			elseif t > 0.7 then
				at = V(1.75, (1 - t) / 0.3 * 5, 0)
			else
				local angle = math.pi * (t - 0.3) / 0.4
				at = V(-math.cos(angle) * 1.75, 5.1 + math.sin(angle) * 1.2, 0)
			end
			local z = ((i * 5) % 4 - 1.5) * 0.36
			m.lisse:losange(V(0.95, 0.8, 0.9), CF(at + V(0, 0, z)) * tourne(i * 20, i * 50, 0), choix(FEUILLES, i), { uni = true })
			if i % 2 == 0 then
				for _, s in { -1, 1 } do
					m.lisse:losange(V(0.42, 0.42, 0.42), CF(at + V((i % 3 - 1) * 0.2, 0.2, s * (0.52 + i % 3 * 0.08))), choix({ C.rose, C.rouge, C.creme }, i // 2 + s), { uni = true })
				end
			end
		end
	end)
end

----------------------------------------------------------------------------------------------------
-- Ce qu'on trouve dans les jardins. Chaque objet tient dans 8 × 5 studs. cf : au sol, au milieu ; le devant est vers -Z

local objets: { [string]: (any) -> () } = {}

-- Carré de légumes surélevé : choux, carottes et tomates sur tuteurs
function objets.potager(m)
	m.lisse:pave(V(7.2, 0.5, 4), CF(0, 0.25, 0), TERREAU, { uni = true })
	for _, s in { -1, 1 } do
		m.bois:pave(V(7.7, 0.7, 0.26), CF(0, 0.35, s * 2.1), C.bois, { axe = 1, arete = 0.06 })
		m.bois:pave(V(0.26, 0.7, 4.4), CF(s * 3.72, 0.35, 0), C.boisClair, { axe = 3, arete = 0.06 })
		for _, t in { -1, 1 } do
			m.bois:pave(V(0.4, 0.95, 0.4), CF(s * 3.72, 0.47, t * 2.1), C.boisSombre, { axe = 2, arete = 0.08 })
		end
	end
	for r = 0, 2 do
		m.lisse:pave(V(6.8, 0.24, 0.8), CF(0, 0.56, (r - 1) * 1.25), clair(TERREAU, 0.08), { axe = 1, arete = 0.2, uni = true })
	end
	for i = 0, 5 do
		local x = -2.9 + i * 1.16
		-- Choux
		for k = 0, 2 do
			m.lisse:losange(V(0.95 - k * 0.2, 0.62, 0.95 - k * 0.2), CF(x, 0.82 + k * 0.1, -1.25) * tourne(0, k * 40 + i * 20, 0), choix({ clair(C.feuille, 0.16), clair(C.herbe, 0.12), clair(C.herbe, 0.32) }, k), { uni = true })
		end
		-- Carottes
		m.lisse:tronc(0.3, 0.34, 0.7, CF(x, 0.74, 0), C.orange, 5, { uni = true })
		for k = 0, 2 do
			m.lisse:losange(V(0.16, 0.8, 0.3), CF(x + (k - 1) * 0.14, 1.12, 0) * tourne(0, k * 60, (k - 1) * -20), choix(FEUILLES, k), { uni = true })
		end
		-- Tomates
		if i % 2 == 0 then
			m.bois:pave(V(0.12, 2.4, 0.12), CF(x + 0.5, 1.7, 1.25), C.boisClair, { axe = 2, uni = true })
			for k = 0, 2 do
				m.lisse:losange(V(0.95 - k * 0.15, 0.7, 0.9), CF(x + 0.5, 1.05 + k * 0.55, 1.25) * tourne(0, k * 50, 0), choix(FEUILLES, k + i), { uni = true })
				m.lisse:losange(V(0.34, 0.34, 0.34), CF(x + 0.5 + (k - 1) * 0.36, 1.05 + k * 0.5, 0.84), C.rouge, { uni = true })
			end
		end
	end
end

-- Trois ruches de couleur, sur leurs pieds
function objets.ruches(m)
	for i, color in { clair(C.jaune, 0.2), C.creme, clair(C.bleuClair, 0.35) } do
		local x = (i - 2) * 2.5
		local z = if i == 2 then -0.4 else 0.2
		for _, s in { -1, 1 } do
			m.bois:pave(V(0.2, 0.8, 1.3), CF(x + s * 0.55, 0.4, z), C.boisSombre, { uni = true })
		end
		m.bois:pave(V(1.7, 0.16, 1.8), CF(x, 0.86, z - 0.1), C.bois, { uni = true })
		for k = 0, if i == 2 then 2 else 1 do
			m.bois:pave(V(1.5, 0.78, 1.4), CF(x, 1.33 + k * 0.8, z), if k % 2 == 0 then color else sombre(color, 0.08), { arete = 0.07, force = 0.4 })
			m.bois:carreau(V(0.5, 0.14, 0.12), CF(x, 1.42 + k * 0.8, z - 0.72), sombre(color, 0.4), { arete = 0.02, uni = true })
		end
		local top = if i == 2 then 3.4 else 2.6
		m.bois:pave(V(0.7, 0.12, 0.08), CF(x, 1.03, z - 0.72), C.boisSombre, { uni = true })
		m.bois:pave(V(1.85, 0.22, 1.75), CF(x, top, z) * tourne(0, 0, 0), C.toitClair, { arete = 0.08, uni = true })
		m.bois:pave(V(1.5, 0.24, 1.4), CF(x, top + 0.2, z), clair(C.toitClair, 0.1), { arete = 0.1, uni = true })
	end
	-- Abeilles
	for i = 0, 5 do
		local at = V(math.cos(i * 1.9) * 3, 2.4 + (i * 3 % 4) * 0.5, -1.2 - (i % 3) * 0.5)
		m.lisse:losange(V(0.34, 0.24, 0.24), CF(at), C.jaune, { uni = true })
		m.lisse:losange(V(0.14, 0.26, 0.26), CF(at), C.encre, { uni = true })
		m.lisse:losange(V(0.1, 0.3, 0.44), CF(at + V(0, 0.14, 0)), C.creme, { uni = true })
	end
	massif(m.lisse, 7, 0.8, 0, 9, 2, { C.violet, clair(C.violet, 0.2) })
end

-- Linge qui sèche entre deux poteaux
function objets.linge(m)
	for _, s in { -1, 1 } do
		m.bois:pave(V(0.32, 5.4, 0.32), CF(s * 3.8, 2.7, 0), C.bois, { axe = 2, arete = 0.07 })
		m.bois:pave(V(0.28, 0.28, 2.2), CF(s * 3.8, 5.1, 0), C.boisClair, { axe = 3, arete = 0.06 })
	end
	for _, z in { -0.8, 0.8 } do
		m.lisse:tube({ V(-3.8, 5.2, z), V(-1.3, 4.95, z), V(1.3, 4.95, z), V(3.8, 5.2, z) }, 0.06, C.creme, { pans = 3, uni = true, ouvert = true })
	end
	local function P(x: number, y: number): Vector2
		return Vector2.new(x, y)
	end
	-- Chemise, pantalon, serviette, chaussettes et drap
	local shirt = { P(-0.5, -1.7), P(0.5, -1.7), P(0.5, -0.75), P(0.95, -0.95), P(1.12, -0.5), P(0.5, 0), P(0.2, 0), P(0, -0.16), P(-0.2, 0), P(-0.5, 0), P(-1.12, -0.5), P(-0.95, -0.95), P(-0.5, -0.75) }
	m.lisse:contour(shirt, 0.1, CF(-2.3, 5, -0.8) * tourne(6, 0, 0), C.rouge, { force = 0.4 })
	local pants = { P(-0.55, -2), P(-0.1, -2), P(0, -0.8), P(0.1, -2), P(0.55, -2), P(0.5, 0), P(-0.5, 0) }
	m.lisse:contour(pants, 0.1, CF(0, 4.96, -0.8) * tourne(-5, 0, 0), C.jean, { force = 0.4 })
	m.lisse:pave(V(1.5, 1.9, 0.08), CF(2.2, 4, -0.84) * tourne(4, 0, 0), C.jaune, { force = 0.4 })
	m.lisse:pave(V(1.5, 0.24, 0.1), CF(2.2, 3.5, -0.88) * tourne(4, 0, 0), C.creme, { uni = true })
	m.lisse:pave(V(3.4, 2.4, 0.08), CF(-1.3, 3.8, 0.8) * tourne(-4, 0, 0), C.creme, { force = 0.4 })
	m.lisse:pave(V(1.2, 1.5, 0.08), CF(1.7, 4.2, 0.8) * tourne(5, 0, 0), clair(C.bleuClair, 0.3), { force = 0.4 })
	for i = 0, 6 do
		m.lisse:pave(V(0.08, 0.26, 0.16), CF(-2.7 + i * 0.86, 5.02, if i % 2 == 0 then -0.8 else 0.8), C.orange, { uni = true })
	end
	-- Panier
	m.lisse:tour({ { 0.7, 0 }, { 0.95, 0.7 }, { 0.82, 0.7 }, { 0.6, 0.2 } }, CF(2.6, 0, 0.2), C.paille, { pans = 8, ouvert = true })
	m.lisse:losange(V(1.4, 0.8, 1.3), CF(2.6, 0.6, 0.2), C.creme, { uni = true })
end

-- Abri à bûches
function objets.bucher(m)
	for _, s in { -1, 1 } do
		m.bois:pave(V(0.34, 3.6, 0.34), CF(s * 2.7, 1.8, 0.9), C.bois, { axe = 2, arete = 0.07 })
		m.bois:pave(V(0.34, 3, 0.34), CF(s * 2.7, 1.5, -0.9), C.bois, { axe = 2, arete = 0.07 })
		m.bois:pave(V(0.24, 0.24, 2.1), CF(s * 2.7, 0.3, 0), C.boisSombre, { uni = true })
	end
	for i = 0, 5 do
		m.bois:pave(V(1.06, 0.16, 3), CF(-2.65 + i * 1.06, 3.5, -0.1) * tourne(-14, 0, 0), choix({ C.boisClair, C.bois, clair(C.bois, 0.08) }, i), { axe = 3, arete = 0.05, uni = true })
	end
	for row = 0, 3 do
		for i = 0, 6 - row % 2 do
			local size = 0.62 + (i * 3 + row) % 3 * 0.05
			m.bois:cylindre(1.9, size, CF(-2.15 + i * 0.7 + row % 2 * 0.35, 0.72 + row * 0.58, 0) * tourne(90, 0, i * 25), choix({ C.tronc, sombre(C.tronc, 0.12), clair(C.tronc, 0.08) }, i + row), 6, { uni = true })
			m.bois:cylindre(1.94, size * 0.72, CF(-2.15 + i * 0.7 + row % 2 * 0.35, 0.72 + row * 0.58, 0) * tourne(90, 0, i * 25), choix({ clair(C.boisClair, 0.2), C.boisClair }, i), 6, { uni = true })
		end
	end
	-- Billot et sa hache
	m.bois:cylindre(1.1, 1.5, CF(4.2, 0.55, -0.6), C.tronc, 8, {})
	m.bois:cylindre(1.12, 1.2, CF(4.2, 0.56, -0.6), clair(C.boisClair, 0.2), 8, { uni = true })
	m.bois:tube({ V(4.2, 1.15, -0.6), V(5, 2.2, -0.6) }, 0.16, C.boisClair, { pans = 5, uni = true })
	m.lisse:pave(V(0.7, 0.46, 0.14), CF(4.24, 1.26, -0.6) * tourne(0, 0, -36), C.acier, { haut = { 0.6, 1 }, uni = true })
end

-- Table de jardin et son parasol
function objets.table(m)
	m.bois:cylindre(0.2, 3.2, CF(0, 2, 0), C.boisClair, 10, { uni = true })
	m.bois:cylindre(0.14, 2.9, CF(0, 1.86, 0), C.bois, 10, { uni = true })
	m.bois:tronc(1.8, 1, 0.5, CF(0, 0.95, 0), C.boisSombre, 6, {})
	for i = 0, 3 do
		local at = CFrame.Angles(0, i * math.pi / 2 + 0.6, 0)
		m.bois:cylindre(0.2, 1.3, at * CF(0, 1.2, -2.5), choix({ C.rouge, C.jaune, C.bleu, C.feuille }, i), 8, { uni = true })
		m.bois:tronc(1.1, 0.9, 0.7, at * CF(0, 0.55, -2.5), C.bois, 6, {})
	end
	m.lisse:cylindre(4.6, 0.16, CF(0, 4.2, 0), C.creme, 5, { uni = true, ouvert = true })
	for i = 0, 7 do
		m.lisse:tour({ { 3, 5.1 }, { 2.94, 5.35 }, { 0, 6.7 } }, CFrame.identity, if i % 2 == 0 then C.rouge else C.creme, { pans = 1, de = i * 45, a = i * 45 + 45, ouvert = true, uni = true })
		m.lisse:tour({ { 0, 6.55 }, { 2.9, 5.12 } }, CFrame.identity, if i % 2 == 0 then sombre(C.rouge, 0.3) else sombre(C.creme, 0.25), { pans = 1, de = i * 45, a = i * 45 + 45, ouvert = true, uni = true })
	end
	m.lisse:losange(V(0.4, 0.5, 0.4), CF(0, 6.8, 0), C.jaune, { uni = true })
	-- Goûter : cruche, tarte et verres
	m.lisse:tour({ { 0.24, 0 }, { 0.36, 0.3 }, { 0.2, 0.62 }, { 0.27, 0.78 } }, CF(-0.7, 2.1, 0.4), C.bleuClair, { pans = 7 })
	m.lisse:tour({ { 0.42, 0 }, { 0.56, 0.2 }, { 0.48, 0.24, C.rouge }, { 0, 0.26 } }, CF(0.6, 2.1, -0.3), C.paille, { pans = 8, uni = true })
	m.lisse:tronc(0.34, 0.26, 1.2, CF(0.2, 2.27, 0.9), C.creme, 6, { uni = true })
end

-- Balançoire de bois
function objets.balancoire(m)
	for _, s in { -1, 1 } do
		for _, z in { -1, 1 } do
			m.bois:tube({ V(s * 2.9, 0, z * 1.7), V(s * 2.4, 5.8, 0) }, 0.34, C.bois, { pans = 6 })
		end
		m.bois:tube({ V(s * 2.72, 2, -1.1), V(s * 2.72, 2, 1.1) }, 0.22, C.boisClair, { pans = 5, uni = true })
		m.lisse:tube({ V(s * 0.8, 5.8, 0), V(s * 0.8, 1.55, -0.5) }, 0.08, C.paille, { pans = 3, uni = true, ouvert = true })
	end
	m.bois:tube({ V(-3, 5.85, 0), V(3, 5.85, 0) }, 0.36, C.boisSombre, { pans = 6 })
	m.bois:pave(V(2, 0.18, 0.8), CF(0, 1.5, -0.5) * tourne(-6, 0, 0), C.rouge, { arete = 0.06, uni = true })
	m.lisse:boule(V(1, 1, 1), CF(2, 0.5, -2), C.jaune, "boule", { finesse = 1 })
	m.lisse:tour({ { 0.51, -0.12 }, { 0.51, 0.12 } }, CF(2, 0.5, -2) * tourne(20, 0, 25), C.bleu, { pans = 10, ouvert = true, uni = true })
end

-- Petit bassin bordé de galets, avec ses nénuphars
function objets.bassin(m)
	m.lisse:tour({ { 2.7, 0.06 }, { 0, 0.06 } }, CF(0, 0, 0), sombre(C.eau, 0.35), { pans = 12, uni = true, ouvert = true })
	m.eau:tour({ { 2.7, 0.3 }, { 0, 0.3 } }, CF(0, 0, 0), C.eau, { pans = 12, uni = true, ouvert = true })
	for i = 0, 13 do
		local angle = i / 14 * math.pi * 2
		local size = 0.95 + (i * 5 % 4) * 0.16
		m.pierre:boule(V(size, 0.8, size * 0.9), CF(math.cos(angle) * 2.75, 0.24, math.sin(angle) * 2.75) * tourne(0, i * 40, 0), choix(PIERRES, i), "rocher", { finesse = 0, graine = i % 3 })
	end
	for i, spot in { { -0.9, 0.7 }, { 0.8, -0.6 }, { 0.5, 1.2 } } do
		m.lisse:tour({ { 0.5 - i * 0.04, 0 }, { 0, 0.05 } }, CF(spot[1], 0.34, spot[2]), choix(FEUILLES, i), { pans = 7, de = i * 80, a = i * 80 + 320, uni = true, ouvert = true })
		if i ~= 2 then
			m.lisse:tour({ { 0.1, 0 }, { 0.3, 0.12 }, { 0, 0.3, C.creme } }, CF(spot[1], 0.4, spot[2]), C.rose, { pans = 6, uni = true, ouvert = true })
		end
	end
	for i = 0, 6 do
		local at = V(-2.3 + (i % 3) * 0.24, 0.2, -1.7 + i * 0.2)
		m.lisse:tube({ at, at + V((i - 3) * 0.06, 2 + i % 3 * 0.4, 0) }, 0.12, C.sapin, { pans = 3, uni = true, ouvert = true })
		if i % 2 == 0 then
			m.lisse:cylindre(0.6, 0.24, CF(at + V((i - 3) * 0.06, 2.1 + i % 3 * 0.4, 0)), C.tronc, 5, { uni = true })
		end
	end
end

-- Niche, gamelle et os
function objets.niche(m)
	m.bois:pave(V(2.6, 1.9, 3), CF(0, 1.05, 0), clair(C.bleuClair, 0.25), { arete = 0.08 })
	local function P(x: number, y: number): Vector2
		return Vector2.new(x, y)
	end
	for _, s in { -1, 1 } do
		m.bois:contour({ P(-1.3, 0), P(1.3, 0), P(0, 1.35) }, 0.16, CF(0, 2, s * 1.42), clair(C.bleuClair, 0.25), { uni = true })
		m.bois:pave(V(2.1, 0.22, 3.7), CF(s * 0.8, 2.68, 0) * tourne(0, 0, -s * 46), C.rouge, { arete = 0.07, uni = true })
	end
	m.lisse:contour({ P(-0.62, 0), P(0.62, 0), P(0.62, 0.75), P(0.36, 1.2), P(0, 1.36), P(-0.36, 1.2), P(-0.62, 0.75) }, 0.08, CF(0, 0.12, -1.5), C.encre, { uni = true })
	m.bois:pave(V(1.1, 0.3, 0.1), CF(0, 2.3, -1.56), C.creme, { uni = true })
	m.lisse:tour({ { 0.55, 0 }, { 0.4, 0.34 }, { 0.3, 0.34 }, { 0.24, 0.16, C.tronc }, { 0, 0.16, C.tronc } }, CF(2.2, 0, -1.4), C.rouge, { pans = 8, uni = true })
	m.lisse:tube({ V(-2.3, 0.14, -1.6), V(-1.6, 0.14, -1.9) }, 0.16, C.creme, { pans = 5, uni = true })
	for _, spot in { V(-2.36, 0.18, -1.46), V(-2.42, 0.18, -1.68), V(-1.5, 0.18, -1.84), V(-1.56, 0.18, -2.04) } do
		m.lisse:losange(V(0.3, 0.3, 0.3), CF(spot), C.creme, { uni = true })
	end
end

-- Bain d'oiseaux et deux mésanges
function objets.bain(m)
	m.pierre:tour({ { 0.85, 0 }, { 0.8, 0.26 }, { 0.36, 0.44 }, { 0.28, 1.5 }, { 0.46, 2 }, { 1.4, 2.44 }, { 1.4, 2.66 }, { 1.18, 2.66 }, { 0.9, 2.42 } }, CFrame.identity, clair(C.pierre, 0.14), { pans = 8 })
	m.eau:tour({ { 1.16, 2.56 }, { 0, 2.56 } }, CFrame.identity, C.eau, { pans = 8, uni = true, ouvert = true })
	for i, color in { C.bleu, C.orange } do
		local at = CF(if i == 1 then 1.15 else -0.8, 2.66, if i == 1 then 0.3 else -0.95) * tourne(0, i * 120, 0)
		m.lisse:losange(V(0.42, 0.44, 0.7), at * CF(0, 0.26, 0), color, { uni = true })
		m.lisse:losange(V(0.32, 0.32, 0.32), at * CF(0, 0.5, -0.24), color, { uni = true })
		m.lisse:losange(V(0.26, 0.26, 0.4), at * CF(0, 0.2, -0.12), C.creme, { uni = true })
		m.lisse:losange(V(0.1, 0.08, 0.24), at * CF(0, 0.48, -0.44), C.jaune, { uni = true })
		m.lisse:pave(V(0.2, 0.06, 0.5), at * CF(0, 0.32, 0.46) * tourne(20, 0, 0), sombre(color, 0.2), { uni = true })
	end
	massif(m.lisse, 3, 2.4, 0, 6, 5)
end

Jardins.OBJETS = { "potager", "ruches", "linge", "bucher", "table", "balancoire", "bassin", "niche", "bain" }

function Jardins.objet(parent: Instance, name: string, cf: CFrame)
	Bloc.moule(parent, `jardin:{name}`, cf, objets[name], { fondre = { "pierre" } })
end

-- Puits couvert, au milieu de la placette du hameau
function Jardins.puits(parent: Instance, cf: CFrame)
	local model = Bloc.model(parent, "Puits")
	Bloc.moule(model, "jardin:puits", cf, function(m)
		for row = 0, 2 do
			for i = 0, 9 do
				local a = (i + row % 2 * 0.5) * 36
				m.pierre:tour({ { 1.7, row * 0.72 }, { 2.3, row * 0.72 }, { 2.3, row * 0.72 + 0.68 }, { 1.7, row * 0.72 + 0.68 } }, CFrame.identity, choix(PIERRES, i * 3 + row), { pans = 1, de = a + 1, a = a + 35, boucle = true, force = 0.3 })
			end
		end
		m.pierre:tour({ { 1.66, 2.16 }, { 2.5, 2.16 }, { 2.5, 2.42 }, { 1.66, 2.42 } }, CFrame.identity, clair(C.pierre, 0.2), { pans = 10, boucle = true, uni = true })
		m.lisse:tour({ { 1.75, 1.2 }, { 0, 1.2 } }, CFrame.identity, sombre(C.eau, 0.2), { pans = 10, uni = true, ouvert = true })
		for _, s in { -1, 1 } do
			m.bois:pave(V(0.42, 6.1, 0.42), CF(s * 2.05, 5.25, 0), C.bois, { axe = 2, arete = 0.08 })
			for _, t in { -1, 1 } do
				m.bois:tube({ V(s * 2.05, 6, 0), V(s * 2.05, 7.4, t * 1.15) }, 0.26, C.boisSombre, { pans = 4, uni = true })
			end
			-- Pans du toit, en bardeaux
			for row = 0, 3 do
				for i = 0, 5 do
					m.bois:pave(V(0.98, 0.16, 0.86), CF(-2.5 + i * 1 + row % 2 * 0.2, 8.05 - row * 0.52, s * (0.42 + row * 0.62)) * tourne(s * 40, 0, 0), choix({ C.rouge, sombre(C.rouge, 0.08), clair(C.rouge, 0.06) }, i * 2 + row), { arete = 0.05, uni = true })
				end
			end
		end
		m.bois:pave(V(6.2, 0.36, 0.5), CF(0, 8.42, 0), C.rougeSombre, { axe = 1, arete = 0.12, uni = true })
		-- Treuil, corde, manivelle et seau
		m.bois:tube({ V(-2.3, 5, 0), V(2.6, 5, 0) }, 0.46, C.boisClair, { pans = 7, uni = true })
		m.lisse:tour({ { 0.3, -0.9 }, { 0.32, 0.9 } }, CF(0, 5, 0) * tourne(0, 0, 90), C.paille, { pans = 7, ouvert = true, uni = true })
		m.lisse:tube({ V(2.6, 5, 0), V(2.75, 5, 0), V(2.75, 4.2, 0.4), V(3.2, 4.2, 0.4) }, 0.18, C.fer, { pans = 5, uni = true })
		m.lisse:tube({ V(0.3, 4.75, 0.28), V(0.3, 3.7, 0.28) }, 0.1, C.paille, { pans = 3, uni = true, ouvert = true })
		m.bois:tour({ { 0.42, 2.7 }, { 0.56, 3.5 }, { 0.46, 3.5 }, { 0.34, 2.9 } }, CF(0.3, 0, 0.28), C.bois, { pans = 8, ouvert = true })
		m.lisse:tour({ { 0.55, 3.2 }, { 0.57, 3.32 } }, CF(0.3, 0, 0.28), C.fer, { pans = 8, ouvert = true, uni = true })
		m.lisse:tour({ { 0.48, 3.36 }, { 0, 3.36 } }, CF(0.3, 0, 0.28), C.eau, { pans = 8, ouvert = true, uni = true })
	end)
	Bloc.mur(model, V(4.4, 2.4, 4.4), cf * CF(0, 1.2, 0), Enum.Material.Slate)
end

return Jardins
