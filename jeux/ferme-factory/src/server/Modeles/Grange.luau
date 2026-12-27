-- La grange du stockage. Sa taille suit la capacité achetée : une petite grange rouge, la même et son appentis à foin, une
-- grande grange à toit brisé, son silo, une grange à trois nefs, puis son second silo, l'horloge et les ornements dorés.
-- Ouverte devant : on voit les rayonnages pleins de caisses. Les diables des transporteurs, leur charrette et leur tableau
-- d'honneur sont devant. base : au sol, au centre de la place du bâtiment, façade vers -Z, à 7 studs devant.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Palette = require(ReplicatedStorage.Shared.Palette)
local Annexes = require(script.Parent.Annexes)
local Batir = require(script.Parent.Batir)
local Bloc = require(script.Parent.Bloc)
local Roues = require(script.Parent.Roues)

local Grange = {}

local C = Palette.couleurs
local V, CF = Vector3.new, CFrame.new
local clair, sombre = Palette.clair, Palette.sombre
local tourne = Roues.tourne
local COUCHE, DEVANT = Roues.COUCHE, Roues.DEVANT

local AVANT = -7 -- la façade
local TOUR = tourne(0, 90, 0) -- pour un faîte d'avant en arrière
local ROUGE = C.rouge:Lerp(C.rougeSombre, 0.3)
local BLE = C.paille:Lerp(C.jaune, 0.45)
local FONDRE = { "pierre", "metal", "terre", "toit" }
local TOUT = { "bois", "pierre", "metal", "terre", "toit", "mur" }
local BOIS = { C.boisClair, C.bois, clair(C.bois, 0.08), C.bois:Lerp(C.boisClair, 0.5) }
-- Ce que contiennent les caisses : blé, œufs, farine, pain
local GARNIR = { BLE, C.creme, clair(C.creme, 0.5), C.toitClair:Lerp(C.orange, 0.45) }

local function P(x: number, y: number): Vector2
	return Vector2.new(x, y)
end

