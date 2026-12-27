-- Les logos des articles, en relief : épi, maïs, œuf, sac de farine, pain, bouteille de lait. Les mêmes sur les caisses, les convoyeurs et les
-- boîtes. m : les couches de Bloc.moule ; cf : au milieu, face vers -Z ; size : hauteur.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Palette = require(ReplicatedStorage.Shared.Palette)
local Roues = require(script.Parent.Roues)

local Logos = {}

local C = Palette.couleurs
local V, CF = Vector3.new, CFrame.new
local clair, sombre = Palette.clair, Palette.sombre
local tourne, DEVANT = Roues.tourne, Roues.DEVANT

-- Couleur du fond de chaque article : on le reconnaît de loin
Logos.FONDS = { wheat = C.sapin, corn = C.violet, egg = C.orange, flour = C.bleu, bread = C.rouge, milk = C.turquoise, cake = clair(C.rose, 0.25) }

-- La hauteur de chaque dessin dans son rond
local TAILLES = { wheat = 0.74, corn = 0.74, egg = 0.5, flour = 0.64, bread = 0.64, milk = 0.72, cake = 0.68 }

-- Contour d'un œuf, le gros bout en bas ; size : sa hauteur
function Logos.contourOeuf(size: number, count: number?): { Vector2 }
	local points, n = {}, count or 12
	for i = 0, n - 1 do
		local angle = (i + 0.5) / n * math.pi * 2
		local up = math.sin(angle)
		points[i + 1] = Vector2.new(math.cos(angle) * size * 0.385 * (1 - 0.17 * up), up * size * 0.5)
	end
	return points
end

local function echelle(points: { { number } }, size: number): { Vector2 }
	local list = {}
	for i, p in points do
		list[i] = Vector2.new(p[1], p[2]) * size
	end
	return list
end

local dessins: { [string]: (any, CFrame, number) -> () } = {}

function dessins.wheat(m: any, cf: CFrame, size: number)
	Roues.epi(m.lisse, cf * CF(0, 0, -size * 0.05), size)
end

-- Contours du maïs : l'épi, puis ses deux spathes
local MAIS = { { -0.06, 0.5 }, { 0.06, 0.5 }, { 0.15, 0.32 }, { 0.17, 0 }, { 0.12, -0.36 }, { -0.12, -0.36 }, { -0.17, 0 }, { -0.15, 0.32 } }
local SPATHE = { { 0, -0.5 }, { 0.12, -0.44 }, { 0.3, -0.12 }, { 0.36, 0.18 }, { 0.14, -0.06 }, { 0, -0.28 } }
local GRAIN = Color3.fromRGB(250, 190, 40)

