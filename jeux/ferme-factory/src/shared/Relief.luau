-- Le pays autour de la carte : la rivière qui en fait le tour, les falaises et leurs gorges, le massif et ses sommets.
-- Calculs purs, une seule source pour les modèles (Modeles/Vallee, Modeles/Montagnes), l'eau vive (client/Eaux), la forêt
-- et les murs invisibles. Réglages : Config.Relief.
--
-- Un lieu se donne par son angle vu du centre de la carte, en degrés (0 vers +X, derrière la première ferme ; 90 vers +Z),
-- et sa distance au centre. Le sol des fermes est à la hauteur 0.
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
	retrait: number, -- pilier en avant (négatif) ou en arrière
	raideur: number, -- recul de la paroi par stud de hauteur : 0.1 pour une falaise, 1 pour une pente
	faille: number, -- décalage de ses couches de roche, en part de la hauteur
	ocre: number, -- 0 : roche grise ; 1 : roche chaude des canyons
	glace: boolean, -- front du glacier
	bonds: number?, -- où tombe une cascade : le nombre de sauts qu'elle y fait
	gorge: any?, -- la gorge dont il fait partie
}
-- Un point d'une chaîne de montagnes. signe : 1 sur une arête, -1 au fond d'un ravin
export type Point = { x: number, y: number, z: number, angle: number, signe: number }

local rad, cos, sin = math.rad, math.cos, math.sin

local function doux(t: number): number
	local u = math.clamp(t, 0, 1)
	return u * u * (3 - 2 * u)
end
Relief.doux = doux

-- Bruit doux entre -1 et 1
local function bruit(x: number, y: number, z: number?): number
	return math.clamp(math.noise(x, y, z or 0) * 1.5, -1, 1)
end
Relief.bruit = bruit

-- Tirages toujours pareils pour une même graine, entre 0 et 1
function Relief.hasard(graine: number): () -> number
	local etat = graine * 7919 % 2147483646 + 1
	return function()
		etat = etat * 48271 % 2147483647
		return etat / 2147483647
	end
end

-- Valeur d'une courbe { { angle, valeur }, ... } rangée par angle : elle glisse en douceur d'un point au suivant, et fait le tour
function Relief.courbe(points: { { number } }, angle: number): number
	local count = #points
	local at = angle % 360
	if at < points[1][1] then
		at += 360
	end
	for i = 1, count do
		local from, to = points[i], points[i % count + 1]
		local stop = if i == count then to[1] + 360 else to[1]
		if at <= stop then
			return from[2] + (to[2] - from[2]) * doux((at - from[1]) / (stop - from[1]))
		end
	end
	return points[count][2]
end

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
-- Falaises

local PAS = 13 -- studs entre deux colonnes de rocher
local ETAGES = { 0.17, 0.33, 0.5, 0.67, 0.85, 1 } -- haut de chaque couche de roche
local REPLATS = { 3, 1.6, 5, 2, 3.4 } -- largeur des replats entre deux couches

local function pied(config: any, gorges: { Gorge }): { Pied }
	local relief = config.Relief
	local tirage = Relief.hasard(11)
	local list: { any } = {}
	local function add(x: number, z: number, haut: number, plage: number, ocre: number, g: Gorge?)
		table.insert(list, { x = x, z = z, haut = haut, plage = plage, ocre = ocre, gorge = g, glace = false })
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
			local haut = Relief.courbe(relief.falaise, angle) * (1 + autour(angle, 14, 5.5) * 0.16)
			add(cos(rad(angle)) * r, sin(rad(angle)) * r, haut, 9 + autour(angle, 16, 3.3) * 6, ocre)
		end
		angle += math.deg(PAS * (0.78 + tirage() * 0.44) / Relief.base(config, angle))
	end

	local count = #list
	local long = 0
	local retrait, cran, faille = 0, 0, 0
	for i, p in list do
		local before, after = list[(i - 2) % count + 1], list[i % count + 1]
		p.angle = math.deg(math.atan2(p.z, p.x)) % 360
		local tx, tz = after.x - before.x, after.z - before.z
		local length = math.max(math.sqrt(tx * tx + tz * tz), 1e-3)
		p.nx, p.nz = tz / length, -tx / length
		-- Des piliers : quelques colonnes de suite avancent ou reculent ensemble, chacun avec son sommet et ses couches
		if tirage() < 0.42 then
			local reach = if p.gorge then 0.55 else 1
			retrait = (tirage() * 2 - 1) * 8 * reach
			cran = (tirage() * 2 - 1) * 0.1
			faille = (tirage() * 2 - 1) * 0.045
		end
		p.long = long
		long += math.sqrt((after.x - p.x) ^ 2 + (after.z - p.z) ^ 2)
		p.raideur = if p.gorge then 0.09 else Relief.courbe(relief.talus, p.angle)
		-- De grands bastions, puis les piliers
		local bastion = if p.gorge then 0 else bruit(long * 0.0085, 4.4) * 15
		p.retrait = bastion + retrait + (tirage() * 2 - 1) * 1.4
		p.haut *= 1 + cran * (1 - p.raideur)
		p.faille = faille
		for _, glacier in relief.glaciers do
			local away = math.abs((p.angle - glacier.angle + 180) % 360 - 180)
			if away < glacier.demi then
				p.glace, p.haut, p.retrait, p.ocre, p.raideur = true, glacier.front * (0.86 + tirage() * 0.28), (tirage() * 2 - 1) * 3.4, 0, 0.03
			end
		end
	end
	return list
