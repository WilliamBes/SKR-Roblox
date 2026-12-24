-- Le fond d'une ferme, un coin pour souffler : le verger, la mare aux canards et son saule, la table sous les guirlandes,
-- la balançoire et les ruches. Rien ne s'y achète. Places : Config.Farm.rest ; les canards sont animés par client/Faune.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Palette = require(ReplicatedStorage.Shared.Palette)
local Bloc = require(script.Parent.Bloc)
local Decor = require(script.Parent.Decor)
local Etals = require(script.Parent.Etals)
local Jardins = require(script.Parent.Jardins)
local Mobilier = require(script.Parent.Mobilier)
local Nature = require(script.Parent.Nature)
local Voirie = require(script.Parent.Voirie)

local Verger = {}

local C = Palette.couleurs
local V, CF = Vector3.new, CFrame.new
local clair, sombre = Palette.clair, Palette.sombre
local WOOD = Enum.Material.Wood
local PIERRES = { clair(C.pierre, 0.18), C.pierre, clair(C.pierre, 0.08), sombre(C.pierre, 0.06) }

local function tourne(x: number, y: number, z: number): CFrame
	return CFrame.Angles(math.rad(x), math.rad(y), math.rad(z))
end

local function choix<T>(list: { T }, i: number): T
	return list[i % #list + 1]
end

----------------------------------------------------------------------------------------------------
-- Mare. Repère : au sol, en son milieu, le ponton vers -Z

local MARE = Config.Wildlife.ducks
local TOUR = 28 -- points du bord
local EAU = 0.27 -- hauteur de l'eau
local PONTON, DECK = MARE.deck[1], { MARE.deck[2], MARE.deck[3] }
local RADEAU = V(MARE.raft[1], 0, MARE.raft[2])

-- Un point de la mare : i de 0 à TOUR autour d'elle, t de 0 (le milieu) à 1 (le bord de l'eau), aux courbes irrégulières
local function rive(i: number, t: number, y: number): Vector3
	local a = i / TOUR * math.pi * 2
	local reach = (1 + 0.07 * math.sin(a * 3 + 1) + 0.04 * math.sin(a * 5 + 0.5)) * t
	return V(math.cos(a) * MARE.pond[1] * reach, y, math.sin(a) * MARE.pond[2] * reach)
end

local function anneaux(couche: any, rows: { { any } })
	local lines = {}
	for k, row in rows do
		lines[k] = {}
		for i = 0, TOUR do
			lines[k][i + 1] = { rive(i, row[1], row[2]), row[3] }
		end
	end
	couche:nappe(lines, CFrame.identity)
end

local function roseaux(couche: any, at: Vector3, seed: number)
	for i = 0, 5 do
		local foot = at + V(math.cos(i * 2.4 + seed) * 0.55, 0, math.sin(i * 2.4 + seed) * 0.5)
		local tall = 2.3 + (i * 5 + seed) % 4 * 0.42
		local tip = foot + V(math.cos(i * 1.7 + seed) * 0.3, tall, math.sin(i * 1.3) * 0.25)
		couche:tube({ foot, tip }, 0.12, C.sapin, { pans = 3, uni = true, ouvert = true })
		if i % 2 == 0 then
			couche:cylindre(0.72, 0.27, CF(tip), C.tronc, 6, { uni = true })
			couche:tronc(0.3, 0.1, 0.1, CF(tip + V(0, 0.5, 0)), C.paille, 4, { uni = true })
		end
	end
	Voirie.touffe(couche, at + V(0.5, 0, -0.3), 1.9, seed)
	Voirie.touffe(couche, at + V(-0.5, 0, 0.3), 1.6, seed + 2)
end

