-- Le moulin à farine, une tour à huit pans sous quatre allures selon la part des améliorations achetées : tour de bois, tour
-- crépie à galerie, tour de pierre, puis grand moulin de brique à deux galeries. Contre elle, l'atelier des meules, ouvert :
-- on y voit la meule tourner et la farine couler. Les ailes s'allongent et accélèrent avec la vitesse.
-- base : au sol, au centre du bâtiment, façade vers -Z.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Palette = require(ReplicatedStorage.Shared.Palette)
local Annexes = require(script.Parent.Annexes)
local Batir = require(script.Parent.Batir)
local Bloc = require(script.Parent.Bloc)
local Roues = require(script.Parent.Roues)

local Moulin = {}

local C = Palette.couleurs
local V, CF = Vector3.new, CFrame.new
local clair, sombre = Palette.clair, Palette.sombre
local tourne = Roues.tourne
local DEVANT = Roues.DEVANT
local nuance = Batir.nuance
local BLANC = Batir.BLANC

local FARINE = clair(C.creme, 0.45)
local FONDRE = { "pierre", "metal", "terre", "toit", "mur" }
local TOUT = { "bois", "pierre", "metal", "terre", "mur" }
local AXE = CF(-3, 0, 4) -- le milieu de la tour

local function choix<T>(list: { T }, i: number): T
	return list[i % #list + 1]
end

----------------------------------------------------------------------------------------------------
-- La tour à huit pans

type Tour = {
	haut: number,
	large: (number) -> number, -- largeur d'un pan à cette hauteur
	sur: (number, number, number?) -> CFrame, -- point d'un pan : pan (0 devant), hauteur, écart au milieu
	coin: (number, number) -> CFrame, -- arête entre ce pan et le suivant
	rayon: (number) -> number,
}

-- r0, r1 : rayons en bas et en haut
local function tour(r0: number, r1: number, height: number): Tour
	local flat = math.cos(math.pi / 8)
	local lean = math.atan2((r0 - r1) * flat, height)
	local function rayon(y: number): number
		return r0 + (r1 - r0) * y / height
	end
	return {
		haut = height,
		rayon = rayon,
		large = function(y: number): number
			return 2 * rayon(y) * math.sin(math.pi / 8)
		end,
		sur = function(i: number, y: number, x: number?): CFrame
			return AXE * tourne(0, i * 45, 0) * CF(0, 0, -r0 * flat) * CFrame.Angles(lean, 0, 0) * CF(x or 0, y / math.cos(lean), 0)
		end,
		coin = function(i: number, y: number): CFrame
			return AXE * tourne(0, i * 45 + 22.5, 0) * CF(0, y, -rayon(y))
		end,
	}
end

-- Poteaux d'arête, du bas (y0) au haut de la tour
local function aretes(couche: any, t: Tour, y0: number, thick: number, color: Color3)
	for i = 0, 7 do
		couche:tube({ t.coin(i, y0).Position, t.coin(i, t.haut).Position }, thick, color, { pans = 4, uni = true, ouvert = true })
	end
end

-- Ceinture à cette hauteur
local function ceinture(couche: any, t: Tour, y: number, tall: number, out: number, color: Color3)
	local r = t.rayon(y)
	couche:tour({ { r - 0.2, y - tall / 2 }, { r + out, y - tall / 2 }, { r + out, y + tall / 2 }, { r - 0.2, y + tall / 2 } }, AXE, color, { pans = 8, uni = true, ouvert = true })
end

-- Chaînes d'angle en pierres alternées
local function chaines(m: any, t: Tour, y0: number, y1: number, color: Color3)
	local n = math.round((y1 - y0) / 0.95)
	for i = 0, 7 do
		for k = 0, n - 1 do
			local y = y0 + (k + 0.5) * (y1 - y0) / n
			local long = if (k + i) % 2 == 0 then 1.5 else 0.95
			for s = 0, 1 do
				local side = i + s
				local x = (t.large(y) / 2 - long / 4) * (if s == 0 then -1 else 1)
				m.pierre:carreau(V(long / 2 + 0.1, (y1 - y0) / n - 0.05, 0.16), t.sur(side, y, x) * CF(0, 0, -0.06), nuance(color, 0.94 + ((k + i) % 3) * 0.05), { arete = 0.05, uni = true })
			end
		end
	end
end

-- Galerie de bois autour de la tour : plancher, consoles et garde-corps. rail : couleur de la lisse
local function galerie(m: any, t: Tour, y: number, reach: number, wood: Color3, rail: Color3)
	local r = t.rayon(y)
	m.bois:tour({ { r - 0.1, y - 0.36 }, { r + reach, y - 0.36 }, { r + reach + 0.12, y - 0.1 }, { r + reach, y }, { r - 0.1, y } }, AXE, wood, { pans = 8, uni = true, ouvert = true })
	-- Lames du plancher
	for i = 0, 7 do
		local side = AXE * tourne(0, i * 45, 0)
		local flat = math.cos(math.pi / 8)
		for k = 0, 2 do
			local at = (r + reach * (k + 0.5) / 3) * flat
			m.bois:pave(V(2 * at * math.tan(math.pi / 8) - 0.12, 0.08, reach / 3 * flat - 0.06), side * CF(0, y + 0.03, -at), nuance(wood, 0.94 + ((i + k) % 3) * 0.06), { uni = true })
		end
		local corner = AXE * tourne(0, i * 45 + 22.5, 0)
		-- Console sous chaque arête
		m.bois:tube({ corner * V(0, y - 2.4, -t.rayon(y - 2.4) + 0.1), corner * V(0, y - 0.4, -(r + reach * 0.86)) }, 0.36, sombre(wood, 0.25), { pans = 4, uni = true, ouvert = true })
		local post = corner * CF(0, y, -(r + reach - 0.16))
		m.bois:pave(V(0.34, 1.75, 0.34), post * CF(0, 0.88, 0), rail, { uni = true })
		m.lisse:boule(V(0.42, 0.42, 0.42), post * CF(0, 1.85, 0), rail, "boule", { finesse = 0 })
		local nextPost = AXE * tourne(0, i * 45 + 67.5, 0) * CF(0, y, -(r + reach - 0.16))
		Batir.gardeCorps(m, post.Position, nextPost.Position, 1.5, rail)
	end
end

-- Coiffe : toit pointu à pans, et devant la lucarne d'où sort l'arbre des ailes. Renvoie la hauteur de l'arbre
local function coiffe(m: any, t: Tour, over: number, height: number, roof: Color3, wall: Color3, trim: Color3): number
	local r = t.rayon(t.haut)
	m.bois:tour({ { r + 0.1, t.haut - 0.4 }, { r + over, t.haut + 0.05 }, { r + over, t.haut + 0.3 } }, AXE, trim, { pans = 8, uni = true, ouvert = true })
	Batir.fleche(m, r + over + 0.15, height, 8, AXE * CF(0, t.haut + 0.25, 0), roof)
	local axle = t.haut + 2
	local house = AXE * CF(0, t.haut + 0.35, -r - 0.5)
	m.mur:pave(V(3, 2.6, 4), house * CF(0, 1.3, 2), wall, { force = 0.3 })
	Batir.comble(m, 4, 3, 2.6, { { 0, 1.7 }, { 2, 0 } }, house * CF(0, 0, 2) * tourne(0, 90, 0), roof, { debord = 0.4, rangs = 2, large = 1.1, rive = 0.36, rives = trim, pignon = { m.mur, wall } })
	for _, s in { -1, 1 } do
		m.bois:pave(V(0.3, 2.6, 0.3), house * CF(s * 1.42, 1.3, 0), trim, { uni = true })
	end
	m.lisse:cylindre(0.3, 1.9, house * CF(0, 1.65, -0.1) * DEVANT, C.fer, 10, { uni = true })
	m.bois:cylindre(6, 0.95, house * CF(0, 1.65, -0.7) * DEVANT, C.boisSombre, 8, { uni = true })
	return axle
end

----------------------------------------------------------------------------------------------------
-- Les quatre allures : chacune renvoie la tour et la hauteur de l'arbre des ailes

local TOURS = { tour(6, 4.3, 13), tour(6.6, 4.6, 15.6), tour(7, 4.8, 17.4), tour(7.4, 5.1, 19.6) }
local allures: { (any, Tour) -> () } = {}

-- Tour de bois à clins
allures[1] = function(m, t)
	local wood = C.boisClair
	m.pierre:tour({ { 6.8, 0 }, { 6.6, 1.1 }, { 6, 1.3 } }, AXE, C.pierre, { pans = 8 })
	m.lisse:tour({ { t.rayon(1) - 0.2, 1 }, { t.rayon(t.haut) - 0.2, t.haut } }, AXE, sombre(C.bois, 0.45), { pans = 8, ouvert = true, uni = true })
	local rows = 13
	for i = 0, 7 do
		for r = 0, rows - 1 do
			local y0 = 1.2 + r * (t.haut - 1.2) / rows
			local tint = nuance(choix({ wood, C.bois:Lerp(wood, 0.6), nuance(wood, 1.05), nuance(wood, 0.92) }, i * 5 + r * 3), 1)
			m.bois:carreau(V(t.large(y0) - 0.05, (t.haut - 1.2) / rows + 0.12, 0.24), t.sur(i, y0 + 0.48) * CF(0, 0, 0.02) * tourne(4, 0, 0), tint, { arete = 0.05, force = 0.3 })
		end
	end
	aretes(m.bois, t, 0.9, 0.62, C.boisSombre)
	for _, y in { 5, 9.4 } do
		ceinture(m.bois, t, y, 0.42, 0.28, C.boisSombre)
	end
	coiffe(m, t, 1.2, 6.6, C.toit, C.boisClair, C.boisSombre)
	Batir.porte(m, t.sur(0, 0), 2.7, 4.4, { couleur = C.toitClair, cintre = true, marche = true, saillie = 0.75, cadre = C.creme })
	Batir.fenetre(m, t.sur(0, 7.2), 1.6, 1.7, {})
	Batir.fenetre(m, t.sur(1, 7.2), 1.5, 1.6, {})
	Batir.fenetre(m, t.sur(6, 3.85) * CF(0, 0, -0.06), 1.5, 1.6, {})
	Batir.lanterne(m, t.sur(0, 4.6, 2), 0.8)
	-- Contreforts, à l'écart de l'atelier, et tas de bois
	for _, i in { 2, 4 } do
		local foot = t.coin(i, 0)
		m.bois:tube({ foot * V(0, 0.1, -2.6), t.coin(i, 4.6).Position }, 0.5, C.bois, { pans = 4, uni = true })
	end
	for i = 0, 5 do
		m.bois:tronc(2.6, 0.62, 0.58, t.sur(3, 0) * CF(-1.4 + (i % 3) * 0.66 + (i // 3) * 0.33, 0.34 + (i // 3) * 0.54, -1.2) * DEVANT, choix({ C.tronc, C.bois }, i), 6)
	end
end

-- Tour crépie, à galerie et toit rouge
allures[2] = function(m, t)
	local wall = C.creme
	m.pierre:tour({ { 7.5, 0 }, { 7.3, 1.5 }, { 6.5, 1.75 } }, AXE, C.pierre, { pans = 8 })
	m.mur:tour({ { t.rayon(1.4), 1.4 }, { t.rayon(t.haut), t.haut } }, AXE, wall, { pans = 8, ouvert = true, force = 0.45 })
	aretes(m.bois, t, 1.6, 0.6, C.boisSombre)
	for _, y in { 2, 10.8, t.haut - 0.3 } do
		ceinture(m.bois, t, y, 0.46, 0.26, C.boisSombre)
	end
	-- Écharpes en croix sous la galerie, un pan sur deux
	for _, i in { 2, 4, 6 } do
		local half = t.large(4) / 2 - 0.3
		Batir.poutre(m, { -half, 2.2 }, { half, 6.4 }, 0.36, t.sur(i, 0), C.boisSombre)
		Batir.poutre(m, { half, 2.2 }, { -half, 6.4 }, 0.36, t.sur(i, 0), C.boisSombre)
	end
	for i = 0, 7 do
		Batir.briques(m.pierre, { { (i % 2 - 0.5) * 2.4, 12.2 + (i % 3) * 0.5 }, { (0.5 - i % 2) * 1.8, 9.4 }, { (i % 2 - 0.5) * 2, 3 + (i % 3) * 0.6 } }, t.sur(i, 0), C.brique:Lerp(C.creme, 0.25), Vector2.new(0.95, 0.42))
	end
	galerie(m, t, 7.6, 1.9, C.bois, C.creme)
	coiffe(m, t, 1.25, 7.4, C.rouge, C.creme, C.creme)
	Batir.porte(m, t.sur(0, 0), 2.9, 4.7, { couleur = C.rouge, cintre = true, marche = true, vitre = true, saillie = 0.95 })
	Batir.porte(m, t.sur(4, 7.6), 1.9, 2.8, { couleur = C.rouge })
	for _, i in { 1, 3, 5, 7 } do
		Batir.fenetre(m, t.sur(i, 12.9), 1.5, 1.7, { cintre = true })
	end
	for _, i in { 1, 3, 5 } do
		Batir.fenetre(m, t.sur(i, 4.4), 1.6, 1.9, { volets = C.rouge, fleurs = i })
	end
	Batir.lanterne(m, t.sur(0, 5, 2.2), 0.95)
	Batir.lierre(m, { { -1.6, 1.8, 1.4 }, { -1.3, 3.1, 1.6 }, { -1.7, 4.5, 1.4 }, { -0.8, 5.6, 1.2 } }, t.sur(6, 0), C.jaune)
end

-- Tour de pierre à chaînes d'angle, toit bleu et gouvernail
allures[3] = function(m, t)
	local stone = C.pierre:Lerp(C.creme, 0.3)
	Batir.soubassement(m, 11.4, 11.4, 0.8, AXE * tourne(0, 45, 0), { saillie = 0, pas = 2.2 })
	m.pierre:tour({ { 7.9, 0 }, { 7.8, 2 }, { 6.9, 2.3 } }, AXE, C.pierre, { pans = 8 })
	m.pierre:tour({ { t.rayon(2), 2 }, { t.rayon(t.haut), t.haut } }, AXE, stone, { pans = 8, ouvert = true, force = 0.5 })
	chaines(m, t, 2.4, t.haut - 0.4, clair(C.pierre, 0.3))
	for i = 0, 7 do
		local spots = {}
		for k = 0, 6 do
			local y = 3.2 + k * 2.05 + (i * 5 % 3) * 0.3
			local reach = math.max(0.1, t.large(y) / 2 - 1.5)
			table.insert(spots, { ((k * 7 + i * 3) % 5 / 2 - 1) * reach, y })
		end
		Batir.briques(m.pierre, spots, t.sur(i, 0), stone, Vector2.new(1.15, 0.55))
	end
	for _, y in { 11.4, t.haut - 0.3 } do
		ceinture(m.pierre, t, y, 0.5, 0.32, clair(C.pierre, 0.35))
	end
	galerie(m, t, 8.4, 2.1, C.bois, C.creme)
	coiffe(m, t, 1.3, 8, C.bleu, C.creme, C.creme)
	Batir.porte(m, t.sur(0, 0), 3.1, 5.2, { couleur = C.bleu, cintre = true, marche = true, double = true, saillie = 1.05 })
	Batir.porte(m, t.sur(4, 8.4), 2, 2.9, { couleur = C.bleu })
	for i = 0, 7 do
		if i ~= 0 and i ~= 7 then
			Batir.fenetre(m, t.sur(i, 4.9), 1.5, 2.2, { cintre = true, fleurs = if i % 2 == 1 then i else nil })
		end
		if i % 2 == 1 then
			Batir.fenetre(m, t.sur(i, 14), 1.4, 2, { cintre = true })
		end
	end
	for _, s in { -1, 1 } do
		Batir.lanterne(m, t.sur(0, 5.2, s * 2.35), 1)
	end
	-- Queue du gouvernail, qui porte la petite hélice derrière la coiffe
	local back = AXE * CF(0, t.haut + 1.4, t.rayon(t.haut) + 0.6)
	for _, s in { -1, 1 } do
		m.bois:tube({ back * V(s * 1.6, -0.6, -1), back * V(s * 0.3, 2.6, 2.6) }, 0.34, C.creme, { pans = 4, uni = true })
	end
	m.bois:tube({ back * V(0, 1, -1.6), back * V(0, 2.7, 2.9) }, 0.4, C.boisSombre, { pans = 5, uni = true })
end

-- Grand moulin : brique et chaînes blanches, deux galeries, coiffe en bulbe côtelée d'or
allures[4] = function(m, t)
	local brick, white, gold = C.brique, clair(C.pierre, 0.4), C.jaune
	m.pierre:tour({ { 8.8, 0 }, { 8.7, 0.5 }, { 8.2, 0.6 }, { 8.1, 2.5 }, { 7.4, 2.8 } }, AXE, C.pierre, { pans = 8 })
	m.pierre:tour({ { t.rayon(2.4), 2.4 }, { t.rayon(t.haut), t.haut } }, AXE, brick, { pans = 8, ouvert = true, force = 0.5 })
	chaines(m, t, 2.9, t.haut - 0.5, white)
	for i = 0, 7 do
		local spots = {}
		for k = 0, 11 do
			local y = 3.4 + k * 1.36 + (i * 5 % 3) * 0.2
			local reach = math.max(0.1, t.large(y) / 2 - 1.3)
			table.insert(spots, { ((k * 7 + i * 3) % 5 / 2 - 1) * reach, y })
		end
		Batir.briques(m.pierre, spots, t.sur(i, 0), brick, Vector2.new(0.95, 0.42))
	end
	for _, y in { 7, 14.2, t.haut - 0.35 } do
		ceinture(m.pierre, t, y, 0.6, 0.36, white)
		ceinture(m.lisse, t, y + 0.38, 0.18, 0.44, gold)
	end
	galerie(m, t, 8.6, 2.4, C.bois, C.creme)
	galerie(m, t, 15.4, 1.5, C.bois, gold)
	-- Bulbe : pans bombés, côtes et bandeau dorés
	local r = t.rayon(t.haut)
	local dome = AXE * CF(0, t.haut, 0)
	m.toit:tour({ { r + 0.2, -0.4, white }, { r + 1.2, 0.1, white }, { r + 1.2, 0.5, gold }, { r + 0.7, 0.8 }, { r + 1, 2 }, { r + 0.7, 3.8 }, { r - 0.5, 5.6 }, { r - 2.4, 7 }, { 1.3, 8 }, { 0.8, 9.2, gold }, { 1.2, 9.4, gold }, { 0.9, 9.9, gold }, { 0.24, 10.2, gold }, { 0.16, 12, gold }, { 0, 12.1 } }, dome, C.bleu, { pans = 16, uni = true, ouvert = true })
	for i = 0, 7 do
		local side = dome * tourne(0, i * 45 + 22.5, 0)
		m.lisse:tube({ side * V(0, 0.7, -r - 0.76), side * V(0, 2, -r - 1.06), side * V(0, 3.8, -r - 0.76), side * V(0, 5.6, -r + 0.44), side * V(0, 7, -r + 2.34), side * V(0, 8, -1.36) }, 0.32, gold, { pans = 4, uni = true, ouvert = true })
	end
	m.lisse:boule(V(1.1, 1.1, 1.1), dome * CF(0, 12.3, 0), gold, "boule", { finesse = 1 })
	-- Porche de l'arbre des ailes
	local house = AXE * CF(0, t.haut + 0.35, -r - 1.1)
	m.pierre:pave(V(3.4, 3, 4.4), house * CF(0, 1.5, 2.2), white, { force = 0.3 })
	Batir.comble(m, 4.4, 3.4, 3, { { 0, 1.8 }, { 2.2, 0 } }, house * CF(0, 0, 2.2) * tourne(0, 90, 0), C.bleu, { debord = 0.4, rangs = 2, large = 1.1, rive = 0.4, rives = gold, pignon = { m.pierre, white }, faite = gold })
	m.lisse:cylindre(0.4, 2.2, house * CF(0, 1.65, -0.1) * DEVANT, gold, 12, { uni = true })
	m.bois:cylindre(6, 1, house * CF(0, 1.65, -0.7) * DEVANT, C.boisSombre, 8, { uni = true })
	-- Portail sous un fronton, épi d'or
	Batir.porte(m, t.sur(0, 0), 3.3, 5.6, { couleur = C.bleu, cintre = true, marche = true, vitre = false, double = true, saillie = 1.3, cadre = white })
	local seal = t.sur(0, 11.6) * CF(0, 0, -0.3)
	m.lisse:cylindre(0.3, 3.2, seal * DEVANT, white, 16, { uni = true })
	m.lisse:cylindre(0.36, 2.7, seal * DEVANT, C.bleu, 16, { uni = true })
	Roues.epi(m.lisse, seal * CF(0, 0, -0.2), 1.9, gold)
	Batir.porte(m, t.sur(4, 8.6), 2, 3, { couleur = C.bleu, cadre = white })
	for i = 1, 7 do
		if i ~= 7 then
			Batir.fenetre(m, t.sur(i, 5), 1.6, 2.4, { cintre = true, cadre = white, fleurs = if i % 2 == 1 then i else nil })
		end
		if i ~= 4 then
			Batir.fenetre(m, t.sur(i, 11.4), 1.5, 2.2, { cintre = true, cadre = white })
		end
		if i % 2 == 0 then
			Batir.fenetre(m, t.sur(i, 17.4), 1.3, 1.9, { cintre = true, cadre = gold })
		end
	end
	for _, s in { -1, 1 } do
		Batir.lanterne(m, t.sur(0, 5.4, s * 2.6) * CF(0, 0, -0.1), 1.1)
	end
	-- Guirlande de fanions sous la grande galerie
	local edge = V(0, 8.3, -t.rayon(8.6) - 2.3)
	for i = -1, 0 do
		local a, b = AXE * tourne(0, i * 45 + 22.5, 0) * edge, AXE * tourne(0, i * 45 + 67.5, 0) * edge
		Batir.fanions(m, a, b, 0.5, { C.rouge, gold, C.bleu, C.creme }, 7)
	end
end

----------------------------------------------------------------------------------------------------
-- Ce qui tourne

-- Quatre ailes de 10 studs : bras, treillis à dix barreaux et toile gonflée, moulée en blanc. Origine : le bout de l'arbre
local function ailes(m: any)
	local wood = C.boisSombre
	m.lisse:cylindre(1.5, 1.5, DEVANT, wood, 8, { uni = true })
	m.lisse:cylindre(0.24, 1.7, CF(0, 0, -0.5) * DEVANT, C.fer, 8, { uni = true })
	m.lisse:tour({ { 0.62, 0 }, { 0.5, 0.42 }, { 0.2, 0.62 }, { 0, 0.64 } }, CF(0, 0, -0.74) * DEVANT, C.jaune, { pans = 8, uni = true })
	for i = 0, 3 do
		local arm = tourne(0, 0, 90 * i + 45)
		m.lisse:contour({ Vector2.new(-0.32, 0.3), Vector2.new(0.32, 0.3), Vector2.new(0.17, 10), Vector2.new(-0.17, 10) }, 0.36, arm * CF(0, 0, -0.3), wood, { uni = true })
		-- Cadre du treillis, un peu vrillé comme une vraie aile
		local function at(u: number, v: number, out: number?): Vector3
			local twist = math.rad(16 - v * 1.1)
			return arm * V(0.1 + u * math.cos(twist), v, -0.3 - u * math.sin(twist) - (out or 0))
		end
		for _, u in { 0.95, 1.95 } do
			m.lisse:tube({ at(u, 2), at(u, 6), at(u, 9.8) }, 0.13, C.bois, { pans = 4, uni = true })
		end
		m.lisse:tube({ at(-0.75, 2.6), at(-0.75, 9.8) }, 0.12, C.bois, { pans = 4, uni = true })
		for k = 0, 9 do
			local v = 2.05 + k * 0.86
			m.lisse:tube({ at(-0.78, v), at(2, v) }, 0.13, C.bois, { pans = 3, uni = true })
		end
		-- Toile : gonflée au milieu, retenue aux barreaux
		for k = 0, 4 do
			local v0, v1 = 2.2 + k * 1.5, 2.2 + (k + 1) * 1.5
			local middle = (v0 + v1) / 2
			local a, b, c, d = at(0.12, v0, 0.16), at(1.9, v0, 0.16), at(1.9, v1, 0.16), at(0.12, v1, 0.16)
			local puff = at(1, middle, 0.46)
			local out = arm:VectorToWorldSpace(V(0, 0, -1))
			for j, pair in { { a, b }, { b, c }, { c, d }, { d, a } } do
				local tint = nuance(BLANC, ({ 0.88, 0.96, 1, 0.92 })[j])
				m.toit:face({ pair[1], pair[2], puff }, out, tint)
				m.toit:face({ pair[1], pair[2], puff }, -out, nuance(tint, 0.82))
			end
		end
		-- Bout de l'aile
		m.lisse:pave(V(2.9, 0.24, 0.3), CFrame.fromMatrix((at(-0.78, 9.85) + at(2, 9.85)) / 2, arm.RightVector, arm.UpVector) * CF(0, 0, 0), C.rouge, { arete = 0.05, uni = true })
	end
end

-- Meule de pierre rayonnée, de rayon 1.7. Axe Z : elle se pose à plat
local function tournante(m: any)
	m.lisse:tour({ { 0.42, -0.34 }, { 1.7, -0.34 }, { 1.76, -0.2 }, { 1.76, 0.24 }, { 1.62, 0.36 }, { 0.42, 0.3 }, { 0.4, -0.34 } }, DEVANT, C.pierre, { pans = 14, force = 0.3 })
	for i = 0, 6 do
		m.lisse:pave(V(0.14, 0.05, 1.05), DEVANT * tourne(0, i * 360 / 7, 0) * CF(0, 0.34, -1), sombre(C.pierre, 0.3), { uni = true })
	end
	m.lisse:anneau(1.77, 0.16, DEVANT, C.fer, 14, 4, { uni = true })
	m.lisse:pave(V(1.5, 0.2, 0.34), DEVANT * CF(0, 0.38, 0), C.fer, { uni = true })
	m.lisse:cylindre(1.6, 0.36, DEVANT * CF(0, 1, 0), C.fer, 6, { uni = true })
	m.lisse:cylindre(0.4, 0.8, DEVANT * CF(0, 1.5, 0), C.boisSombre, 8, { uni = true })
	for i = 0, 5 do
		m.lisse:pave(V(0.16, 0.3, 0.34), DEVANT * tourne(0, i * 60, 0) * CF(0, 1.5, -0.5), C.boisClair, { uni = true })
	end
end

----------------------------------------------------------------------------------------------------
-- L'atelier des meules : un appentis ouvert contre la tour. Toit moulé en blanc, teinté selon l'allure

local function atelier(m: any)
	local W, D = 8, 7
	m.lisse:pave(V(W + 0.6, 0.5, D + 0.6), CF(0, 0.25, 0), C.pierre, { arete = 0.12, dessus = clair(C.pierre, 0.12) })
	for i = 0, 3 do
		for k = 0, 3 do
			m.lisse:pave(V(W / 4 - 0.1, 0.08, D / 4 - 0.1), CF(-W / 2 + (i + 0.5) * W / 4, 0.52, -D / 2 + (k + 0.5) * D / 4), choix({ C.pierre, clair(C.pierre, 0.16), sombre(C.pierre, 0.06) }, i * 2 + k), { uni = true })
		end
	end
	for _, x in { -W / 2 + 0.4, W / 2 - 0.4 } do
		for i, z in { -D / 2 + 0.4, D / 2 - 0.4 } do
			m.lisse:pave(V(0.55, if i == 1 then 6 else 8, 0.55), CF(x, 0.5 + (if i == 1 then 3 else 4), z), C.boisSombre, { axe = 2, arete = 0.09, force = 0.5 })
		end
		m.lisse:tube({ V(x, 4.8, -D / 2 + 0.4), V(x, 6.6, -D / 2 + 1.9) }, 0.32, C.bois, { pans = 4, uni = true, ouvert = true })
	end
	m.lisse:pave(V(W, 0.45, 0.45), CF(0, 6.3, -D / 2 + 0.4), C.boisSombre, { axe = 1, arete = 0.07, uni = true })
	Batir.planches(m.lisse, W - 0.9, 7, CF(0, 0.5, D / 2 - 0.5), C.boisClair, { large = 1, fond = true })
	Annexes.dos(m, CF(0, 0.52, D / 2 - 0.2) * tourne(0, 180, 0), W - 1.4, 6.95, C.boisClair, -1, C.jaune)
	local slope = math.atan2(2, D - 0.8)
	Batir.pan(m.toit, CF(0, 7.6, 0) * CFrame.Angles(-slope, 0, 0), D + 1.8, W / 2 + 0.6, BLANC, { rangs = 5, large = 1.3 })
	for _, s in { -1, 1 } do
		m.lisse:pave(V(0.28, 0.55, D + 1.9), CF(s * (W / 2 + 0.5), 7.62, 0) * CFrame.Angles(-slope, 0, 0), C.creme, { uni = true })
	end
	-- Massif de la meule dormante, bec verseur et coffre à farine
	local mill = CF(-0.7, 0.5, 0.6)
	m.lisse:tour({ { 2.35, 0 }, { 2.2, 1.7 }, { 0, 1.7 } }, mill, C.pierre, { pans = 10, force = 0.5 })
	m.lisse:tour({ { 2.02, 1.7 }, { 2.02, 2.3 }, { 0, 2.3 } }, mill, sombre(C.pierre, 0.1), { pans = 14, uni = true })
	m.lisse:tour({ { 2.25, 1.75 }, { 2.35, 2.1 }, { 2.2, 2.1 }, { 2.1, 1.9 } }, mill, C.bois, { pans = 14, boucle = true, uni = true })
	m.lisse:pave(V(0.8, 0.14, 1.5), mill * CF(0.4, 1.75, -2.6) * tourne(-26, 0, 0), FARINE, { uni = true })
	for _, s in { -1, 1 } do
		m.lisse:pave(V(0.12, 0.4, 1.6), mill * CF(0.4 + s * 0.44, 1.85, -2.6) * tourne(-26, 0, 0), C.bois, { uni = true })
	end
	local box = CF(-0.3, 0.5, -2.9)
	m.lisse:pave(V(2.6, 1, 1.1), box * CF(0, 0.5, 0), C.bois, { arete = 0.08, force = 0.4 })
	m.lisse:boule(V(2.3, 0.9, 0.95), box * CF(0, 1, 0), FARINE, "caillou", { graine = 3, finesse = 0 })
	-- Trémie au-dessus de la meule, sur ses quatre pieds
	local top = mill * CF(0, 4.7, 0)
	for _, x in { -1, 1 } do
		for _, z in { -1, 1 } do
			m.lisse:tube({ mill * V(x * 1.95, 1.7, z * 1.5), top * V(x * 1, 0.95, z * 1) }, 0.22, C.boisSombre, { pans = 4, uni = true, ouvert = true })
		end
	end
	m.lisse:pave(V(2.4, 1.5, 2.4), top * CF(0, 0.5, 0) * tourne(180, 0, 0), C.boisClair, { haut = { 0.34, 0.34 }, force = 0.3 })
	m.lisse:pave(V(2.6, 0.24, 2.6), top * CF(0, 1.3, 0), C.bois, { arete = 0.05, uni = true })
	m.lisse:boule(V(2.1, 0.8, 2.1), top * CF(0, 1.36, 0), C.paille:Lerp(C.jaune, 0.45), "caillou", { graine = 1, finesse = 0 })
	-- Établi du meunier : balance, marteau à rhabiller, pelle
	m.lisse:pave(V(1.5, 0.2, 3.4), CF(W / 2 - 1.2, 2.9, 1.2), C.boisClair, { arete = 0.05, uni = true })
	for _, z in { -0.2, 2.6 } do
		m.lisse:pave(V(1.3, 2.4, 0.24), CF(W / 2 - 1.2, 1.7, z), C.boisSombre, { uni = true })
	end
	local scale = CF(W / 2 - 1.2, 3, 0.6)
	m.lisse:tour({ { 0.42, 0 }, { 0.12, 0.2 }, { 0.1, 1.1 }, { 0, 1.2 } }, scale, C.jaune, { pans = 7, uni = true })
	m.lisse:pave(V(0.12, 0.1, 1.9), scale * CF(0, 1.05, 0) * tourne(8, 0, 0), C.jaune, { uni = true })
	for _, s in { -1, 1 } do
		m.lisse:tour({ { 0.2, 0 }, { 0.42, 0.14 }, { 0.36, 0.14 }, { 0, 0.05 } }, scale * CF(0, 0.42 - s * 0.12, s * 0.86), C.jaune, { pans = 8, uni = true })
		m.lisse:tube({ scale * V(0, 0.55 - s * 0.12, s * 0.86), scale * V(0, 1.05 - s * 0.12, s * 0.86) }, 0.06, C.fer, { pans = 3, uni = true })
	end
	m.lisse:tube({ V(W / 2 - 0.9, 3.1, 2.2), V(W / 2 - 1.7, 3.1, 1.8) }, 0.16, C.bois, { pans = 5, uni = true })
	m.lisse:pave(V(0.24, 0.24, 0.7), CF(W / 2 - 1.75, 3.14, 1.78), C.fer, { uni = true })
	-- Tamis et outils au mur
	for i = 0, 1 do
		local sieve = CF(1.2 + i * 1.5, 5.2, D / 2 - 0.78)
		m.lisse:tour({ { 0.62, 0 }, { 0.62, 0.3 }, { 0.54, 0.3 }, { 0.54, 0.06 } }, sieve * DEVANT, choix({ C.bois, C.boisClair }, i), { pans = 11, boucle = true, uni = true })
		m.lisse:cylindre(0.05, 1.1, sieve * CF(0, 0, -0.08) * DEVANT, clair(C.acier, 0.4), 11, { uni = true })
	end
end

-- Sac de farine à l'épi rouge, 1.7 de large. cf : sous le sac, l'épi vers -Z
local function farine(m: any)
	Annexes.sac(m, CFrame.identity, V(1.7, 1.9, 1.2), clair(C.creme, 0.2), C.bleu)
	m.lisse:cylindre(0.05, 1, CF(0, 0.8, -0.61) * DEVANT, C.bleu, 12, { uni = true })
	Roues.epi(m.lisse, CF(0, 0.8, -0.65), 0.78, C.jaune)
end

-- Sacs couchés en pile : trois en bas, deux au-dessus, un en haut. { x, y, z, tourne }
local PILE = { { -1.75, 0, 0, 4 }, { 0, 0, 0, -3 }, { 1.75, 0, 0, 5 }, { -0.88, 1.16, 0.04, -5 }, { 0.88, 1.16, 0, 3 }, { 0, 2.32, 0.02, 0 } }

----------------------------------------------------------------------------------------------------

local TOITS = { C.toit, C.rouge, C.bleu, C.bleu }
local TOILES = { clair(C.vieuxBois, 0.45), C.creme, clair(C.bleuClair, 0.3), C.jaune }

function Moulin.build(model: Instance, base: CFrame, ranks: { [string]: number }, look: number)
	local t = TOURS[look]
	local parts = Bloc.moule(model, "moulin:" .. look, base, function(m)
		allures[look](m, t)
	end, { fondre = FONDRE })
	if parts.verre then
		parts.verre:AddTag("Fenetre")
	end
	if parts.lumiere then
		parts.lumiere:AddTag("Lampe")
	end
	-- Deux pavés croisés suivent les huit pans
	local side = t.rayon(0) * 2 * math.cos(math.pi / 8)
	for _, turn in { 0, 45 } do
		Bloc.mur(model, V(side, t.haut, side * 0.62), base * AXE * tourne(0, turn, 0) * CF(0, t.haut / 2, 0), Enum.Material.Slate)
		Bloc.mur(model, V(side * 0.62, t.haut, side), base * AXE * tourne(0, turn, 0) * CF(0, t.haut / 2, 0), Enum.Material.Slate)
	end

	-- Ailes, que le client fait tourner
	local speed = ranks.speed or 0
	local reach = ({ 9.2, 10.6, 12, 13.2 })[look] + speed * 0.2
	local sails = Bloc.model(model, "Ailes")
	local hub = base * AXE * CF(0, t.haut + 2, -t.rayon(t.haut) - (if look == 4 then 4.6 else 4.1))
	local spin = Bloc.moule(sails, "moulin:ailes", hub, ailes, { fondre = TOUT, echelle = reach / 10, teinte = { toit = TOILES[look] }, mobile = true })
	if spin.lisse then
		sails.PrimaryPart = spin.lisse
	end
	sails:SetAttribute("Speed", 0.5 + speed * 0.125)
	sails:AddTag("Helice")

	-- Atelier des meules, contre le côté de la tour ; la meule tourne à plat
	local shop = base * CF(AXE.X + t.rayon(0) * math.cos(math.pi / 8) + 4.6, 0, 3.4)
	Bloc.moule(model, "moulin:atelier", shop, atelier, { fondre = TOUT, teinte = { toit = TOITS[look] } })
	Bloc.mur(model, V(8, 8, 1), shop * CF(0, 4, 3), Enum.Material.Wood)
	Bloc.mur(model, V(4.8, 5, 4.8), shop * CF(-0.7, 2.5, 0.2), Enum.Material.Slate)
	Bloc.mur(model, V(1.6, 3, 3.4), shop * CF(2.8, 1.5, 1.2), Enum.Material.Wood)
	local stone = Bloc.model(model, "Meule")
	local runner = Bloc.moule(stone, "moulin:meule", shop * CF(-0.7, 3.2, 0.6) * tourne(-90, 0, 0), tournante, { fondre = TOUT, mobile = true })
	if runner.lisse then
		stone.PrimaryPart = runner.lisse
	end
	stone:SetAttribute("Speed", 0.9 + speed * 0.175)
	stone:AddTag("Helice")
	stone:AddTag("Meule") -- elle grince (voir client/Sons)

	-- Sacs de farine : la pile monte avec la sortie, chaque sac posé sur ceux du dessous
	local pile = base * CF(2.9, 0, -6.4) * tourne(0, -12, 0)
	for i = 1, 3 + (ranks.output or 0) do
		local spot = PILE[i]
		Bloc.moule(model, "moulin:sac", pile * CF(spot[1], spot[2] + 0.62, spot[3]) * tourne(0, spot[4], 0) * CF(0, 0, 0.95) * tourne(-90, 0, 0) * tourne(0, 180, 0), farine, { fondre = TOUT })
	end
	Bloc.mur(model, V(5.4, 2.6, 2.4), pile * CF(0, 1.3, 0), Enum.Material.Fabric)

	Annexes.reserve(model, base * CF(-16.6, 0, 5.4), ranks.input or 0)
	Annexes.sortie(model, base * CF(19, 0, 6.6), ranks.output or 0)
	Annexes.presse(model, base * CF(18.6, 0, -5), ranks.compactor or 0)
	Annexes.rouages(model, base * t.sur(7, 4.4) * CF(0, 0, -0.1), speed, 0.6)
	Annexes.honneur(model, base * CF(-12.6, 0, -9.4) * tourne(0, -14, 0), ranks.worker or 0)
end

return Moulin
