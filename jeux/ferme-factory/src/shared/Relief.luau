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
	local half, far = map.farmWidth / 2, map.farmDistance + map.farmDepth / 2
	-- Les quatre quarts se ressemblent : on se ramène entre 0 et 45 degrés
	local a = angle % 90
	a = rad(if a > 45 then 90 - a else a)
	if math.tan(a) * far <= half then
		return far / cos(a)
	elseif math.tan(a) * village <= half then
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

export type Gorge = {
	reglage: any,
	axe: { { x: number, z: number, tx: number, tz: number, w: number, u: number } }, -- milieu, direction vers le fond, demi-largeur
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
		axe[i] = {
			x = ux * (base + p[1]) - uz * p[2],
			z = uz * (base + p[1]) + ux * p[2],
			tx = ux * du - uz * dv,
			tz = uz * du + ux * dv,
			w = p[3],
			u = p[1],
		}
	end
	return { reglage = reglage, axe = axe }
end

-- Distance de (x, z) à la paroi de la gorge la plus proche : négative dans le vide
local function vide(gorges: { Gorge }, x: number, z: number): number
	local best = math.huge
	for _, g in gorges do
		for _, p in g.axe do
			local d = math.sqrt((x - p.x) ^ 2 + (z - p.z) ^ 2) - p.w
			if d < best then
				best = d
			end
		end
	end
	return best
end

----------------------------------------------------------------------------------------------------
-- Falaises : six étages de roche, chacun découpé en blocs à lui. Une fissure ne dépasse donc jamais son étage. Par endroits,
-- un étage devient une pente boisée, un replat une terrasse, un bloc avance ou manque

local PAS = 13 -- studs entre deux colonnes de rocher
local ETAGES = { 0.17, 0.33, 0.5, 0.67, 0.85, 1 } -- haut de chaque étage, en part de la falaise
local REPLATS = { 4, 2.5, 7, 2.5, 5 } -- largeur des replats entre deux étages
local HAUT = 14 -- rang du haut de la paroi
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
				local x, z = p.x - s * p.tz * p.w, p.z + s * p.tx * p.w
				local haut = Relief.courbe(relief.falaise, reglage.angle) * (1 - deep) + reglage.haut * deep
				add(x, z, haut * (1 + bruit(p.u * 0.02, s * 4.4, reglage.angle) * 0.14), 7 - deep * 3, if reglage.ocre then 0.55 + deep * 0.45 else 0, g)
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
	table.insert(rows, { d + 4, y + 1.6 })
	table.insert(rows, { d + 18, y + 3.4 + bruit(p.long * 0.03, 9.1) * 2 })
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
	for i = 1, count do
		local rows = {}
		-- Les deux bords d'un replat glissent ensemble : rien ne surplombe le vide
		for replat = 0, #ETAGES + 1 do
			local part = if replat == 0 or replat > #ETAGES then 0 else (replat % 2 - 0.5) * 0.5 + (tirage() - 0.5) * 0.4
			local p = entre(i, part)
			local coupe = profil(p, blocs)
			for k = if replat == 0 then 1 else replat * 2 + 2, if replat == 0 then 3 elseif replat > #ETAGES then #Relief.COUCHES + 1 else replat * 2 + 3 do
				-- Un coin ne passe jamais sous celui d'avant
				local y = if k > 3 and k <= HAUT + 2 then math.max(coupe[k][2], rows[k - 1][2]) else coupe[k][2]
				rows[k] = { p.x + p.nx * coupe[k][1], y, p.z + p.nz * coupe[k][1] }
			end
		end
		result[i] = rows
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
	torrent: { { number } }, -- { x, y, z } du torrent qui l'alimente, de la montagne au haut de la chute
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
		-- L'échancrure : les deux bords gardent leur hauteur, le milieu tombe à pic dans un renfoncement
		local reach = math.ceil((chute.large / 2 + 9) / PAS)
		local haut = list[best].haut
		for k = 1 - reach, reach - 1 do
			local p = list[(best + k - 1) % count + 1]
			p.haut = haut
			local recul = profil(p, blocs)[HAUT][1]
			p.haut, p.bonds, p.retrait, p.talus, p.libre = haut - 5, chute.bonds, 0, 0, 0
			p.retrait = recul + 3 - profil(p, blocs)[HAUT][1]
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
-- (x, y, z) : le haut de la chute ; nx, nz : vers la montagne
local PAS_TORRENT, LONG_TORRENT = 11, 13
local function torrent(massif: Grille, x: number, y: number, z: number, nx: number, nz: number): { { number } }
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
	local function sol(px: number, pz: number): number
		local top = -math.huge
		for _, t in pres do
			top = math.max(top, facette(t[1], t[2], t[3], px, pz) or -math.huge)
		end
		return top
	end
	local montee = { { x, y, z } }
	local px, pz, py = x, z, y
	local dx, dz = nx, nz
	for step = 1, LONG_TORRENT do
		local best, bx, bz = math.huge, 0, 0
		for turn = -2, 2 do
			local c, s = cos(turn * 0.4), sin(turn * 0.4)
			local vx, vz = dx * c - dz * s, dz * c + dx * s
			local h = math.max(sol(px + vx * PAS_TORRENT, pz + vz * PAS_TORRENT), if step < 4 then y - 1 else -math.huge)
			-- Il préfère filer droit vers la montagne
			local cost = h + math.abs(turn) * 1.2 + (1 - vx * nx - vz * nz) * 9
			if h > -1000 and cost < best then
				best, bx, bz = cost, vx, vz
			end
		end
		if best == math.huge then
			break
		end
		px, pz, dx, dz = px + bx * PAS_TORRENT, pz + bz * PAS_TORRENT, bx, bz
		local h = math.max(sol(px, pz), if step < 4 then y - 1 else -math.huge)
		if h - py > PAS_TORRENT * 1.9 then
			break -- la paroi : c'est là qu'il naît
		end
		py = math.max(h, py - 1)
		table.insert(montee, { px, h + 1.1, pz })
	end
	local points = {}
	for i = #montee, 1, -1 do
		table.insert(points, montee[i])
	end
	return points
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
				loin = math.max(loin, math.sqrt(bord[1] * bord[1] + bord[3] * bord[3]))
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
	local haut = lisieres(list, roches)

	-- Le massif sort de dessous les derniers rochers, monte en pente boisée, puis en roche jusqu'aux sommets
	local massif = Sommets.chaine(relief.massif, 5, haut, function(x, y, z, angle)
		-- Le glacier : une vallée en auge entre deux sommets
		for _, glacier in relief.glaciers do
			local away = math.abs((angle - glacier.angle + 180) % 360 - 180) / glacier.demi
			if away < 1.8 then
				local bed = glacier.front - 3 + math.max(math.sqrt(x * x + z * z) - Relief.base(config, angle) - 20, 0) * glacier.pente
				y = bed + (math.max(y, bed) - bed) * doux((away - 0.75) / 0.95)
			end
		end
		-- Les gorges : le vide, puis un bord que cachent leurs parois
		local d = vide(gorges, x, z)
		if d < 80 then
			y = -14 + (y + 14) * doux((d - 30) / 44)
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
		at(top[1] + 14, top[2] + 3)
		at(top[1] + 1, top[2] + 1.2)
		for k = HAUT, 5, -1 do
			-- Un gradin se saute : l'eau en repart devant
			local d, y = rows[k][1], rows[k][2]
			at(d - 1.8, if k % 2 == 0 then y - 0.6 else y + 0.9)
		end
		at(rows[3][1] - 2.6, -1.9)
		table.insert(chutes, {
			points = points,
			torrent = torrent(massif, points[1][1], points[1][2], points[1][3], p.nx, p.nz),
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