local function nenuphar(couche: any, x: number, z: number, size: number, seed: number, flower: Color3?)
	couche:tour({ { size, 0 }, { 0, 0.05 } }, CF(x, EAU + 0.04, z), choix({ C.feuille, sombre(C.feuille, 0.12), clair(C.feuille, 0.1) }, seed), { pans = 8, de = seed * 80, a = seed * 80 + 322, uni = true, ouvert = true })
	if flower then
		couche:tour({ { 0.14, 0 }, { 0.46, 0.16 }, { 0.2, 0.22, clair(flower, 0.25) }, { 0, 0.44, C.creme } }, CF(x, EAU + 0.09, z), flower, { pans = 7, uni = true, ouvert = true })
	end
end

local function mare(m: any)
	local grass, mud = clair(C.herbe, 0.05), C.chemin
	-- La berge monte de l'herbe, redescend sous l'eau ; le fond est plus sombre au milieu
	anneaux(m.lisse, { { 1.2, 0.02, grass }, { 1.11, 0.36, sombre(C.herbe, 0.05) }, { 1.04, 0.4, mud }, { 0.97, 0.16, sombre(mud, 0.22) }, { 0.72, 0.1, sombre(C.eau, 0.42) }, { 0, 0.1, sombre(C.eau, 0.56) } })
	anneaux(m.eau, { { 1.005, EAU, clair(C.eau, 0.42) }, { 0.86, EAU, clair(C.eau, 0.16) }, { 0.55, EAU, C.eau }, { 0, EAU, sombre(C.eau, 0.14) } })
	-- Pierres du bord, sauf devant le ponton
	for i = 0, TOUR - 1 do
		local size = 0.8 + (i * 7 % 5) * 0.2
		if i % 7 ~= 2 and math.abs(i - TOUR * 0.75) > 2 then
			local at = rive(i + (i * 3 % 4) * 0.14, 1.03, 0.3)
			m.pierre:boule(V(size * 1.25, size * 0.75, size), CF(at) * tourne(0, i * 47, 0), choix(PIERRES, i), "rocher", { finesse = 0, graine = i % 4 })
			if i % 3 == 0 then
				m.pierre:boule(V(0.6, 0.45, 0.5), CF(at + V(0.7, -0.05, 0.5)) * tourne(0, i * 20, 0), choix(PIERRES, i + 2), "rocher", { finesse = 0, graine = i % 3 })
			end
		end
	end
	for i, spot in { { 2, 0.9 }, { 5.4, 0.93 }, { 9.2, 0.92 }, { 13.4, 0.93 }, { 16.8, 0.95 }, { 25.4, 0.95 } } do
		roseaux(m.lisse, rive(spot[1], spot[2], 0.12), i * 3)
	end
	local pink, cream = C.rose, clair(C.jaune, 0.45)
	for i, pad in { { -10.4, -2.6, 0.95, pink }, { -9.2, -3.9, 0.7 }, { -11.2, -0.9, 0.62 }, { 9.8, 4.6, 1, cream }, { 8.5, 6, 0.66 }, { 11, 3, 0.7, pink }, { -3.4, 7.4, 0.85 }, { -4.8, 6.6, 0.62, pink }, { 5.2, -7.6, 0.8 }, { 6.6, -6.8, 0.56, cream } } do
		nenuphar(m.lisse, pad[1] :: number, pad[2] :: number, pad[3] :: number, i, pad[4] :: any)
	end
end

