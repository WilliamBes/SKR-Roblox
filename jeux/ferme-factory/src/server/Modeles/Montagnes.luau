-- La haute montagne derrière les fermes : falaises à gradins et leurs gorges, massif boisé, sommets enneigés et, au loin,
-- une seconde chaîne bleutée. Le dessin vient de shared/Relief ; ici, il prend ses couleurs, ses rochers et ses sapins.
-- Quart de tour par quart de tour (voir Paysage).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Palette = require(ReplicatedStorage.Shared.Palette)
local Relief = require(ReplicatedStorage.Shared.Relief)
local Bloc = require(script.Parent.Bloc)

local Montagnes = {}

local C = Palette.couleurs
local V, CF = Vector3.new, CFrame.new
local clair, sombre = Palette.clair, Palette.sombre
local UP = Vector3.yAxis
local LOOK = Config.Relief
local EAU = LOOK.eau
local bruit, doux = Relief.bruit, Relief.doux

local GRIS = { C.roche, clair(C.roche, 0.13), sombre(C.roche, 0.07), C.roche:Lerp(C.chemin, 0.14), clair(C.roche, 0.05), sombre(C.roche, 0.12), C.roche:Lerp(C.creme, 0.26) }
local OCRE = { C.brique:Lerp(C.chemin, 0.55), C.creme:Lerp(C.chemin, 0.45), C.brique:Lerp(C.chemin, 0.4), C.orange:Lerp(C.creme, 0.5), C.brique:Lerp(C.creme, 0.4), C.chemin, C.creme:Lerp(C.orange, 0.22) }
local GLACE = { C.neige:Lerp(C.eau, 0.42), C.neige:Lerp(C.eau, 0.16), C.neige:Lerp(C.eau, 0.55), C.neige:Lerp(C.eau, 0.28), C.neige:Lerp(C.eau, 0.1), C.neige:Lerp(C.eau, 0.36), C.neige }
local MOUSSE = { C.herbe:Lerp(C.sapin, 0.38), C.herbe:Lerp(C.sapin, 0.16), C.herbe:Lerp(C.sapin, 0.56) }
local GREVE = { C.creme:Lerp(C.pierre, 0.55), C.pierre, clair(C.pierre, 0.2), C.creme:Lerp(C.chemin, 0.3) }
local AIR = Color3.fromRGB(LOOK.air[1], LOOK.air[2], LOOK.air[3])

local function ton(color: Color3, by: number): Color3
	return Color3.new(math.min(color.R * by, 1), math.min(color.G * by, 1), math.min(color.B * by, 1))
end

-- Plus c'est loin du village, plus l'air bleuit les couleurs
local function voile(color: Color3, center: Vector3): Color3
	return color:Lerp(AIR, math.clamp((V(center.X, 0, center.Z).Magnitude - 620) / 380, 0, 1) * LOOK.voile)
end

----------------------------------------------------------------------------------------------------
-- Falaises

-- Couleur d'une facette, et si c'est de la roche : la roche a du grain, le reste est lisse
type Teinte = (center: Vector3, up: number) -> (Color3, boolean)

-- Côté ombre, la roche se refroidit et s'éclaircit : le ciel l'éclaire encore
local SOLEIL = V(-0.74, 0.65, 0.16).Unit
local function ciel(color: Color3, normal: Vector3): Color3
	local shade = math.clamp(0.25 - normal:Dot(SOLEIL), 0, 1)
	return ton(color:Lerp(AIR, 0.2 * shade), 1 + 0.22 * shade)
end

-- Un quadrilatère coupé en deux facettes, vues du côté de out ; sans out, du côté du ciel si a, b, c et d vont dans le sens des
-- angles puis vers la montagne. pli : de a à c, sinon de b à d ; sans réponse, le long de sa crête
local function facettes(m: any, a: Vector3, b: Vector3, c: Vector3, d: Vector3, out: Vector3?, paint: Teinte, pli: boolean?)
	local along = if pli == nil then a.Y + c.Y > b.Y + d.Y else pli
	local cuts = if along then { { a, b, c }, { a, c, d } } else { { a, b, d }, { b, c, d } }
	for _, t in cuts do
		local normal = (t[2] - t[1]):Cross(t[3] - t[1])
		if normal.Magnitude > 1e-3 then
			normal = normal.Unit
			if out and normal:Dot(out) < 0 then
				normal = -normal
			end
			local color, rock = paint((t[1] + t[2] + t[3]) / 3, normal.Y)
			local couche = if rock then m.pierre else m.lisse
			couche:face(t, normal, if rock then ciel(color, normal) else color)
		end
	end
