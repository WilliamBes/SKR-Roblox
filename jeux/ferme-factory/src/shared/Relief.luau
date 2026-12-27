-- Le pays autour de la carte : la rivière qui en fait le tour, les falaises et leurs gorges, le massif et ses sommets.
-- Calculs purs, une seule source pour les modèles (Modeles/Vallee, Modeles/Montagnes), l'eau vive (client/Eaux), la forêt
-- et les murs invisibles. Réglages : Config.Relief.
--
-- Un lieu se donne par son angle vu du centre de la carte, en degrés (0 vers +X, derrière la première ferme ; 90 vers +Z),
-- et sa distance au centre. Le sol des fermes est à la hauteur 0.
local Hasard = require("./Hasard")
local Sommets = require("./Sommets")

local Relief = {}

-- Un point du pied de la falaise. nx, nz : direction du rocher, à l'horizontale
export type Pied = {
	x: number,
	z: number,
	nx: number,
	nz: number,
	angle: number,
	long: number, -- longueur parcourue depuis le premier point
	haut: number, -- hauteur de la falaise
	plage: number, -- largeur de la grève, devant
	retrait: number, -- bastion en avant (négatif) ou anse en arrière
	talus: number, -- penchant à devenir une pente plutôt qu'une paroi (voir Config.Relief.talus)
	libre: number, -- 0 : à pic (cascade, glacier) ; 1 : la falaise prend toutes les formes
	ocre: number, -- 0 : roche grise ; 1 : roche chaude des canyons
	glace: boolean, -- front du glacier
	bonds: number?, -- où tombe une cascade : le nombre de sauts qu'elle y fait
	gorge: any?, -- la gorge dont il fait partie
	terrasse: boolean?, -- un chalet s'y tient
}
export type Point = Sommets.Point
type Grille = Sommets.Grille

local rad, cos, sin = math.rad, math.cos, math.sin

-- Les autres modules du pays s'en servent aussi
local doux, bruit = Hasard.doux, Hasard.bruit
Relief.doux, Relief.bruit, Relief.hasard, Relief.courbe = doux, bruit, Hasard.tirage, Hasard.courbe

-- Bruit qui se referme sur lui-même après un tour
local function autour(angle: number, detail: number, graine: number): number
	return bruit(cos(rad(angle)) * detail, sin(rad(angle)) * detail, graine)
end

-- Distance du centre à la rive de la rivière, côté fermes
function Relief.rive(config: any, angle: number): number
	return Relief.courbe(config.Relief.rive, angle) + autour(angle, 5, 2.7) * 5
end

-- Distance du centre au pied des falaises, hors des gorges
function Relief.base(config: any, angle: number): number
	return Relief.rive(config, angle) + Relief.courbe(config.Relief.large, angle) + autour(angle, 9, 8.1) * 4
end

-- De combien (x, z) est à l'intérieur des terres : négatif dans la rivière et au-delà
function Relief.terre(config: any, x: number, z: number): number
	return Relief.rive(config, math.deg(math.atan2(z, x))) - math.sqrt(x * x + z * z)
end

-- 1 devant un lac, 0 le long de la rivière
function Relief.lac(config: any, angle: number): number
	return doux((Relief.courbe(config.Relief.large, angle) - 60) / 40)
end

-- L'herbe pousse en (x, z) : ni sur la berge, ni sur le sable des lacs. marge : studs de plus
function Relief.herbe(config: any, x: number, z: number, marge: number?): boolean
	return Relief.terre(config, x, z) > 3 + (marge or 0) + Relief.lac(config, math.deg(math.atan2(z, x))) * 7
end

-- Distance du centre au bord des terrains déjà couverts (village et fermes), dans la direction angle
function Relief.lisiere(config: any, angle: number): number
	local map = config.Map
	local village = map.ring + map.roadWidth / 2 + map.sidewalk
	local far = map.farmDistance + map.farmDepth / 2
	-- Les quatre quarts se ressemblent : on se ramène à la ferme la plus proche, entre -45 et 45 degrés de son axe. Du côté
	-- positif, ses bâtiments
	local a = (angle + 45) % 90 - 45
	local half = if a > 0 then -map.farmSides[1] else map.farmSides[2]
	a = rad(math.abs(a))
	if math.tan(a) * far <= half then
		return far / cos(a)
	elseif math.tan(a) * village <= math.min(half, village - 0.01) then
		return half / sin(a)
	end
	return village / cos(a)
end

----------------------------------------------------------------------------------------------------
-- Gorges

