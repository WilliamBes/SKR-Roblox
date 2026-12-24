-- Pièces communes aux véhicules, moulées (voir shared/Moule) : roues, phares, selles, sièges, volant, pédalier et rangement
-- des caisses. Tout ce qui bouge en roulant est un sous-modèle qui tient à son moyeu, sa pièce principale. Ses attributs
-- disent comment (voir client/Vehicule) : « Tour », radians par stud parcouru, autour de l'axe X du moyeu ; « Direction »,
-- part du braquage, autour de son axe Y.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Palette = require(ReplicatedStorage.Shared.Palette)
local Bloc = require(script.Parent.Bloc)

local Roues = {}

local C = Palette.couleurs
local clair, sombre = Palette.clair, Palette.sombre
local V, CF = Vector3.new, CFrame.new
local rad, sin, cos = math.rad, math.sin, math.cos

local GOMME = C.fer:Lerp(C.encre, 0.45)
local GOMME_CLAIRE = C.fer:Lerp(C.encre, 0.15)
local CHROME = clair(C.acier, 0.35)
Roues.GOMME, Roues.CHROME = GOMME, CHROME

-- Le profil tourné d'une roue ou d'un essieu est couché : son axe Y devient l'axe X
Roues.COUCHE = CFrame.Angles(0, 0, rad(90))
-- Un profil tourné qui regarde devant : son axe Y devient -Z
Roues.DEVANT = CFrame.Angles(rad(-90), 0, 0)
-- Un contour dessiné de profil : ses points sont { vers l'avant, hauteur }, son épaisseur va de gauche à droite
Roues.PROFIL = CFrame.Angles(0, rad(90), 0)
local COUCHE, DEVANT = Roues.COUCHE, Roues.DEVANT

local function tourne(x: number, y: number, z: number): CFrame
	return CFrame.Angles(rad(x), rad(y), rad(z))
end
Roues.tourne = tourne

-- Points d'un contour, donnés à la suite : x1, y1, x2, y2…
function Roues.profil(...: number): { Vector2 }
	local numbers, points = { ... }, {}
	for i = 1, #numbers, 2 do
		table.insert(points, Vector2.new(numbers[i], numbers[i + 1]))
	end
	return points
end

-- Section d'une carrosserie, pareille à gauche et à droite, à la profondeur z. points : { demi-largeur, hauteur } du haut
-- vers le bas ; ox : décalée de côté
function Roues.section(z: number, points: { { number } }, ox: number?): { Vector3 }
	local ring, x = {}, ox or 0
	for i = #points, 1, -1 do
		table.insert(ring, V(x - points[i][1], points[i][2], z))
	end
	for _, p in points do
		table.insert(ring, V(x + p[1], p[2], z))
	end
	return ring
end

----------------------------------------------------------------------------------------------------
-- Assemblage

-- Centre des caisses rangées sur un plateau à la hauteur floor : étage par étage, d'avant en arrière.
-- half : demi-hauteur d'une caisse
function Roues.grid(floor: number, xs: { number }, zs: { number }, levels: number, half: number): { CFrame }
	local places = {}
	for level = 0, levels - 1 do
		for _, z in zs do
			for _, x in xs do
				table.insert(places, CF(x, floor + half + level * (2 * half + 0.04), z))
			end
		end
	end
	return places
end

-- Petite pièce invisible, principale de son modèle : ce qui l'entoure y tient. Son pivot est l'origine du modèle.
function Roues.repere(model: Model, base: CFrame, at: CFrame): BasePart
	local part = Bloc.ghost(Bloc.part(model, V(0.6, 0.6, 0.6), base * at, C.fer))
	part.Name = "Repere"
	part.Transparency = 1
	part.PivotOffset = at:Inverse()
	model.PrimaryPart = part
	return part
end

-- Ce qui tourne avec le guidon autour de axis (son axe Y), ratio fois plus que les roues. make dessine dans le repère du
-- véhicule, roues droites. Renvoie le sous-modèle, pour y accrocher une roue.
function Roues.pivot(model: Model, base: CFrame, name: string, axis: CFrame, ratio: number, key: string, make: (any) -> ()): Model
	local group = Bloc.model(model, name)
	Roues.repere(group, base, axis)
	group:SetAttribute("Direction", ratio)
	Bloc.moule(group, key, base, make, { fondre = { "metal" } })
	return group
end

-- Guidon ou volant du véhicule kind, à la place dite par Config
function Roues.guidon(model: Model, base: CFrame, kind: string, make: (any) -> (), key: string?): Model
	local rider = Config.Vehicles[kind].rider
	local axis = CF(0, rider.steer[1], rider.steer[2]) * tourne(rider.steer[3], 0, 0)
	return Roues.pivot(model, base, "Guidon", axis, rider.ratio or 1, key or `guidon:{kind}`, make)
end

-- Pose une roue moulée. cf : son moyeu ; make dessine autour de l'origine, l'axe selon X, le côté visible vers +X ; radius :
-- son rayon ; steer : part du braquage ; flip : tournée vers la gauche
function Roues.roue(model: Instance, name: string, key: string, cf: CFrame, radius: number, make: (any) -> (), steer: number?, flip: boolean?)
	local group = Bloc.model(model, name)
	local parts = Bloc.moule(group, key, if flip then cf * CFrame.Angles(0, math.pi, 0) else cf, make, { fondre = { "metal", "bois" } })
	group:SetAttribute("Tour", (if flip then -1 else 1) / radius)
	if steer then
		group:SetAttribute("Direction", steer)
	end
	group.PrimaryPart = parts.lisse
end

----------------------------------------------------------------------------------------------------
-- Roues, dessinées autour de l'origine : axe selon X, côté visible vers +X

-- Roue de vélo : pneu à flancs crème, jante, rayons croisés par paires et un réflecteur. Peu de rayons : avec des motifs
-- serrés, une roue rapide semble arrêtée ou à l'envers.
function Roues.velo(m: any, radius: number, width: number)
	local w = width / 2
	m.lisse:tour({
		{ radius - 0.3, -w * 0.7, C.creme },
		{ radius - 0.12, -w, GOMME },
		{ radius, -w * 0.5 },
		{ radius, w * 0.5, GOMME },
		{ radius - 0.12, w, C.creme },
		{ radius - 0.3, w * 0.7, GOMME },
	}, COUCHE, GOMME, { pans = 12, boucle = true, uni = true })
	m.lisse:tour({ { radius - 0.4, -w * 0.45 }, { radius - 0.27, -w * 0.66 }, { radius - 0.27, w * 0.66 }, { radius - 0.4, w * 0.45 } }, COUCHE, CHROME, { pans = 12, boucle = true, uni = true })
	-- Moyeu à deux flasques
	m.lisse:tour({ { 0.09, -w - 0.12 }, { 0.17, -w - 0.06 }, { 0.17, -w }, { 0.09, -w + 0.05 }, { 0.09, w - 0.05 }, { 0.17, w }, { 0.17, w + 0.06 }, { 0.09, w + 0.12 } }, COUCHE, C.acier, { pans = 6, uni = true })
	for i = 0, 5 do
		local a = i * math.pi / 3
		for _, s in { -1, 1 } do
			local b = a + s * 0.17
			m.lisse:tube({ V(s * w * 0.9, sin(a) * 0.13, cos(a) * 0.13), V(0, sin(b) * (radius - 0.36), cos(b) * (radius - 0.36)) }, 0.055, C.acier, { pans = 3, uni = true, ouvert = true })
		end
	end
	m.lisse:pave(V(0.16, radius * 0.2, radius * 0.3), CF(0, radius * 0.58, 0), C.orange, { arete = 0.03, uni = true })
end

-- Roue d'engin à moteur : gros pneu sculpté, jante creuse et chapeau. o.crampons : { nombre, saillie, "chevron" ou "pave" } ;
-- o.jante : sa couleur ; o.voile : couleur du creux ; o.trous : nombre de fenêtres ; o.flanc : liseré du pneu ; o.boulons ;
-- o.cale : part du rayon prise par la jante
function Roues.pneu(m: any, radius: number, width: number, o: any)
	local w, tread = width / 2, o.crampons
	local rise = tread[2]
	local r = radius - rise
	local rim = radius * (o.cale or 0.56)
	local jante = o.jante or C.creme
	-- Pneu : bande de roulement, épaules cassées, flancs bombés
	m.lisse:tour({
		{ rim, -w * 0.72 },
		{ rim + (r - rim) * 0.45, -w, o.flanc or GOMME },
		{ rim + (r - rim) * 0.62, -w, GOMME },
		{ r - 0.05, -w * 0.9 },
		{ r, -w * 0.72 },
		{ r, w * 0.72 },
		{ r - 0.05, w * 0.9 },
		{ rim + (r - rim) * 0.62, w, o.flanc or GOMME },
		{ rim + (r - rim) * 0.45, w, GOMME },
		{ rim, w * 0.72 },
	}, COUCHE, GOMME, { pans = 12, boucle = true, uni = true })
	-- Sculptures : chevrons de tracteur, ou pavés d'un bord à l'autre
	for i = 0, tread[1] - 1 do
		local a = i / tread[1] * math.pi * 2
		if tread[3] == "chevron" then
			for _, s in { -1, 1 } do
				local at = CFrame.Angles(a + (if s > 0 then math.pi / tread[1] else 0), 0, 0) * CF(s * w * 0.46, r + rise / 2 - 0.06, 0) * tourne(0, s * 34, 0)
				m.lisse:pave(V(w * 1.14, rise + 0.12, radius * 0.17), at, GOMME_CLAIRE, { haut = { 1, 0.72 }, uni = true })
			end
		else
			for k, s in { -1, 0, 1 } do
				local at = CFrame.Angles(a + (if k == 2 then math.pi / tread[1] else 0), 0, 0) * CF(s * w * 0.68, r + rise / 2 - 0.05, 0)
				m.lisse:pave(V(w * (if s == 0 then 0.62 else 0.6), rise + 0.1, radius * 0.34), at, GOMME_CLAIRE, { haut = { 0.86, 0.8 }, uni = true })
			end
		end
	end
	-- Jante : rebord, creux, puis voile bombé, et ses fenêtres sombres
	local dish = w * (o.creux or 0.5)
	m.lisse:tour({ { rim + 0.02, w * 0.6 }, { rim + 0.05, w * 0.86 }, { rim - 0.1, w * 0.86 }, { rim * 0.84, dish } }, COUCHE * tourne(180, 0, 0), jante, { pans = 12, ouvert = true, uni = true })
	m.lisse:tour({ { rim * 0.86, dish }, { rim * 0.46, dish + w * 0.16 }, { rim * 0.34, dish + w * 0.16 }, { rim * 0.3, w * 0.98 }, { rim * 0.18, w * 1.08 }, { 0, w * 1.08 } }, COUCHE * tourne(180, 0, 0), o.voile or jante, { pans = 12, ouvert = true, uni = true })
	for i = 0, o.trous - 1 do
		local a = i / o.trous * math.pi * 2
		local at = CFrame.Angles(a, 0, 0) * CF(dish + w * 0.09, rim * 0.66, 0)
		m.lisse:pave(V(0.06, rim * 0.24, rim * 0.34), at, GOMME, { arete = 0.02, uni = true })
	end
	for i = 0, (o.boulons or 0) - 1 do
		local a = (i + 0.5) / o.boulons * math.pi * 2
		m.lisse:cylindre(0.08, rim * 0.13, CFrame.Angles(a, 0, 0) * CF(dish + w * 0.19, rim * 0.41, 0) * COUCHE, CHROME, 6, { uni = true })
	end
	-- L'autre côté : simple disque
	m.lisse:tour({ { rim * 0.98, w * 0.62 }, { rim * 0.5, w * 0.4 }, { 0, w * 0.4 } }, COUCHE, sombre(jante, 0.3), { pans = 12, ouvert = true, uni = true })
end

----------------------------------------------------------------------------------------------------
-- Pièces de carrosserie. cf est donné dans le repère du véhicule, sauf mention.

-- Garde-boue qui suit la roue. cf : au moyeu ; from, to : début (derrière) et fin (devant), en degrés depuis le haut
function Roues.aile(couche: any, cf: CFrame, radius: number, width: number, from: number, to: number, color: Color3, o: any?)
	local w, t = width / 2, (o and o.epais) or 0.09
	local profil = { { radius, -w }, { radius + t * 0.6, -w - 0.03 }, { radius + t * 2, -w * 0.62 }, { radius + t * 2, w * 0.62 }, { radius + t * 0.6, w + 0.03 }, { radius, w } }
	couche:tour(profil, cf * COUCHE, color, { de = from, a = to, pans = (o and o.pans) or 7, boucle = true, uni = o and o.uni })
end

-- Garde-boue bombé d'autrefois. at : milieu de la roue ; x1, x2 : bords du côté de la carrosserie et du dehors ; rings :
-- { angle depuis le haut, positif vers l'arrière, en degrés, rayon du dessous, épaisseur }
function Roues.galbe(couche: any, at: CFrame, x1: number, x2: number, rings: { { number } }, color: Color3, o: any?)
	local sections, w = {}, x2 - x1
	for _, r in rings do
		local up, back, low, thick = cos(rad(r[1])), sin(rad(r[1])), r[2], r[3]
		local function p(x: number, d: number): Vector3
			return at * V(x1 + w * x, up * d, back * d)
		end
		table.insert(sections, { p(0, low), p(0, low + thick * 0.8), p(0.3, low + thick), p(0.66, low + thick * 0.9), p(0.92, low + thick * 0.5), p(1, low) })
	end
	couche:peau(sections, color, { boucle = true, bouts = true, uni = o and o.uni, force = o and o.force })
end

-- Phare rond qui regarde vers -Z de cf : cuvelage, cerclage et verre allumé
function Roues.phare(m: any, cf: CFrame, radius: number, color: Color3?)
	m.lisse:tour({ { radius * 0.3, -radius * 1.15 }, { radius * 0.8, -radius * 0.7 }, { radius, -radius * 0.1 }, { radius, 0.02 } }, cf * DEVANT, color or C.fer, { pans = 10, uni = true })
	m.lisse:tour({ { radius * 0.96, -0.02 }, { radius * 1.14, 0 }, { radius * 1.14, radius * 0.2 }, { radius * 0.86, radius * 0.26 }, { radius * 0.86, 0 } }, cf * DEVANT, CHROME, { pans = 10, boucle = true, uni = true })
	m.lumiere:tour({ { radius * 0.88, radius * 0.08 }, { radius * 0.6, radius * 0.24 }, { 0, radius * 0.3 } }, cf * DEVANT, C.lampe, { pans = 10, ouvert = true, uni = true })
end

-- Feu arrière dans sa platine : il regarde vers +Z de cf
function Roues.feu(m: any, cf: CFrame, size: Vector3, color: Color3?)
	m.lisse:pave(V(size.X + 0.12, size.Y + 0.12, size.Z), cf, CHROME, { arete = 0.03, uni = true })
	m.lumiere:pave(V(size.X, size.Y, size.Z), cf * CF(0, 0, 0.05), color or C.rouge, { arete = 0.03, uni = true })
end

-- L'épi de la ferme, en relief : il regarde vers -Z de cf ; size : sa hauteur
function Roues.epi(couche: any, cf: CFrame, size: number, color: Color3?)
	local tint = color or C.jaune
	couche:pave(V(size * 0.07, size * 0.62, size * 0.06), cf * CF(0, -size * 0.2, 0), tint, { uni = true })
	for k = 0, 2 do
		for _, s in { -1, 1 } do
			couche:losange(V(size * 0.2, size * 0.3, size * 0.1), cf * CF(s * size * 0.12, -size * 0.06 + k * size * 0.17, 0) * tourne(0, 0, s * -32), if k == 1 then clair(tint, 0.2) else tint, { uni = true })
		end
	end
	couche:losange(V(size * 0.17, size * 0.3, size * 0.1), cf * CF(0, size * 0.42, 0), clair(tint, 0.3), { uni = true })
end

-- Boulons en rond, têtes vers -Z de cf
function Roues.boulons(couche: any, cf: CFrame, radius: number, count: number, size: number, color: Color3?)
	for i = 0, count - 1 do
		couche:cylindre(size * 0.5, size, cf * tourne(0, 0, i * 360 / count) * CF(0, radius, 0) * DEVANT, color or C.acier, 6, { uni = true })
	end
end

-- Plancher ou benne en planches dans la longueur, sur trois teintes, clouées aux deux bouts. cf : milieu du dessus
function Roues.planches(m: any, cf: CFrame, width: number, length: number, count: number, thick: number?)
	local plank, high = width / count, thick or 0.2
	m.bois:pave(V(width - 0.06, 0.03, length - 0.12), cf * CF(0, 0.015 - high, 0), C.boisSombre, { uni = true }) -- on ne voit pas au travers
	for i = 1, count do
		local tint = C.boisClair:Lerp(C.bois, (i * 5 % 3) / 3)
		local x = (i - 0.5) * plank - width / 2
		m.bois:pave(V(plank - 0.05, high, length - (i * 7 % 3) * 0.05), cf * CF(x, -high / 2, 0), tint, { axe = 3, arete = 0.04, uni = true })
	end
end

-- Selle de vélo en cuir, sur ses ressorts. cf : milieu du dessus, nez vers -Z
function Roues.selle(m: any, cf: CFrame, color: Color3?)
	local cuir = color or C.cuir
	local function section(z: number, half: number, top: number, drop: number): { Vector3 }
		return { cf * V(-half, top - drop, z), cf * V(-half * 0.86, top - 0.03, z), cf * V(-half * 0.4, top, z), cf * V(half * 0.4, top, z), cf * V(half * 0.86, top - 0.03, z), cf * V(half, top - drop, z) }
	end
	m.lisse:peau({ section(-0.72, 0.09, -0.05, 0.12), section(-0.6, 0.14, 0, 0.18), section(-0.2, 0.17, 0, 0.2), section(0.12, 0.32, 0.02, 0.22), section(0.42, 0.4, 0.05, 0.24), section(0.58, 0.32, 0.03, 0.16) }, cuir, { boucle = true, bouts = true, force = 0.6 })
	-- Rivets, ressorts et chariot
	for _, s in { -1, 1 } do
		m.lisse:losange(V(0.08, 0.05, 0.08), cf * CF(s * 0.24, 0.05, 0.42), C.jaune, { uni = true })
		m.lisse:tour({ { 0.1, -0.42 }, { 0.13, -0.36 }, { 0.09, -0.32 }, { 0.13, -0.27 }, { 0.09, -0.23 }, { 0.12, -0.18 } }, cf * CF(s * 0.22, 0, 0.4), CHROME, { pans = 6, uni = true })
		m.lisse:tube({ cf * V(s * 0.06, -0.2, -0.55), cf * V(s * 0.1, -0.4, -0.05), cf * V(s * 0.22, -0.42, 0.4) }, 0.06, C.fer, { pans = 4, uni = true })
	end
end

-- Siège capitonné. cf : milieu du dessus de l'assise ; width : sa largeur ; back : hauteur du dossier
function Roues.siege(m: any, cf: CFrame, width: number, back: number, color: Color3?)
	local cuir = color or C.cuir
	local couture = sombre(cuir, 0.35)
	m.lisse:pave(V(width, 0.42, 1.5), cf * CF(0, -0.21, 0) * tourne(3, 0, 0), cuir, { arete = 0.12, haut = { 0.94, 0.95 } })
	m.lisse:pave(V(width, back, 0.36), cf * CF(0, back / 2 - 0.08, 0.86) * tourne(9, 0, 0), cuir, { arete = 0.12, haut = { 0.9, 0.9 } })
	-- Bourrelets et coutures
	local count = math.max(2, math.round(width / 0.55))
	for i = 1, count - 1 do
		local x = (i / count - 0.5) * width * 0.9
		m.lisse:pave(V(0.05, 0.03, 1.2), cf * CF(x, 0.005, -0.02) * tourne(3, 0, 0), couture, { uni = true })
		m.lisse:pave(V(0.05, back * 0.78, 0.03), cf * CF(x * 0.96, back / 2 - 0.05, 0.68) * tourne(9, 0, 0), couture, { uni = true })
	end
end

-- Volant : jante gainée, trois branches et moyeu. cf : son centre, l'axe Y vers le conducteur, le haut vers -Z
function Roues.volant(m: any, cf: CFrame, radius: number, color: Color3?)
	m.lisse:anneau(radius, 0.16, cf, color or C.cuir, 14, 6, { uni = true })
	for i = 0, 2 do
		local a = rad(90 + i * 120)
		m.lisse:tube({ cf * V(0, -0.08, 0), cf * V(cos(a) * radius, 0, sin(a) * radius) }, 0.11, CHROME, { pans = 4, uni = true, ouvert = true })
	end
	m.lisse:tour({ { 0.13, -0.3 }, { 0.2, -0.1 }, { 0.2, 0.02 }, { 0.12, 0.08 }, { 0, 0.08 } }, cf, C.fer, { pans = 8, uni = true })
	m.lisse:cylindre(0.04, 0.2, cf * CF(0, 0.09, 0), C.jaune, 8, { uni = true })
end

-- Rétroviseur au bout de sa tige. cf : pied de la tige, sur la carrosserie ; side : 1 à droite ; size : la glace
function Roues.retro(m: any, cf: CFrame, side: number, size: Vector2)
	local at = cf * CF(side * 0.62, 0.34, 0)
	m.lisse:tube({ cf.Position, cf * V(side * 0.42, 0.02, 0), at.Position }, 0.09, CHROME, { pans = 4, uni = true })
	m.lisse:pave(V(size.X, size.Y, 0.16), at * tourne(0, side * -10, 0), C.fer, { arete = 0.05, uni = true })
	m.lisse:pave(V(size.X - 0.1, size.Y - 0.1, 0.05), at * tourne(0, side * -10, 0) * CF(0, 0, 0.08), C.vitre, { arete = 0.02, uni = true })
end

-- Pédalier : plateau denté, manivelles et pédales. Celui du vélo et du triporteur, à la place dite par Config
function Roues.pedalier(model: Model, base: CFrame, kind: string)
	local pedals = Config.Vehicles[kind].rider.pedals
	local group = Bloc.model(model, "Pedalier")
	local axle = CF(0, pedals[1], pedals[2])
	local crank, spread = pedals[3], pedals[4]
	Roues.repere(group, base * axle, CFrame.identity)
	group:SetAttribute("Tour", Config.Bike.pedal * 2 * math.pi)
	Bloc.moule(group, "pedalier", base * axle, function(m)
		m.lisse:cylindre(0.62, 0.2, COUCHE, C.fer, 6, { uni = true })
		m.lisse:tour({ { 0.3, 0.2 }, { 0.42, 0.2 }, { 0.42, 0.27 }, { 0.3, 0.27 } }, COUCHE * tourne(180, 0, 0), C.jaune, { pans = 12, boucle = true, uni = true })
		for i = 0, 11 do
			m.lisse:pave(V(0.05, 0.1, 0.1), CFrame.Angles(i * math.pi / 6, 0, 0) * CF(0.235, 0.44, 0), C.jaune, { haut = { 1, 0.5 }, uni = true })
		end
		for i = 0, 4 do
			m.lisse:pave(V(0.05, 0.34, 0.09), CFrame.Angles(i * math.pi * 0.4, 0, 0) * CF(0.23, 0.17, 0), C.acier, { uni = true })
		end
		for _, s in { -1, 1 } do
			m.lisse:tube({ V(s * 0.28, 0, 0), V(s * 0.36, s * crank, 0) }, 0.13, C.acier, { pans = 4, uni = true })
			m.lisse:pave(V(0.44, 0.12, 0.34), CF(s * spread, s * crank, 0), C.encre, { arete = 0.03, uni = true })
			m.lisse:pave(V(0.05, 0.08, 0.36), CF(s * (spread + 0.18), s * crank, 0), C.orange, { uni = true })
		end
	end, { fondre = { "metal" } })
end

return Roues