-- La même forme de l'autre côté, ses points dans le même sens
local function miroir(points: { { number } }): { { number } }
	local list = {}
	for i, p in points do
		list[#points + 1 - i] = { -p[1], p[2] }
	end
	return list
end

function dessins.corn(m: any, cf: CFrame, size: number)
	m.lisse:contour(echelle(miroir(MAIS), size), size * 0.16, cf * CF(0, 0, -size * 0.05), GRAIN, { arete = size * 0.05, uni = true })
	for i = 0, 3 do
		m.lisse:pave(V(size * 0.2, size * 0.035, size * 0.03), cf * CF(0, size * (0.32 - i * 0.13), -size * 0.135), sombre(GRAIN, 0.22), { uni = true })
	end
	for _, side in { SPATHE, miroir(SPATHE) } do
		m.lisse:contour(echelle(side, size), size * 0.12, cf * CF(0, 0, -size * 0.12), C.feuille, { arete = size * 0.03, uni = true })
	end
end

function dessins.egg(m: any, cf: CFrame, size: number)
	m.lisse:contour(Logos.contourOeuf(size), size * 0.14, cf * CF(0, 0, -size * 0.05), clair(C.creme, 0.35), { arete = size * 0.05, uni = true })
	-- Son reflet
	m.lisse:losange(V(size * 0.12, size * 0.26, size * 0.06), cf * CF(size * 0.13, size * 0.13, -size * 0.12) * tourne(0, 0, 20), Color3.new(1, 1, 1), { uni = true })
end

function dessins.flour(m: any, cf: CFrame, size: number)
	local toile = C.paille:Lerp(C.creme, 0.45)
	-- Le tas de farine, puis le sac et son bord roulé
	m.lisse:contour(echelle({ { -0.3, 0.2 }, { -0.23, 0.36 }, { -0.08, 0.48 }, { 0.1, 0.46 }, { 0.24, 0.34 }, { 0.3, 0.2 } }, size), size * 0.1, cf * CF(0, 0, -size * 0.03), clair(C.creme, 0.75), { arete = size * 0.03, uni = true })
	m.lisse:contour(echelle({ { -0.31, 0.22 }, { -0.4, 0 }, { -0.42, -0.3 }, { -0.33, -0.48 }, { 0.33, -0.48 }, { 0.42, -0.3 }, { 0.4, 0 }, { 0.31, 0.22 } }, size), size * 0.14, cf * CF(0, 0, -size * 0.05), toile, { arete = size * 0.045, uni = true })
	m.lisse:contour(echelle({ { -0.35, 0.12 }, { 0.35, 0.12 }, { 0.37, 0.2 }, { 0.33, 0.27 }, { -0.33, 0.27 }, { -0.37, 0.2 } }, size), size * 0.2, cf * CF(0, 0, -size * 0.06), sombre(toile, 0.16), { arete = size * 0.04, uni = true })
	Roues.epi(m.lisse, cf * CF(0, -size * 0.17, -size * 0.13), size * 0.5, C.orange)
end

-- Contour d'une miche, plate dessous et bombée dessus
local MICHE = { { -0.4, -0.3 }, { 0.4, -0.3 }, { 0.5, -0.14 }, { 0.47, 0.08 }, { 0.3, 0.25 }, { 0, 0.32 }, { -0.3, 0.25 }, { -0.47, 0.08 }, { -0.5, -0.14 } }

function dessins.bread(m: any, cf: CFrame, size: number)
	local crust = C.orange:Lerp(C.bois, 0.45)
	m.lisse:contour(echelle(MICHE, size), size * 0.16, cf * CF(0, 0, -size * 0.05), crust, { arete = size * 0.05, uni = true })
	for i = -1, 1 do
		m.lisse:pave(V(size * 0.08, size * 0.3, size * 0.03), cf * CF(i * size * 0.25, size * 0.03, -size * 0.14) * tourne(0, 0, -28), clair(C.creme, 0.1), { uni = true })
	end
end

-- Contours de la bouteille de lait, de son bouchon et de son étiquette
local BOUTEILLE = { { -0.23, -0.5 }, { 0.23, -0.5 }, { 0.27, -0.44 }, { 0.27, 0.04 }, { 0.13, 0.24 }, { 0.13, 0.38 }, { -0.13, 0.38 }, { -0.13, 0.24 }, { -0.27, 0.04 }, { -0.27, -0.44 } }
local BOUCHON = { { -0.17, 0.35 }, { 0.17, 0.35 }, { 0.17, 0.48 }, { 0.13, 0.52 }, { -0.13, 0.52 }, { -0.17, 0.48 } }
local GOUTTE = { { 0, -0.13 }, { 0.09, -0.08 }, { 0.09, 0.01 }, { 0, 0.15 }, { -0.09, 0.01 }, { -0.09, -0.08 } }
local LAIT = clair(C.creme, 0.75)

function dessins.milk(m: any, cf: CFrame, size: number)
	m.lisse:contour(echelle(BOUTEILLE, size), size * 0.16, cf * CF(0, 0, -size * 0.05), LAIT, { arete = size * 0.045, uni = true })
	m.lisse:contour(echelle(BOUCHON, size), size * 0.2, cf * CF(0, 0, -size * 0.06), C.rouge, { arete = size * 0.03, uni = true })
	m.lisse:contour(echelle(GOUTTE, size), size * 0.05, cf * CF(0, -size * 0.2, -size * 0.14), C.bleu, { arete = size * 0.015, uni = true })
end

-- Un gâteau de face : génoise et nappage, en bas puis en haut ; ses coulures ; la cerise
local ETAGES = { { -0.42, -0.42, 0.84, 0.3 }, { -0.26, 0, 0.52, 0.24 } } -- { gauche, bas, largeur, hauteur }
local COULURES = { { -0.3, -0.18, 0.16 }, { -0.06, -0.16, 0.1 }, { 0.2, -0.2, 0.2 }, { -0.14, 0.2, 0.12 }, { 0.12, 0.2, 0.15 } } -- { x, y du haut, longueur }
local GENOISE, NAPPAGE = C.paille:Lerp(C.creme, 0.45), clair(C.rose, 0.72)

local function coulure(size: number): { { number } }
	return { { -0.06, 0 }, { -0.06, -size + 0.04 }, { 0, -size }, { 0.06, -size + 0.04 }, { 0.06, 0 } }
end

function dessins.cake(m: any, cf: CFrame, size: number)
	for i, e in ETAGES do
		local x, y = (e[1] + e[3] / 2) * size, e[2] * size
		m.lisse:pave(V(e[3] * size, e[4] * size, size * 0.15), cf * CF(x, y + e[4] * size / 2, -size * 0.05), GENOISE, { arete = size * 0.03, uni = true })
		m.lisse:pave(V((e[3] + 0.08) * size, size * 0.12, size * 0.2), cf * CF(x, y + e[4] * size, -size * 0.05), NAPPAGE, { arete = size * 0.045, uni = true })
		if i == 1 then
			m.lisse:pave(V(e[3] * size * 1.01, size * 0.05, size * 0.17), cf * CF(x, y + e[4] * size * 0.32, -size * 0.05), C.rouge, { uni = true })
		end
	end
	for _, c in COULURES do
		m.lisse:contour(echelle(coulure(c[3]), size), size * 0.07, cf * CF(c[1] * size, (c[2] + 0.06) * size, -size * 0.13), NAPPAGE, { arete = size * 0.02, uni = true })
	end
	m.lisse:boule(V(size * 0.2, size * 0.2, size * 0.2), cf * CF(0, size * 0.38, -size * 0.06), C.rouge, "boule", { finesse = 0 })
end

-- Le logo d'un article
function Logos.dessin(m: any, item: string, cf: CFrame, size: number)
	dessins[item](m, cf, size)
end

-- Le logo sur sa pastille ronde ; size : diamètre
function Logos.pastille(m: any, item: string, cf: CFrame, size: number)
	m.lisse:tour({ { size * 0.5, 0 }, { size * 0.5, size * 0.05 }, { size * 0.45, size * 0.08 } }, cf * DEVANT, C.creme, { pans = 14, uni = true })
	m.lisse:tour({ { size * 0.415, size * 0.08 }, { size * 0.415, size * 0.1 } }, cf * DEVANT, Logos.FONDS[item], { pans = 14, uni = true })
	dessins[item](m, cf * CF(0, 0, -size * 0.1), size * TAILLES[item])
end

----------------------------------------------------------------------------------------------------
-- Les mêmes, imprimés à plat : quelques triangles seulement, pour les caisses, qu'on voit par dizaines

local function plat(m: any, cf: CFrame, points: { { number } }, size: number, color: Color3)
	local list = {}
	for i, p in points do
		list[i] = cf * V(p[1] * size, p[2] * size, 0)
	end
	m.lisse:face(list, cf.LookVector, color)
end

-- Un grain d'épi, couché de turn degrés
local function grain(m: any, cf: CFrame, x: number, y: number, turn: number, size: number, color: Color3)
	plat(m, cf * CF(x * size, y * size, 0) * tourne(0, 0, turn), { { 0, -0.15 }, { 0.09, 0 }, { 0, 0.15 }, { -0.09, 0 } }, size, color)
end

local function epi(m: any, cf: CFrame, size: number, color: Color3)
	plat(m, cf, { { -0.03, -0.5 }, { 0.03, -0.5 }, { 0.03, 0.15 }, { -0.03, 0.15 } }, size, color)
	for k = 0, 2 do
		for _, s in { -1, 1 } do
			grain(m, cf * CF(0, 0, -0.004), s * 0.12, -0.06 + k * 0.17, s * -32, size, if k == 1 then clair(color, 0.2) else color)
		end
	end
	grain(m, cf * CF(0, 0, -0.004), 0, 0.41, 0, size, clair(color, 0.3))
end

local imprimes: { [string]: (any, CFrame, number) -> () } = {}

function imprimes.wheat(m: any, cf: CFrame, size: number)
	epi(m, cf, size, C.jaune)
end

function imprimes.corn(m: any, cf: CFrame, size: number)
	plat(m, cf, MAIS, size, GRAIN)
	for i = 0, 3 do
		plat(m, cf * CF(0, size * (0.32 - i * 0.13), -0.003), { { -0.1, -0.018 }, { 0.1, -0.018 }, { 0.1, 0.018 }, { -0.1, 0.018 } }, size, sombre(GRAIN, 0.22))
	end
	-- À plat, sans creux
	local side = { { 0, -0.5 }, { 0.16, -0.42 }, { 0.3, -0.12 }, { 0.36, 0.18 }, { 0.1, -0.1 } }
	for _, points in { side, miroir(side) } do
		plat(m, cf * CF(0, 0, -0.006), points, size, clair(C.feuille, 0.1))
	end
end

function imprimes.egg(m: any, cf: CFrame, size: number)
	local points = {}
	for i, p in Logos.contourOeuf(1, 10) do
		points[i] = { p.X, p.Y }
	end
	plat(m, cf, points, size * 1.06, sombre(C.orange, 0.3))
	plat(m, cf * CF(0, size * 0.02, -0.003), points, size * 0.94, C.creme)
	plat(m, cf * CF(size * 0.13, size * 0.16, -0.006) * tourne(0, 0, 20), { { 0, -0.15 }, { 0.07, 0 }, { 0, 0.15 }, { -0.07, 0 } }, size, Color3.new(1, 1, 1))
end

function imprimes.flour(m: any, cf: CFrame, size: number)
	local toile = C.paille:Lerp(C.creme, 0.45)
	plat(m, cf, { { -0.3, 0.2 }, { -0.23, 0.36 }, { -0.08, 0.48 }, { 0.1, 0.46 }, { 0.24, 0.34 }, { 0.3, 0.2 } }, size, clair(C.creme, 0.75))
	plat(m, cf, { { -0.31, 0.22 }, { -0.4, 0 }, { -0.42, -0.3 }, { -0.33, -0.48 }, { 0.33, -0.48 }, { 0.42, -0.3 }, { 0.4, 0 }, { 0.31, 0.22 } }, size, toile)
	plat(m, cf * CF(0, 0, -0.004), { { -0.35, 0.12 }, { 0.35, 0.12 }, { 0.37, 0.2 }, { 0.33, 0.27 }, { -0.33, 0.27 }, { -0.37, 0.2 } }, size, sombre(toile, 0.16))
	epi(m, cf * CF(0, -size * 0.17, -0.004), size * 0.52, C.orange)
end

function imprimes.bread(m: any, cf: CFrame, size: number)
	local crust = C.orange:Lerp(C.bois, 0.45)
	plat(m, cf, MICHE, size * 1.06, sombre(crust, 0.25))
	plat(m, cf * CF(0, 0, -0.003), MICHE, size * 0.92, crust)
	for i = -1, 1 do
		plat(m, cf * CF(i * size * 0.24, size * 0.03, -0.006) * tourne(0, 0, -28), { { -0.04, -0.14 }, { 0.04, -0.14 }, { 0.04, 0.14 }, { -0.04, 0.14 } }, size, C.creme)
	end
end

function imprimes.milk(m: any, cf: CFrame, size: number)
	-- Le corps et le col à part : une face à plat ne peut pas avoir de creux
	plat(m, cf, { { -0.23, -0.5 }, { 0.23, -0.5 }, { 0.27, -0.44 }, { 0.27, 0.04 }, { 0.13, 0.24 }, { -0.13, 0.24 }, { -0.27, 0.04 }, { -0.27, -0.44 } }, size, LAIT)
	plat(m, cf, { { -0.13, 0.24 }, { 0.13, 0.24 }, { 0.13, 0.38 }, { -0.13, 0.38 } }, size, LAIT)
	plat(m, cf * CF(0, 0, -0.003), BOUCHON, size, C.rouge)
	plat(m, cf * CF(0, -size * 0.2, -0.003), GOUTTE, size * 1.15, C.bleu)
end

function imprimes.cake(m: any, cf: CFrame, size: number)
	for _, e in ETAGES do
		local x0, x1, y0, y1 = e[1], e[1] + e[3], e[2], e[2] + e[4]
		plat(m, cf, { { x0, y0 }, { x1, y0 }, { x1, y1 }, { x0, y1 } }, size, GENOISE)
		plat(m, cf * CF(0, 0, -0.003), { { x0 - 0.04, y1 - 0.06 }, { x1 + 0.04, y1 - 0.06 }, { x1 + 0.04, y1 + 0.06 }, { x0 - 0.04, y1 + 0.06 } }, size, NAPPAGE)
	end
	for _, c in COULURES do
		plat(m, cf * CF(c[1] * size, c[2] * size, -0.004), coulure(c[3]), size, NAPPAGE)
	end
	plat(m, cf * CF(0, size * 0.38, -0.005), { { -0.1, 0 }, { -0.07, -0.07 }, { 0, -0.1 }, { 0.07, -0.07 }, { 0.1, 0 }, { 0.07, 0.07 }, { 0, 0.1 }, { -0.07, 0.07 } }, size, C.rouge)
end

-- Un logo imprimé dans son rond de couleur ; size : diamètre du rond
function Logos.imprime(m: any, item: string, cf: CFrame, size: number)
	local rond = {}
	for i = 1, 12 do
		local angle = i / 12 * math.pi * 2
		rond[i] = { math.cos(angle) / 2, math.sin(angle) / 2 }
	end
	plat(m, cf, rond, size, Logos.FONDS[item])
	imprimes[item](m, cf * CF(0, 0, -0.004), size * TAILLES[item] * 1.16)
end

return Logos