end

-- Falaises, grèves et parois des gorges
local function falaises(m: any, quart: number)
	local dessin = Relief.dessiner(Config)
	local list, roches = dessin.pied, dessin.roches
	local tirage = Relief.hasard(31 + quart)
	local function at(i: number, k: number): Vector3
		local p = roches[i][k]
		return V(p[1], p[2], p[3])
	end
	for i, p in list do
		if math.floor(p.angle / 90) ~= quart then
			continue
		end
		local j = i % #list + 1
		local teintes = if p.glace then GLACE else GRIS
		local moraine = list[j].glace ~= p.glace -- au bord de la glace, rien ne pousse
		for k, couche in Relief.COUCHES do
			-- Chaque bloc de roche a sa teinte, voisine de celle de son étage
			local etage = k // 2
			local layer = if couche == "paroi" and not p.glace then etage + Relief.bloc(dessin.blocs, etage, p.long + 6) % 3 else etage
			facettes(m, at(i, k), at(j, k), at(j, k + 1), at(i, k + 1), nil, function(center, up)
				local by = 0.94 + tirage() * 0.12
				if couche == "greve" then
					return ton(GREVE[1 + math.floor(tirage() * #GREVE)], by * (if center.Y < EAU + 0.4 then 0.74 else 1)), true
				elseif couche == "paroi" then
					if up > 0.6 and not p.glace and not moraine and tirage() > p.ocre * 0.8 then
						-- Une pente douce : de l'herbe, et des bois dessus (voir forets)
						return ton(MOUSSE[1 + math.floor(tirage() * #MOUSSE)], by), false
					end
					local color = teintes[layer % 7 + 1]
					if p.ocre > 0 then
						color = color:Lerp(OCRE[layer % 7 + 1], p.ocre)
					end
					-- Plus sombre au pied, sauf au canyon, déjà haut en couleur
					local low = doux(center.Y / math.max(p.haut, 1) * 2.2)
					return ton(color, by * (1 - (0.2 - 0.12 * p.ocre) * (1 - low))), not p.glace
				elseif p.glace then
					return ton(C.neige, by), false
				elseif p.bonds or moraine or up < 0.6 or couche == "replat" and tirage() < 0.22 + p.ocre * 0.5 then
					return ton((if p.ocre > 0.4 then OCRE[7] else GRIS[7]), by), true
				end
				return ton(MOUSSE[1 + math.floor(tirage() * #MOUSSE)], by), false
			end)
		end
	end
end

-- Rochers et éboulis au pied des falaises, blocs de glace dans le lac du glacier
local function eboulis(m: any, quart: number)
	local dessin = Relief.dessiner(Config)
	local list = dessin.pied
	local tirage = Relief.hasard(71 + quart)
	for i, p in list do
		if math.floor(p.angle / 90) ~= quart then
			continue
		end
		local function rocher(d: number, along: number, size: number, y: number, color: Color3, couche: any)
			local at = V(p.x + p.nx * d - p.nz * along, y, p.z + p.nz * d + p.nx * along)
			couche:boule(V(size * (0.9 + tirage() * 0.5), size * (0.6 + tirage() * 0.5), size), CF(at) * CFrame.Angles(tirage() * 0.6, tirage() * 6, 0), color, "rocher", { finesse = 0, graine = i, bosse = 0.24 })
		end
		if p.glace then
			for _ = 1, 3 do
				rocher(-12 - tirage() ^ 1.6 * 70, (tirage() - 0.5) * 16, 3 + tirage() * 7, EAU + 0.4, GLACE[1 + math.floor(tirage() * #GLACE)]:Lerp(C.neige, 0.5), m.lisse)
			end
		elseif not p.bonds and tirage() < 0.36 then
			local teinte = if p.ocre > 0.3 then OCRE[1 + math.floor(tirage() * #OCRE)]:Lerp(C.roche, 0.25) else GRIS[1 + math.floor(tirage() * #GRIS)]
			local size = 3 + tirage() ^ 2 * 9
			rocher(-p.plage * (0.2 + tirage() * 1.1), 0, size, EAU + 0.6 + size * 0.12, teinte, m.pierre)
			if tirage() < 0.6 then
				rocher(-p.plage * (0.4 + tirage()) - size * 0.4, size * 0.9, size * 0.5, EAU + 0.5, ton(teinte, 1.05), m.pierre)
			end
		end
	end
end

----------------------------------------------------------------------------------------------------
-- Canyon et gorge

-- Le point de l'axe d'une gorge à u studs de son entrée
local function sur(g: any, u: number): any
	local best = g.axe[1]
	for _, p in g.axe do
		if math.abs(p.u - u) < math.abs(best.u - u) then
			best = p
		end
	end
	return best
end

-- Le point du haut (rang 14) ou d'un gradin de la paroi d'une gorge, de chaque côté, à u studs de l'entrée
local function parois(g: any, u: number, rang: number): (Vector3, Vector3)
	local dessin = Relief.dessiner(Config)
	local axe = sur(g, u)
	local bouts = {}
	for _, s in { -1, 1 } do
		local x, z = axe.x - s * axe.tz * axe.w, axe.z + s * axe.tx * axe.w
		local best, near = 1, math.huge
		for i, p in dessin.pied do
			local d = (p.x - x) ^ 2 + (p.z - z) ^ 2
			if p.gorge == g and d < near then
				best, near = i, d
			end
		end
		local bout = dessin.roches[best][rang]
		table.insert(bouts, V(bout[1], bout[2], bout[3]))
	end
	return bouts[1], bouts[2]
end

-- Arche naturelle : un pont de roche d'une paroi à l'autre du canyon
local function arche(m: any, g: any, reglage: any)
	local tirage = Relief.hasard(17)
	local from, to = parois(g, reglage.u, reglage.rang)
	local side = (to - from).Unit
	from, to = from - side * 9, to + side * 9
	local along = side:Cross(UP).Unit
	local rings, count, pans = {}, 14, 7
	for i = 0, count do
		local s = i / count * 2 - 1
		local center = from:Lerp(to, i / count) + UP * (reglage.fleche * (1 - math.abs(s) ^ 2.6))
		local tall, deep = 9 + 15 * math.abs(s) ^ 3, 8 + 9 * math.abs(s) ^ 2.4
		local ring = {}
		for k = 0, pans - 1 do
			local a = k / pans * math.pi * 2 + 0.3
			local r = 0.88 + tirage() * 0.24
			ring[k] = center + UP * (math.sin(a) * tall * r) + along * (math.cos(a) * deep * r)
		end
		rings[i] = { ring = ring, center = center }
	end
	for i = 0, count - 1 do
		for k = 0, pans - 1 do
			local a, b = rings[i], rings[i + 1]
			local n = (k + 1) % pans
			local middle = (a.ring[k] + b.ring[n]) / 2
			facettes(m, a.ring[k], b.ring[k], b.ring[n], a.ring[n], middle - (a.center + b.center) / 2, function(center, up)
				if up > 0.8 and tirage() < 0.7 then
					return ton(MOUSSE[1], 0.95 + tirage() * 0.1), false
				end
				return ton(OCRE[math.floor(center.Y / 9) % 7 + 1]:Lerp(C.roche, 0.2), 0.94 + tirage() * 0.12), true
			end)
		end
	end
end

-- Pont de corde d'un bord à l'autre de la gorge
local function passerelle(m: any, g: any, u: number)
	local from, to = parois(g, u, 15)
	from, to = from + UP * 0.6, to + UP * 0.6
	local span = (to - from).Magnitude
	local across = (to - from):Cross(UP).Unit
	local function at(t: number): Vector3
		return from:Lerp(to, t) - UP * (4 * t * (1 - t) * span * 0.09)
	end
	local planches = math.floor(span / 2.6)
	for i = 0, planches do
		local a = at(i / planches)
		m.bois:pave(V(4.6, 0.4, 1.7), CFrame.lookAt(a, a + across:Cross(UP)) * CFrame.Angles(0, (i % 3 - 1) * 0.05, 0), if i % 2 == 0 then C.bois else C.boisClair, { arete = 0, uni = true })
	end
	for _, s in { -1, 1 } do
		local haut, bas = {}, {}
		for i = 0, 8 do
			local a = at(i / 8) + across * (s * 2.2)
			haut[i + 1], bas[i + 1] = a + UP * (3 + 1.2 * math.abs(i / 4 - 1)), a
			if i > 0 and i < 8 then
				m.lisse:tube({ bas[i + 1], haut[i + 1] }, 0.22, C.paille, { pans = 3, uni = true, ouvert = true })
			end
		end
		m.lisse:tube(haut, 0.34, C.paille, { pans = 3, uni = true, ouvert = true })
		m.lisse:tube(bas, 0.4, C.paille, { pans = 3, uni = true, ouvert = true })
		for _, bout in { from, to } do
			m.bois:pave(V(0.9, 7, 0.9), CF(bout + across * (s * 2.4) + UP * 1.6), C.boisSombre, { arete = 0 })
		end
	end
end

----------------------------------------------------------------------------------------------------
-- Massif

local NEIGE = LOOK.neige

-- Un quart d'une chaîne de montagnes. Les deux facettes d'une maille ont la même matière, à une nuance près : la neige et la
-- roche se suivent par plaques, jamais en rayures
local function chaine(m: any, grid: any, quart: number, tirage: () -> number, paint: Teinte)
	local function at(k: number, i: number): Vector3
		local p = grid[k][i]
		return V(p.x, p.y, p.z)
	end
	for i = 1, #grid[1] - 1 do
		if math.floor(grid[1][i].angle % 360 / 90) == quart then
			for k = 1, #grid - 1 do
				local a, b, c, d = at(k, i), at(k, i + 1), at(k + 1, i + 1), at(k + 1, i)
				local color, rock = paint((a + b + c + d) / 4, math.abs((c - a):Cross(d - b).Unit.Y))
				facettes(m, a, b, c, d, nil, function()
					return ton(color, 0.95 + tirage() * 0.1), rock
				end, grid[k][i].pli)
			end
		end
	end
end

-- Ce point est-il sur le glacier ? part : au-delà de ses bords
local function glacier(center: Vector3, part: number?): boolean
	local angle = math.deg(math.atan2(center.Z, center.X))
	for _, g in LOOK.glaciers do
		if math.abs((angle - g.angle + 180) % 360 - 180) < g.demi * (part or 1.05) then
			return true
		end
	end
	return false
end

-- Où poussent les bois : de grandes nappes, entrecoupées de clairières
local function bois(center: Vector3): boolean
	return bruit(center.X * 0.0085, center.Z * 0.0085, 5) > LOOK.bois.clairiere
end

local function massif(m: any, quart: number)
	local tirage = Relief.hasard(57 + quart)
	chaine(m, Relief.dessiner(Config).massif, quart, tirage, function(center, up)
		if glacier(center) then
			-- La glace vive se montre dans les ressauts ; plus haut, la neige la couvre et quelques rochers percent
			if center.Y > 105 and bruit(center.X * 0.019, center.Z * 0.019, 13) > 0.32 then
				return voile(ton(GRIS[math.floor(center.Y / 24) % #GRIS + 1]:Lerp(C.acier, 0.25), 0.95), center), true
			end
			return voile(GLACE[1 + math.floor(tirage() * #GLACE)]:Lerp(C.neige, math.clamp(0.95 - (0.985 - up) * 5, 0.12, 0.8)), center), false
		end
		-- La neige ne tient pas sur les parois ; elle s'arrête partout à peu près à la même hauteur, sans coulée jusqu'en bas
		local line = NEIGE.de + bruit(center.X * 0.006, center.Z * 0.006, 2) * NEIGE.ecart + bruit(center.X * 0.021, center.Z * 0.021, 7) * NEIGE.ecart * 0.5
		if center.Y + math.min((up - 0.6) * 55, 10) > line then
			return voile(C.neige, center), false
		elseif up > 0.6 and center.Y < NEIGE.bois + (tirage() - 0.5) * 40 and not glacier(center, 1.7) then
			return voile(if bois(center) then C.sapin:Lerp(C.herbe, 0.4) else C.herbe:Lerp(C.sapin, 0.12), center), false
		end
		local band = GRIS[math.floor(center.Y / 24) % #GRIS + 1]
		return voile(ton(band:Lerp(C.acier, 0.25), 0.95), center), true
	end)
	chaine(m, Relief.dessiner(Config).lointain, quart, tirage, function(center, up)
		-- La neige tient sur ce qui n'est pas trop raide : la roche perce par plaques jusque près des cimes
		local nue = up < NEIGE.raide + bruit(center.X * 0.008, center.Z * 0.008, 9) * 0.16
		if not nue and center.Y + math.min((up - 0.6) * 700, 40) + bruit(center.X * 0.009, center.Z * 0.009, 4) * 110 > NEIGE.loin then
			return C.neige:Lerp(AIR, 0.14), false
		end
		return C.roche:Lerp(AIR, 0.4), false
	end)
end

-- Un quart des montagnes, dans le moule du paysage
function Montagnes.quart(m: any, quart: number)
	falaises(m, quart)
	eboulis(m, quart)
	massif(m, quart)
	for _, g in Relief.dessiner(Config).gorges do
		if math.floor(g.reglage.angle / 90) == quart then
			if g.reglage.arche then
				arche(m, g, g.reglage.arche)
			end
			if g.reglage.passerelle then
				passerelle(m, g, g.reglage.passerelle)
			end
		end
	end
end

-- Au bord de la falaise, dans la direction angle, tourné vers la vallée
function Montagnes.bord(angle: number): CFrame
	local dessin = Relief.dessiner(Config)
	local best = Relief.colonne(dessin.pied, angle)
	local p, bord = dessin.pied[best], dessin.roches[best][16]
	local spot = V(bord[1], bord[2] - 0.7, bord[3])
	return CFrame.lookAt(spot, spot - V(p.nx, 0, p.nz))
end

----------------------------------------------------------------------------------------------------
-- Forêts : des bouquets de sapins tout simples, toujours les mêmes, posés par centaines. Un appareil réglé au minimum ne
-- montre que les plus proches ; la montagne, déjà peinte aux couleurs du bois, ne se troue pas

local AIGUILLES = { C.sapin, clair(C.sapin, 0.1), sombre(C.sapin, 0.1), C.sapin:Lerp(C.herbe, 0.22) }

-- Un sapin à étages, moulé en blanc. pans, etages : finesse
local function sapin(m: any, at: Vector3, haut: number, large: number, pans: number, etages: number, turn: number)
	for e = 1, etages do
		local t = (e - 1) / etages
		local y0, y1 = haut * t * 0.86, if e == etages then haut else haut * (t * 0.86 + 1.15 / etages)
		local tone = 0.74 + 0.26 * (e - 1) / math.max(etages - 1, 1)
		m.lisse:tour({ { large * (1 - t * 0.72), y0 }, { 0, y1 } }, CF(at) * CFrame.Angles(0, turn + e * 0.6, 0), Color3.new(tone, tone, tone), { pans = pans, ouvert = true, uni = true })
	end
end

-- Bouquet de tant d'arbres pour une pente de tant de degrés, qui monte vers +Z ; ses pieds s'enfoncent, rien ne flotte
local PENTES = { 6, 20, 35, 50 }
local function bouquet(m: any, pente: number, arbres: number)
	local tirage = Relief.hasard(pente + arbres - 4)
	local rise = math.tan(math.rad(pente))
	for i = 1, arbres do
		local a, r = i * 2.4 + tirage() * 0.7, 2 + math.sqrt(i) * 4.6
		local x, z = math.cos(a) * r, math.sin(a) * r * math.cos(math.rad(pente))
		local haut = 11 + tirage() * 8
		local large = haut * (0.21 + tirage() * 0.04)
		sapin(m, V(x, z * rise - 1.2 - large * rise * 0.6, z), haut + large * rise * 0.6, large, 5, 2, a)
	end
end

-- Rangée de sapins au bord d'une falaise dont la crête monte de tant de degrés vers +X
local CRETES = { 0, 16, 32 }
local function lisiere(m: any, pente: number)
	local tirage = Relief.hasard(pente * 5 + 6)
	local rise = math.tan(math.rad(pente))
	for i = 1, 6 do
		local haut = 13 + tirage() * 10
		local x = (i - 3.5) * 5.2 + (tirage() - 0.5) * 3
		local large = haut * (0.2 + tirage() * 0.05)
		local pied = 2 + large * rise * 0.6
		sapin(m, V(x, x * rise - pied, (tirage() - 0.5) * 13), haut + large * rise * 0.6, large, 6, 3, i)
	end
end

-- Tout ce qui pousse sur les falaises et la montagne. souffler : voir shared/Arrivage
function Montagnes.forets(parent: Instance, souffler: () -> ())
	local dessin = Relief.dessiner(Config)
	local tirage = Relief.hasard(101)
	local function poser(key: string, make: (any) -> (), cf: CFrame, scale: number, haze: number, snow: number)
		local tint = AIGUILLES[1 + math.floor(tirage() * #AIGUILLES)]:Lerp(AIR, haze):Lerp(C.neige, snow)
		Bloc.moule(parent, key, cf, make, { echelle = scale, ombre = false, teinte = { lisse = tint } })
	end

	-- Pas d'arbre dans l'eau, ni contre un chalet
	local chalets = {}
	for i, angle in LOOK.chalets do
		chalets[i] = Montagnes.bord(angle).Position
	end
	local function pris(at: Vector3): boolean
		for _, chalet in chalets do
			if (at - chalet).Magnitude < LOOK.bois.chalet then
				return true
			end
		end
		for _, chute in dessin.chutes do
			for _, row in chute.torrent do
				if (at.X - row[2][1]) ^ 2 + (at.Z - row[2][3]) ^ 2 < LOOK.bois.torrent ^ 2 then
					return true
				end
			end
		end
		return false
	end

	-- Boise une facette, selon Config.Relief.bois
	local function boiser(p: Vector3, q: Vector3, r: Vector3, reglage: any, scale: number)
		souffler()
		local cross = (q - p):Cross(r - p)
		if cross.Magnitude < 1 then
			return
		end
		local normal = if cross.Y < 0 then -cross.Unit else cross.Unit
		local center = (p + q + r) / 3
		local slope = math.deg(math.acos(math.clamp(normal.Y, -1, 1)))
		if slope > 57 or center.Y > NEIGE.bois + 16 or glacier(center) then
			return
		end
		local pente = PENTES[math.clamp(math.round((slope - 6) / 14.7) + 1, 1, 4)]
		local downhill = V(normal.X, 0, normal.Z)
		for _ = 1, math.floor(cross.Magnitude / 2 * normal.Y / reglage.surface + tirage()) do
			local u, v = tirage(), tirage()
			if u + v > 1 then
				u, v = 1 - u, 1 - v
			end
			local at = (p + (q - p) * u + (r - p) * v):Lerp(center, 0.4)
			if pris(at) then
				continue
			end
			local high = math.clamp((at.Y - 90) / (NEIGE.bois - 90), 0, 1)
			local far = math.clamp((V(at.X, 0, at.Z).Magnitude - 620) / 380, 0, 1)
			poser(`montagne:bois:{reglage.arbres}:{pente}`, function(m)
				bouquet(m, pente, reglage.arbres)
			end, CFrame.lookAt(at, at + downhill), scale * (1.12 - 0.4 * high + tirage() * 0.16), far * LOOK.voile, if high > 0.75 then 0.3 * tirage() else 0)
		end
	end

	-- Sur la montagne : plus la pente est douce et basse, plus c'est dense
	local grid = dessin.massif
	for k = 2, #grid - 2 do
		for i = 1, #grid[1] - 1 do
			local a, b, c, d = grid[k][i], grid[k][i + 1], grid[k + 1][i + 1], grid[k + 1][i]
			-- Les mêmes facettes que la montagne (voir facettes)
			local cuts = if a.pli then { { a, b, c }, { a, c, d } } else { { a, b, d }, { b, c, d } }
			for _, t in cuts do
				local p, q, r = V(t[1].x, t[1].y, t[1].z), V(t[2].x, t[2].y, t[2].z), V(t[3].x, t[3].y, t[3].z)
				local center = (p + q + r) / 3
				if center.Y > 20 and bois(center) then
					boiser(p, q, r, LOOK.bois.montagne, 1)
				end
			end
		end
	end

	-- Sur les falaises
	local function roche(n: number, k: number): Vector3
		local point = dessin.roches[(n - 1) % #dessin.pied + 1][k]
		return V(point[1], point[2], point[3])
	end
	local function nue(n: number): boolean
		local p = dessin.pied[(n - 1) % #dessin.pied + 1]
		return p.glace or p.bonds ~= nil
	end
	-- Les grandes pentes, bien plates sur deux étages et deux colonnes : les mêmes bouquets que la montagne
	local plein: { [number]: boolean } = {}
	for i = 1, #dessin.pied - 1, 2 do
		if nue(i) or nue(i + 1) or nue(i + 2) then
			continue
		end
		for k = 3, Relief.HAUT - 3, 4 do
			local a, b, c, d = roche(i, k), roche(i + 2, k), roche(i + 2, k + 3), roche(i, k + 3)
			local cross = (c - a):Cross(d - b)
			local normal, center = cross.Unit, (a + b + c + d) / 4
			local plate = true
			for n = i, i + 2 do
				for row = k, k + 3 do
					plate = plate and math.abs(normal:Dot(roche(n, row) - center)) < 4
				end
			end
			if plate and math.abs(normal.Y) > 0.56 then
				boiser(a, b, c, LOOK.bois.falaise, 0.85)
				boiser(a, c, d, LOOK.bois.falaise, 0.85)
				for row = k, k + 2 do
					plein[i * 20 + row], plein[(i + 1) * 20 + row] = true, true
				end
			end
		end
	end
	-- Les terrasses et les petites pentes : de petits bouquets, par bosquets
	for i = 1, #dessin.pied do
		for k = 3, Relief.HAUT do
			if plein[i * 20 + k] or nue(i) or nue(i + 1) then
				continue
			end
			local a, b, c, d = roche(i, k), roche(i + 1, k), roche(i + 1, k + 1), roche(i, k + 1)
			if bruit(a.X * 0.02, a.Z * 0.02, 8) > -0.3 then
				local pans: { { Vector3 } } = if a.Y + c.Y > b.Y + d.Y then { { a, b, c }, { a, c, d } } else { { a, b, d }, { b, c, d } }
				for _, t in pans do
					boiser(t[1], t[2], t[3], LOOK.bois.terrasse, 0.8)
				end
			end
		end
	end

	-- Au bord des falaises, sauf devant les chalets, et quelques sapins accrochés aux gradins
	local since = 0
	for i, p in dessin.pied do
		for _, angle in LOOK.chalets do
			if math.abs((p.angle - angle + 180) % 360 - 180) < 1.8 then
				since = 0
			end
		end
		local rows = dessin.roches[i]
		souffler()
		since += 13
		if p.glace or p.bonds then
			continue
		end
		if since > 26 and tirage() < 0.62 and bruit(p.long * 0.012, 41) > -0.35 then
			-- La rangée suit la crête, sous la droite qui joint ses deux voisines : aucun pied ne dépasse dans le vide
			local milieu, gauche, droite = roche(i, 15), roche(i - 1, 15), roche(i + 1, 15)
			local along = V(droite.X - gauche.X, 0, droite.Z - gauche.Z)
			local rise = droite.Y - gauche.Y
			local bosse = milieu.Y - (gauche.Y + droite.Y) / 2
			local slope = math.deg(math.atan2(math.abs(rise), along.Magnitude))
			if along.Magnitude < 40 and math.abs(bosse) < 7 and slope < 38 then
				since = 0
				local pente = CRETES[math.clamp(math.round(slope / 16) + 1, 1, 3)]
				local spot = milieu + V(p.nx, 0, p.nz) * (7 + tirage() * 14) - UP * math.max(bosse, 0)
				local up = if rise >= 0 then along else -along
				poser(`montagne:lisiere:{pente}`, function(m)
					lisiere(m, pente)
				end, CFrame.fromMatrix(spot, up.Unit, Vector3.yAxis), 0.85 + tirage() * 0.35, 0.04, 0)
			end
		end
		for _, k in { 5, 7, 9, 11, 13 } do
			local dessous, dessus = rows[k - 1], rows[k]
			local fond = (dessus[1] - dessous[1]) * p.nx + (dessus[3] - dessous[3]) * p.nz
			if fond > 2.6 and fond < 9 and tirage() < 0.3 then
				local t = 0.35 + tirage() * 0.3
				local spot = V(dessous[1] + (dessus[1] - dessous[1]) * t, dessous[2] + (dessus[2] - dessous[2]) * t, dessous[3] + (dessus[3] - dessous[3]) * t)
				poser("montagne:sapin", function(m)
					sapin(m, V(0, -0.6, 0), 15, 3.3, 6, 3, 0)
				end, CF(spot) * CFrame.Angles(0, tirage() * 6, 0), 0.35 + tirage() * 0.4, 0, 0)
			end
		end
	end
end

return Montagnes
