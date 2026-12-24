-- Décor naturel : arbres de huit espèces, buissons, rochers, herbes folles et clôtures. Chaque objet est moulé en une pièce
-- par matière ; les feuillages sont moulés en blanc et teintés à la pose, si bien qu'une forme donne toutes les nuances.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Palette = require(ReplicatedStorage.Shared.Palette)
local Bloc = require(script.Parent.Bloc)
local Voirie = require(script.Parent.Voirie)

local Nature = {}

local C = Palette.couleurs
local V, CF = Vector3.new, CFrame.new
local clair, sombre = Palette.clair, Palette.sombre
local WHITE = Color3.new(1, 1, 1)

local LEAVES = { C.feuille, clair(C.feuille, 0.16), sombre(C.feuille, 0.12), clair(C.herbe, 0.06), C.feuille:Lerp(C.jaune, 0.22) }
local NEEDLES = { C.sapin, clair(C.sapin, 0.1), sombre(C.sapin, 0.1) }
local BLOSSOM = { C.petale, clair(C.petale, 0.08) }
local AUTUMN = { C.orange, C.jaune:Lerp(C.orange, 0.4), C.rouge:Lerp(C.orange, 0.35) }

----------------------------------------------------------------------------------------------------
-- Arbres

-- Une masse de feuillage : décalage, taille, puis 1 pour la plus détaillée
local function crown(m: any, clumps: { { number } }, seed: number)
	for i, c in clumps do
		local tone = if i == 1 then WHITE elseif i % 3 == 0 then Color3.new(0.93, 0.93, 0.93) else Color3.new(0.98, 0.98, 0.98)
		m.lisse:boule(V(c[4], c[5], c[6]), CF(c[1], c[2], c[3]) * CFrame.Angles(0, i * 1.3, 0), tone, "feuillage", { graine = seed + i, finesse = c[7] or 0 })
	end
end

-- Tronc évasé au pied, ses racines et ses branches. branches : { x, y, z } de leur bout
local function trunk(m: any, height: number, radius: number, color: Color3, branches: { { number } }?)
	m.bois:tour({ { radius * 1.75, 0 }, { radius * 1.2, height * 0.12 }, { radius, height * 0.35 }, { radius * 0.8, height } }, CFrame.identity, color, { pans = 7, force = 0.6 })
	-- Chaque racine : deux pans qui descendent d'une arête
	for i = 0, 3 do
		local turn = CFrame.Angles(0, i * 1.65 + 0.4, 0)
		local crest, tip = turn * V(0, radius * 1.15, -radius * 0.95), turn * V(radius * 0.25, 0, -radius * 3)
		for _, s in { -1, 1 } do
			m.bois:face({ crest, tip, turn * V(s * radius * 0.62, 0, -radius * 0.9) }, turn * V(s, 0.5, -0.2), if s > 0 then color else sombre(color, 0.12))
		end
	end
	local limbs: { { number } } = branches or {}
	for _, b in limbs do
		local from = V(0, height * 0.72, 0)
		m.bois:tube({ from, V(b[1], b[2], b[3]) }, radius * 0.72, color, { bout = radius * 0.4, pans = 5, uni = true, ouvert = true })
	end
end