-- Ligne { u, v, w } adoucie, un point tous les pas studs environ
local function adoucir(points: { { number } }, pas: number): { { number } }
	local result = {}
	for i = 1, #points - 1 do
		local a, b, c, d = points[math.max(i - 1, 1)], points[i], points[i + 1], points[math.min(i + 2, #points)]
		local count = math.max(1, math.round(math.sqrt((c[1] - b[1]) ^ 2 + (c[2] - b[2]) ^ 2) / pas))
		for k = 0, count - 1 do
			local t = k / count
			local point = {}
			for n = 1, 3 do
				point[n] = b[n] + (c[n] - a[n]) * t / 2 + (a[n] - 2.5 * b[n] + 2 * c[n] - d[n] / 2) * t * t + (1.5 * (b[n] - c[n]) + (d[n] - a[n]) / 2) * t * t * t
			end
			table.insert(result, point)
		end
	end
	table.insert(result, table.clone(points[#points]))
	return result
end

-- Un point du milieu d'une gorge : direction vers le fond, demi-largeur, distance depuis l'entrée, hauteur des parois à
-- gauche (-1) et à droite (1)
type Axe = { x: number, z: number, tx: number, tz: number, w: number, u: number, hauts: { [number]: number } }
export type Gorge = {
	reglage: any,
	axe: { Axe },
	x: number, -- le rond qui la contient toute
	z: number,
	rayon: number,
}

local function gorge(config: any, reglage: any): Gorge
	local base = Relief.base(config, reglage.angle)
	local ux, uz = cos(rad(reglage.angle)), sin(rad(reglage.angle))
	local ligne = adoucir(reglage.axe, 13)
	local axe = {}
	for i, p in ligne do
		local before, after = ligne[math.max(i - 1, 1)], ligne[math.min(i + 1, #ligne)]
		local du, dv = after[1] - before[1], after[2] - before[2]
		local length = math.sqrt(du * du + dv * dv)
		du, dv = du / length, dv / length
		-- La falaise monte peu à peu jusqu'aux parois du fond
		local deep = doux(p[1] / 90)
		local haut = Relief.courbe(config.Relief.falaise, reglage.angle) * (1 - deep) + reglage.haut * deep
		local hauts = {}
		for _, s in { -1, 1 } do
			hauts[s] = haut * (1 + bruit(p[1] * 0.02, s * 4.4, reglage.angle) * 0.1)
		end
		axe[i] = {
			x = ux * (base + p[1]) - uz * p[2],
			z = uz * (base + p[1]) + ux * p[2],
			tx = ux * du - uz * dv,
			tz = uz * du + ux * dv,
			w = p[3],
			u = p[1],
			hauts = hauts,
		}
	end
	local first, last = axe[1], axe[#axe]
	local x, z, rayon = (first.x + last.x) / 2, (first.z + last.z) / 2, 0
	for _, p in axe do
		rayon = math.max(rayon, math.sqrt((p.x - x) ^ 2 + (p.z - z) ^ 2) + p.w)
	end
	return { reglage = reglage, axe = axe, x = x, z = z, rayon = rayon }
end

-- Distance de (x, z) à la paroi de la gorge la plus proche, négative dans le vide, et hauteur de cette paroi ; loin de
-- toutes, math.huge
local PLATEAU = 260
local function vide(gorges: { Gorge }, x: number, z: number): (number, number)
	local best, haut = math.huge, 0
	for _, g in gorges do
		if (x - g.x) ^ 2 + (z - g.z) ^ 2 < (g.rayon + PLATEAU) ^ 2 then
			for _, p in g.axe do
				local d = math.sqrt((x - p.x) ^ 2 + (z - p.z) ^ 2) - p.w
				if d < best then
					best, haut = d, p.hauts[if (z - p.z) * p.tx - (x - p.x) * p.tz < 0 then -1 else 1]
				end
			end
		end
	end
	return best, haut
end

----------------------------------------------------------------------------------------------------
-- Falaises : six étages de roche, chacun découpé en blocs à lui. Une fissure ne dépasse donc jamais son étage. Par endroits,
-- un étage devient une pente boisée, un replat une terrasse, un bloc avance ou manque

local PAS = 13 -- studs entre deux colonnes de rocher
local ETAGES = { 0.17, 0.33, 0.5, 0.67, 0.85, 1 } -- haut de chaque étage, en part de la falaise
local REPLATS = { 4, 2.5, 7, 2.5, 5 } -- largeur des replats entre deux étages
local HAUT = 14 -- rang du haut de la paroi
local BIAIS = 1.5 -- studs dont la roche peut reculer par stud le long du pied
Relief.HAUT = HAUT

-- Un bloc : jusqu'où il va le long du pied, de combien il avance, dépasse et penche
type Bloc = { fin: number, avance: number, cran: number, penche: number }
type Blocs = { { Bloc } } -- un rang par étage

local function decouper(long: number): Blocs
	local tirage = Relief.hasard(23)
	local blocs: Blocs = {}
	for t = 1, #ETAGES do
		local line = {}
		local fin = -tirage() * 40
		while fin < long + 60 do
			fin += 22 + tirage() ^ 1.5 * 70
			table.insert(line, { fin = fin, avance = (tirage() - 0.5) * 13, cran = (tirage() - 0.5) * 0.09, penche = tirage() ^ 2 * 0.3 })
		end
		blocs[t] = line
	end
	return blocs
end

-- Le bloc de l'étage t à long studs du départ, et son numéro
local function bloc(blocs: Blocs, t: number, long: number): (Bloc, number)
	local line = blocs[t]
	local low, high = 1, #line
	while low < high do
		local middle = (low + high) // 2
		if line[middle].fin < long then
			low = middle + 1
		else
			high = middle
		end
	end
	return line[low], low
end

-- Numéro du bloc de l'étage t à long studs du départ : chacun a sa teinte
function Relief.bloc(blocs: Blocs, t: number, long: number): number
	local _, rang = bloc(blocs, t, long)
	return rang
end

local function pied(config: any, gorges: { Gorge }): { Pied }
	local relief = config.Relief
	local tirage = Relief.hasard(11)
	local list: { any } = {}
	local function add(x: number, z: number, haut: number, plage: number, ocre: number, g: Gorge?)
		table.insert(list, { x = x, z = z, haut = haut, plage = plage, ocre = ocre, gorge = g, glace = false, retrait = 0 })
	end
	-- Les gorges ouvrent la falaise : de tel angle à tel angle, on passe par leurs parois
	local ouvertures = {}
	for _, g in gorges do
		local first = g.axe[1]
		local half = math.deg(math.asin(first.w / math.sqrt(first.x ^ 2 + first.z ^ 2)))
		table.insert(ouvertures, { from = g.reglage.angle - half, to = g.reglage.angle + half, gorge = g })
	end
	local angle = 0
	while angle < 360 do
		local opening = nil
		for _, o in ouvertures do
			if angle > o.from and angle < o.to then
				opening = o
			end
		end
		if opening then
			local g: Gorge = opening.gorge
			local reglage = g.reglage
			local function side(s: number, p: any)
				local deep = doux(p.u / 90)
				add(p.x - s * p.tz * p.w, p.z + s * p.tx * p.w, p.hauts[s], 7 - deep * 3, if reglage.ocre then 0.55 + deep * 0.45 else 0, g)
			end
			for _, p in g.axe do
				side(-1, p)
			end
			local last = g.axe[#g.axe]
			for _, turn in { -60, -30, 0, 30, 60 } do
				local c, s = cos(rad(turn)), sin(rad(turn))
				add(last.x + (last.tx * c - last.tz * s) * last.w, last.z + (last.tz * c + last.tx * s) * last.w, reglage.haut, 4, if reglage.ocre then 1 else 0, g)
			end
			for i = #g.axe, 1, -1 do
				side(1, g.axe[i])
			end
			angle = opening.to
		else
			local r = Relief.base(config, angle)
			local ocre = 0
			for _, g in gorges do
				if g.reglage.ocre then
					local away = math.abs((angle - g.reglage.angle + 180) % 360 - 180)
					ocre = math.max(ocre, 0.55 * (1 - doux((away - 6) / 16)))
				end
			end
			local haut = Relief.courbe(relief.falaise, angle) * (1 + autour(angle, 11, 5.5) * 0.24 + autour(angle, 27, 2.2) * 0.12)
			add(cos(rad(angle)) * r, sin(rad(angle)) * r, haut, 9 + autour(angle, 16, 3.3) * 6, ocre)
		end
		angle += math.deg(PAS * (0.78 + tirage() * 0.44) / Relief.base(config, angle))
	end

	-- La bouche de chaque gorge, de part et d'autre
	local coins = {}
	for _, g in gorges do
		local first = g.axe[1]
		for _, s in { -1, 1 } do
			table.insert(coins, { first.x - s * first.tz * first.w, first.z + s * first.tx * first.w })
		end
	end

	local count = #list
	local long = 0
	for i, p in list do
		local before, after = list[(i - 2) % count + 1], list[i % count + 1]
		p.angle = math.deg(math.atan2(p.z, p.x)) % 360
		local tx, tz = after.x - before.x, after.z - before.z
		local length = math.max(math.sqrt(tx * tx + tz * tz), 1e-3)
		p.nx, p.nz = tz / length, -tx / length
		p.long = long
		long += math.sqrt((after.x - p.x) ^ 2 + (after.z - p.z) ^ 2)
		-- À pic au fond des gorges, à leur bouche et près des cascades ; ailleurs, la falaise fait ce qu'elle veut
		p.libre = if p.gorge then 0.4 else 1
		for _, chute in relief.chutes do
			if not chute.gorge and not p.gorge then
				local away = rad(math.abs((p.angle - chute.angle + 180) % 360 - 180)) * math.sqrt(p.x * p.x + p.z * p.z)
				p.libre = math.min(p.libre, doux((away - chute.large / 2 - 14) / 55))
			end
		end
		for _, coin in coins do
			p.libre = math.min(p.libre, doux((math.sqrt((p.x - coin[1]) ^ 2 + (p.z - coin[2]) ^ 2) - 12) / 60))
		end
		p.talus = Relief.courbe(relief.talus, p.angle) * p.libre
		-- De grands bastions et de grandes anses ; jamais loin devant : la rivière garde sa place
		p.retrait = if p.gorge then 0 else 9 + bruit(long * 0.0085, 4.4) * 21
		for _, glacier in relief.glaciers do
			local away = math.abs((p.angle - glacier.angle + 180) % 360 - 180)
			if away < glacier.demi then
				p.glace, p.haut, p.retrait, p.ocre, p.talus, p.libre = true, glacier.front * (0.86 + tirage() * 0.28), (tirage() * 2 - 1) * 3.4, 0, 0, 0
			end
		end
	end
	return list
end

-- Profil de la falaise au point p de son pied : { recul, hauteur } de chaque rang, de l'eau au bois du sommet, puis jusque
-- derrière. Le rang d'un point y a toujours le même sens (voir Relief.COUCHES)
local function profil(p: any, blocs: Blocs): { { number } }
	local first = p.retrait
	local rows = {}
	local low = 1.6 + bruit(p.long * 0.04, 6.2) * 1.2
	if p.bonds then
		-- Une cascade tombe dans l'eau, sans grève devant elle
		low = -4
		rows = { { first - 8, -7 }, { first - 3, -5.5 } }
	end
	local d, fond, y = -math.huge, first, low
	for t, part in ETAGES do
		local b = bloc(blocs, t, p.long)
		-- 0 : paroi, 1 : pente douce ; une pente se décale d'un étage à l'autre, elle monte en biais
		local pente = doux((p.talus + 0.62 * bruit(p.long * 0.0088 + t * 0.2, 7.7) * p.libre - 0.3) / 0.5) * (if p.gorge then 0 else 1)
		local shift = if t == #ETAGES then b.cran * 2.6 else bruit(p.long * 0.0065, t * 5.3) * 0.08 + b.cran
		local top = math.max(y + 1.5, low + (p.haut - low) * (part + shift * p.libre))
		local raideur = 0.07 + (0.08 + b.penche) * p.libre
		raideur += (1.2 - raideur) * pente
		local from = math.max(d + 0.2, fond + b.avance * p.libre * (1 - 0.7 * pente))
		if t == 1 then
			-- La grève reste devant les blocs qui avancent
			if not p.bonds then
				rows = { { math.min(-p.plage, from - 7), -3.8 }, { math.min(-p.plage * 0.42, from - 2.5), -0.9 + bruit(p.long * 0.05, 1.7) * 0.5 } }
			end
			table.insert(rows, { from, low })
		else
			table.insert(rows, { from, y + 0.35 })
			y += 0.35
		end
		d = from + (top - y) * raideur
		table.insert(rows, { d, top })
		fond += (top - y) * raideur
		y = top
		if t < #ETAGES then
			local replat = math.max(0, REPLATS[t] * (1 + 1.8 * bruit(p.long * 0.016, t * 3.7))) * (0.3 + 0.7 * p.libre)
			-- De grandes terrasses, par endroits
			replat += 24 * doux((bruit(p.long * 0.0075, t * 9.1) - 0.08) / 0.4) * p.libre * (1 - pente)
			if p.glace then
				replat = 0.4
			elseif p.bonds then
				-- Sous une cascade, un gradin large à chaque saut, et la paroi à pic entre deux
				replat = if p.bonds > 1 and t % math.ceil(#ETAGES / p.bonds) == 0 then 6.5 else 0.2
			end
			fond += replat
		end
	end
	-- Au-dessus d'une cascade, le lit de son torrent
	table.insert(rows, { d + 4, y + (if p.bonds then 0.4 else 1.6) })
	table.insert(rows, { d + 18, y + (if p.bonds then 1.2 else 3.4 + bruit(p.long * 0.03, 9.1) * 2) })
	table.insert(rows, { d + 38, y + 1 })
	table.insert(rows, { d + 46, y - 50 })
	return rows
end
-- Ce qu'est la bande qui part de chaque rang du profil
Relief.COUCHES = { "greve", "greve", "paroi", "replat", "paroi", "replat", "paroi", "replat", "paroi", "replat", "paroi", "replat", "paroi", "bord", "bord", "bord", "dos" }

-- Tous les rochers : { x, y, z } par point du pied et par rang. Les coins glissent de côté, chaque replat à sa façon : aucun
-- bord ne file du haut en bas
local function tailler(list: { Pied }, blocs: Blocs): { { { number } } }
	local count = #list
	local tirage = Relief.hasard(37)
	local result = {}
	-- Le pied de la falaise à part de chemin de son voisin (négatif : le précédent)
	local function entre(i: number, part: number): any
		local a = list[i] :: any
		local b = list[(if part < 0 then i - 2 else i) % count + 1] :: any
		local t = math.abs(part)
		if t < 0.01 or a.bonds or b.bonds or a.glace ~= b.glace or a.gorge ~= b.gorge then
			return a
		end
		local step = math.sqrt((b.x - a.x) ^ 2 + (b.z - a.z) ^ 2)
		local p = { gorge = a.gorge, glace = a.glace, bonds = nil, long = a.long + part * step }
		for _, key in { "x", "z", "nx", "nz", "haut", "plage", "retrait", "talus", "libre" } do
			p[key] = a[key] + (b[key] - a[key]) * t
		end
		return p
	end
	type Coin = { p: any, at: number, d: number, y: number } -- son pied, sa place en colonnes, son recul, sa hauteur
	local coins: { { Coin } } = {}
	for i = 1, count do
		local rows: { Coin } = {}
		-- Les deux bords d'un replat glissent ensemble : rien ne surplombe le vide
		for replat = 0, #ETAGES + 1 do
			local part = if replat == 0 or replat > #ETAGES then 0 else (replat % 2 - 0.5) * 0.5 + (tirage() - 0.5) * 0.4
			local p = entre(i, part)
			local coupe = profil(p, blocs)
			for k = if replat == 0 then 1 else replat * 2 + 2, if replat == 0 then 3 elseif replat > #ETAGES then #Relief.COUCHES + 1 else replat * 2 + 3 do
				-- Un coin ne passe jamais sous celui d'avant
				local y = if k > 3 and k <= HAUT + 2 then math.max(coupe[k][2], rows[k - 1].y) else coupe[k][2]
				rows[k] = { p = p, at = if p == list[i] then i else i + part, d = coupe[k][1], y = y }
			end
		end
		coins[i] = rows
	end
	-- D'une colonne à la suivante, la roche ne recule que de biais : ni grotte, ni trou derrière un bastion
	for k = 3, #Relief.COUCHES + 1 do
		for _, sens in { 1, -1 } do
			for n = 1, count + 9 do
				local i = (sens * n) % count + 1
				local voisin = (i - 1 - sens) % count + 1
				local coin, pres = coins[i][k], coins[voisin][k]
				if not coin.p.bonds and not coin.p.gorge and not pres.p.gorge then
					local ecart = math.abs(coin.at - pres.at)
					coin.d = math.min(coin.d, pres.d + BIAIS * PAS * math.min(ecart, count - ecart))
				end
			end
		end
	end
	for i, rows in coins do
		result[i] = {}
		for k, coin in rows do
			result[i][k] = { coin.p.x + coin.p.nx * coin.d, coin.y, coin.p.z + coin.p.nz * coin.d }
		end
	end
	return result
end

----------------------------------------------------------------------------------------------------

export type Dessin = {
	gorges: { Gorge },
	pied: { Pied },
	blocs: Blocs,
	roches: { { { number } } }, -- { x, y, z } par point du pied et par rang (voir Relief.COUCHES)
	massif: Grille,
	lointain: Grille,
	chutes: { Chute },
}
export type Chute = {
	points: { { number } }, -- { x, y, z } du haut vers le bas
	torrent: { { { number } } }, -- celui qui l'alimente, de la montagne au haut de la chute : bord, milieu et autre bord de l'eau
	large: number,
	nx: number, -- direction du rocher
	nz: number,
}

-- Les falaises s'abaissent et se creusent où l'eau passe. Renvoie, pour chaque chute, le point du pied où elle tombe
local function creuser(config: any, list: { Pied }, blocs: Blocs): { number }
	local places = {}
	local count = #list
	for n, chute in config.Relief.chutes do
		local best, near = 1, math.huge
		for i, p in list do
			local d
			if chute.gorge then
				-- Au fond de la gorge : là où elle se referme
				d = if p.gorge and p.gorge.reglage.angle == chute.angle then -math.sqrt(p.x ^ 2 + p.z ^ 2) else math.huge
			else
				d = if p.gorge then math.huge else math.abs((p.angle - chute.angle + 180) % 360 - 180)
			end
			if d < near then
				best, near = i, d
			end
		end
		places[n] = best
		-- L'échancrure : ses bords gardent leur hauteur, son fond est un mur droit, tout du long derrière l'eau
		local milieu = list[best]
		local reach = math.ceil((chute.large / 2 + 9) / PAS)
		local haut = milieu.haut - 5
		local recul = if chute.gorge then nil else profil(milieu, blocs)[HAUT][1] + 3
		for k = 1 - reach, reach - 1 do
			local p = list[(best + k - 1) % count + 1]
			-- Derrière l'eau, le mur est lisse ; à côté, il reprend un peu de relief
			local libre = if math.abs(k) * PAS > chute.large / 2 + 4 then 0.28 else 0
			p.nx, p.nz, p.haut, p.bonds, p.talus, p.libre, p.retrait = milieu.nx, milieu.nz, haut, chute.bonds, 0, libre, 0
		end
		-- Au fond d'une gorge, il reste au bord de l'eau
		local fond = if recul then recul - profil(milieu, blocs)[HAUT][1] else 4
		for k = 1 - reach, reach - 1 do
			local p = list[(best + k - 1) % count + 1]
			p.retrait = fond + (milieu.x - p.x) * milieu.nx + (milieu.z - p.z) * milieu.nz
		end
		-- La falaise descend vers elle des deux côtés : aucune lame de roche ne la domine
		for k = reach, reach + 4 do
			for _, voisin in { best + k, best - k } do
				local p = list[(voisin - 1) % count + 1]
				if not p.gorge and not p.bonds then
					p.haut = haut + 7 + (p.haut - haut - 7) * doux((k - reach + 0.5) / 5)
				end
			end
		end
	end
	return places
end

-- Hauteur de la facette au-dessus de (x, z) : celle du triangle qui le couvre
local function facette(a: Point, b: Point, c: Point, x: number, z: number): number?
	local det = (b.z - c.z) * (a.x - c.x) + (c.x - b.x) * (a.z - c.z)
	if math.abs(det) < 1e-6 then
		return nil
	end
	local u = ((b.z - c.z) * (x - c.x) + (c.x - b.x) * (z - c.z)) / det
	local v = ((c.z - a.z) * (x - c.x) + (a.x - c.x) * (z - c.z)) / det
	if u < -0.01 or v < -0.01 or u + v > 1.01 then
		return nil
	end
	return u * a.y + v * b.y + (1 - u - v) * c.y
end

-- Le torrent qui alimente une chute : on remonte la montagne pas à pas, toujours par le plus bas, posé sur ses facettes.
-- (x, y, z) : le haut de la chute, large de tant de studs ; nx, nz : vers la montagne
local PAS_TORRENT, LONG_TORRENT = 11, 13
local function torrent(massif: Grille, x: number, y: number, z: number, nx: number, nz: number, large: number): { { { number } } }
	-- Les mailles des environs seulement
	local pres = {}
	for k = 1, #massif - 2 do
		for i = 1, #massif[1] - 1 do
			local a = massif[k][i]
			if (a.x - x) ^ 2 + (a.z - z) ^ 2 < 230 * 230 then
				local b, c, d = massif[k][i + 1], massif[k + 1][i + 1], massif[k + 1][i]
				table.insert(pres, if a.pli then { a, b, c } else { a, b, d })
				table.insert(pres, if a.pli then { a, c, d } else { b, c, d })
			end
		end
	end
	-- Près de la chute, le lit creusé dans la falaise
	local function sol(px: number, pz: number): number
		local top = if (px - x) * nx + (pz - z) * nz < PAS_TORRENT * 2 then y - 0.8 else -math.huge
		for _, t in pres do
			if math.abs(t[1].x - px) + math.abs(t[1].z - pz) < 90 then
				top = math.max(top, facette(t[1], t[2], t[3], px, pz) or -math.huge)
			end
		end
		return top
	end
	local axe = { { x, z, nx, nz } }
	local px, pz, py = x, z, y
	local dx, dz = nx, nz
	for step = 1, LONG_TORRENT do
		local best, h, vx, vz = math.huge, 0, 0, 0
		-- Tout droit dans son lit, puis à son gré
		local virage = math.clamp(step - 2, 0, 2)
		for turn = -virage, virage do
			local c, s = cos(turn * 0.4), sin(turn * 0.4)
			local tx, tz = dx * c - dz * s, dz * c + dx * s
			local top = sol(px + tx * PAS_TORRENT, pz + tz * PAS_TORRENT)
			-- Il préfère filer droit vers la montagne
			local cost = top + math.abs(turn) * 1.2 + (1 - tx * nx - tz * nz) * 9
			if top > -1000 and cost < best then
				best, h, vx, vz = cost, top, tx, tz
			end
		end
		if best == math.huge or h - py > PAS_TORRENT * 1.4 then
			break -- la paroi : c'est là qu'il naît
		end
		px, pz, py, dx, dz = px + vx * PAS_TORRENT, pz + vz * PAS_TORRENT, h, vx, vz
		table.insert(axe, { px, pz, dx, dz })
	end
	-- Le lit épouse le sol sur toute sa largeur, un point tous les demi-pas ; l'eau ne remonte jamais
	local rows = {}
	local count = (#axe - 1) * 2
	local eau = -math.huge
	for n = 0, count do
		local a, b = axe[n // 2 + 1], axe[math.min(n // 2 + 2, #axe)]
		local t = n % 2 / 2
		local mx, mz, tx, tz = a[1] + (b[1] - a[1]) * t, a[2] + (b[2] - a[2]) * t, a[3] + b[3], a[4] + b[4]
		local length = math.sqrt(tx * tx + tz * tz)
		local part = n / math.max(count, 1)
		-- Il naît d'un filet et s'élargit jusqu'à la chute, même quand il est court
		local wide = large * 0.8 + (math.min(large, 9) * (1 - 0.65 * part) - large * 0.8) * doux(n / math.min(4, math.max(count, 1)))
		if n == count then
			wide *= 0.25
		end
		local row, bas = {}, math.huge
		for s = -1, 1 do
			local bx, bz = mx - tz / length * wide / 2 * s, mz + tx / length * wide / 2 * s
			local h = sol(bx, bz)
			for _, e in { -2.6, 2.6 } do
				h = math.max(h, sol(bx + tx / length * e, bz + tz / length * e))
			end
			row[s + 2] = { bx, if n == 0 then y else h + 0.8, bz }
			bas = math.min(bas, h)
		end
		-- Au pied d'une pente raide, l'eau passe sous la berge au lieu d'y grimper
		for _, bord in row do
			bord[2] = math.min(bord[2], row[2][2] + 1.5)
		end
		-- L'eau ne remonte jamais vers la chute, et se creuse dans les bosses de travers
		eau = math.max(eau, bas)
		for _, bord in row do
			bord[2] = math.max(bord[2], eau)
		end
		table.insert(rows, 1, row)
	end
	return rows
end

-- Le point du pied des falaises dans la direction angle, hors des gorges
function Relief.colonne(list: { Pied }, angle: number): number
	local best, near = 1, math.huge
	for i, p in list do
		local away = math.abs((p.angle - angle + 180) % 360 - 180)
		if away < near and not p.gorge then
			best, near = i, away
		end
	end
	return best
end

-- Sous chaque chalet, le haut de la falaise est droit et plat
local TERRASSE = 27 -- studs de chaque côté
local function terrasses(config: any, list: { Pied }, roches: { { { number } } })
	for _, angle in config.Relief.chalets do
		local best = Relief.colonne(list, angle)
		local c, modele = list[best], roches[best]
		local function fond(point: { number }): number
			return (point[1] - c.x) * c.nx + (point[3] - c.z) * c.nz
		end
		for n = best - 4, best + 4 do
			local i = (n - 1) % #list + 1
			local p, rows = list[i], roches[i]
			local cote = (p.z - c.z) * c.nx - (p.x - c.x) * c.nz
			if math.abs(cote) < TERRASSE and not p.gorge and not p.bonds then
				p.terrasse = true
				for k = HAUT, #rows do
					local d = fond(modele[k])
					rows[k] = { c.x + c.nx * d - c.nz * cote, modele[k][2], c.z + c.nz * d + c.nx * cote }
				end
				-- Les étages du dessous restent dessous
				for k = HAUT - 1, 4, -1 do
					local trop = fond(rows[k]) - fond(rows[k + 1]) + 0.3
					if trop > 0 then
						rows[k][1] -= c.nx * trop
						rows[k][3] -= c.nz * trop
					end
					rows[k][2] = math.min(rows[k][2], rows[k + 1][2])
				end
			end
		end
	end
end

-- D'où part la montagne, derrière le dernier rocher des falaises : distance et hauteur, dans chaque direction
local function lisieres(list: { Pied }, roches: { { { number } } }): Sommets.Depart
	local seuils: { { number } } = {}
	for a = 0, 359 do
		local loin, total, weight = 0, 0, 0
		for i, p in list do
			local away = math.abs((p.angle - a + 180) % 360 - 180)
			if away < 1.6 and not p.gorge then
				local bord = roches[i][16]
				-- Elle laisse sa place à un chalet
				loin = math.max(loin, math.sqrt(bord[1] * bord[1] + bord[3] * bord[3]) + (if p.terrasse then 16 else 0))
				total += bord[2] * (1.7 - away)
				weight += 1.7 - away
			end
		end
		seuils[a] = if weight > 0 then { loin - 6, total / weight - 1.5 } else {}
	end
	-- Devant une gorge : d'un bord à l'autre
	for a = 0, 359 do
		if #seuils[a] == 0 then
			local before, after = a - 1, a + 1
			while #seuils[before % 360] == 0 do
				before -= 1
			end
			while #seuils[after % 360] == 0 do
				after += 1
			end
			local from, to, t = seuils[before % 360], seuils[after % 360], (a - before) / (after - before)
			seuils[a] = { from[1] + (to[1] - from[1]) * t, from[2] + (to[2] - from[2]) * t }
		end
	end
	return function(angle: number): (number, number)
		local at = angle % 360
		local a = math.floor(at)
		local from, to, t = seuils[a], seuils[(a + 1) % 360], at - a
		return from[1] + (to[1] - from[1]) * t, from[2] + (to[2] - from[2]) * t
	end
end

-- Une falaise en retrait de ses voisines n'atteint pas la montagne : ses deux derniers rangs s'étirent jusque dessous
local function rejoindre(list: { Pied }, roches: { { { number } } }, haut: Sommets.Depart)
	for i = 1, #list do
		local bord = roches[i][17]
		local loin = math.sqrt(bord[1] * bord[1] + bord[3] * bord[3])
		local start, low = haut(math.deg(math.atan2(bord[3], bord[1])))
		if loin < start + 24 then
			for k, plus in { 24, 34 } do
				local part = (start + plus) / loin
				roches[i][16 + k] = { bord[1] * part, if k == 1 then low - 5 else low - 60, bord[3] * part }
			end
		end
	end
end

local caches: { [any]: Dessin } = {}

-- Tout le pays, calculé une fois
function Relief.dessiner(config: any): Dessin
	local known = caches[config]
	if known then
		return known
	end
	local relief = config.Relief
	local gorges = {}
	for _, reglage in relief.gorges do
		table.insert(gorges, gorge(config, reglage))
	end
	local list = pied(config, gorges)
	local last = list[#list]
	local blocs = decouper(last.long)
	local places = creuser(config, list, blocs)
	local roches = tailler(list, blocs)
	terrasses(config, list, roches)
	local haut = lisieres(list, roches)
	rejoindre(list, roches, haut)

	-- Le massif sort de dessous les derniers rochers, monte en pente boisée, puis en roche jusqu'aux sommets
	local massif = Sommets.chaine(relief.massif, 5, haut, function(x, y, z, angle)
		-- Le glacier : une vallée en auge entre deux sommets
		for _, glacier in relief.glaciers do
			local away = math.abs((angle - glacier.angle + 180) % 360 - 180) / glacier.demi
			if away < 1.8 then
				local r, start = math.sqrt(x * x + z * z), Relief.base(config, angle) + 20
				local t = math.clamp((r - start) / (glacier.fond - start), 0, 1)
				-- Une langue plate, une chute de glace, un replat, puis le cirque : ses bords se relèvent, sa crête ondule
				local bed = glacier.front - 3 + Hasard.rampe(glacier.profil, t) + (bruit(x * 0.021, z * 0.021, 23) * 26 + math.min(away, 1) ^ 2 * 46) * doux((t - 0.55) / 0.45)
				y = bed + (math.max(y, bed) - bed) * doux((away - 0.75) / 0.95)
			end
		end
		-- Les gorges : le vide, que bordent leurs parois, puis la colline qu'elles entaillent
		local d, paroi = vide(gorges, x, z)
		if d < PLATEAU then
			local bord, low = haut(angle)
			local dedans = doux((math.sqrt(x * x + z * z) - bord) / 60)
			-- Ni marche derrière la paroi, ni muraille au-dessus d'elle
			y = math.max(y, low + (paroi - math.max(d - 70, 0) * 0.5 - low) * dedans)
			y = math.min(y, math.max(paroi, low) + math.max(d - 55, 0) * 1.1)
			y = -14 + (y + 14) * doux((d - 26) / 34)
		end
		return y
	end)
	local lointain = Sommets.chaine(relief.lointain, 9, function()
		return relief.lointain.de, relief.lointain.bas
	end)

	-- Les cascades suivent la falaise, un peu devant elle
	local chutes: { Chute } = {}
	for n, reglage in relief.chutes do
		local p = list[places[n]]
		local rows = profil(p, blocs)
		local points = {}
		local function at(d: number, y: number)
			table.insert(points, { p.x + p.nx * d, y, p.z + p.nz * d })
		end
		local top = rows[HAUT]
		at(top[1] + 17, top[2] + 2)
		at(top[1] + 4, top[2] + 1.3)
		at(top[1] - 0.9, top[2] + 0.6)
		for k = HAUT - 1, 5, -2 do
			-- Un vrai gradin : l'eau y rebondit, s'étale et passe par-dessus son bord
			local fond, bord = rows[k], rows[k - 1]
			if fond[1] - bord[1] > 3 then
				at(fond[1] - 1.8, fond[2] + 0.9)
				at(bord[1] - 0.9, bord[2] + 0.6)
			end
		end
		at(rows[3][1] - 2.6, -1.9)
		local lit = torrent(massif, points[1][1], points[1][2], points[1][3], p.nx, p.nz, reglage.large)
		points[1][2] = lit[#lit][2][2] -- la chute part d'où son torrent arrive
		table.insert(chutes, {
			points = points,
			torrent = lit,
			large = reglage.large,
			nx = p.nx,
			nz = p.nz,
		})
	end

	local dessin: Dessin = { gorges = gorges, pied = list, blocs = blocs, roches = roches, massif = massif, lointain = lointain, chutes = chutes }
	caches[config] = dessin
	return dessin
end

return Relief