-- Ponton de planches sur ses pilotis, une marche au bout, une canne à pêche et son seau
local function ponton(m: any)
	m.bois:pave(V(PONTON * 2, 0.24, 0.9), CF(0, 0.44, DECK[1] - 0.5), C.bois, { axe = 1, arete = 0.05 })
	for _, s in { -1, 1 } do
		m.bois:pave(V(0.3, 0.34, 1), CF(s * 1.2, 0.18, DECK[1] - 0.5), C.boisSombre, { uni = true })
		m.bois:pave(V(0.3, 0.3, DECK[2] - DECK[1]), CF(s * 1.2, 0.66, (DECK[1] + DECK[2]) / 2), C.boisSombre, { axe = 3, uni = true })
	end
	local count = 8
	local plank = (DECK[2] - DECK[1]) / count
	for i = 0, count - 1 do
		m.bois:pave(V(PONTON * 2 + (i * 3 % 4) * 0.08, 0.2, plank - 0.09), CF((i * 5 % 3 - 1) * 0.05, 0.9, DECK[1] + (i + 0.5) * plank) * tourne(0, (i * 7 % 3 - 1) * 0.8, 0), choix({ C.boisClair, C.bois, clair(C.bois, 0.1) }, i), { axe = 1, arete = 0.05, force = 0.6 })
	end
	for i, z in { DECK[1] + 0.5, DECK[2] - 0.35 } do
		for _, s in { -1, 1 } do
			local tall = if i == 2 then 2.5 else 1.5
			m.bois:tronc(tall, 0.5, 0.86, CF(s * (PONTON + 0.1), tall / 2 - 0.1, z), C.tronc, 7, { force = 0.5 })
			m.bois:cylindre(0.06, 0.4, CF(s * (PONTON + 0.1), tall - 0.08, z), clair(C.boisClair, 0.2), 7, { uni = true })
			for k = 0, 1 do
				m.lisse:anneau(0.27, 0.09, CF(s * (PONTON + 0.1), tall - 0.5 - k * 0.1, z), C.paille, 7, 3, { uni = true })
			end
		end
	end
	-- Canne calée sur le bord, son fil et son bouchon ; le seau et sa prise
	m.bois:tube({ V(0.7, 1.05, DECK[2] - 1.9), V(0.95, 2.1, DECK[2] + 0.6), V(1.15, 2.7, DECK[2] + 2.6) }, 0.13, C.boisClair, { pans = 5, uni = true, bout = 0.05 })
	local bob = V(MARE.bob[1], EAU, MARE.bob[2])
	m.lisse:tube({ V(1.15, 2.7, DECK[2] + 2.6), bob }, 0.035, C.creme, { pans = 3, uni = true, ouvert = true })
	m.lisse:tronc(0.3, 0.26, 0.4, CF(bob) * CF(0, 0.12, 0), C.rouge, 6, { uni = true })
	m.lisse:tour({ { 0.36, 0 }, { 0.48, 0.8 }, { 0.42, 0.8 }, { 0.36, 0.56 }, { 0, 0.56, C.eau } }, CF(-0.85, 1, DECK[2] - 1.2), C.bleuClair, { pans = 9, uni = true, ouvert = true })
	m.lisse:contour({ Vector2.new(-0.2, 0), Vector2.new(0.2, 0), Vector2.new(0.16, 0.5), Vector2.new(0.34, 0.86), Vector2.new(0, 0.7), Vector2.new(-0.34, 0.86), Vector2.new(-0.16, 0.5) }, 0.1, CF(-0.85, 1.42, DECK[2] - 1.2) * tourne(0, 30, 8), C.orange, { uni = true })
end

