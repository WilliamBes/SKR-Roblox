-- Les chaînes de montagnes autour de la vallée : des sommets tous différents, reliés par leurs arêtes, avec des épaules et des
-- pointes à mi-pente et, devant, des contreforts boisés. Aucune arête ne file d'un trait du sommet à la vallée : elle tourne,
-- marque des paliers et finit derrière un contrefort. Calculs purs, réglés par Config.Relief (voir Relief).
local Hasard = require("./Hasard")

local Sommets = {}

-- Un point d'une chaîne. pli : la maille qui part de ce point se plie de lui au point opposé, sinon entre les deux autres
export type Point = { x: number, y: number, z: number, angle: number, pli: boolean }
export type Grille = { { Point } } -- [rang][colonne], de la vallée à l'autre versant ; la dernière colonne est la première

-- Une arête, d'un sommet vers la vallée : sa direction, de combien elle tourne en descendant, sa largeur, ses coudes
type Bras = { cap: number, vire: number, large: number, phase: number, coude: number }
type Mont = {
	x: number,
	z: number,
	y: number, -- sa pointe
	bas: number, -- la hauteur d'où il s'élève
	rayon: number,
	cx: number, -- il s'étire dans cette direction, etroit fois plus long que large
	cz: number,
	etroit: number,
	creux: number, -- 1 : pente régulière ; plus : en pointe ; moins : en dôme ou en table
	bras: { Bras },
	paliers: number, -- combien de replats jusqu'au sommet, et à quel point ils se marquent
	marche: number,
	graine: number,
}

local TOUR = math.pi * 2
local cos, sin, rad = math.cos, math.sin, math.rad
local bruit, doux = Hasard.bruit, Hasard.doux

-- Va et vient entre -1 et 1, en ligne brisée
local function zigzag(t: number): number
	return math.abs((t % 2) - 1) * 2 - 1
end

-- Hauteur d'un mont en (x, z) ; rien au-delà de son pied
local function hauteur(m: Mont, x: number, z: number): number?
	local dx, dz = x - m.x, z - m.z
	local u, v = dx * m.cx + dz * m.cz, (dz * m.cx - dx * m.cz) * m.etroit
	local loin = math.sqrt(u * u + v * v)
	if loin > m.rayon * 1.2 then
		return nil
	elseif loin < 0.01 then
		return m.y
	end
	local angle, q = math.atan2(v, u), loin / m.rayon
	local arete = 0
	for _, b in m.bras do
		local ecart = math.abs((angle - b.cap - b.vire * q - b.coude * zigzag(q * 3.3 + b.phase) + math.pi) % TOUR - math.pi)
		arete = math.max(arete, 1 - ecart / b.large)
	end
	local t = 1 - q / (0.66 + 0.54 * arete)
	if t <= 0 then
		return nil
	end
	t = t ^ m.creux
	-- Des replats puis des ressauts, jamais à la même hauteur d'un côté à l'autre
	local pas = t * m.paliers + bruit(cos(angle) * 0.9, sin(angle) * 0.9, m.graine) * 0.7
	t += m.marche * sin(pas * TOUR) / (TOUR * m.paliers) * math.min(1, t * 5, (1 - t) * 5)
	return m.bas + (m.y - m.bas) * t
end

----------------------------------------------------------------------------------------------------

-- Le sol d'où part la chaîne, dans une direction : distance au centre, hauteur
export type Depart = (angle: number) -> (number, number)