end

-- Profil de la falaise au-dessus d'un point de son pied : { recul, hauteur }, de l'eau au bois du sommet, puis jusque
-- derrière. Le rang d'un point y a toujours le même sens (voir Relief.COUCHES).
local function profil(p: Pied): { { number } }
	local d = p.retrait
	-- La grève reste devant les piliers qui avancent
	local rows = { { math.min(-p.plage, d - 7), -3.8 }, { math.min(-p.plage * 0.42, d - 2.5), -0.9 + bruit(p.long * 0.05, 1.7) * 0.5 } }
	local low = 1.6 + bruit(p.long * 0.04, 6.2) * 1.2
	if p.bonds then
		-- Une cascade tombe dans l'eau, sans grève devant elle
		low = -4
		rows = { { d - 8, -7 }, { d - 3, -5.5 } }
	end
	table.insert(rows, { d, low })
	local y = low
	local raideur = if p.bonds then 0.05 else p.raideur
	for s, part in ETAGES do
		local wave = if s == #ETAGES then 0 else bruit(p.long * 0.011, s * 5.3) * 0.05 + p.faille
		local top = low + (p.haut - low) * (part + wave)
		d += (top - y) * raideur * (1 + 0.55 * bruit(p.long * 0.03, s * 2.9))
		table.insert(rows, { d, top })
		y = top
		if s < #ETAGES then
			local replat = math.max(0.2, REPLATS[s] * (1 + 1.7 * bruit(p.long * 0.02, s * 3.7)))
			if p.glace then
				replat = 0.4
			elseif p.bonds then
				-- Sous une cascade, un gradin large à chaque saut, et la paroi à pic entre deux
				replat = if p.bonds > 1 and s % math.ceil(#ETAGES / p.bonds) == 0 then 6.5 else 0.2
			end
			d += replat
			table.insert(rows, { d, top + 0.35 })
			y = top + 0.35
		end
	end
	table.insert(rows, { d + 4, p.haut + 1.6 })
	table.insert(rows, { d + 18, p.haut + 3.4 + bruit(p.long * 0.03, 9.1) * 2 })
	table.insert(rows, { d + 38, p.haut + 1 })
	table.insert(rows, { d + 46, p.haut - 50 })
	return rows
end
-- Ce qu'est la bande qui part de chaque rang du profil
Relief.COUCHES = { "greve", "greve", "paroi", "replat", "paroi", "replat", "paroi", "replat", "paroi", "replat", "paroi", "replat", "paroi", "bord", "bord", "bord", "dos" }
local HAUT = 14 -- rang du haut de la paroi

----------------------------------------------------------------------------------------------------
-- Chaînes de montagnes

type Grille = { { Point } } -- [rang][colonne], de la vallée à la crête et juste derrière ; la dernière colonne est la première

-- Une chaîne qui fait le tour : des sommets reliés par une ligne de crête, d'où descendent vers la vallée des arêtes et des
-- ravins, un sur deux. Chaque arête suit une colonne de la grille : elle reste nette malgré le peu de facettes.
-- reglage : voir Config.Relief.massif ; bas(angle) : où commence la pente, { distance, hauteur }. Son premier rang descend
-- encore : la falaise peut s'échancrer sans qu'on voie dessous
local JUPE = 50
local function chaine(reglage: any, graine: number, bas: (number) -> (number, number), retouche: ((number, number, number, number) -> number)?): Grille
	local tirage = Relief.hasard(graine)
	local colonnes: { any } = {}
	local sommets = reglage.sommets
	for i, pic in sommets do
		local next = sommets[i % #sommets + 1]
		local span = (next[1] - pic[1]) % 360
		local col = math.min(pic[3], next[3]) * (reglage.cols[1] + tirage() * (reglage.cols[2] - reglage.cols[1]))
		table.insert(colonnes, { angle = pic[1], signe = 1, haut = pic[3], loin = pic[2], pic = true })
		-- Un nombre pair de pas : ravin, arête, ravin… jusqu'au sommet suivant
		local steps = math.max(1, math.round(span / reglage.pas / 2)) * 2
		local sharp = 0.85 + tirage() * 0.5
		for k = 1, steps - 1 do
			local t = (k + (tirage() - 0.5) * 0.5) / steps
			local near = if t < 0.5 then pic else next
			local up = (1 - math.min(t, 1 - t) * 2) ^ sharp
			local signe = if k % 2 == 0 then 1 else -1
			table.insert(colonnes, {
				angle = pic[1] + span * t,
				signe = signe,
				haut = col + (near[3] - col) * up + (if signe > 0 then tirage() * 0.07 else -tirage() * 0.05) * near[3],
				loin = pic[2] + (next[2] - pic[2]) * doux(t) + (tirage() - 0.5) * 24,
				pic = false,
			})
		end
	end
	local rows = reglage.rangs
	local grid: Grille = {}
	for k = 0, rows + 1 do
		local t = math.min(k / rows, 1)
		local line: { Point } = {}
		for i, c in colonnes do
			-- Les arêtes serpentent un peu en descendant
			local angle = c.angle + (1 - t) * 2.4 * bruit(c.angle * 0.045, t * 1.7, graine)
			local start, floor = bas(angle)
			local rise = c.haut - floor
			local y = floor + rise * (reglage.pied * t + (1 - reglage.pied) * t ^ reglage.creux)
			local r = start + (c.loin - start) * t
			if k == 0 then
				y -= JUPE
			elseif k > rows then
				r, y = c.loin + 60, c.haut * 0.6 -- l'autre versant, qui ferme la crête
			else
				-- Une arête avance et monte, un ravin recule et se creuse ; le plus fort à mi-pente
				local fold = c.signe * sin(math.min(t * 1.06, 1) * math.pi) ^ 0.7 * (0.3 + 0.7 * t) * (0.7 + tirage() * 0.6)
				r -= fold * reglage.pli[1]
				y += fold * reglage.pli[2]
				if k < rows then
					r += (tirage() - 0.5) * reglage.pli[1] * 0.5
					y += (tirage() - 0.5) * reglage.pli[2] * 0.7
				end
			end
			local x, z = cos(rad(angle)) * r, sin(rad(angle)) * r
			if retouche then
				y = retouche(x, y, z, angle)
			end
			line[i] = { x = x, y = y, z = z, angle = angle, signe = c.signe }
		end
		line[#line + 1] = line[1]
		grid[k + 1] = line
	end
	return grid
end

----------------------------------------------------------------------------------------------------

export type Dessin = {
	gorges: { Gorge },
	pied: { Pied },
	profils: { { { number } } }, -- un par point du pied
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
local function creuser(config: any, list: { Pied }): { number }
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
		local reach = math.ceil((chute.large / 2 + 5) / PAS)
		local haut = list[best].haut
		for k = 1 - reach, reach - 1 do
			local p = list[(best + k - 1) % count + 1]
			p.haut = haut
			local recul = profil(p)[HAUT][1]
			p.haut, p.bonds, p.retrait, p.faille = haut - 5, chute.bonds, 0, 0
			p.retrait = recul + 3 - profil(p)[HAUT][1]
		end
	end
	return places
end

-- Le torrent qui alimente une chute descend le ravin le plus proche
local function torrent(massif: Grille, x: number, y: number, z: number): { { number } }
	local from = math.sqrt(x * x + z * z)
	local angle = math.deg(math.atan2(z, x))
	local best, near = 1, math.huge
	for i, p in massif[4] do
		local away = math.abs((p.angle - angle + 180) % 360 - 180)
		if p.signe < 0 and away < near then
			best, near = i, away
		end
	end
	local points = {}
	for k = 8, 2, -1 do
		local p = massif[k][best]
		if math.sqrt(p.x * p.x + p.z * p.z) > from + 12 and p.y > y then
			table.insert(points, { p.x, p.y + 4, p.z })
		end
	end
	table.insert(points, { x, y, z })
	return points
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
	local places = creuser(config, list)
	local profils = {}
	for i, p in list do
		profils[i] = profil(p)
	end

	-- Le massif part du haut des falaises, monte en pente boisée, puis en roche jusqu'aux sommets
	local function haut(angle: number): (number, number)
		local cliff = Relief.courbe(relief.falaise, angle)
		return Relief.base(config, angle) + 26 + cliff * Relief.courbe(relief.talus, angle), cliff - 4
	end
	local massif = chaine(relief.massif, 5, haut, function(x, y, z, angle)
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
	local lointain = chaine(relief.lointain, 9, function()
		return relief.lointain.de, relief.lointain.bas
	end)

	-- Les cascades suivent la falaise, un peu devant elle
	local chutes: { Chute } = {}
	for n, reglage in relief.chutes do
		local p = list[places[n]]
		local rows = profils[places[n]]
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
			torrent = torrent(massif, points[1][1], points[1][2], points[1][3]),
			large = reglage.large,
			nx = p.nx,
			nz = p.nz,
		})
	end

	local dessin: Dessin = { gorges = gorges, pied = list, profils = profils, massif = massif, lointain = lointain, chutes = chutes }
	caches[config] = dessin
	return dessin
end

return Relief