-- Maison des canards, sur son radeau : bardage clair, porte ronde, toit de bardeaux et rampe
local function maisonnette(m: any)
	for i = 0, 5 do
		m.bois:cylindre(4, 0.56, CF(-1.4 + i * 0.56, 0.36, 0) * tourne(90, 0, 0), if i % 2 == 0 then C.tronc else clair(C.tronc, 0.08), 7, { force = 0.4 })
	end
	for _, z in { -1.3, 1.3 } do
		m.bois:pave(V(3.6, 0.12, 0.3), CF(0, 0.68, z), C.boisSombre, { uni = true })
	end
	local wall = clair(C.creme, 0.1)
	for k = 0, 4 do
		m.bois:pave(V(2.1, 0.32, 1.9), CF(0, 0.9 + k * 0.3, 0.35), if k % 2 == 0 then wall else sombre(wall, 0.06), { axe = 1, arete = 0.05, force = 0.4 })
	end
	local function P(x: number, y: number): Vector2
		return Vector2.new(x, y)
	end
	for _, z in { -0.55, 1.25 } do
		m.bois:contour({ P(-1.05, 0), P(1.05, 0), P(0, 0.95) }, 0.12, CF(0, 2.24, z), wall, { uni = true })
	end
	for _, s in { -1, 1 } do
		for k = 0, 2 do
			m.lisse:pave(V(0.62, 0.14, 2.5), CF(s * (1.2 - k * 0.42), 2.24 + k * 0.38, 0.35) * tourne(0, 0, -s * 42), if k % 2 == 0 then C.rouge else sombre(C.rouge, 0.08), { arete = 0.04, force = 0.5 })
		end
		m.bois:pave(V(0.16, 1.5, 0.16), CF(s * 1.02, 1.5, -0.62), C.creme, { uni = true })
	end
	m.lisse:pave(V(0.3, 0.2, 2.6), CF(0, 3.24, 0.35), C.creme, { arete = 0.05, uni = true })
	m.lisse:contour({ P(-0.48, 0), P(0.48, 0), P(0.48, 0.6), P(0.3, 0.98), P(0, 1.12), P(-0.3, 0.98), P(-0.48, 0.6) }, 0.06, CF(0, 0.8, -0.64), C.encre, { uni = true })
	m.bois:pave(V(0.9, 0.1, 1.5), CF(0, 0.6, -1.6) * tourne(-16, 0, 0), C.boisClair, { axe = 3, arete = 0.03, uni = true })
	for k = 0, 2 do
		m.bois:pave(V(0.9, 0.08, 0.12), CF(0, 0.74 - k * 0.13, -1.25 - k * 0.42) * tourne(-16, 0, 0), C.boisSombre, { uni = true })
	end
	-- Un canard peint au-dessus de la porte
	m.lisse:boule(V(0.42, 0.26, 0.08), CF(0, 2.48, -0.66), C.jaune, "boule", { finesse = 0, uni = true })
	m.lisse:boule(V(0.22, 0.22, 0.08), CF(0.18, 2.66, -0.66), C.jaune, "boule", { finesse = 0, uni = true })
	m.lisse:losange(V(0.18, 0.09, 0.08), CF(0.34, 2.64, -0.66), C.orange, { uni = true })
end

----------------------------------------------------------------------------------------------------
-- Table de pique-nique et ses deux bancs. L'assise est à SEAT. Repère : au sol, au milieu, les bancs le long de X