-- Tous les monts d'une chaîne : les sommets de Config, leurs épaules et les contreforts
local function monts(reglage: any, graine: number, depart: Depart): { Mont }
	local tirage = Hasard.tirage(graine)
	local function entre(a: number, b: number): number
		return a + (b - a) * tirage()
	end
	local list: { Mont } = {}
	local function mont(x: number, z: number, y: number, bas: number, rayon: number, cap: number, etroit: number, creux: number, bras: { Bras }): Mont
		local m: Mont = {
			x = x, z = z, y = y, bas = bas, rayon = rayon,
			cx = cos(cap), cz = sin(cap), etroit = etroit, creux = creux, bras = bras,
			paliers = entre(1.6, 3.2), marche = entre(0.45, 0.95), graine = #list * 3.7 + graine,
		}
		table.insert(list, m)
		return m
	end
	-- Une arête vers cap, dans le repère d'un mont étiré vers axe
	local function bras(cap: number, axe: number, large: number): Bras
		return { cap = cap - axe, vire = entre(-0.7, 0.7), large = large, phase = tirage() * 2, coude = entre(0.1, 0.3) }
	end
	local sommets = reglage.sommets
	for i, pic in sommets do
		local avant, apres = sommets[(i - 2) % #sommets + 1], sommets[i % #sommets + 1]
		local a = rad(pic[1])
		local x, z = cos(a) * pic[2], sin(a) * pic[2]
		local function vers(autre: { number }): number
			return math.atan2(sin(rad(autre[1])) * autre[2] - z, cos(rad(autre[1])) * autre[2] - x)
		end
		local _, sol = depart(pic[1])
		local bas = sol + reglage.pied
		-- Une corne, une longue crête ou un dôme : au hasard, ou selon Config
		local genre = tirage()
		genre = pic[4] or genre
		local etroit = if genre < 0.4 then entre(1, 1.2) elseif genre < 0.75 then entre(1.45, 2) else entre(1.05, 1.3)
		local creux = if genre < 0.4 then entre(1.2, 1.45) elseif genre < 0.75 then entre(1, 1.2) else entre(0.8, 0.95)
		local axe = a + math.pi / 2 + entre(-0.6, 0.6)
		local face = a + math.pi + entre(-0.7, 0.7) -- vers la vallée
		local aretes = { bras(vers(avant), axe, entre(0.7, 1)), bras(vers(apres), axe, entre(0.7, 1)), bras(face, axe, entre(0.6, 0.95)) }
		if genre >= 0.4 then
			table.insert(aretes, bras(face + (if tirage() < 0.5 then 1 else -1) * entre(1, 1.4), axe, entre(0.5, 0.8)))
		end
		local m = mont(x, z, pic[3], bas, (pic[3] - bas) * reglage.pente * entre(0.9, 1.15) + reglage.assise, axe, etroit, creux, aretes)
		-- Ses épaules : des pointes plus basses, sur ses arêtes
		for n, b in aretes do
			if tirage() < (if n == 3 then 0.9 else 0.65) then
				local q = entre(0.34, 0.62)
				local cap = b.cap + b.vire * q + b.coude * zigzag(q * 3.3 + b.phase)
				local u, v = cos(cap) * q * m.rayon, sin(cap) * q * m.rayon / etroit
				local ex, ez = x + u * m.cx - v * m.cz, z + u * m.cz + v * m.cx
				local y = hauteur(m, ex, ez) or bas
				local rise = (pic[3] - bas) * entre(0.07, 0.16)
				local rayon = m.rayon * entre(0.34, 0.5)
				local tour = tirage() * TOUR
				mont(ex, ez, y + rise, math.max(y + rise - rayon * 1.05, bas - 20), rayon, tour, entre(1, 1.6), entre(0.9, 1.3), {
					bras(tour, tour, entre(0.6, 0.9)), bras(tour + entre(1.7, 2.4), tour, entre(0.6, 0.9)), bras(tour + entre(3.6, 4.4), tour, entre(0.6, 0.9)),
				})
			end
		end
		-- Un contrefort devant le creux entre deux sommets, parfois deux
		for n = 1, if not reglage.contreforts then 0 elseif tirage() < 0.4 then 2 else 1 do
			local span = (apres[1] - pic[1]) % 360
			local angle = pic[1] + span * (if n == 1 then entre(0.35, 0.65) else entre(0, 1))
			local start, low = depart(angle)
			local c = reglage.contreforts
			local rayon = entre(c.rayon[1], c.rayon[2])
			local loin = start + rayon * entre(0.75, 1.1) + (n - 1) * 45
			local tour = tirage() * TOUR
			mont(cos(rad(angle)) * loin, sin(rad(angle)) * loin, low + entre(c.haut[1], c.haut[2]), low - 12, rayon, tour, entre(1, 1.7), entre(0.6, 1.05), {
				bras(tour, tour, entre(0.7, 1.1)), bras(tour + entre(1.6, 2.6), tour, entre(0.7, 1.1)), bras(tour + entre(3.4, 4.6), tour, entre(0.7, 1.1)),
			})
		end
	end
	return list
end

-- Une chaîne qui fait le tour de la vallée. reglage : voir Config.Relief.massif. retouche(x, y, z, angle) : corrige une hauteur.
-- Les mailles sont décalées d'un rang à l'autre et leurs coins glissent jusqu'aux arêtes : peu de facettes, mais des arêtes nettes
local JUPE = 50 -- le premier rang descend encore : la falaise peut s'échancrer sans qu'on voie dessous
local FIN = 3 -- points de la trame par maille
function Sommets.chaine(reglage: any, graine: number, depart: Depart, retouche: ((number, number, number, number) -> number)?): Grille
	local tous = monts(reglage, graine, depart)
	local tirage = Hasard.tirage(graine + 40)
	local count, rows = reglage.colonnes, reglage.rangs
	local pas = 360 / count
	local crete = {}
	for i, pic in reglage.sommets do
		crete[i] = { pic[1], pic[2] }
	end

	-- Hauteur du terrain, avec les monts de près seulement
	local function terrain(pres: { Mont }, x: number, z: number): number
		local r, angle = math.sqrt(x * x + z * z), math.deg(math.atan2(z, x))
		local start, low = depart(angle)
		local inside = r - start
		local relief = bruit(x * 0.017, z * 0.017, graine) * 0.7 + bruit(x * 0.041, z * 0.041, graine + 3) * 0.3
		local y = low + math.max(inside - 12, 0) * reglage.montee + relief * reglage.bosses * doux((inside - 10) / 70)
		local ampleur = 1
		for _, m in pres do
			local top = hauteur(m, x, z)
			if top and top > y - 12 then
				-- La pointe garde sa hauteur exacte
				local bout = math.min(1, math.sqrt((x - m.x) ^ 2 + (z - m.z) ^ 2) / (m.rayon * 0.25))
				top += relief * reglage.bosses * 0.8 * bout
				if top > y then
					y, ampleur = top, bout
				end
			end
		end
		-- Au bord de la falaise, le terrain sort de dessous ses derniers rochers
		y = low - 2 + (y - low + 2) * doux(inside / reglage.lisiere)
		return if retouche then retouche(x, y, z, angle) else y
	end

	local function proches(x: number, z: number, marge: number): { Mont }
		local pres = {}
		for _, m in tous do
			local reach = m.rayon * 1.2 + marge
			if (x - m.x) ^ 2 + (z - m.z) ^ 2 < reach * reach then
				table.insert(pres, m)
			end
		end
		return pres
	end

	-- Le point à part (0 : le bord de la falaise ; 1 : derrière la crête) dans la direction angle, plus de studs
	local function place(angle: number, part: number, plus: number): (number, number)
		local start = depart(angle)
		local r = start + (Hasard.courbe(crete, angle) + reglage.revers - start) * part + plus
		return cos(rad(angle)) * r, sin(rad(angle)) * r
	end

	local grid: Grille = {}
	for k = 0, rows + 1 do
		local line: { Point } = {}
		for i = 1, count do
			local angle = (i - 1 + (k % 2) * 0.5) * pas
			local x, z = place(angle, math.clamp((k - 1) / (rows - 1), 0, 1), if k == 0 then -2 elseif k > rows then 60 else 0)
			line[i] = { x = x, y = 0, z = z, angle = angle % 360, pli = true }
		end
		grid[k + 1] = line
	end

	-- Les quatre mailles autour d'un coin restent-elles à l'endroit ? Sinon, on verrait le ciel à travers la montagne
	local size = rad(pas) * (reglage.sommets[1][2] - 80)
	local function tourne(p: Point, q: Point, r: Point): boolean
		return (q.z - p.z) * (r.x - q.x) - (q.x - p.x) * (r.z - q.z) > size * size * 0.22
	end
	local function droit(k: number, i: number): boolean
		for row = k - 1, k do
			local bas, haut = grid[row], grid[row + 1]
			for col = i - 1, i do
				local left, right = (col - 1) % count + 1, col % count + 1
				local a, b, c, d = bas[left], bas[right], haut[right], haut[left]
				if not (tourne(a, b, c) and tourne(b, c, d) and tourne(c, d, a) and tourne(d, a, b)) then
					return false
				end
			end
		end
		return true
	end
	-- Pousse un coin jusqu'en (x, z), si aucune maille ne se retourne
	local function pousser(k: number, i: number, x: number, z: number): boolean
		local p = grid[k][i]
		local fromX, fromZ = p.x, p.z
		p.x, p.z = x, z
		if droit(k, i) then
			return true
		end
		p.x, p.z = fromX, fromZ
		return false
	end

	-- Chaque pointe prend le coin de maille le plus proche : sans lui, elle serait rabotée
	local pris: { [Point]: boolean } = {}
	table.sort(tous, function(a, b)
		return a.y > b.y
	end)
	for _, m in tous do
		local choix = {}
		for k = 4, rows do
			for i, p in grid[k] do
				local d = (p.x - m.x) ^ 2 + (p.z - m.z) ^ 2
				if d < size * size and not pris[p] then
					table.insert(choix, { k = k, i = i, d = d })
				end
			end
		end
		table.sort(choix, function(a, b)
			return a.d < b.d
		end)
		local coin = choix[1] and grid[choix[1].k][choix[1].i]
		local atteinte = false
		for n = 1, math.min(3, #choix) do
			if pousser(choix[n].k, choix[n].i, m.x, m.z) then
				coin, atteinte = grid[choix[n].k][choix[n].i], true
				break
			end
		end
		if coin then
			pris[coin] = true
			if not atteinte then
				m.x, m.z = coin.x, coin.z -- aucun coin ne peut aller jusqu'à elle : c'est le mont qui se décale
			end
		end
	end

	-- Les autres coins glissent vers la cassure la plus franche autour d'eux, une arête ou un ravin. On la cherche sur une trame
	-- trois fois plus fine que les mailles, où l'on ne relève chaque hauteur qu'une fois
	local tour = count * FIN
	local trame: { { x: number, y: number, z: number } } = {}
	local premier, dernier = FIN * 2 - 2, (rows - 2) * FIN - 1
	for row = premier, dernier do
		for col = 0, tour - 1 do
			local x, z = place(col * pas / FIN, row / (FIN * (rows - 1)), 0)
			trame[row * tour + col] = { x = x, y = 0, z = z }
		end
	end
	for _, m in tous do
		-- Rien que les points à sa portée
		local reach = math.deg(math.asin(math.min(1, m.rayon * 1.2 / math.sqrt(m.x * m.x + m.z * m.z)))) / pas * FIN
		local milieu = math.deg(math.atan2(m.z, m.x)) / pas * FIN
		for row = premier, dernier do
			for col = math.ceil(milieu - reach), math.floor(milieu + reach) do
				local t = trame[row * tour + col % tour]
				t.y = math.max(t.y, hauteur(m, t.x, t.z) or 0)
			end
		end
	end
	for k = 4, rows - 1 do
		for i, p in grid[k] do
			if not pris[p] then
				local best = 0.5
				local row, col = (k - 2) * FIN, (i - 1 + ((k - 1) % 2) * 0.5) * FIN
				for r = row - 1, row + 1 do
					for c = math.ceil(col - FIN / 2), math.floor(col + FIN / 2) do
						local at = r * tour
						local t = trame[at + c % tour]
						local h = 2 * t.y
						local cassure = math.abs(h - trame[at + (c - 1) % tour].y - trame[at + (c + 1) % tour].y) + math.abs(h - trame[at - tour + c % tour].y - trame[at + tour + c % tour].y)
						if cassure > best and pousser(k, i, t.x, t.z) then
							best = cassure
						end
					end
				end
				-- Et un peu au hasard : rien d'aligné
				pousser(k, i, p.x + (tirage() - 0.5) * size * 0.3, p.z + (tirage() - 0.5) * size * 0.3)
			end
		end
	end
	for k, line in grid do
		for _, p in line do
			p.y = terrain(proches(p.x, p.z, 0), p.x, p.z)
			if k == 1 then
				p.y -= JUPE
			elseif k > rows + 1 then
				p.y *= 0.55 -- l'autre versant, qui ferme la crête
			end
		end
	end
	-- Chaque maille se plie du côté le plus fidèle au terrain
	for k = 1, rows + 1 do
		for i = 1, count do
			local a, b, c, d = grid[k][i], grid[k][i % count + 1], grid[k + 1][i % count + 1], grid[k + 1][i]
			local x, z = (a.x + b.x + c.x + d.x) / 4, (a.z + b.z + c.z + d.z) / 4
			local y = terrain(proches(x, z, 0), x, z)
			a.pli = math.abs((a.y + c.y) / 2 - y) < math.abs((b.y + d.y) / 2 - y)
		end
	end
	for _, line in grid do
		line[count + 1] = line[1]
	end
	return grid
end

return Sommets
