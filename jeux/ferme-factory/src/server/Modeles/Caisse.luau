-- Les caisses : une cagette d'où dépassent les épis, le maïs, les pains ou les bouteilles de lait, une boîte à œufs ouverte, un sac de farine sur sa
-- palette. Le bois clair, le bois sombre, l'acier ou l'or disent leur contenance ; le liseré, la rareté ; l'étiquette porte
-- le logo de l'article et le nombre. La récolte apparaît à mesure qu'elles se remplissent (voir shared/Cagette).
-- Chaque caisse est moulée une fois en blanc, puis teintée : elle ne compte qu'une dizaine de pièces.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Cagette = require(ReplicatedStorage.Shared.Cagette)
local Config = require(ReplicatedStorage.Shared.Config)
local Formes = require(ReplicatedStorage.Shared.Formes)
local Palette = require(ReplicatedStorage.Shared.Palette)
local Bloc = require(script.Parent.Bloc)
local Logos = require(script.Parent.Logos)
local Roues = require(script.Parent.Roues)

local Caisse = {}

-- Encombrement, récolte comprise : les caisses s'empilent et se rangent sur les étagères
Caisse.SIZE = Vector3.new(2.3, 1.7, 1.9)
Caisse.DETAILED = 6 -- caisses dessinées en détail dans un chargement

local C = Palette.couleurs
local V, CF = Vector3.new, CFrame.new
local clair, sombre = Palette.clair, Palette.sombre
local tourne = Roues.tourne
local W, D = Caisse.SIZE.X, Caisse.SIZE.Z
local RIM = 1.2 -- hauteur du bord d'une cagette ; la récolte dépasse au-dessus
local WOOD, METAL, SMOOTH = Enum.Material.Wood, Enum.Material.Metal, Enum.Material.SmoothPlastic
local COMPTE = 60 -- d'aussi loin, on lit encore le nombre

-- Du plus petit au plus gros compacteur
local STYLES = {
	{ upTo = 50, color = C.boisClair, material = WOOD },
	{ upTo = 75, color = C.bois, material = WOOD },
	{ upTo = 100, color = C.acier, material = METAL },
	{ upTo = math.huge, color = C.jaune, material = METAL },
}