local function tablee(m: any)
	local WIDE = 6.4
	for i = 0, 3 do
		m.bois:pave(V(WIDE, 0.2, 0.64), CF((i * 3 % 2 - 0.5) * 0.08, 2.62, -1.02 + i * 0.68), choix({ C.boisClair, C.bois, clair(C.bois, 0.1) }, i), { axe = 1, arete = 0.05, force = 0.6 })
	end
	for _, s in { -1, 1 } do
		for i = 0, 1 do
			m.bois:pave(V(WIDE, 0.18, 0.56), CF(0, 1.46, s * (2.32 + i * 0.6)), if i == 0 then C.boisClair else C.bois, { axe = 1, arete = 0.05, force = 0.6 })
		end
		-- Un piètement en A, d'un seul tenant, à chaque bout
		local x = s * 2.35
		m.bois:pave(V(0.3, 0.3, 2.7), CF(x, 2.38, 0), C.boisSombre, { axe = 3, uni = true })
		m.bois:pave(V(0.3, 0.3, 6), CF(x, 1.24, 0), C.boisSombre, { axe = 3, uni = true })
		for _, z in { -1, 1 } do
			m.bois:tube({ V(x + s * 0.24, 2.4, z * 0.9), V(x + s * 0.24, 0, z * 2.1) }, 0.34, C.bois, { pans = 6, force = 0.4 })
		end
	end
	-- Nappe à carreaux qui retombe des deux côtés
	local red, white = C.rouge, clair(C.creme, 0.2)
	local tile, half = 0.42, 1.42
	for i = 0, 6 do
		for j = 0, 7 do
			local x, z = -1.47 + i * tile, -1.68 + j * tile
			local color = if (i + j) % 2 == 0 then red else white
			local function y(at: number): number
				return if math.abs(at) > half then 2.74 - (math.abs(at) - half) * 2.4 else 2.745
			end
			local function edge(at: number): number
				return math.clamp(at, -half - 0.02, half + 0.02)
			end
			m.lisse:face({ V(x, y(z), edge(z)), V(x + tile, y(z), edge(z)), V(x + tile, y(z + tile), edge(z + tile)), V(x, y(z + tile), edge(z + tile)) }, V(0, 1, (z + tile / 2) * 0.6), color)
		end
	end
	-- Goûter : tarte, cruche, pommes, assiettes et verres
	m.lisse:tour({ { 0.5, 0 }, { 0.66, 0.24 }, { 0.58, 0.28, C.rouge }, { 0, 0.3 } }, CF(0.1, 2.76, 0.1), C.paille, { pans = 10, uni = true })
	for i = 0, 4 do
		m.lisse:pave(V(1.1, 0.05, 0.1), CF(0.1, 3.05, 0.1) * tourne(0, i * 36, 0), clair(C.paille, 0.12), { uni = true })
	end
	m.lisse:tour({ { 0.26, 0 }, { 0.4, 0.36 }, { 0.22, 0.76 }, { 0.3, 0.94 }, { 0.22, 0.94 }, { 0.18, 0.8, C.orange }, { 0, 0.8, C.orange } }, CF(-0.95, 2.76, 0.3), C.bleuClair, { pans = 8, ouvert = true })
	m.lisse:tube({ V(-1.3, 3.42, 0.3), V(-1.6, 3.3, 0.3), V(-1.34, 3, 0.3) }, 0.1, C.bleuClair, { pans = 4, uni = true })
	for i, spot in { { 1.55, -0.72 }, { -1.9, -0.72 }, { 1.7, 0.78 }, { -2.1, 0.8 } } do
		m.lisse:tour({ { 0.3, 0 }, { 0.44, 0.07 }, { 0.32, 0.05 }, { 0, 0.05 } }, CF(spot[1], 2.73, spot[2]), C.creme, { pans = 9, uni = true, ouvert = true })
		m.lisse:tronc(0.36, 0.26, 1.2, CF(spot[1] + 0.56, 2.9, spot[2] * 0.7), choix({ C.jaune, C.bleuClair, C.rose, C.feuille }, i), 7, { uni = true })
	end
	for i = 0, 3 do
		m.lisse:boule(V(0.36, 0.34, 0.36), CF(1.1 + (i % 2) * 0.32, 2.9 + (i // 3) * 0.26, 0.42 + (i // 2 % 2) * 0.3), if i % 2 == 0 then C.rouge else C.feuille, "boule", { finesse = 0 })
	end
end

-- Deux poteaux fleuris et leurs guirlandes d'ampoules, au-dessus de la table
local MAT = { 5.4, 9.2 } -- écart au milieu, hauteur
local function guirlande(m: any)
	for _, s in { -1, 1 } do
		m.bois:pave(V(0.5, MAT[2], 0.5), CF(s * MAT[1], MAT[2] / 2, 0), C.bois, { axe = 2, arete = 0.09, force = 0.5 })
		m.lisse:pave(V(0.72, 0.2, 0.72), CF(s * MAT[1], MAT[2] + 0.1, 0), C.creme, { arete = 0.06, uni = true })
		m.lisse:losange(V(0.42, 0.5, 0.42), CF(s * MAT[1], MAT[2] + 0.42, 0), C.jaune, { uni = true })
		m.bois:tube({ V(s * MAT[1], MAT[2] - 1.9, 0), V(s * (MAT[1] - 1.2), MAT[2] - 0.5, 0) }, 0.24, C.boisClair, { pans = 5, uni = true })
		-- Demi-tonneau garni au pied
		m.bois:tour({ { 0.62, 0 }, { 0.8, 0.5 }, { 0.78, 1 }, { 0.64, 1 }, { 0.6, 0.86, C.terre }, { 0, 0.86, C.terre } }, CF(s * MAT[1], 0, 0), C.bois, { pans = 9, force = 0.4 })
		m.lisse:anneau(0.8, 0.12, CF(s * MAT[1], 0.4, 0), C.fer, 9, 3, { uni = true })
		Jardins.semer(m.lisse, 7, function(i)
			return V(s * MAT[1] + math.cos(i * 0.9) * 0.52, 0.86, math.sin(i * 0.9) * 0.52)
		end, 4 + s)
	end
	for k, z in { -0.2, 0.2 } do
		local points = {}
		local sag = 1.1 + k * 0.5
		for i = 0, 8 do
			local t = i / 8 * 2 - 1
			points[i + 1] = V(t * MAT[1], MAT[2] - 0.35 - sag * (1 - t * t), z * (1 - t * t) * 4)
		end
		m.lisse:tube(points, 0.07, C.fer, { pans = 3, uni = true, ouvert = true })
		for i = 1, 7 do
			local at = points[i + 1]
			m.lisse:cylindre(0.14, 0.16, CF(at - V(0, 0.09, 0)), C.fer, 5, { uni = true })
			m.lumiere:losange(V(0.32, 0.42, 0.32), CF(at - V(0, 0.34, 0)), C.lampe, { uni = true })
		end
	end
end

----------------------------------------------------------------------------------------------------
-- Cueillette : une échelle contre un pommier, des cagettes pleines et un panier. Repère : au pied de l'arbre

local function cueillette(m: any)
	for _, s in { -1, 1 } do
		m.bois:tube({ V(s * 0.62, 0, -3.5), V(s * 0.42, 6.1, -0.9) }, 0.22, C.boisClair, { pans = 5, uni = true })
	end
	for i = 1, 7 do
		local t = i / 8
		m.bois:tube({ V(-0.6 + t * 0.18, t * 6.1, -3.5 + t * 2.6), V(0.6 - t * 0.18, t * 6.1, -3.5 + t * 2.6) }, 0.15, C.bois, { pans = 4, uni = true, ouvert = true })
	end
	Etals.cagette(m, CF(3.3, 0, -2.7) * tourne(0, 14, 0), 2.2, 1.6, C.rouge)
	Etals.cagette(m, CF(3.2, 0.74, -2.7) * tourne(0, 6, 0), 2.2, 1.6, C.feuille)
	Etals.cagette(m, CF(5.2, 0, -1.2) * tourne(0, -38, 0), 2.2, 1.6, C.orange)
	-- Panier d'osier et trois pommes tombées
	m.lisse:tour({ { 0.6, 0 }, { 0.86, 0.66 }, { 0.74, 0.66 }, { 0.6, 0.4, C.rouge }, { 0, 0.62, C.rouge } }, CF(-2, 0, -3), C.paille, { pans = 9, force = 0.4 })
	m.lisse:tube({ V(-2.8, 0.6, -3), V(-2.4, 1.4, -3), V(-1.6, 1.4, -3), V(-1.2, 0.6, -3) }, 0.13, C.boisClair, { pans = 5, uni = true, rayon = 0.4, segments = 2 })
	for i, spot in { V(-3.3, 0.2, -1.6), V(1.5, 0.2, -4.2), V(-1.3, 0.2, 2.6) } do
		m.lisse:boule(V(0.44, 0.42, 0.44), CF(spot) * tourne(i * 30, i * 70, 0), if i == 2 then C.feuille else C.rouge, "boule", { finesse = 0 })
	end
end

----------------------------------------------------------------------------------------------------

-- cf : centre de la ferme, au sol
function Verger.build(parent: Instance, cf: CFrame, seed: number)
	local rest = Config.Farm.rest
	local ground = Config.Ground.lawn
	local random = Random.new(seed * 57 + 3)
	local folder = Bloc.folder(parent, "Verger")
	local function at(x: number, z: number, turn: number?): CFrame
		return cf * CF(x, ground, z) * tourne(0, turn or 0, 0)
	end
	local function spot(name: string): CFrame
		local place = rest.spots[name]
		return at(place[1], place[2], place[5])
	end
	for i, path in rest.paths do
		local from, to = cf * V(path.from[1], 0, path.from[2]), cf * V(path.to[1], 0, path.to[2])
		Voirie.chemin(folder, from, to, rest.pathWidth)
		if i < #rest.paths then -- le dernier bute contre le ponton
			Voirie.bout(folder, to, rest.pathWidth)
		end
	end
	for _, tree in rest.trees do
		Nature.arbre(folder, "fruitier", at(tree[1], tree[2]).Position, random, random:NextNumber(1, 1.2), tree[3])
	end

	-- La mare
	local pond = spot("pond")
	Bloc.moule(folder, "verger:mare", pond, mare, { fondre = { "pierre" }, ombre = false })
	Bloc.moule(folder, "verger:ponton", pond, ponton)
	Bloc.moule(folder, "verger:canards", pond * CF(RADEAU), maisonnette)
	Bloc.mur(folder, V(PONTON * 2, 0.9, DECK[2] - DECK[1]), pond * CF(0, 0.55, (DECK[1] + DECK[2]) / 2), WOOD)
	Bloc.mur(folder, V(PONTON * 2, 0.5, 1), pond * CF(0, 0.31, DECK[1] - 0.5), WOOD)
	Bloc.mur(folder, V(3.4, 3, 3.6), pond * CF(RADEAU) * CF(0, 1.5, 0), WOOD)
	Bloc.repere(folder, "Mare", pond * CF(0, EAU, 0)) -- la surface où nagent les canards
	Bloc.repere(folder, "Moineaux", at(rest.crumbs[1], rest.crumbs[2]))
	Nature.arbre(folder, "saule", spot("willow").Position, random, 1.05)
	Mobilier.banc(folder, spot("benchLeft"), true)
	Mobilier.banc(folder, spot("benchRight"), true)

	-- La table, la balançoire sous son chêne et les ruches
	local picnic = spot("picnic")
	Bloc.moule(folder, "verger:table", picnic, tablee)
	Bloc.mur(folder, V(6.4, 2.7, 2.7), picnic * CF(0, 1.35, 0), WOOD)
	for _, s in { -1, 1 } do
		Bloc.mur(folder, V(6.4, 1.55, 1.2), picnic * CF(0, 0.78, s * 2.62), WOOD)
		Bloc.mur(folder, V(1.4, MAT[2], 1.4), picnic * CF(s * MAT[1], MAT[2] / 2, 0), WOOD)
		-- Un convive de chaque côté de la nappe, face à elle
		Mobilier.assise(folder, picnic * CFrame.Angles(0, if s < 0 then math.pi else 0, 0) * CF(0, 0, 2.6), 1.55, { -1.6, 1.6 })
	end
	local lights = Bloc.moule(folder, "verger:guirlande", picnic, guirlande, { fondre = { "bois" } })
	if lights.lumiere then
		lights.lumiere:AddTag("Lampe")
	end
	Jardins.objet(folder, "balancoire", spot("swing"))
	Nature.arbre(folder, "chene", spot("oak").Position, random, 1.15)
	for _, name in { "hives", "hivesAside" } do
		local hives = spot(name)
		Jardins.objet(folder, "ruches", hives)
		Bloc.mur(folder, V(7, 2.8, 1.8), hives * CF(0, 1.4, 0.1), WOOD)
	end
	for _, bloom in rest.blooms do
		Decor.flowers(folder, at(bloom[1], bloom[2]).Position, random)
	end

	-- Le verger au travail
	Bloc.moule(folder, "verger:cueillette", spot("picking"), cueillette, { fondre = { "bois" } })
	Decor.wheelbarrow(folder, spot("barrow"))
end

return Verger