type Espece = { teintes: { Color3 }, make: (any) -> () }
local ESPECES: { [string]: Espece } = {
	-- Chêne : large et rond, branches basses
	chene = {
		teintes = LEAVES,
		make = function(m)
			trunk(m, 5.6, 0.92, C.tronc, { { 2.4, 6.2, -0.4 }, { -2.3, 5.9, 0.6 }, { 0.5, 6.4, 1.9 } })
			crown(m, { { 0, 7.9, 0, 6.6, 5, 6.4, 1 }, { 2.9, 6.6, -0.5, 4.4, 3.4, 4.2 }, { -2.8, 6.3, 0.7, 4.5, 3.5, 4.4 }, { 0.5, 6.5, 2.7, 4, 3, 3.6 }, { -0.4, 6.7, -2.6, 4.1, 3.2, 3.5 }, { 0.9, 9.9, 0.4, 4, 3, 3.9 }, { -1.5, 9.4, -0.6, 3.4, 2.6, 3.3 } }, 1)
		end,
	},
	-- Érable : deux étages bien séparés
	erable = {
		teintes = LEAVES,
		make = function(m)
			trunk(m, 8.6, 0.78, C.tronc, { { 2.1, 5.7, 0.5 }, { -2, 6.3, -0.7 } })
			crown(m, { { 0, 10.3, 0, 5.6, 4.6, 5.6, 1 }, { 2.6, 6.5, 0.6, 4, 2.6, 3.8 }, { -2.5, 7.2, -0.8, 4.1, 2.8, 3.9 }, { 0.3, 7.9, 2.1, 3.6, 2.7, 3.4 }, { 0.6, 8.2, -2.1, 3.5, 2.7, 3.3 }, { 0.4, 12.4, 0.2, 3, 2.3, 3 } }, 9)
		end,
	},
	-- Bouleau : tronc clair marqué de noir, feuillage léger
	bouleau = {
		teintes = { clair(C.herbe, 0.12), clair(C.feuille, 0.24), C.herbe:Lerp(C.jaune, 0.3) },
		make = function(m)
			local bark = C.creme:Lerp(C.pierre, 0.18)
			trunk(m, 8.4, 0.5, bark, { { 1.7, 7.6, 0.4 }, { -1.6, 8.4, -0.3 } })
			for i = 0, 6 do
				local turn = CFrame.Angles(0, i * 2.3, 0)
				m.bois:pave(V(0.5, 0.17, 0.08), turn * CF(0, 1.1 + i * 0.92, -0.53 + i * 0.012), sombre(C.tronc, 0.45), { uni = true })
			end
			crown(m, { { 0, 10.4, 0, 4.8, 5.4, 4.8, 1 }, { 1.9, 8.5, 0.5, 3.4, 3, 3.3 }, { -1.9, 9, -0.4, 3.5, 3.1, 3.4 }, { 0.2, 7.9, -1.8, 3, 2.6, 2.9 }, { -0.3, 8.1, 1.7, 2.9, 2.5, 2.7 }, { -0.2, 13, 0.2, 2.9, 2.9, 2.9 } }, 17)
		end,
	},
	-- Peuplier : haut et étroit
	peuplier = {
		teintes = { sombre(C.feuille, 0.1), C.feuille, sombre(C.feuille, 0.18) },
		make = function(m)
			trunk(m, 4.2, 0.68, C.tronc)
			crown(m, { { 0, 7, 0, 4.3, 5.8, 4.3, 1 }, { 0.5, 4.8, 0.3, 3.6, 3.2, 3.5 }, { -0.2, 10.2, 0.1, 3.6, 4.6, 3.6 }, { 0.15, 13, -0.1, 2.5, 3.8, 2.5 } }, 23)
		end,
	},
	-- Fruitier : petit, trapu, tout rond (pommes et fleurs : voir Nature.tree)
	fruitier = {
		teintes = LEAVES,
		make = function(m)
			trunk(m, 3.9, 0.7, C.tronc, { { 1.6, 4.6, 0.3 }, { -1.5, 4.9, -0.5 }, { 0.2, 5, 1.4 } })
			crown(m, { { 0, 6.2, 0, 5.8, 4.4, 5.6, 1 }, { 2.1, 5.3, 0.3, 3.4, 2.9, 3.3 }, { -2, 5.4, -0.6, 3.5, 2.9, 3.4 }, { 0.2, 5.2, 2.1, 3.2, 2.6, 3 }, { 0.2, 7.9, -0.2, 3.4, 2.4, 3.3 } }, 31)
		end,
	},
	-- Saule pleureur : large, ses branches retombent en rideau ; on passe dessous
	saule = {
		teintes = { clair(C.herbe, 0.08):Lerp(C.jaune, 0.1), clair(C.feuille, 0.2) },
		make = function(m)
			trunk(m, 5.4, 0.98, C.tronc, { { 2.3, 7, 0.5 }, { -2.2, 7.2, -0.6 }, { 0.3, 7.2, 2.1 }, { 0.1, 7.4, -2 } })
			crown(m, { { 0, 9, 0, 7.4, 4, 7.2, 1 }, { 2.5, 8, 0.7, 4.6, 3, 4.4 }, { -2.5, 7.9, -0.6, 4.6, 3, 4.4 }, { 0.3, 10.7, 0.1, 4.2, 2.6, 4 } }, 57)
			-- Ses mèches, en trois rangs : elles s'écartent, puis tombent. Rang : nombre, rayon, hauteur, longueur, largeur, écart
			for row, r in { { 11, 2.5, 10.1, 4.4, 2.1, 0.95 }, { 15, 3.1, 8.7, 6.2, 1.7, 0.5 }, { 9, 1.9, 7.6, 4.6, 1.5, 0.3 } } do
				for i = 0, r[1] - 1 do
					local turn = CFrame.Angles(0, (i + row * 0.37) / r[1] * math.pi * 2, 0)
					local long = r[4] + (i * 5 % 4 - 1.5) * 0.45
					local tone = 0.97 - row * 0.04 - (i * 3 % 4) * 0.035
					m.lisse:feuille(long, r[5], r[6], turn * CF(r[2], r[3], 0) * CFrame.Angles(math.pi, 0, 0), Color3.new(tone, tone, tone * 0.97), { courbe = -r[6] * 0.9, force = 0.6 })
				end
			end
		end,
	},
	-- Sapin : jupes à pans superposées, un peu tournées
	sapin = {
		teintes = NEEDLES,
		make = function(m)
			trunk(m, 3, 0.62, C.tronc)
			for i, t in { { 3.5, 2.3, 3.3 }, { 2.95, 4.4, 3.1 }, { 2.35, 6.4, 2.9 }, { 1.7, 8.3, 2.7 } } do
				local tone = 0.84 + i * 0.05
				m.lisse:tour({ { t[1] * 0.45, 0.25 }, { t[1], 0 }, { t[1] * 0.93, 0.35 }, { if i == 4 then 0 else t[1] * 0.28, t[3] } }, CF(0, t[2], 0) * CFrame.Angles(0, i * 0.45, 0), Color3.new(tone, tone, tone), { pans = 9, ouvert = true, force = 0.75 })
			end
		end,
	},
	-- Épicéa : plus élancé, jupes irrégulières
	epicea = {
		teintes = NEEDLES,
		make = function(m)
			trunk(m, 3.4, 0.52, C.tronc)
			for i, t in { { 2.7, 2.1, 2.7 }, { 2.4, 3.9, 2.6 }, { 2, 5.7, 2.5 }, { 1.55, 7.5, 2.4 }, { 1.05, 9.3, 2.9 } } do
				local tone = 0.8 + i * 0.045
				local lean = CFrame.Angles(math.rad((i % 2) * 5 - 2.5), i * 0.7, math.rad((i % 3) * 3 - 3))
				m.lisse:tour({ { t[1] * 0.4, 0.3 }, { t[1], 0 }, { t[1] * 0.9, 0.3 }, { if i == 5 then 0 else t[1] * 0.25, t[3] } }, CF(0, t[2], 0) * lean, Color3.new(tone, tone, tone), { pans = 8, ouvert = true, force = 0.75 })
			end
		end,
	},
}