local function styleOf(crate: any): any
	for _, style in STYLES do
		if crate.cap <= style.upTo then
			return style
		end
	end
	return STYLES[#STYLES]
end

-- Ce qui oblige à reconstruire la caisse ; le nombre d'objets, lui, se change sur place
function Caisse.key(crate: any): string
	return crate.item .. "." .. crate.rarity .. "." .. crate.cap
end

----------------------------------------------------------------------------------------------------
-- Morceaux. Couches : « bois », moulée en gris, prend la couleur de la contenance ; « mur », en blanc, celle de la rareté ;
-- « lisse » garde les siennes. Origine : sous la caisse, au milieu, le devant vers -Z.

local function gris(value: number): Color3
	return Color3.new(value, value, value)
end
local BLANC = gris(1)

-- Les quatre faces d'un volume { demi-largeur, devant, derrière } : fn(repère de la face, vers le dehors, et sa largeur)
local function faces(box: { number }, y: number, fn: (CFrame, number) -> ())
	local x, front, back = box[1], box[2], box[3]
	fn(CF(0, y, front), x * 2)
	fn(CF(0, y, back) * tourne(0, 180, 0), x * 2)
	for _, s in { -1, 1 } do
		fn(CF(s * x, y, (front + back) / 2) * tourne(0, -90 * s, 0), back - front)
	end
end

-- Liseré qui fait le tour d'un volume, à partir de la hauteur y : haut de high, épais de thick vers le dedans
local function lisere(m: any, box: { number }, y: number, high: number, thick: number)
	local x, front, back = box[1], box[2], box[3]
	local e = math.min(0.05, high * 0.35)
	local profil = { { 0, 0 }, { 0, high - e }, { -e, high }, { e - thick, high }, { -thick, high - e }, { -thick, 0 } }
	local sections = {}
	for i, corner in { { 1, 1 }, { -1, 1 }, { -1, -1 }, { 1, -1 }, { 1, 1 } } do
		local ring = {}
		for j, p in profil do
			ring[j] = V(corner[1] * (x + p[1]), y + p[2], if corner[2] > 0 then back + p[1] else front - p[1])
		end
		sections[i] = ring
	end
	m.mur:peau(sections, BLANC, { boucle = true, uni = true })
end

-- Étiquette : le logo dans son rond à gauche, la place du nombre à droite. cf : milieu, face vers -Z ; wide : la largeur
-- de la face où elle est collée
local TAG = V(1.36, 0.56, 0.08)
local function etiquette(m: any, item: string, cf: CFrame, wide: number, leger: boolean?)
	if leger then
		Logos.imprime(m, item, cf * CF(0, 0, -0.03), 0.66)
		return
	end
	local length = math.min(TAG.X, wide - 0.4)
	m.lisse:carreau(V(length, TAG.Y, TAG.Z), cf, C.creme, { arete = 0.05, cotes = true, uni = true })
	Logos.imprime(m, item, cf * CF(length / 2 - 0.28, 0, -TAG.Z / 2 - 0.01), 0.46)
end

----------------------------------------------------------------------------------------------------
-- La cagette du blé, du maïs et du pain

local BAC = { W / 2 - 0.02, -D / 2 + 0.02, D / 2 - 0.02 }

local function cagette(item: string, bed: Color3): (any, boolean?) -> ()
	return function(m, leger)
		-- Cœur sombre, visible entre les lattes, et le lit de la récolte
		m.bois:pave(V(W - 0.26, RIM - 0.1, D - 0.26), CF(0, RIM / 2 - 0.02, 0), gris(0.34), { uni = true })
		m.lisse:face({ V(-W / 2 + 0.1, RIM - 0.04, -D / 2 + 0.1), V(W / 2 - 0.1, RIM - 0.04, -D / 2 + 0.1), V(W / 2 - 0.1, RIM - 0.04, D / 2 - 0.1), V(-W / 2 + 0.1, RIM - 0.04, D / 2 - 0.1) }, V(0, 1, 0), bed)
		for i = 0, 2 do
			local tone = gris(if i == 1 then 1 else 0.88)
			faces(BAC, 0.2 + i * 0.39, function(cf, wide)
				if leger then
					m.bois:pave(V(wide - 0.06, 0.32, 0.08), cf * CF(0, 0, 0.05), tone, { uni = true })
				else
					m.bois:carreau(V(wide - 0.06, 0.33, 0.1), cf * CF(0, 0, 0.05), tone, { arete = 0.045, cotes = true, uni = true })
				end
			end)
		end
		if not leger then
			-- Montants aux coins, pieds, et une traverse sous chaque bout
			for _, x in { -1, 1 } do
				for _, z in { -1, 1 } do
					m.bois:pave(V(0.24, RIM + 0.02, 0.24), CF(x * (W / 2 - 0.1), RIM / 2, z * (D / 2 - 0.1)), gris(0.64), { arete = 0.05, uni = true })
					m.lisse:pave(V(0.1, 0.1, 0.03), CF(x * (W / 2 - 0.1), 0.98, z * (D / 2 + 0.025)), C.fer, { uni = true })
					m.lisse:pave(V(0.1, 0.1, 0.03), CF(x * (W / 2 - 0.1), 0.2, z * (D / 2 + 0.025)), C.fer, { uni = true })
				end
			end
		end
		faces({ W / 2 + 0.04, -D / 2 - 0.04, D / 2 + 0.04 }, 0.59, function(cf, wide)
			etiquette(m, item, cf, wide, leger)
		end)
		lisere(m, { W / 2 + 0.05, -D / 2 - 0.05, D / 2 + 0.05 }, RIM - 0.06, 0.18, 0.24)
	end
end

-- Un épi dressé : trois étages de grains évasés, chacun tourné d'un huitième, et la pointe, comme au champ
local function epi(m: any, cf: CFrame, k: number)
	for i = 0, 2 do
		local low, high = (0.12 - i * 0.012) * k, (0.2 - i * 0.022) * k
		m.lisse:tour({ { low, 0 }, { high, 0.33 * k } }, cf * CF(0, i * 0.27 * k, 0) * tourne(0, i * 45, 0), C.ble:Lerp(clair(C.ble, 0.3), i / 2), { pans = 4, uni = true })
	end
	m.lisse:tour({ { 0.1 * k, 0.8 * k }, { 0, 1.16 * k } }, cf, clair(C.ble, 0.45), { pans = 4, uni = true, ouvert = true })
end

local function gerbe(m: any)
	for i, spot in { { -0.38, 0.14, 10, -9 }, { -0.13, -0.15, -9, -3 }, { 0.16, 0.13, 8, 4 }, { 0.4, -0.12, -7, 10 } } do
		epi(m, CF(spot[1], -0.36, spot[2]) * tourne(spot[3], 0, -spot[4]) * tourne(0, i * 50, 0), 0.88 + (i % 2) * 0.1)
	end
end

-- Un épi de maïs couché le long de Z, ses spathes vers l'arrière
local MAIS = Color3.fromRGB(250, 190, 40)
local SPATHE = C.feuille:Lerp(C.paille, 0.3)
local function mais(m: any, cf: CFrame, k: number)
	local along = cf * tourne(-90, 0, 0)
	m.lisse:tour({ { 0.17 * k, -0.45 * k }, { 0.21 * k, -0.15 * k, MAIS }, { 0.18 * k, 0.3 * k, clair(MAIS, 0.25) }, { 0, 0.62 * k } }, along, sombre(MAIS, 0.1), { pans = 7, uni = true, ouvert = true })
	m.lisse:tour({ { 0.07 * k, -0.72 * k }, { 0.23 * k, -0.42 * k, clair(SPATHE, 0.12) }, { 0.25 * k, -0.12 * k } }, along, SPATHE, { pans = 6, uni = true, ouvert = true })
end

-- Une miche de pain : croûte dorée, et ses entailles farinées en croix
local CROUTE = C.orange:Lerp(C.bois, 0.6)
local DOREE = C.orange:Lerp(C.bois, 0.3)
local ENTAILLE = C.paille:Lerp(C.creme, 0.6)
local function pain(m: any, cf: CFrame, k: number)
	m.lisse:tour({ { 0.27 * k, 0 }, { 0.4 * k, 0.14 * k, CROUTE }, { 0.41 * k, 0.3 * k, DOREE }, { 0.27 * k, 0.5 * k, DOREE }, { 0, 0.58 * k } }, cf, CROUTE, { pans = 8, uni = true, ouvert = true })
	for i = 0, 1 do
		m.lisse:pave(V(0.5, 0.06, 0.09) * k, cf * CF(0, 0.55 * k, 0) * tourne(0, i * 90 + 20, 0), ENTAILLE, { uni = true })
	end
end

----------------------------------------------------------------------------------------------------
-- La boîte à œufs : deux rangs de trois alvéoles en carton moulé, et le couvercle ouvert derrière

local BOITE = { 1.12, -0.9, 0.42 }
local PLAT = 0.6 -- hauteur du bord des alvéoles
local AILE = 0.36 -- demi-écart des deux rangs d'œufs
local CHARNIERE = CF(0, PLAT + 0.02, 0.44) * tourne(-13, 0, 0)

local function rangs(fn: (number, number, number) -> ())
	local middle = (BOITE[2] + BOITE[3]) / 2
	for i = 1, 6 do
		fn(i, ((i - 1) % 3 - 1) * 0.72, middle + ((i - 1) // 3 * 2 - 1) * -AILE + 0.02)
	end
end

local function boite(m: any, leger: boolean?)
	local x, front, back = BOITE[1], BOITE[2], BOITE[3]
	local middle, deep = (front + back) / 2, back - front
	m.bois:pave(V(x * 2 - 0.3, PLAT - 0.04, deep - 0.24), CF(0, (PLAT - 0.04) / 2, middle), gris(0.72), { haut = { 1.1, 1.12 }, uni = true })
	if not leger then
		-- Les alvéoles vues de côté, en godets
		for i = -1, 1 do
			for _, z in { front + 0.3, back - 0.3 } do
				m.bois:tour({ { 0.25, 0 }, { 0.36, PLAT - 0.06 } }, CF(i * 0.75, 0, z), gris(0.88), { pans = 8, uni = true, ouvert = true })
			end
		end
		m.bois:pave(V(x * 2, 0.12, deep), CF(0, PLAT - 0.06, middle), gris(0.95), { arete = 0.04, uni = true })
	end
	-- Le creux de chaque alvéole, et les picots entre les œufs
	rangs(function(_, cx, cz)
		local hole = {}
		for i = 1, 8 do
			local angle = (i - 0.5) / 8 * math.pi * 2
			hole[i] = V(cx + math.cos(angle) * 0.32, PLAT + 0.006, cz + math.sin(angle) * 0.3)
		end
		if not leger then
			m.bois:face(hole, V(0, 1, 0), gris(0.46))
		end
	end)
	if not leger then
		for _, s in { -1, 1 } do
			m.bois:tour({ { 0.13, PLAT }, { 0.06, PLAT + 0.26 }, { 0, PLAT + 0.28 } }, CF(s * 0.36, 0, middle + 0.02), gris(1), { pans = 6, uni = true })
		end
	end
	-- Couvercle : plateau creux, sa tranche, deux nervures au dos et le grand logo des deux côtés
	local high = 1.06
	local lid = CHARNIERE * CF(0, high / 2, 0.12)
	if leger then
		m.bois:pave(V(x * 2 - 0.06, high, 0.18), lid, gris(0.92), { uni = true })
	else
		m.bois:pave(V(x * 2 - 0.02, high, 0.16), lid * CF(0, 0, 0.05), gris(0.9), { arete = 0.05, uni = true })
		for _, s in { -1, 1 } do
			m.bois:pave(V(0.13, high, 0.14), lid * CF(s * (x - 0.075), 0, -0.08), gris(1), { uni = true })
			m.bois:pave(V(x * 2 - 0.28, 0.12, 0.14), lid * CF(0, s * (high / 2 - 0.06), -0.08), gris(1), { uni = true })
			m.bois:pave(V(0.24, high - 0.3, 0.07), lid * CF(s * 0.84, 0, 0.15), gris(0.8), { haut = { 0.8, 1 }, uni = true })
		end
		-- Languette de fermeture, au bout du couvercle
		m.bois:pave(V(0.5, 0.13, 0.05), lid * CF(0, high / 2 + 0.06, -0.12), gris(0.82), { haut = { 0.8, 1 }, uni = true })
	end
	local spot = if leger then 0.1 else 0
	if leger then
		Logos.imprime(m, "egg", lid * CF(0, 0, -spot), 0.84)
		Logos.imprime(m, "egg", lid * CF(0, 0, spot) * tourne(0, 180, 0), 0.84)
	else
		Logos.pastille(m, "egg", lid * CF(0, 0.06, -0.03), 0.8)
		Logos.pastille(m, "egg", lid * CF(0, 0, 0.13) * tourne(0, 180, 0), 0.9)
	end
	if not leger then
		faces({ x + 0.02, front - 0.02, back + 0.02 }, 0.26, function(cf, wide)
			etiquette(m, "egg", cf, wide)
		end)
	end
	lisere(m, { x + 0.04, front - 0.04, back + 0.04 }, PLAT - 0.1, 0.13, 0.13)
end

-- Ce qu'on voit d'un œuf dans son alvéole
local OEUF = { { 0.27, -0.06 }, { 0.3, 0.12 }, { 0.27, 0.32 }, { 0.17, 0.48 }, { 0, 0.55 } }
local function oeuf(m: any, cf: CFrame, color: Color3, pans: number, lisse: boolean)
	m.lisse:tour(if lisse then OEUF else { { 0.29, 0 }, { 0.27, 0.32 }, { 0, 0.55 } }, cf, color, { pans = pans, uni = true, ouvert = true, lisse = lisse })
end

----------------------------------------------------------------------------------------------------
-- Le sac de farine : toile rebondie sur une palette, bord roulé, et la farine qui monte

local SAC = { 0.98, -0.8, 0.8 } -- la bande droite du sac, où tiennent les étiquettes
local TOILE = C.paille:Lerp(C.creme, 0.5)
local FARINE = clair(C.creme, 0.8)
local BORD = 1.16 -- où s'enroule le bord

-- Contour du sac à la hauteur y, reculé de inset ; n : points par quart ; plis : creux des plis
local function tourDuSac(inset: number, y: number, n: number, plis: number): { Vector3 }
	local ring = {}
	local count = n * 4
	for i = 0, count - 1 do
		local angle = (i + 0.5) / count * math.pi * 2
		local c, s = math.cos(angle), math.sin(angle)
		-- Entre l'ovale et le rectangle
		local k = 1 / (math.abs(c) ^ 5 + math.abs(s) ^ 5) ^ 0.2
		local fold = if i % 2 == 0 then plis else 0
		ring[i + 1] = V(c * k * (SAC[1] - inset - fold), y, s * k * (SAC[3] - inset - fold))
	end
	return ring
end

local function sac(m: any, leger: boolean?)
	local n = if leger then 2 else 4
	-- Palette
	if leger then
		m.bois:pave(V(W - 0.2, 0.2, D - 0.2), CF(0, 0.1, 0), gris(0.8), { uni = true })
	else
		for i = -1, 1 do
			m.bois:pave(V(0.3, 0.12, D - 0.16), CF(i * 0.92, 0.06, 0), gris(0.6), { uni = true })
			m.bois:pave(V(W - 0.1, 0.1, 0.5), CF(0, 0.17, i * 0.6), gris(if i == 0 then 0.9 else 1), { arete = 0.03, uni = true })
		end
	end
	-- La toile : fond, bande droite, puis le col ; une couture sombre en bas
	m.lisse:peau({ tourDuSac(0.16, 0.22, n, 0), tourDuSac(0, 0.36, n, 0) }, sombre(TOILE, 0.2), { boucle = true, uni = true })
	m.lisse:peau({ tourDuSac(0, 0.36, n, 0), tourDuSac(0, 0.9, n, 0), tourDuSac(0.14, BORD, n, if leger then 0 else 0.05) }, TOILE, { boucle = true, uni = true })
	-- Bord roulé, à la couleur de la rareté
	local sections: { { Vector3 } } = {}
	local roll: { { number } } = { { 0.16, -0.05 }, { 0.05, -0.02 }, { 0.01, 0.07 }, { 0.06, 0.16 }, { 0.18, 0.18 }, { 0.27, 0.1 }, { 0.27, 0 } }
	if leger then
		roll = { { 0.06, 0 }, { 0.02, 0.12 }, { 0.2, 0.18 } }
	end
	for i, p in roll do
		sections[i] = tourDuSac(p[1], BORD + p[2], n, 0)
	end
	m.mur:peau(sections, BLANC, { boucle = true, uni = true })
	-- Le fond du col, au cas où le sac est presque vide
	m.lisse:face(tourDuSac(0.2, BORD - 0.02, n, 0), V(0, 1, 0), sombre(TOILE, 0.45))
	if not leger then
		-- Pelle en bois plantée dans la farine
		local spoon = CF(0.42, BORD + 0.06, 0.16) * tourne(-24, 0, -30)
		m.lisse:tour({ { 0.16, -0.1 }, { 0.19, 0.1 }, { 0.09, 0.2 }, { 0.055, 0.24 }, { 0.06, 0.52 }, { 0, 0.56 } }, spoon, C.boisClair, { pans = 6, uni = true })
	end
	faces({ SAC[1] + 0.02, SAC[2] - 0.02, SAC[3] + 0.02 }, 0.64, function(cf, wide)
		etiquette(m, "flour", cf, wide - 0.2, leger) -- le sac s'arrondit aux coins
	end)
end

-- Tas de farine de rayon 1 et de hauteur 1, à étirer
local function tas(m: any, cf: CFrame, x: number, y: number, z: number, pans: number)
	local list = {}
	for i, p in { { 1, 0 }, { 0.72, 0.42 }, { 0.36, 0.82 }, { 0, 1 } } do
		local ring = {}
		for j = 0, pans - 1 do
			local angle = (j + (i % 2) * 0.5) / pans * math.pi * 2
			local wave = 1 + ((j * 5 + i * 3) % 4 - 1.5) * 0.035
			ring[j + 1] = cf * V(math.cos(angle) * p[1] * wave * x, p[2] * y, math.sin(angle) * p[1] * wave * z)
		end
		list[i] = ring
	end
	m.lisse:peau(list, FARINE, { boucle = true, uni = true })
end

----------------------------------------------------------------------------------------------------
-- Les articles. base(m, léger) : la caisse vide ; pieces : ce qui y apparaît, une à une ; plein(m) : toute la récolte, en
-- simple ; compte : le volume dont les faces portent le nombre, et sa hauteur ; carton : jamais en bois

type Piece = { key: string, cf: CFrame, make: (any) -> (), etire: Vector3? }
type Article = { base: (any, boolean?) -> (), pieces: { Piece }, plein: (any) -> (), compte: { number }, haut: number, carton: boolean? }

local ARTICLES: { [string]: Article } = {}

ARTICLES.wheat = {
	base = cagette("wheat", C.paille),
	pieces = {},
	plein = function(m)
		for i = 0, 8 do
			local column, row = i % 3 - 1, i // 3 - 1
			local at = CF(column * 0.64 + row * 0.08, RIM - 0.12, row * 0.5) * tourne(row * 11, 0, column * -10) * tourne(0, i * 40, 0)
			m.lisse:tour({ { 0.13, 0, C.ble }, { 0.2, 0.32, C.ble }, { 0.13, 0.33, clair(C.ble, 0.2) }, { 0.16, 0.56, clair(C.ble, 0.35) }, { 0, 0.9 } }, at, C.ble, { pans = 4, uni = true, ouvert = true })
		end
	end,
	compte = { W / 2 + 0.09, -D / 2 - 0.09, D / 2 + 0.09 },
	haut = 0.59,
}
for i, spot in { { -0.52, -0.36, 0 }, { 0.52, 0.36, 180 }, { 0.5, -0.38, 0 }, { -0.5, 0.38, 180 } } do
	ARTICLES.wheat.pieces[i] = { key = "gerbe", cf = CF(spot[1], RIM, spot[2]) * tourne(0, spot[3], 0), make = gerbe }
end

ARTICLES.corn = {
	base = cagette("corn", SPATHE),
	pieces = {},
	plein = function(m)
		for i = 0, 5 do
			local at = CF((i % 3 - 1) * 0.66, RIM + 0.02, (i // 3 - 0.5) * 0.74) * tourne(-90 - 12, 0, i * 24 - 60)
			m.lisse:tour({ { 0.2, -0.4, SPATHE }, { 0.23, -0.05, MAIS }, { 0.17, 0.3, clair(MAIS, 0.25) }, { 0, 0.52 } }, at, SPATHE, { pans = 5, uni = true, ouvert = true })
		end
	end,
	compte = { W / 2 + 0.09, -D / 2 - 0.09, D / 2 + 0.09 },
	haut = 0.59,
}
-- Quatre épis au fond de la cagette, puis trois par-dessus
for i = 1, 7 do
	local low = i <= 4
	local x = if low then (i - 2.5) * 0.48 else (i - 6) * 0.5
	ARTICLES.corn.pieces[i] = {
		key = "mais",
		cf = CF(x, RIM + (if low then 0 else 0.24), if i % 2 == 0 then 0.06 else -0.06) * tourne(0, (i % 2) * 180 + (i * 7 % 5) * 5 - 10, 0),
		make = function(m)
			mais(m, CFrame.identity, 1)
		end,
	}
end

ARTICLES.bread = {
	base = cagette("bread", C.creme),
	pieces = {},
	plein = function(m)
		for i = 0, 5 do
			local at = CF((i % 3 - 1) * 0.68, RIM - 0.14, (i // 3 - 0.5) * 0.8) * tourne(0, i * 25, 0)
			m.lisse:tour({ { 0.27, 0, CROUTE }, { 0.35, 0.24, DOREE }, { 0.24, 0.44, clair(DOREE, 0.15) }, { 0, 0.54 } }, at, CROUTE, { pans = 6, uni = true, ouvert = true })
		end
	end,
	compte = { W / 2 + 0.09, -D / 2 - 0.09, D / 2 + 0.09 },
	haut = 0.59,
}
for i = 1, 6 do
	local x, z = ((i - 1) % 3 - 1) * 0.67, ((i - 1) // 3 - 0.5) * 0.78
	ARTICLES.bread.pieces[i] = {
		key = "pain",
		cf = CF(x, RIM - 0.14, z) * tourne(0, i * 36, 0),
		make = function(m)
			pain(m, CFrame.identity, 0.86)
		end,
	}
end

-- Bouteille de lait au bouchon rouge. cf : à son pied
local LAIT = clair(C.creme, 0.75)
local function bouteille(m: any, cf: CFrame, pans: number, simple: boolean)
	m.lisse:tour({ { 0.27, 0 }, { 0.29, 0.05 }, { 0.29, 0.56 }, { 0.14, 0.82 }, { 0.14, 0.92 }, { 0.18, 0.94, C.rouge }, { 0.18, 1.06, C.rouge }, { 0, 1.09 } }, cf, LAIT, { pans = pans, uni = simple, ouvert = simple })
	if not simple then
		m.lisse:tour({ { 0.3, 0.2 }, { 0.31, 0.22 }, { 0.31, 0.44 }, { 0.3, 0.46 } }, cf, C.turquoise, { pans = pans, uni = true, ouvert = true })
	end
end

ARTICLES.milk = {
	base = cagette("milk", C.turquoise),
	pieces = {},
	plein = function(m)
		for i = 0, 5 do
			bouteille(m, CF((i % 3 - 1) * 0.66, RIM - 0.52, (i // 3 - 0.5) * 0.76), 6, true)
		end
	end,
	compte = { W / 2 + 0.09, -D / 2 - 0.09, D / 2 + 0.09 },
	haut = 0.59,
}
for i = 1, 6 do
	ARTICLES.milk.pieces[i] = {
		key = "lait",
		cf = CF(((i - 1) % 3 - 1) * 0.66, RIM - 0.52, ((i - 1) // 3 - 0.5) * 0.76) * tourne(0, i * 40, 0),
		make = function(m)
			bouteille(m, CFrame.identity, 9, false)
		end,
	}
end

-- Petit gâteau rond : génoise, nappage rose qui déborde, crème et cerise. cf : à son pied
local function gateau(m: any, cf: CFrame, pans: number, simple: boolean, glaze: Color3)
	local sponge = C.paille:Lerp(C.creme, 0.45)
	m.lisse:tour({ { 0.29, 0, sponge }, { 0.31, 0.2, sponge }, { 0.34, 0.22 }, { 0.34, 0.3 }, { 0.27, 0.38 }, { 0, 0.4 } }, cf, glaze, { pans = pans, uni = simple, ouvert = simple })
	m.lisse:boule(V(0.17, 0.17, 0.17), cf * CF(0, 0.48, 0), C.rouge, "boule", { finesse = 0 })
	if not simple then
		for i = 0, 4 do
			m.lisse:losange(V(0.13, 0.14, 0.13), cf * tourne(0, i * 72, 0) * CF(0, 0.41, -0.2), clair(C.creme, 0.75), { uni = true })
			m.lisse:pave(V(0.1, 0.14 + (i % 2) * 0.05, 0.05), cf * tourne(0, i * 72 + 30, 0) * CF(0, 0.2, -0.32), glaze, { uni = true })
		end
	end
end
local NAPPAGES = { clair(C.rose, 0.45), clair(C.creme, 0.5) }

ARTICLES.cake = {
	base = cagette("cake", C.rose),
	pieces = {},
	plein = function(m)
		for i = 0, 5 do
			gateau(m, CF((i % 3 - 1) * 0.68, RIM - 0.14, (i // 3 - 0.5) * 0.78), 6, true, NAPPAGES[i % 2 + 1])
		end
	end,
	compte = { W / 2 + 0.09, -D / 2 - 0.09, D / 2 + 0.09 },
	haut = 0.59,
}
for i = 1, 6 do
	ARTICLES.cake.pieces[i] = {
		key = "gateau" .. i % 2,
		cf = CF(((i - 1) % 3 - 1) * 0.68, RIM - 0.14, ((i - 1) // 3 - 0.5) * 0.78) * tourne(0, i * 50, 0),
		make = function(m)
			gateau(m, CFrame.identity, 10, false, NAPPAGES[(i - 1) % 2 + 1])
		end,
	}
end

ARTICLES.egg = {
	base = boite,
	pieces = {},
	plein = function(m)
		rangs(function(i, x, z)
			oeuf(m, CF(x, PLAT, z), if i % 3 == 0 then C.creme else clair(C.creme, 0.4), 6, false)
		end)
	end,
	compte = { BOITE[1] + 0.07, BOITE[2] - 0.07, BOITE[3] + 0.07 },
	haut = 0.26,
	carton = true,
}
rangs(function(i, x, z)
	ARTICLES.egg.pieces[i] = {
		key = "oeuf",
		cf = CF(x, PLAT, z) * tourne((i * 37 % 13) - 6, i * 40, (i * 53 % 13) - 6),
		make = function(m)
			oeuf(m, CFrame.identity, clair(C.creme, 0.4), 10, true)
		end,
	}
end)

ARTICLES.flour = {
	base = sac,
	pieces = {},
	plein = function(m)
		tas(m, CF(0, BORD, 0), 0.82, 0.5, 0.64, 6)
	end,
	compte = { SAC[1] + 0.07, SAC[2] - 0.07, SAC[3] + 0.07 },
	haut = 0.64,
}
for i, high in { 0.1, 0.22, 0.36, 0.52 } do
	ARTICLES.flour.pieces[i] = {
		key = "farine",
		cf = CF(0, BORD - 0.01, 0) * tourne(0, i * 31, 0),
		make = function(m)
			tas(m, CFrame.identity, 1, 1, 1, 10)
		end,
		etire = V(0.74 - math.abs(math.sin(math.rad(i * 31))) * 0.1, high, 0.7),
	}
end

----------------------------------------------------------------------------------------------------

-- Le nombre, sur les quatre faces d'une pièce invisible posée devant les étiquettes
local function compteur(model: Model, article: Article, cf: CFrame)
	local x, front, back = article.compte[1], article.compte[2], article.compte[3]
	local panel = Bloc.ghost(Bloc.part(model, V(x * 2, TAG.Y, back - front), cf * CF(0, article.haut, (front + back) / 2), C.creme))
	panel.Name = "Compteur"
	panel.Transparency = 1
	for _, side in { Enum.NormalId.Front, Enum.NormalId.Back, Enum.NormalId.Left, Enum.NormalId.Right } do
		local gui = Instance.new("SurfaceGui")
		gui.Face = side
		gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
		gui.PixelsPerStud = 60
		gui.LightInfluence = 1
		gui.MaxDistance = COMPTE
		local count = Instance.new("TextLabel")
		count.Name = "Compte"
		count.AnchorPoint = Vector2.new(0.5, 0.5)
		count.Position = UDim2.new(0.5, 14, 0.5, 0)
		count.Size = UDim2.fromOffset(34, 30)
		count.BackgroundTransparency = 1
		count.Font = Enum.Font.FredokaOne
		count.TextColor3 = C.encre
		count.TextScaled = true
		count.Parent = gui
		gui.Parent = panel
	end
end

-- Pose la caisse vide, et teinte ce qui doit l'être. cf : dessous de la caisse
local function poser(model: Model, crate: any, cf: CFrame, leger: boolean): { [string]: BasePart }
	local article, style = ARTICLES[crate.item], styleOf(crate)
	local parts = Bloc.moule(model, `caisse:{crate.item}{if leger then ":simple" else ""}`, cf, function(m)
		article.base(m, leger)
		if leger then
			article.plein(m)
		end
	end, { teinte = { bois = style.color, mur = Bloc.rgb(Config.Rarities[crate.rarity].color) } })
	local body = parts.bois
	if body then
		body.Material = if article.carton and style.material == WOOD then SMOOTH else style.material
		body.Reflectance = if style.material == METAL then 0.08 else 0
	end
	return parts
end

-- Le repère du modèle est le centre de la caisse. Pas de pièce pendant l'essai du démarrage
local function centrer(model: Model, root: BasePart?, cf: CFrame)
	if root then
		root.PivotOffset = root.CFrame:ToObjectSpace(cf)
		model.PrimaryPart = root
	end
end

-- Met à jour le nombre affiché et la récolte visible
function Caisse.update(model: Model, crate: any)
	Cagette.fill(model, crate.n, crate.cap)
end

-- La même en trois pièces, toujours pleine et sans nombre : gros chargements et convoyeurs. La pièce « Rarete » porte la
-- couleur de la rareté
function Caisse.light(parent: Instance, crate: any, cf: CFrame): Model
	local model = Bloc.model(parent, "Caisse")
	local parts = poser(model, crate, cf * CF(0, -Caisse.SIZE.Y / 2, 0), true)
	if parts.mur then
		parts.mur.Name = "Rarete"
	end
	centrer(model, parts.lisse, cf)
	return model
end

-- cf : centre de la caisse
function Caisse.build(parent: Instance, crate: any, cf: CFrame): Model
	local model = Bloc.model(parent, "Caisse")
	local article = ARTICLES[crate.item]
	local base = cf * CF(0, -Caisse.SIZE.Y / 2, 0)
	local parts = poser(model, crate, base, false)
	centrer(model, parts.lisse, cf)
	model:SetAttribute("Pieces", #article.pieces)
	for i, piece in article.pieces do
		for _, part in Bloc.moule(model, "caisse:dedans:" .. piece.key, base * piece.cf, piece.make, { etire = piece.etire }) do
			part:SetAttribute("Rang", i)
		end
	end
	compteur(model, article, base)
	Caisse.update(model, crate)
	return model
end

-- La i-ème caisse d'un chargement : les premières en détail, les suivantes plus simples. Un camion plein en
-- porte des dizaines.
function Caisse.loaded(parent: Instance, crate: any, cf: CFrame, i: number): Model
	if i <= Caisse.DETAILED then
		return Caisse.build(parent, crate, cf)
	end
	return Caisse.light(parent, crate, cf)
end

-- Construit à blanc les caisses de cet article, quelles que soient leur rareté et leur contenance
function Caisse.essai(parent: Instance, item: string)
	local crate = { item = item, rarity = 1, n = 0, cap = Config.CrateSize }
	Caisse.build(parent, crate, CFrame.identity)
	Caisse.light(parent, crate, CFrame.identity)
end

-- Ont-elles toutes leurs formes ? Sinon, elles se fabriquent avant les autres (voir Formes.prete)
function Caisse.prete(item: string): boolean
	return Formes.prete("caisse." .. item, function(bin)
		Caisse.essai(bin, item)
	end, true)
end

return Caisse