local function choix<T>(list: { T }, i: number): T
	return list[i % #list + 1]
end

-- Point { x, y } d'une façade
local function sur(face: { any }, x: number, y: number): CFrame
	return (face[1] :: CFrame) * CF(x, y, 0)
end

----------------------------------------------------------------------------------------------------
-- Morceaux de grange

-- Vantail en planches, cadre et croix peints. cf : au milieu du bas, sur le mur ; croix : nombre de croix l'une sur l'autre
local function vantail(m: any, cf: CFrame, width: number, height: number, color: Color3, trim: Color3, croix: number)
	Batir.planches(m.mur, width, height, cf, color, { large = 1.05, sombre = sombre(color, 0.08), force = 0.35 })
	local at = cf * CF(0, 0, -0.12)
	local x = width / 2 - 0.2
	local step = (height - 0.4) / croix
	for k = 0, croix do
		Batir.poutre(m, { -width / 2, 0.2 + k * step }, { width / 2, 0.2 + k * step }, 0.42, at, trim)
	end
	for _, s in { -1, 1 } do
		Batir.poutre(m, { s * x, 0.2 }, { s * x, height - 0.2 }, 0.42, at, trim)
		for k = 0, croix - 1 do
			Batir.poutre(m, { -s * (x - 0.2), 0.45 + k * step }, { s * (x - 0.2), k * step + step - 0.05 }, 0.32, at, trim, 0.28)
		end
	end
end

-- Porte coulissante, son rail et ses galets. cf : au pied du mur, au milieu de l'ouverture ; ouverture : sa largeur ;
-- recul : de combien chaque vantail est poussé sur le côté
local function coulisse(m: any, cf: CFrame, ouverture: number, height: number, recul: number, color: Color3, trim: Color3)
	local wide = ouverture / 2
	local rail = cf * CF(0, height + 0.55, -0.62)
	m.lisse:pave(V(ouverture + recul * 2 + 0.5, 0.24, 0.2), rail, C.fer, { uni = true })
	for _, s in { -1, 1 } do
		vantail(m, cf * CF(s * (wide / 2 + recul), 0.25, -0.5), wide, height - 0.1, color, trim, 2)
		for _, k in { -1, 1 } do
			local hook = rail * CF(s * (wide / 2 + recul) + k * wide * 0.32, -0.1, -0.14)
			m.lisse:pave(V(0.24, 1.1, 0.14), hook * CF(0, -0.35, 0), C.fer, { uni = true })
			m.lisse:cylindre(0.2, 0.62, hook * CF(0, 0.14, 0) * DEVANT, C.acier, 8, { uni = true })
		end
		-- Butée au bout du rail, poignée du vantail
		m.lisse:pave(V(0.24, 0.6, 0.4), rail * CF(s * (wide + recul + 0.1), 0, 0), C.fer, { uni = true })
		m.lisse:pave(V(0.16, 1, 0.2), cf * CF(s * (recul + 0.62), height * 0.42, -0.98), C.fer, { arete = 0.05, uni = true })
	end
end

-- Botte de foin ficelée. cf : au milieu de sa base
local function botte(m: any, cf: CFrame, size: Vector3)
	m.lisse:pave(size, cf * CF(0, size.Y / 2, 0), C.paille, { arete = 0.16, force = 0.5 })
	for _, s in { -1, 1 } do
		m.lisse:pave(V(0.14, size.Y + 0.06, size.Z + 0.06), cf * CF(s * size.X * 0.26, size.Y / 2, 0), C.cuir, { uni = true })
	end
end

-- Caisse vue de face, dans un rayonnage : trois lattes, deux montants, ce qui dépasse
local function colis(m: any, cf: CFrame, size: Vector3, wood: Color3, fill: Color3?)
	local x, y, z = size.X, size.Y, size.Z
	m.lisse:pave(V(x - 0.1, y - 0.06, z), cf * CF(0, y / 2, 0), sombre(wood, 0.4), { uni = true })
	for i = 0, 2 do
		m.lisse:pave(V(x, y * 0.26, 0.14), cf * CF(0, y * (0.16 + i * 0.34), -z / 2), Batir.nuance(wood, 0.95 + i * 0.05), { uni = true })
	end
	for _, s in { -1, 1 } do
		m.lisse:pave(V(0.22, y + 0.04, 0.2), cf * CF(s * (x / 2 - 0.1), y / 2, -z / 2 - 0.04), sombre(wood, 0.16), { uni = true })
	end
	if fill then
		m.lisse:boule(V(x * 0.9, y * 0.6, z * 0.95), cf * CF(0, y * 0.95, 0), fill, "caillou", { graine = 3, finesse = 0 })
	end
end

-- Rayonnage du fond, garni de caisses. cf : au sol, au milieu, l'avant vers -Z ; vides : une place sur combien reste vide
local function rayonnage(m: any, cf: CFrame, width: number, levels: number, gap: number, vides: number)
	local depth = 2.8
	local bays = math.max(2, math.round(width / 5.4))
	local bay = width / bays
	local height = 0.5 + (levels - 1) * gap + 1.4
	for i = 0, bays do
		for _, z in { -depth / 2 + 0.15, depth / 2 - 0.15 } do
			m.lisse:pave(V(0.36, height, 0.36), cf * CF(-width / 2 + i * bay, height / 2, z), C.boisSombre, { uni = true })
		end
	end
	for level = 0, levels - 1 do
		local y = 0.5 + level * gap
		m.lisse:pave(V(width + 0.3, 0.26, depth), cf * CF(0, y - 0.13, 0), choix({ C.bois, C.boisClair }, level), { uni = true })
		m.lisse:pave(V(width + 0.36, 0.42, 0.16), cf * CF(0, y - 0.18, -depth / 2 - 0.06), C.boisSombre, { uni = true })
		for i = 0, bays - 1 do
			for k = 0, 1 do
				local seed = i * 2 + k + level * 3
				if vides > 0 and seed % vides == vides - 1 then
					continue
				end
				local x = -width / 2 + (i + 0.27 + k * 0.46) * bay
				colis(m, cf * CF(x, y, -0.15 - (seed % 3) * 0.12) * tourne(0, (seed * 5 % 7) - 3, 0), V(bay * 0.41, 1.45, 2), choix(BOIS, seed), if seed % 4 == 3 then nil else choix(GARNIR, seed + level))
			end
		end
	end
	return height
end

-- Potence du grenier : poutre, poulie, corde et sa charge. cf : sur le pignon, au-dessus de la porte du grenier
local function palan(m: any, cf: CFrame, reach: number, drop: number)
	m.bois:pave(V(0.55, 0.6, reach + 1), cf * CF(0, 0, -reach / 2 + 0.5), C.boisSombre, { axe = 3, arete = 0.1, uni = true })
	m.bois:tube({ cf * V(0, -1.5, -0.1), cf * V(0, -0.2, -reach * 0.62) }, 0.34, C.boisSombre, { pans = 4, uni = true })
	local pulley = cf * CF(0, -0.75, -reach + 0.4)
	m.lisse:pave(V(0.16, 0.9, 0.16), pulley * CF(0, 0.3, 0), C.fer, { uni = true })
	m.lisse:cylindre(0.3, 0.95, pulley * COUCHE, C.jaune, 9, { uni = true })
	m.lisse:cylindre(0.36, 0.3, pulley * COUCHE, C.fer, 6, { uni = true })
	m.lisse:tube({ pulley * V(0, -0.1, -0.46), pulley * V(0, -drop, -0.46) }, 0.13, C.paille, { pans = 4, uni = true })
	m.lisse:tube({ pulley * V(0, -0.1, 0.46), cf * V(0, -2.6, -0.4) }, 0.1, C.paille, { pans = 4, uni = true })
	local bale = pulley * CF(0, -drop - 1.7, -0.46) * tourne(0, 24, 0)
	botte(m, bale, V(2.4, 1.4, 1.5))
	-- Crochet et élingues, passées sous la botte
	m.lisse:losange(V(0.4, 0.5, 0.4), pulley * CF(0, -drop, -0.46), C.fer, { uni = true })
	for _, s in { -1, 1 } do
		m.lisse:tube({ pulley * V(0, -drop - 0.1, -0.46), bale * V(s * 0.7, 0.74, -0.78), bale * V(s * 0.7, -0.74, -0.78) }, 0.1, C.cuir, { pans = 3, uni = true })
		m.lisse:tube({ pulley * V(0, -drop - 0.1, -0.46), bale * V(s * 0.7, 0.74, 0.78), bale * V(s * 0.7, -0.74, 0.78) }, 0.1, C.cuir, { pans = 3, uni = true })
	end
end

-- Écusson à étoile, comme sur les granges d'autrefois. cf : son milieu, sur le mur
local function ecusson(m: any, cf: CFrame, size: number, fond: Color3, points: Color3)
	m.lisse:pave(V(size, size, 0.2), cf * CF(0, 0, -0.1), C.creme, { arete = 0.06, uni = true })
	m.lisse:pave(V(size * 0.86, size * 0.86, 0.1), cf * CF(0, 0, -0.2), fond, { uni = true })
	for i = 0, 7 do
		local at = cf * tourne(0, 0, i * 45) * CF(0, size * 0.21, -0.27)
		m.lisse:losange(V(size * 0.17, size * 0.42, 0.14), at, if i % 2 == 0 then points else C.creme, { uni = true })
	end
	m.lisse:losange(V(size * 0.16, size * 0.16, 0.24), cf * CF(0, 0, -0.32), C.rouge, { uni = true })
end

-- Porte du grenier, ouverte sur le foin. cf : au milieu du bas, sur le pignon
local function grenier(m: any, cf: CFrame, width: number, height: number, trim: Color3)
	m.lisse:pave(V(width, height, 0.12), cf * CF(0, height / 2, -0.08), C.encre, { uni = true })
	for i = 0, 2 do
		m.lisse:boule(V(width * 0.46, height * 0.5, 0.8), cf * CF((i - 1) * width * 0.26, height * 0.2, -0.16), choix({ C.paille, clair(C.paille, 0.1) }, i), "caillou", { graine = i + 2, finesse = 0 })
	end
	for _, s in { -1, 1 } do
		Batir.poutre(m, { s * (width / 2 + 0.16), -0.1 }, { s * (width / 2 + 0.16), height + 0.2 }, 0.36, cf * CF(0, 0, -0.1), trim)
		-- Les deux battants, grands ouverts
		vantail(m, cf * CF(s * (width / 2 + 0.34), 0, -0.2) * tourne(0, s * 24, 0) * CF(s * width * 0.25, 0, 0), width / 2, height, ROUGE, trim, 1)
	end
	Batir.poutre(m, { -width / 2 - 0.3, height + 0.12 }, { width / 2 + 0.3, height + 0.12 }, 0.4, cf * CF(0, 0, -0.1), trim)
	Batir.poutre(m, { -width / 2 - 0.3, -0.12 }, { width / 2 + 0.3, -0.12 }, 0.32, cf * CF(0, 0, -0.2), trim, 0.6)
end

-- Murs d'une nef ouverte devant : soubassement, planches, poteaux, linteau, fond sombre derrière le rayonnage
local function nef(m: any, o: any)
	local w, d, top, stone = o.w, o.d, o.top, o.stone
	local at = CF(o.x or 0, 0, AVANT + d / 2)
	local faces = Batir.faces(w, d, at)
	m.pierre:pave(V(w + 0.6, 0.4, d + 0.6), at * CF(0, 0.2, 0), clair(C.pierre, 0.06), { arete = 0.1, uni = true })
	for i = 2, 4 do
		local cf, wide = faces[i][1] :: CFrame, faces[i][2] :: number
		local n = math.round(wide / 2.1)
		for k = 0, n - 1 do
			local tall = stone - (k * 5 % 3) * 0.05
			m.pierre:carreau(V(wide / n - 0.06, tall, 0.5), cf * CF(-wide / 2 + (k + 0.5) * wide / n, tall / 2, 0.06 - (k % 2) * 0.05), choix({ C.pierre, clair(C.pierre, 0.14), sombre(C.pierre, 0.08) }, k * 2 + i), { arete = 0.12, force = 0.6 })
		end
		Batir.planches(m.mur, wide, top - stone, cf * CF(0, stone, 0), o.color, { large = 1.3, sombre = sombre(o.color, 0.1), fond = true, force = 0.4 })
		for _, y in o.lisses do
			Batir.poutre(m, { -wide / 2, y }, { wide / 2, y }, 0.46, cf * CF(0, 0, -0.06), o.trim)
		end
	end
	Batir.angles(m, w, d, top - 0.6, at, o.trim, 0.9)
	-- Trumeaux de part et d'autre de l'ouverture, et linteau
	local front = faces[1]
	local jamb = (w - o.ouverture) / 2
	for _, s in { -1, 1 } do
		Batir.planches(m.mur, jamb, top, sur(front, s * (w / 2 - jamb / 2), 0), o.color, { large = 1.2, sombre = sombre(o.color, 0.1), fond = true, force = 0.4 })
		m.bois:pave(V(0.6, o.haut + 0.3, 0.7), sur(front, s * (o.ouverture / 2 + 0.2), o.haut / 2), o.trim, { axe = 2, arete = 0.1, uni = true })
	end
	Batir.planches(m.mur, o.ouverture + 0.6, top - o.haut, sur(front, 0, o.haut), o.color, { large = 1.2, sombre = sombre(o.color, 0.1), fond = true, force = 0.2 })
	Batir.poutre(m, { -w / 2, o.haut + 0.1 }, { w / 2, o.haut + 0.1 }, 0.5, front[1], o.trim, 0.5)
	-- Le fond : une cloison sombre, puis le rayonnage devant
	m.lisse:pave(V(w - 0.8, top - 0.6, 0.2), at * CF(0, top / 2, -d / 2 + 7.4), sombre(o.color, 0.62), { uni = true })
	m.lisse:pave(V(w - 0.8, 0.2, 7.2), at * CF(0, top - 0.3, -d / 2 + 3.8), sombre(C.bois, 0.45), { uni = true })
	Batir.tympans(m, d, w, top, o.toit, at * TOUR, sombre(o.color, 0.45))
	return at, faces
end

-- Plancher de l'entrée, en travers. cf : au milieu, sur la dalle
local function plancher(m: any, cf: CFrame, width: number, depth: number)
	local n = math.round(depth / 1.15)
	for i = 0, n - 1 do
		m.lisse:pave(V(width, 0.14, depth / n - 0.08), cf * CF(0, 0.07, -depth / 2 + (i + 0.5) * depth / n), choix({ C.bois, clair(C.bois, 0.1), C.boisClair }, i * 2), { uni = true })
	end
end

----------------------------------------------------------------------------------------------------
-- Les trois granges

local corps: { (any) -> () } = {}

-- Petite grange rouge, au bois un peu passé
corps[1] = function(m)
	local w, d, top = 22, 16, 9.8
	local paint = ROUGE:Lerp(C.vieuxBois, 0.22)
	local roof = { { 0, 6.8 }, { 5.8, 4.7 }, { w / 2 + 1, -0.4 } }
	local at, faces = nef(m, { w = w, d = d, top = top, toit = roof, stone = 1.2, color = paint, trim = C.boisClair, ouverture = 13.4, haut = 7.6, lisses = { 1.5, 5.6 } })
	plancher(m, at * CF(0, 0.4, -d / 2 + 2.6), w - 1.4, 4.6)
	rayonnage(m, CF(0, 0.4, AVANT + 5.4), w - 3, 2, 3, 3)
	local ridge = Batir.comble(m, d, w, top, roof, at * TOUR, C.toit, { rives = C.boisClair, pignon = { m.mur, paint }, planche = 1.3, rangs = 3, large = 1.7, debord = 1.2 })
	local front = faces[1]
	coulisse(m, front[1], 13.4, 7.6, 4, C.boisClair, C.bois)
	grenier(m, sur(front, 0, top + 0.5), 2.8, 2.9, C.boisClair)
	palan(m, sur(front, 0, ridge - 1.3), 2.9, 2.9)
	-- Fer à cheval, lanterne, rapiéçage
	m.lisse:tour({ { 0.62, -0.08 }, { 0.62, 0.08 }, { 0.4, 0.08 }, { 0.4, -0.08 } }, sur(front, 0, top - 0.9) * CF(0, 0, -0.32) * DEVANT * tourne(0, 120, 0), C.fer, { pans = 9, de = 0, a = 300, boucle = true, uni = true })
	Batir.lanterne(m, sur(front, 7.8, 8.7) * CF(0, 0, -0.5), 1)
	for i, plank in { { -4.2, 3.4, 3.4, 6 }, { 3, 4.2, 3, -7 } } do
		m.bois:carreau(V(plank[3], 0.8, 0.2), sur(faces[2], plank[1], plank[2]) * CF(0, 0, -0.2) * tourne(0, 0, plank[4]), choix({ C.boisClair, C.bois }, i), { arete = 0.06, uni = true })
	end
	for _, x in { -3.6, 3.6 } do
		Batir.fenetre(m, sur(faces[4], x, 3.6), 1.9, 1.9, { cadre = C.boisClair })
	end
	Batir.fenetre(m, sur(faces[3], 0, top + 2.2), 2, 2, { cadre = C.boisClair })
	Batir.lierre(m, { { 6.4, 1.4, 1.5 }, { 6.8, 2.8, 1.7 }, { 6, 4.2, 1.4 } }, faces[4][1])
end

-- Grande grange à toit brisé : boiseries crème, lanterneau et girouette
corps[2] = function(m)
	local w, d, top = 27, 20, 12
	local roof = { { 0, 8.6 }, { 7.2, 6 }, { w / 2 + 1.1, -0.45 } }
	local at, faces = nef(m, { w = w, d = d, top = top, toit = roof, stone = 1.7, color = ROUGE, trim = C.creme, ouverture = 15.4, haut = 9.2, lisses = { 2, 7, 11.6 } })
	plancher(m, at * CF(0, 0.4, -d / 2 + 2.6), w - 1.4, 4.6)
	rayonnage(m, CF(0, 0.4, AVANT + 5.4), w - 3, 3, 2.95, 5)
	local ridge = Batir.comble(m, d, w, top, roof, at * TOUR, C.toitClair, { pignon = { m.mur, ROUGE }, planche = 1.3, rangs = 4, large = 1.8, debord = 1.4, rive = 0.75 })
	local front = faces[1]
	coulisse(m, front[1], 15.4, 9.2, 5.1, ROUGE, C.creme)
	grenier(m, sur(front, 0, top + 0.5), 3.4, 3.4, C.creme)
	palan(m, sur(front, 0, ridge - 1.5), 3.2, 2.9)
	for _, s in { -1, 1 } do
		ecusson(m, sur(front, s * 7.4, top + 1.7) * CF(0, 0, -0.1), 2.5, if s < 0 then C.bleu else C.turquoise, C.jaune)
		Batir.lanterne(m, sur(front, s * 11.4, 9.9) * CF(0, 0, -0.75), 1.1)
	end
	-- Poutres du pignon
	Batir.poutre(m, { -w / 2 + 0.6, top + 0.2 }, { w / 2 - 0.6, top + 0.2 }, 0.5, front[1], C.creme, 0.46)
	Annexes.lanterneau(m, at * CF(0, ridge - 0.4, 1), 3, C.creme, C.toitClair, 1.25)
	for _, i in { 2, 4 } do
		for _, x in { -5.4, 0, 5.4 } do
			Batir.fenetre(m, sur(faces[i], x, 4.6), 2, 2.4, {})
		end
		for _, s in { -1, 1 } do
			Batir.poutre(m, { s * 9.4, 7.3 }, { s * 6, 11.3 }, 0.4, faces[i][1], C.creme)
		end
	end
	Batir.fenetre(m, sur(faces[3], 0, top + 2.6), 2.4, 2.6, {})
	vantail(m, sur(faces[3], 0, 0.4) * CF(0, 0, -0.2), 6, 7, ROUGE, C.creme, 2)
end

-- Grange à trois nefs : la grande au milieu, éclairée par ses fenêtres hautes, et deux bas-côtés
corps[3] = function(m)
	local w, d, top, aile = 21, 24, 16.5, 8.4
	local blue, trim = C.bleu, C.creme
	local roof = { { 0, 7.6 }, { 5.8, 5.4 }, { w / 2 + 1.1, -0.45 } }
	local at, faces = nef(m, { w = w, d = d, top = top, toit = roof, stone = 2, color = ROUGE, trim = trim, ouverture = 14, haut = 10.4, lisses = { 13, 16.1 } })
	plancher(m, at * CF(0, 0.4, -d / 2 + 2.6), w - 1.4, 4.6)
	rayonnage(m, CF(0, 0.4, AVANT + 5.4), w - 2.4, 3, 3.25, 0)
	local ridge = Batir.comble(m, d, w, top, roof, at * TOUR, blue, { pignon = { m.mur, ROUGE }, planche = 1.3, rangs = 4, large = 1.8, debord = 1.4, rive = 0.8 })
	local front = faces[1]
	coulisse(m, front[1], 14, 10.4, 3.2, ROUGE, trim)
	-- Balcon de déchargement, porte du grenier et palan
	grenier(m, sur(front, 0, top - 2.8), 3.6, 3.6, trim)
	palan(m, sur(front, 0, top + 1.9), 3.4, 1.6)
	for _, s in { -1, 1 } do
		Batir.lanterne(m, sur(front, s * 8.6, 11.8) * CF(0, 0, -0.75), 1.15)
		ecusson(m, sur(front, s * 6.6, top - 1.6) * CF(0, 0, -0.1), 2.7, if s < 0 then C.bleu else C.turquoise, C.jaune)
	end
	for _, z in { -6.4, 6.4 } do
		Annexes.lanterneau(m, at * CF(0, ridge - 0.4, z), 2.8, trim, blue, if z < 0 then 0 else 1.25)
	end
	-- Fenêtres hautes de la nef
	for _, i in { 2, 4 } do
		for k = -2, 2 do
			Batir.fenetre(m, sur(faces[i], k * 4.4, 14.6), 2.2, 1.8, { carreaux = { 3, 2 }, appui = false })
		end
	end
	Batir.fenetre(m, sur(faces[3], 0, top + 2), 2.8, 3, { cintre = true })
	-- Bas-côtés : à gauche le foin, à droite l'atelier fermé
	local low, high, deep = 8.6, 12.6, d - 2
	for _, s in { -1, 1 } do
		local x0, x1 = w / 2, w / 2 + aile
		local mid = at * CF(s * (x0 + x1) / 2, 0, 0.6)
		local walls = Batir.faces(aile, deep, mid)
		local outer = if s > 0 then walls[2] else walls[4]
		m.pierre:pave(V(aile + 0.6, 0.4, deep + 0.6), mid * CF(0, 0.2, 0), clair(C.pierre, 0.06), { arete = 0.1, uni = true })
		local n = 11
		for k = 0, n - 1 do
			m.pierre:carreau(V(deep / n - 0.06, 1.9 - (k % 3) * 0.05, 0.5), sur(outer, -deep / 2 + (k + 0.5) * deep / n, 0.95) * CF(0, 0, 0.06 - (k % 2) * 0.05), choix({ C.pierre, clair(C.pierre, 0.14), sombre(C.pierre, 0.08) }, k * 2), { arete = 0.12, force = 0.6 })
		end
		Batir.planches(m.mur, deep, low - 1.9, outer[1] * CF(0, 1.9, 0), ROUGE, { large = 1.3, sombre = sombre(ROUGE, 0.1), fond = true, force = 0.4 })
		Batir.poutre(m, { -deep / 2, low - 0.3 }, { deep / 2, low - 0.3 }, 0.46, outer[1], trim)
		for k = -2, 2 do
			Batir.fenetre(m, sur(outer, k * 4.2, 5.4), 2, 2.4, { fleurs = if k % 2 == 0 then 3 + k else nil })
		end
		-- Le devant et le derrière suivent la pente du toit
		for _, i in { 1, 3 } do
			local face = walls[i]
			local way = if i == 1 then s else -s
			local function up(x: number): number
				return (low + high) / 2 - way * x * (high - low) / aile
			end
			if i == 1 and s < 0 then
				-- Ouvert : le foin rentré pour l'hiver
				Batir.poutre(m, { -aile / 2, low + 0.2 }, { aile / 2, low + 0.2 }, 0.5, face[1], trim, 0.5)
				Batir.planches(m.mur, aile, 0, face[1] * CF(0, low, 0), ROUGE, { large = 1.2, sombre = sombre(ROUGE, 0.1), haut = function(x: number): number
					return up(x) - low
				end, force = 0.2 })
				local side = aile / 2 - 0.2
				m.lisse:contour({ P(-side, 0), P(side, 0), P(side, up(side) - 0.3), P(-side, up(-side) - 0.3) }, 0.2, mid * CF(0, 0, -deep / 2 + 5), sombre(ROUGE, 0.62), { uni = true })
				for row = 0, 3 do
					for k = 0, if row % 2 == 0 then 2 else 1 do
						botte(m, mid * CF((k - (if row % 2 == 0 then 1 else 0.5)) * 2.45, 0.4 + row * 1.62, -deep / 2 + 2.6 + (row % 2) * 0.3) * tourne(0, (k * 5 + row * 3) % 7 - 3, 0), V(2.35, 1.6, 2.6))
					end
				end
			else
				Batir.planches(m.mur, aile, 0, face[1], ROUGE, { large = 1.2, sombre = sombre(ROUGE, 0.1), haut = up, force = 0.35 })
				vantail(m, sur(face, 0, 0.3) * CF(0, 0, -0.2), 4.8, 6.6, blue, trim, 2)
				Batir.poutre(m, { -aile / 2, low + 0.2 }, { aile / 2, low + 0.2 }, 0.5, face[1], trim, 0.5)
			end
			m.bois:pave(V(0.8, low, 0.8), sur(face, s * (if i == 1 then 1 else -1) * (aile / 2 - 0.1), low / 2), trim, { axe = 2, arete = 0.1, force = 0.4 })
		end
		-- Son toit, en pente depuis la nef
		local run, drop = aile + 1.1, (high - low) * (aile + 1.1) / aile
		local length = math.sqrt(run * run + drop * drop)
		local pane = mid * CF(s * (-aile / 2 + run / 2), high - drop / 2 + 0.1, 0) * tourne(0, -s * 90, 0) * CFrame.Angles(-math.atan2(drop, run), 0, 0)
		Batir.pan(m.toit, pane, length, deep / 2 + 1, blue, { rangs = 5, large = 1.8, graine = s })
		for _, k in { -1, 1 } do
			m.bois:pave(V(0.34, 0.75, length + 0.2), pane * CF(k * (deep / 2 + 1.1), 0.06, 0), trim, { uni = true })
		end
	end
	vantail(m, sur(faces[3], 0, 0.4) * CF(0, 0, -0.2), 7, 8, blue, trim, 2)
end

-- Largeur, hauteur et profondeur des murs, pour arrêter le joueur : la nef derrière l'entrée, puis les côtés
local MASSES = {
	{ w = 22, top = 10, d = 16 },
	{ w = 27, top = 12, d = 20 },
	{ w = 21, top = 16, d = 24, aile = 8.4 },
}

----------------------------------------------------------------------------------------------------
-- Ce que chaque rang ajoute

-- Appentis à foin, contre le mur droit
local function appentis(m: any)
	local w, d, low, high = 7, 12, 5.6, 8.4
	m.lisse:pave(V(w, 0.3, d), CF(w / 2, 0.15, 0), clair(C.pierre, 0.06), { arete = 0.08, uni = true })
	for _, z in { -d / 2 + 0.4, 0, d / 2 - 0.4 } do
		m.lisse:pave(V(0.55, low, 0.55), CF(w - 0.5, low / 2, z), C.boisSombre, { axe = 2, arete = 0.08, force = 0.4 })
		m.lisse:pave(V(0.95, 0.6, 0.95), CF(w - 0.5, 0.3, z), C.pierre, { arete = 0.1 })
		m.lisse:tube({ V(w - 0.6, low - 1.8, z), V(w - 2.4, low + 0.5, z) }, 0.32, C.boisSombre, { pans = 4, uni = true })
		m.lisse:tube({ V(w - 0.4, low - 0.1, z), V(0.1, high - 0.2, z) }, 0.42, C.boisSombre, { pans = 4, uni = true })
	end
	m.lisse:pave(V(0.5, 0.5, d + 0.4), CF(w - 0.5, low, 0), C.boisSombre, { axe = 3, arete = 0.08, uni = true })
	local run, drop = w + 0.8, (high - low) * (w + 0.8) / w
	local length = math.sqrt(run * run + drop * drop)
	local pane = CF(run / 2, high - drop / 2 + 0.25, 0) * tourne(0, -90, 0) * CFrame.Angles(-math.atan2(drop, run), 0, 0)
	Batir.pan(m.lisse, pane, length, d / 2 + 0.8, C.toitClair, { rangs = 4, large = 1.7, graine = 2 })
	for _, k in { -1, 1 } do
		m.lisse:pave(V(0.3, 0.6, length + 0.1), pane * CF(k * (d / 2 + 0.9), 0.05, 0), C.creme, { uni = true })
	end
	-- Foin en bottes, fourche plantée dedans
	for row = 0, 2 do
		for k = 0, 3 - row do
			botte(m, CF(2.4, 0.3 + row * 1.55, -d / 2 + 2 + (k + row / 2) * 2.7) * tourne(0, 90 + (k * 7 + row * 5) % 9 - 4, 0), V(2.6, 1.5, 3.4))
		end
	end
	local fork = CF(2.6, 5.1, -1.2) * tourne(24, 0, 16)
	m.lisse:tube({ fork * V(0, -0.4, 0), fork * V(0, 3.4, 0) }, 0.2, C.boisClair, { pans = 5, uni = true })
	m.lisse:pave(V(0.9, 0.14, 0.14), fork * CF(0, -0.4, 0), C.fer, { uni = true })
	-- Une roue de chariot appuyée au poteau
	local wheel = CF(w - 0.15, 1.75, -d / 2 + 2.4) * tourne(0, 0, 80)
	m.lisse:anneau(1.6, 0.28, wheel, C.bois, 12, 4, { uni = true })
	m.lisse:cylindre(0.5, 0.6, wheel, C.fer, 7, { uni = true })
	for i = 0, 3 do
		m.lisse:pave(V(3.1, 0.16, 0.2), wheel * tourne(0, i * 45, 0), C.boisClair, { uni = true })
	end
end

-- Grand silo de la grange : douves crème cerclées, dôme rouge à damier, échelle et goulotte
local function silo(m: any)
	local r, high = 3.9, 21
	m.lisse:tour({ { r + 0.8, 0 }, { r + 0.7, 0.8 }, { r + 0.35, 0.9 }, { 0, 0.9 } }, CFrame.identity, C.pierre, { pans = 14 })
	local tint = C.creme:Lerp(C.acier, 0.18)
	m.lisse:tour({ { r, 0.8 }, { r, high } }, CFrame.identity, tint, { pans = 14, ouvert = true, force = 0.4 })
	for i = 0, 7 do
		m.lisse:anneau(r + 0.03, 0.26, CF(0, 2 + i * 2.35, 0), if i == 7 then C.jaune else C.fer:Lerp(C.acier, 0.4), 14, 4, { uni = true })
	end
	-- Damier sous le dôme
	local side = 2 * r * math.sin(math.pi / 14)
	for i = 0, 13 do
		local face = tourne(0, i * 360 / 14, 0) * CF(0, 0, -r * math.cos(math.pi / 14) - 0.04)
		for k = 0, 1 do
			m.lisse:pave(V(side * 0.5, 0.75, 0.1), face * CF((k - 0.5) * side * 0.5, high - 0.5 - ((k + i) % 2) * 0.75, 0), C.rouge, { uni = true })
		end
	end
	m.lisse:tour({
		{ r + 0.4, high - 0.1, C.rougeSombre },
		{ r + 0.4, high + 0.25, C.rouge },
		{ r * 0.94, high + 1.6, clair(C.rouge, 0.1) },
		{ r * 0.72, high + 2.8, C.rouge },
		{ r * 0.38, high + 3.6, clair(C.rouge, 0.1) },
		{ 0.5, high + 3.9, C.creme },
		{ 0.5, high + 4.5, C.creme },
		{ 0.8, high + 4.6, C.creme },
		{ 0, high + 5.2 },
	}, CFrame.identity, C.rouge, { pans = 14, uni = true, ouvert = true })
	m.lisse:tour({ { r + 0.4, 0 }, { 0, 0.02 } }, CF(0, high - 0.12, 0) * tourne(180, 0, 0), sombre(C.rouge, 0.4), { pans = 14, uni = true, ouvert = true })
	-- Goulotte couverte, trappes et échelle, tournées vers la cour
	for i = 0, 4 do
		m.lisse:pave(V(1.5, 1.1, 0.24), CF(0, 4 + i * 3.4, -r - 0.02), C.boisClair, { arete = 0.08, uni = true })
		m.lisse:pave(V(1.7, 0.2, 0.34), CF(0, 4 + i * 3.4, -r - 0.05), C.fer, { uni = true })
	end
	Annexes.crinoline(m.lisse, V(-r - 0.45, 0.6, 0), high + 0.6, V(-1, 0, 0), C.fer)
	Batir.porte(m, CF(0, 0.2, -r + 0.05), 2, 2.9, { bois = C.bois, cadre = C.boisClair })
	-- Tuyau de remplissage, du pied au sommet
	m.lisse:tube({ V(2.6, 0.8, -r - 1.3), V(3, 3, -3.4), V(3, high + 2.4, -3.4), V(0.5, high + 4.6, -0.4) }, 0.7, C.acier, { rayon = 1.6, segments = 3, pans = 7, uni = true })
	m.lisse:pave(V(1.7, 1.2, 1.5), CF(2.6, 0.9, -r - 1.5), C.jaune, { arete = 0.1, haut = { 1.35, 1.35 }, uni = true })
	for _, y in { 6, 12, 18 } do
		m.lisse:pave(V(0.95, 0.24, 1.1), CF(2.85, y, -3.2) * tourne(0, -41, 0), C.fer, { uni = true })
	end
end

-- Couronnement de la plus grande grange : horloge dorée, crête du faîte, oriflammes
local function couronne(m: any)
	local face = CF(0, 21.1, AVANT - 0.3)
	m.lisse:cylindre(0.5, 4, face * CF(0, 0, -0.2) * DEVANT, C.jaune, 16, { uni = true })
	m.lisse:cylindre(0.56, 3.3, face * CF(0, 0, -0.22) * DEVANT, C.creme, 16, { uni = true })
	for i = 0, 11 do
		m.lisse:pave(V(0.14, if i % 3 == 0 then 0.44 else 0.24, 0.08), face * CF(0, 0, -0.52) * tourne(0, 0, i * 30) * CF(0, 1.3, 0), C.encre, { uni = true })
	end
	m.lisse:pave(V(0.2, 1.2, 0.1), face * CF(0, 0, -0.56) * tourne(0, 0, 58) * CF(0, 0.45, 0), C.encre, { uni = true })
	m.lisse:pave(V(0.28, 0.85, 0.1), face * CF(0, 0, -0.6) * tourne(0, 0, -62) * CF(0, 0.32, 0), C.encre, { uni = true })
	m.lisse:cylindre(0.7, 0.4, face * CF(0, 0, -0.3) * DEVANT, C.jaune, 7, { uni = true })
	for i = 0, 11 do
		local z = AVANT - 0.6 + i * 2.3
		if math.abs(z - 5) > 7.6 or math.abs(z - 5) < 4.4 then
			m.lisse:losange(V(0.55, 1.2, 0.55), CF(0, 24.05, z), C.jaune, { uni = true })
		end
	end
	-- Mâts et oriflammes aux deux coins de la façade
	for _, s in { -1, 1 } do
		local mast = CF(s * 10.6, 0, AVANT - 0.9)
		m.lisse:cylindre(7, 0.3, mast * CF(0, 19.4, 0), C.bois, 6, { uni = true })
		m.lisse:boule(V(0.8, 0.8, 0.8), mast * CF(0, 23.1, 0), C.jaune, "boule", { finesse = 0 })
		m.lisse:contour({ P(0, 0), P(3.4, -0.4), P(2.6, -1.1), P(3.4, -1.9), P(0, -2) }, 0.12, mast * CF(0, 22.4, 0) * tourne(0, if s > 0 then 0 else 180, 0), if s > 0 then C.jaune else C.turquoise, { uni = true })
	end
	Batir.fanions({ lisse = m.lisse, bois = m.lisse, toit = m.lisse }, V(-10, 13.2, AVANT - 1.2), V(10, 13.2, AVANT - 1.2), 1.4, { C.jaune, C.bleu, C.creme, C.turquoise }, 13)
end

-- Diable d'un transporteur, appuyé en arrière vers +Z : sa bavette au sol, une caisse dessus
local function diable(m: any)
	local back = CF(0, 0.45, 0) * tourne(14, 0, 0)
	m.lisse:pave(V(1.3, 0.1, 1.05), back * CF(0, -0.3, -0.5), C.fer, { uni = true })
	for i = 0, 3 do
		m.lisse:tube({ back * V(-0.5, 0.25 + i * 1.05, 0), back * V(0.5, 0.25 + i * 1.05, 0) }, 0.13, C.rouge, { pans = 4, uni = true, ouvert = true })
	end
	Annexes.caisse(m, back * CF(0, -0.2, -0.62), V(1.3, 1.15, 1), C.boisClair, nil)
	for _, s in { -1, 1 } do
		m.lisse:tube({ back * V(s * 0.5, -0.3, 0), back * V(s * 0.5, 3.5, 0), back * V(s * 0.5, 3.9, 0.45) }, 0.18, C.rouge, { pans = 5, uni = true })
		m.lisse:tube({ back * V(s * 0.5, 3.75, 0.28), back * V(s * 0.5, 4.02, 0.6) }, 0.26, C.encre, { pans = 5, uni = true })
		m.lisse:cylindre(0.24, 0.9, CF(s * 0.72, 0.45, 0.15) * COUCHE, C.encre, 10, { uni = true })
		m.lisse:cylindre(0.28, 0.4, CF(s * 0.72, 0.45, 0.15) * COUCHE, C.jaune, 7, { uni = true })
	end
end

-- Charrette à bras des transporteurs : ridelles, roues à rayons, deux caisses et un sac
local function charrette(m: any)
	for i = -2, 2 do
		m.lisse:pave(V(0.62, 0.18, 4.4), CF(i * 0.64, 1.5, 0), choix(BOIS, i + 2), { uni = true })
	end
	for _, s in { -1, 1 } do
		for k = 0, 1 do
			m.lisse:pave(V(0.16, 0.42, 4.6), CF(s * 1.62, 1.85 + k * 0.56, 0), C.turquoise, { arete = 0.05, uni = true })
		end
		for k = -1, 1 do
			m.lisse:pave(V(0.24, 1.4, 0.3), CF(s * 1.7, 2.05, k * 1.95), C.boisSombre, { uni = true })
		end
		local wheel = CF(s * 2.05, 1.25, 0.3) * COUCHE
		m.lisse:anneau(1.15, 0.24, wheel, C.fer, 12, 4, { uni = true })
		m.lisse:cylindre(0.46, 0.5, wheel, C.jaune, 7, { uni = true })
		for i = 0, 2 do
			m.lisse:pave(V(2.2, 0.14, 0.2), wheel * tourne(0, i * 60, 0), C.rouge, { uni = true })
		end
		-- Brancards et béquille
		m.lisse:tube({ V(s * 1.1, 1.4, -2), V(s * 1.1, 1.5, -3.4), V(s * 1.05, 2.1, -4.6) }, 0.22, C.boisSombre, { pans = 5, uni = true })
		m.lisse:pave(V(0.22, 1.4, 0.22), CF(s * 1.1, 0.7, -2.2), C.boisSombre, { uni = true })
		m.lisse:pave(V(3.3, 0.42, 0.16), CF(0, 1.9, s * 2.25), C.turquoise, { arete = 0.05, uni = true })
	end
	m.lisse:cylindre(4.2, 0.24, CF(0, 1.25, 0.3) * COUCHE, C.fer, 6, { uni = true })
	Annexes.caisse(m, CF(-0.4, 1.6, 0.8) * tourne(0, 6, 0), V(2, 1.5, 1.9), C.boisClair, BLE)
	Annexes.caisse(m, CF(0.3, 1.6, -1.2) * tourne(0, -9, 0), V(1.9, 1.3, 1.5), C.bois, C.creme)
end

----------------------------------------------------------------------------------------------------

local function eclairer(parts: { [string]: BasePart })
	if parts.verre then
		parts.verre:AddTag("Fenetre")
	end
	if parts.lumiere then
		parts.lumiere:AddTag("Lampe")
	end
end

-- Morceaux repris par l'étable
Grange.vantail, Grange.botte, Grange.palan = vantail, botte, palan

-- owned : achats du joueur ; les diables ne sont là qu'une fois les transporteurs engagés
function Grange.build(model: Instance, base: CFrame, ranks: { [string]: number }, owned: { [string]: any })
	local capacity = math.ceil((ranks.capacity or 0) / 2) -- elle change un rang sur deux ; ses étagères, à chaque rang
	local look = capacity // 2 + 1
	eclairer(Bloc.moule(model, "grange:" .. look, base, corps[look], { fondre = FONDRE }))
	local mass = MASSES[look]
	local inside = mass.d - 4
	Bloc.mur(model, V(mass.w, mass.top, inside), base * CF(0, mass.top / 2, AVANT + 4 + inside / 2), Enum.Material.Wood)
	Bloc.mur(model, V(mass.w + 0.6, 0.55, 4.4), base * CF(0, 0.27, AVANT + 1.9), Enum.Material.Wood)
	for _, s in { -1, 1 } do
		Bloc.mur(model, V(0.8, mass.top, 4), base * CF(s * mass.w / 2, mass.top / 2, AVANT + 2), Enum.Material.Wood)
		if mass.aile then
			Bloc.mur(model, V(mass.aile, 9, mass.d - 1), base * CF(s * (mass.w + mass.aile) / 2, 4.5, AVANT + mass.d / 2 + 0.6), Enum.Material.Wood)
		end
	end

	-- L'appentis à foin, jusqu'à ce que les bas-côtés le remplacent
	if capacity >= 1 and look < 3 then
		local at = base * CF(mass.w / 2 + 0.1, 0, AVANT + mass.d / 2 + 0.6)
		Bloc.moule(model, "grange:appentis", at, appentis, { fondre = TOUT })
		Bloc.mur(model, V(7, 8, 12), at * CF(3.5, 4, 0), Enum.Material.Wood)
	end
	if capacity >= 3 then
		local x = -mass.w / 2 - (mass.aile or 0) - 5.6
		for i = 0, if capacity >= 5 then 1 else 0 do
			local at = base * CF(x, 0, 0.5 + i * 9.6)
			Bloc.moule(model, "grange:silo", at, silo, { fondre = TOUT, echelle = 1 + i * 0.14 })
			Bloc.mur(model, V(8.4, 22, 8.4), at * CF(0, 11, 0), Enum.Material.Wood)
		end
	end
	if capacity >= 5 then
		Bloc.moule(model, "grange:couronne", base, couronne, { fondre = TOUT })
	end

	local right = mass.w / 2 + (mass.aile or 0)
	if owned.porter then
		for i = 0, ranks.porters or 0 do
			local at = base * CF(right - 1.4 - i * 2.2, 0, AVANT - 1.9) * tourne(0, 5 - i * 5, 0)
			Bloc.moule(model, "grange:diable", at, diable, { fondre = TOUT })
		end
	end
	if (ranks.cart or 0) > 0 then
		local at = base * CF(right + 3.4, 0, AVANT - 0.4) * tourne(0, -22, 0)
		Bloc.moule(model, "grange:charrette", at, charrette, { fondre = TOUT })
		Bloc.mur(model, V(4.4, 3.4, 5), at * CF(0, 1.7, 0), Enum.Material.Wood)
	end
	Annexes.honneur(model, base * CF(-right - 2.2, 0, AVANT - 3.2) * tourne(0, -14, 0), ranks.speed or 0)
end

return Grange