-- Répartition des espèces : { espèce, chance }
Nature.FORET = { { "sapin", 0.24 }, { "epicea", 0.16 }, { "chene", 0.24 }, { "erable", 0.16 }, { "bouleau", 0.1 }, { "peuplier", 0.06 }, { "fruitier", 0.04 } }
Nature.MONTAGNE = { { "sapin", 0.42 }, { "epicea", 0.34 }, { "bouleau", 0.12 }, { "erable", 0.07 }, { "chene", 0.05 } }
Nature.VILLAGE = { { "chene", 0.28 }, { "erable", 0.22 }, { "fruitier", 0.28 }, { "bouleau", 0.14 }, { "peuplier", 0.08 } }

local APPLES = { V(-1.7, 6.5, -2.1), V(1.3, 7.2, -2), V(2.5, 5.9, 1.2), V(-1.5, 6.7, 2.1), V(-2.8, 5.6, 0.6), V(0.3, 5.4, -2.7), V(1.4, 5.1, 2.9) }

local function draw(random: Random, list: { { any } }): string
	local ticket = random:NextNumber()
	for _, entry in list do
		ticket -= entry[2]
		if ticket <= 0 then
			return entry[1]
		end
	end
	return list[1][1]
end

-- Un arbre d'une espèce donnée (le saule n'est jamais tiré au hasard). style : "pommes" ou "fleurs" pour un fruitier, "automne" pour un érable
function Nature.arbre(parent: Instance, kind: string, position: Vector3, random: Random, scale: number?, style: string?)
	local espece = ESPECES[kind]
	local size = scale or random:NextNumber(0.8, 1.3)
	local cf = CF(position) * CFrame.Angles(0, random:NextNumber(0, 6.28), 0)
	local tints = if style == "fleurs" then BLOSSOM elseif style == "automne" then AUTUMN else espece.teintes
	local tint = tints[random:NextInteger(1, #tints)]
	Bloc.moule(parent, `arbre:{kind}`, cf, espece.make, { solide = { "bois" }, echelle = size, teinte = { lisse = tint } })
	if style == "pommes" then
		Bloc.moule(parent, "arbre:pommes", cf, function(m)
			for i, at in APPLES do
				m.lisse:boule(V(0.8, 0.8, 0.8), CF(at), if i % 3 == 0 then clair(C.rouge, 0.12) else C.rouge, "boule", { finesse = 0 })
			end
		end, { echelle = size, ombre = false })
	end
end

-- Arbre tiré au hasard. list : Nature.FORET (celle de départ), Nature.MONTAGNE ou Nature.VILLAGE
function Nature.tree(parent: Instance, position: Vector3, random: Random, list: { { any } }?, scale: number?)
	local kind = draw(random, list or Nature.FORET)
	local style = nil
	if kind == "fruitier" then
		style = if random:NextNumber() < 0.5 then "pommes" else "fleurs"
	elseif kind == "erable" and random:NextNumber() < 0.16 then
		style = "automne"
	end
	Nature.arbre(parent, kind, position, random, scale, style)
end

----------------------------------------------------------------------------------------------------
-- Buissons, rochers, herbes

-- Buisson traversable : feuillu, à baies ou fleuri
function Nature.bush(parent: Instance, position: Vector3, random: Random, scale: number?)
	local cf = CF(position) * CFrame.Angles(0, random:NextNumber(0, 6.28), 0)
	local size = scale or random:NextNumber(0.8, 1.2)
	local kind = random:NextInteger(1, 2)
	Bloc.moule(parent, `buisson:{kind}`, cf, function(m)
		if kind == 1 then
			crown(m, { { 0, 0.9, 0, 3, 2.3, 2.8, 1 }, { 1.4, 0.65, -0.4, 2, 1.6, 1.9 }, { -1.3, 0.6, 0.5, 1.9, 1.5, 1.8 }, { 0.2, 0.55, 1.2, 1.8, 1.3, 1.6 } }, 41)
		else
			crown(m, { { -0.6, 0.85, 0.1, 2.5, 2.1, 2.4, 1 }, { 0.9, 1.05, 0.2, 2.2, 2.4, 2.1 }, { 0.2, 0.6, -1.1, 2, 1.4, 1.7 } }, 47)
		end
	end, { echelle = size, teinte = { lisse = LEAVES[random:NextInteger(1, #LEAVES)] } })
	local extra = random:NextNumber()
	if extra < 0.35 then
		local berries = extra < 0.17
		Bloc.moule(parent, if berries then "buisson:baies" else "buisson:fleurs", cf, function(m)
			for i = 0, 8 do
				local angle, lift = i * 2.4, 0.5 + (i % 4) * 0.42
				local reach = 1.55 - math.abs(lift - 0.9) * 0.55
				local at = CF(math.cos(angle) * reach, lift, math.sin(angle) * reach)
				if berries then
					m.lisse:losange(V(0.42, 0.42, 0.42), at, if i % 3 == 0 then sombre(C.rouge, 0.15) else C.rouge)
				else
					m.lisse:losange(V(0.56, 0.4, 0.56), at * CFrame.Angles(i, i * 2, 0), if i % 3 == 0 then C.creme else C.rose)
				end
			end
		end, { echelle = size, ombre = false })
	end
end

-- Rocher à facettes, ses éclats, sa mousse et une touffe d'herbe
function Nature.rock(parent: Instance, position: Vector3, random: Random)
	local kind = random:NextInteger(1, 2)
	local cf = CF(position) * CFrame.Angles(0, random:NextNumber(0, 6.28), 0)
	Bloc.moule(parent, `rocher:{kind}`, cf, function(m)
		local wide = kind == 1
		m.pierre:boule(if wide then V(3, 1.9, 2.5) else V(2, 2.6, 1.9), CF(0, if wide then 0.55 else 0.85, 0), C.pierre, "rocher", { graine = kind })
		m.pierre:boule(V(1.5, 1, 1.3), CF(if wide then 1.7 else 1.1, 0.25, 0.4), sombre(C.pierre, 0.08), "rocher", { graine = kind + 3, finesse = 0 })
		m.pierre:boule(V(0.7, 0.5, 0.6), CF(-1.5, 0.12, -0.8), clair(C.pierre, 0.1), "rocher", { graine = kind + 6, finesse = 0 })
		m.lisse:boule(if wide then V(1.9, 0.7, 1.5) else V(1.2, 0.6, 1.1), CF(-0.2, if wide then 1.32 else 1.95, 0.1), C.feuille, "feuillage", { graine = kind, finesse = 0 })
		Voirie.touffe(m.lisse, V(-1.3, 0, 0.9), 1.3, kind)
		Voirie.touffe(m.lisse, V(1.1, 0, -1.1), 1.1, kind + 2)
	end, { solide = { "pierre" }, echelle = random:NextNumber(0.7, 1.15) })
end

-- Touffe d'herbes folles, avec des épis secs
function Nature.weeds(parent: Instance, position: Vector3, random: Random)
	local kind = random:NextInteger(1, 2)
	local cf = CF(position) * CFrame.Angles(0, random:NextNumber(0, 6.28), 0)
	Bloc.moule(parent, `herbes:{kind}`, cf, function(m)
		for i = 0, 3 do
			local angle = i * 1.9 + kind
			Voirie.touffe(m.lisse, V(math.cos(angle) * 0.45, 0, math.sin(angle) * 0.45), 1.5 + (i % 3) * 0.45, i * 3 + kind)
		end
		for i = 0, kind do
			local lean = V(math.cos(i * 2.5) * 0.7, 2.1 + i * 0.35, math.sin(i * 2.5) * 0.7)
			m.lisse:tube({ V(0, 0, 0), lean }, 0.07, C.paille, { pans = 3, uni = true, ouvert = true })
			m.lisse:tronc(0.75, 0.24, 0.1, CFrame.lookAt(lean, lean * 1.3) * CFrame.Angles(math.rad(-90), 0, 0), clair(C.paille, 0.1), 4, { uni = true })
		end
	end, { ombre = false, echelle = random:NextNumber(0.75, 1.2) })
end

----------------------------------------------------------------------------------------------------
-- Clôture

local TRAVEE = 7
local BAY = TRAVEE * 4

local function post(m: any, x: number)
	m.bois:pave(V(0.72, 3, 0.72), CF(x, 1.5, 0), C.bois, { arete = 0.1, axe = 2, bouts = false })
	m.bois:tour({ { 0.58, 3 }, { 0.58, 3.1 }, { 0, 3.5 } }, CF(x, 0, 0), C.boisClair, { pans = 4, uni = true, ouvert = true })
end

-- Clôture en bois entre deux points au sol : poteaux à chapeau pointu, deux lisses un peu de travers, herbes au pied.
-- Un seul mur invisible par côté arrête joueurs et véhicules.
function Nature.fence(parent: Instance, from: Vector3, to: Vector3)
	local cf, length = Voirie.entre(from, to)
	if length < 0.5 then
		return
	end
	Bloc.mur(parent, V(0.5, 3.4, length), cf * CF(0, 1.7, 0), Enum.Material.Wood)
	local function moule(at: CFrame, stretch: Vector3)
		-- Le long de X dans le moule : l'étirement ne déforme presque pas les poteaux
		Bloc.moule(parent, "cloture", at * CFrame.Angles(0, math.rad(90), 0), function(m)
			for i = 0, 3 do
				local x = -BAY / 2 + i * TRAVEE
				post(m, x)
				for row, height in { 1.15, 2.3 } do
					local tilt = ((i * 7 + row) % 3 - 1) * 0.02
					local tint = if row == 2 then sombre(C.creme, (i % 2) * 0.05) else clair(C.boisClair, (i % 3) * 0.05)
					m.bois:pave(V(TRAVEE + 0.1, 0.5, 0.2), CF(x + TRAVEE / 2, height, if row == 2 then -0.4 else 0.4) * CFrame.Angles(0, 0, tilt), tint, { uni = true })
				end
				if i % 2 == 0 then
					Voirie.touffe(m.lisse, V(x + 2.3, 0, 0.35), 1.15, i)
					Voirie.touffe(m.lisse, V(x + 4.6, 0, -0.35), 0.9, i + 1)
				end
			end
		end, { etire = V(stretch.Z, 1, 1) })
	end
	Voirie.repeter(from, to, BAY, moule)
	-- Dernier poteau, au bout de la dernière travée
	Bloc.moule(parent, "cloture:poteau", CFrame.new((cf * CF(0, 0, -length / 2)).Position) * cf.Rotation, function(m)
		post(m, 0)
	end)
	Bloc.moule(parent, "cloture:poteau", CFrame.new((cf * CF(0, 0, length / 2)).Position) * cf.Rotation, function(m)
		post(m, 0)
	end)
end

-- Petite palissade des jardins du village, sans collision. from, to : au sol ; color : sa peinture (crème par défaut)
function Nature.palissade(parent: Instance, from: Vector3, to: Vector3, color: Color3?)
	Voirie.repeter(from, to, 6, function(at, stretch)
		Bloc.moule(parent, "palissade", at * CFrame.Angles(0, math.rad(90), 0), function(m)
			for i = 0, 7 do
				local x = -3 + (i + 0.5) * 0.75
				local contour = { Vector2.new(-0.22, 0), Vector2.new(0.22, 0), Vector2.new(0.22, 1.35), Vector2.new(0, 1.65), Vector2.new(-0.22, 1.35) }
				m.bois:contour(contour, 0.12, CF(x, 0, 0) * CFrame.Angles(0, 0, ((i * 5) % 3 - 1) * 0.02), if i % 3 == 0 then sombre(C.creme, 0.05) else C.creme, { force = 0.5 })
			end
			for _, y in { 0.45, 1.1 } do
				m.bois:pave(V(6, 0.2, 0.1), CF(0, y, 0.1), sombre(C.creme, 0.1), { uni = true })
			end
		end, { etire = V(stretch.Z, 1, 1), ombre = false, teinte = if color then { bois = color } else nil })
	end)
end

return Nature
