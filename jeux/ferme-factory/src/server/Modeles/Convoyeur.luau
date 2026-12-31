-- Un convoyeur, du bâtiment qui produit à celui qui s'en sert : un tapis sombre entre deux longerons de bois, des rouleaux,
-- des pieds de fer et, au bas des montées, un moteur. Au-dessus d'un chemin de terre, c'est un pont sur chevalets, avec
-- garde-corps et gabarit rayé ; sous une route, il plonge dans une tranchée maçonnée. On marche et on se laisse porter
-- dessus. Ce qu'il porte est dessiné par chaque appareil (client/Convoyeurs). Repère : celui de la ferme.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Convoyeurs = require(ReplicatedStorage.Shared.Convoyeurs)
local Palette = require(ReplicatedStorage.Shared.Palette)
local Aiguillage = require(script.Parent.Aiguillage)
local Bloc = require(script.Parent.Bloc)
local Chassis = require(script.Parent.Chassis)
local Logos = require(script.Parent.Logos)
local Roues = require(script.Parent.Roues)
local Voirie = require(script.Parent.Voirie)

local Convoyeur = {}

local C = Palette.couleurs
local V, CF = Vector3.new, CFrame.new
local clair, sombre = Palette.clair, Palette.sombre
local tourne = Roues.tourne
local COUCHE, DEVANT = Roues.COUCHE, Roues.DEVANT

local LOOK = Config.BeltLook
local BORD, RAMPE, TAPIS, HAUT = Chassis.BORD, Chassis.RAMPE, Chassis.TAPIS, Chassis.HAUT
local PLANCHE = 6.2 -- longueur d'un longeron
local SOL = Config.Ground.lawn

type Trace = Convoyeurs.Trace

----------------------------------------------------------------------------------------------------
-- Carter, moteur, tranchée

-- Contour en arceau : deux jambes et une voûte. half : demi-largeur ; low, high : du pied à la clé
local function arceau(half: number, low: number, high: number): { Vector2 }
	local round = math.min(half * 0.62, (high - low) * 0.4)
	local points = { Vector2.new(-half, low) }
	for i = 0, 3 do
		local angle = math.pi - i / 3 * math.pi / 2
		table.insert(points, Vector2.new(-half + round + math.cos(angle) * round, high - round + math.sin(angle) * round))
	end
	for i = 0, 3 do
		local angle = math.pi / 2 - i / 3 * math.pi / 2
		table.insert(points, Vector2.new(half - round + math.cos(angle) * round, high - round + math.sin(angle) * round))
	end
	table.insert(points, Vector2.new(half, low))
	return points
end

local CARTER = 2.5 -- longueur du carter
-- Carter de tôle au départ et à l'arrivée : les caisses y entrent et en sortent sous des lanières. Son logo dit ce qui
-- passe, son témoin s'il tourne. Origine : au sol, sous le bout du tapis, qui part vers -Z
local function carter(item: string): (any) -> ()
	return function(m: any)
		local low, high = SOL + 0.35, LOOK.low + 2.75
		local outer, inner = arceau(BORD + 0.3, low, high), arceau(BORD + 0.12, low, high - 0.2)
		local body = C.turquoise
		-- La tôle : dehors, dedans, et ses deux tranches
		local function shell(points: { Vector2 }, z0: number, z1: number, color: Color3, inward: boolean)
			for i = 1, #points - 1 do
				local a, b = points[i], points[i + 1]
				local along = b - a
				local out = V(-along.Y, along.X, 0) * (if inward then -1 else 1)
				local tint = if i == 1 or i == #points - 1 then color else clair(color, 0.05 + 0.03 * (i % 3))
				m.lisse:face({ V(a.X, a.Y, z0), V(b.X, b.Y, z0), V(b.X, b.Y, z1), V(a.X, a.Y, z1) }, out, tint)
			end
		end
		shell(outer, 0, -CARTER, body, false)
		shell(inner, 0, -CARTER, sombre(body, 0.55), true)
		-- Fond fermé, cadre jaune à la sortie, deux nervures
		local function cadreArc(a: { Vector2 }, b: { Vector2 }, z: number, depth: number, color: Color3)
			local ring = table.clone(a)
			for i = #b, 1, -1 do
				table.insert(ring, b[i])
			end
			m.lisse:contour(ring, depth, CF(0, 0, z), color, { uni = true, arete = 0.04 })
		end
		m.lisse:contour(outer, 0.16, CF(0, 0, 0.02), sombre(body, 0.1), { uni = true, arete = 0.05 })
		cadreArc(arceau(BORD + 0.44, low, high + 0.14), inner, -CARTER + 0.1, 0.34, C.jaune)
		cadreArc(arceau(BORD + 0.37, low, high + 0.07), outer, -0.42, 0.16, sombre(body, 0.22))
		-- Lanières, deux longueurs
		for i = -3, 3 do
			local long = if i % 2 == 0 then 0.62 else 0.5
			m.lisse:pave(V(0.4, long, 0.05), CF(i * 0.44, high - 0.32 - long / 2, -CARTER + 0.12), if i % 2 == 0 then sombre(C.fer, 0.35) else C.fer, { uni = true })
		end
		-- Le logo, des deux côtés et au dos
		for _, s in { -1, 1 } do
			Logos.pastille(m, item, CF(s * (BORD + 0.31), low + 1.62, -CARTER * 0.56) * tourne(0, -90 * s, 0), 1.7)
			-- Pieds de fer et patins
			for _, z in { -0.3, -CARTER + 0.3 } do
				m.metal:pave(V(0.3, low - SOL + 0.3, 0.34), CF(s * (BORD + 0.14), (low + SOL) / 2 + 0.05, z), C.fer, { uni = true })
				m.metal:pave(V(0.7, 0.14, 0.7), CF(s * (BORD + 0.14), SOL + 0.06, z), sombre(C.fer, 0.2), { uni = true })
			end
			for _, z in { -0.24, -0.72 - CARTER * 0.75 } do
				m.lisse:losange(V(0.12, 0.2, 0.2), CF(s * (BORD + 0.33), low + 0.3, z), C.acier, { uni = true })
			end
		end
		Logos.pastille(m, item, CF(0, low + 1.62, 0.1) * tourne(0, 180, 0), 1.7)
		-- Socle du témoin
		m.metal:tour({ { 0.34, 0 }, { 0.3, 0.14 } }, CF(0, high - 0.02, -CARTER / 2), C.fer, { pans = 8, uni = true })
	end
end

-- Moteur au bas d'une montée. Origine : au sol, sous le tapis, haut ici de MOTEUR ; il est à droite, le long de Z
local MOTEUR = LOOK.motor
local function moteur(m: any)
	local box = CF(2.95, 0, 0.35)
	m.pierre:pave(V(1.9, 0.42, 2.7), CF(2.95, 0.2, -0.15), C.pierre, { arete = 0.1, uni = true })
	-- Réducteur à couvercle boulonné, puis le moteur à ailettes
	m.lisse:pave(V(1.05, 1.15, 1.1), box * CF(0, 0.98, 0), C.turquoise, { arete = 0.13, force = 0.5 })
	m.lisse:pave(V(1.18, 0.16, 1.24), box * CF(0, 0.92, 0), sombre(C.turquoise, 0.2), { arete = 0.04, uni = true })
	local fins: { { any } } = { { 0.3, 0 }, { 0.44, 0.06 } }
	for i = 0, 4 do
		table.insert(fins, { 0.5, 0.12 + i * 0.2, clair(C.turquoise, 0.08) })
		table.insert(fins, { 0.5, 0.22 + i * 0.2, sombre(C.turquoise, 0.3) })
		table.insert(fins, { 0.41, 0.22 + i * 0.2, sombre(C.turquoise, 0.3) })
		table.insert(fins, { 0.41, 0.32 + i * 0.2 })
	end
	table.insert(fins, { 0.46, 1.16, C.fer })
	table.insert(fins, { 0.36, 1.34, C.fer })
	m.lisse:tour(fins, CF(2.95, 1, -0.18) * DEVANT, C.turquoise, { pans = 8, uni = true })
	-- Petite poulie et sa courroie
	m.lisse:cylindre(0.7, 0.2, CF(2.15, 1, 0.35) * COUCHE, C.acier, 6, { uni = true })
	m.lisse:tour({ { 0.32, -0.12 }, { 0.26, 0 }, { 0.32, 0.12 } }, CF(1.95, 1, 0.35) * COUCHE, C.jaune, { pans = 10, uni = true })
	local axle = V(1.95, MOTEUR - 0.2, 0)
	for _, s in { -1, 1 } do
		local a, b = V(1.95, 1, 0.35) + V(0, 0, s * 0.27), axle + V(0, 0, s * 0.5)
		m.lisse:pave(V(0.16, (b - a).Magnitude, 0.06), CFrame.lookAt((a + b) / 2, b, V(1, 0, 0)) * tourne(-90, 0, 0) * tourne(0, 90, 0), C.encre, { uni = true })
	end
	-- Arrêt d'urgence, câble et boîte de commande
	m.lisse:pave(V(0.46, 0.3, 0.46), box * CF(0.1, 1.68, 0), C.jaune, { arete = 0.05, uni = true })
	m.lisse:tour({ { 0.09, 0 }, { 0.09, 0.1 }, { 0.17, 0.12 }, { 0.17, 0.2 }, { 0.08, 0.26 }, { 0, 0.26 } }, box * CF(0.1, 1.83, 0), C.rouge, { pans = 8, uni = true })
	m.lisse:tube({ V(3.5, 0.9, 0.5), V(4, 0.8, 0.5), V(4.05, 0.1, 0.5) }, 0.13, C.encre, { pans = 5, uni = true, rayon = 0.3, segments = 2 })
end

-- Grande poulie du rouleau moteur, jaune, à cinq rayons : elle tourne. Son axe est X
local function poulie(m: any)
	m.lisse:tour({ { 0.46, -0.1 }, { 0.58, -0.13 }, { 0.51, 0 }, { 0.58, 0.13 }, { 0.46, 0.1 } }, COUCHE, C.jaune, { pans = 14, uni = true, boucle = true })
	m.lisse:tour({ { 0.17, -0.17 }, { 0.17, 0.17 }, { 0.08, 0.22 } }, COUCHE, C.fer, { pans = 8, uni = true })
	for i = 0, 4 do
		m.lisse:pave(V(0.12, 0.34, 0.15), tourne(i * 72, 0, 0) * CF(0, 0.32, 0), sombre(C.jaune, 0.12), { uni = true })
	end
end

-- Témoin sur un carter : une ampoule moulée en blanc, sa couleur dit si le tapis tourne
Convoyeur.MARCHE, Convoyeur.ARRET = C.feuille, C.rouge
local function temoin(m: any)
	m.lumiere:tour({ { 0.22, 0 }, { 0.22, 0.2 }, { 0.12, 0.36 }, { 0, 0.4 } }, CFrame.identity, Color3.new(1, 1, 1), { pans = 8, uni = true })
end

-- Tranchée maçonnée. Origine : au sol, au milieu de la bouche du tunnel ; elle remonte vers +Z.
-- nue : la bouche n'a ni parapet, ni piliers, ni lanternes, et son garde-corps commence plus loin (voir Convoyeurs.Tranchee)
local function tranchee(m: any, nue: boolean)
	local half, long = LOOK.trench[1] / 2 - 0.45, LOOK.trench[2]
	local slope = (LOOK.low - LOOK.under) / (long - 0.4)
	local function floor(z: number): number
		return math.min(SOL - 0.02, LOOK.under - 0.75 + math.max(0, z) * slope)
	end
	local stones = { C.pierre, clair(C.pierre, 0.1), sombre(C.pierre, 0.07), C.pierre:Lerp(C.chemin, 0.16) }
	local function shade(i: number, depth: number): Color3
		return sombre(stones[i % 4 + 1], math.clamp(-depth * 0.09, 0, 0.32))
	end
	-- Sol dallé, et le noir du tunnel
	local n = 7
	for i = 0, n - 1 do
		local a, b = i * long / n, (i + 1) * long / n
		m.pierre:face({ V(-half, floor(a), a), V(half, floor(a), a), V(half, floor(b), b), V(-half, floor(b), b) }, V(0, 1, -slope), sombre(shade(i, floor(a)), 0.18))
	end
	local black, dark = C.encre, sombre(C.pierre, 0.62)
	local y0, y1, back = floor(0), -0.34, -2.6
	m.lisse:face({ V(-half, y0, back), V(half, y0, back), V(half, y1, back), V(-half, y1, back) }, V(0, 0, 1), black)
	m.lisse:face({ V(-half, y1, back), V(half, y1, back), V(half, y1, 0), V(-half, y1, 0) }, V(0, -1, 0), black)
	m.lisse:face({ V(-half, y0, back), V(half, y0, back), V(half, y0, 0), V(-half, y0, 0) }, V(0, 1, 0), sombre(dark, 0.3))
	for _, s in { -1, 1 } do
		m.lisse:face({ V(s * half, y0, back), V(s * half, y1, back), V(s * half, y1, 0.04), V(s * half, y0, 0.04) }, V(-s, 0, 0), sombre(dark, 0.3))
		-- Murs en rangs de pierres, sous le niveau du sol, et le mortier derrière
		m.lisse:face({ V(s * (half + 0.12), y0, -0.5), V(s * (half + 0.12), SOL, -0.5), V(s * (half + 0.12), SOL, long), V(s * (half + 0.12), y0, long) }, V(-s, 0, 0), sombre(C.pierre, 0.42))
		local rows, high = 4, 0.92
		for row = 0, rows - 1 do
			local top = SOL - row * high
			local far = if row == 0 then long else (top - floor(0)) / slope
			local count = math.max(1, math.round(far / 1.5))
			for i = 0, count - 1 do
				local z0 = math.max(0, (i - (row % 2) * 0.5) * far / count)
				local z1 = if i == count - 1 then far else (i + 1 - (row % 2) * 0.5) * far / count
				m.pierre:carreau(V(z1 - z0 - 0.05, high - 0.05, 0.4), CF(s * (half + 0.2), top - high / 2, (z0 + z1) / 2) * tourne(0, 90 * s, 0), shade(i * 3 + row + (if s > 0 then 1 else 0), top - high), { arete = 0.06, uni = true })
			end
		end
		-- Couronnement en pierres de taille, un peu plus haut que l'herbe
		local caps = 5
		for i = 0, caps - 1 do
			local z0, z1 = i * (long + 0.15) / caps, (i + 1) * (long + 0.15) / caps
			m.pierre:pave(V(0.66, 0.44, z1 - z0 - 0.05), CF(s * (half + 0.26), 0.22, (z0 + z1) / 2), clair(stones[(i + (if s > 0 then 2 else 0)) % 4 + 1], 0.12), { arete = 0.08, uni = true })
		end
		-- Dés de pierre aux quatre coins, lanternes à la bouche
		m.pierre:pave(V(0.92, 1.15, 0.92), CF(s * (half + 0.28), 0.57, long + 0.05), C.pierre, { arete = 0.1, force = 0.4 })
		m.pierre:pave(V(1.08, 0.2, 1.08), CF(s * (half + 0.28), 1.22, long + 0.05), clair(C.pierre, 0.2), { arete = 0.06, uni = true })
		-- Garde-corps de fer, lisse jaune
		local rail, first = half + 0.28, if nue then 1.5 else 0.3
		for i = 1, 2 do
			m.metal:pave(V(0.14, 1.1, 0.14), CF(s * rail, 0.95, if nue and i == 1 then first + 0.1 else long * i / 3), C.fer, { uni = true })
		end
		local reach, middle = long - 0.3 - first, (long - 0.3 + first) / 2
		m.lisse:pave(V(0.18, 0.18, reach), CF(s * rail, 1.46, middle), C.jaune, { uni = true })
		m.metal:pave(V(0.09, 0.1, reach), CF(s * rail, 0.92, middle), C.fer, { uni = true })
	end
	-- Tête du tunnel : linteau clavé, parapet, logo entre deux lanternes
	local wide = half + 0.72
	for i = -2, 2 do
		m.pierre:pave(V(half * 2 / 5 - 0.05, 0.74 + (if i == 0 then 0.16 else 0), 0.56), CF(i * half * 2 / 5, y1 + 0.37 + (if i == 0 then 0.04 else 0), -0.24), shade(i + 5, 0), { haut = { 1.12, 1 }, arete = 0.06, uni = true })
	end
	for _, s in (if nue then {} else { -1, 1 }) :: { number } do
		m.pierre:pave(V(0.78, 1.72, 0.84), CF(s * (half + 0.28), 0.86, -0.24), clair(C.pierre, 0.05), { arete = 0.1, force = 0.4 })
		m.pierre:pave(V(0.96, 0.22, 1.02), CF(s * (half + 0.28), 1.82, -0.24), clair(C.pierre, 0.2), { arete = 0.06, uni = true })
		m.metal:tour({ { 0.16, 0 }, { 0.12, 0.16 }, { 0.3, 0.2 } }, CF(s * (half + 0.28), 1.92, -0.24), C.fer, { pans = 6, uni = true })
		m.lumiere:tour({ { 0.24, 2.12 }, { 0.3, 2.62 } }, CF(s * (half + 0.28), 0, -0.24), C.lampe, { pans = 6, uni = true })
		m.metal:tour({ { 0.4, 2.62 }, { 0.36, 2.72 }, { 0.12, 2.96 }, { 0, 3 } }, CF(s * (half + 0.28), 0, -0.24), C.fer, { pans = 6, uni = true })
	end
	if not nue then
		m.pierre:pave(V(half * 2 - 0.2, 0.86, 0.5), CF(0, 0.8, -0.24), C.pierre, { arete = 0.08, force = 0.4 })
		m.pierre:pave(V(wide * 2 - 1.5, 0.2, 0.7), CF(0, 1.32, -0.24), clair(C.pierre, 0.2), { arete = 0.06, uni = true })
	end
	-- Lanières courtes sous le linteau
	for i = -3, 3 do
		m.lisse:pave(V(0.38, 0.4, 0.05), CF(i * 0.44, y1 - 0.18, -0.2), if i % 2 == 0 then sombre(C.fer, 0.35) else C.fer, { uni = true })
	end
end

----------------------------------------------------------------------------------------------------
-- Assemblage

-- Parties visibles du tapis : { de, à }, sans ce qui est sous terre
local function visibles(trace: Trace): { { number } }
	local list, from = {}, nil
	for distance = 0, trace.length, 0.25 do
		local buried = Chassis.hauteur(trace, distance) < LOOK.under + 0.02
		if not buried and not from then
			from = math.max(0, distance - 1)
		elseif buried and from then
			table.insert(list, { from, distance + 1 })
			from = nil
		end
	end
	if from then
		table.insert(list, { from, trace.length })
	end
	return list
end

-- Plages de [from, to] où test est vrai
local function plages(from: number, to: number, test: (number) -> boolean): { { number } }
	local list, start = {}, nil
	for distance = from, to, 0.25 do
		local ok = test(distance)
		if ok and not start then
			start = distance
		elseif not ok and start then
			table.insert(list, { start, distance - 0.25 })
			start = nil
		end
	end
	if start then
		table.insert(list, { start, to })
	end
	return list
end

-- Un sol invisible par morceau à peu près droit : on marche sur le tapis, et il porte quand il tourne (voir Convoyeur.tourne) ;
-- des garde-corps, dès qu'il monte
local function porteurs(model: Model, base: CFrame, trace: Trace, from: number, to: number)
	local start = from
	local function wall(a: number, b: number)
		local p, q = Chassis.cadre(trace, a).Position, Chassis.cadre(trace, b).Position
		local length = (q - p).Magnitude
		if length < 0.3 then
			return
		end
		local cf = base * CFrame.lookAt((p + q) / 2, q)
		local floor = Bloc.mur(model, V(BORD * 2, 1.2, length + 0.3), cf * CF(0, -0.65, 0), Enum.Material.Wood)
		floor.Name = "Tapis"
		if math.max(p.Y, q.Y) > HAUT then
			for _, s in { -1, 1 } do
				Bloc.mur(model, V(0.3, RAMPE + 0.6, length), cf * CF(s * (BORD + 0.07), RAMPE / 2 - 0.2, 0), Enum.Material.Wood)
			end
		end
	end
	for _, distance in trace.starts do
		local inside = distance > start and distance < to
		local turns = inside and Chassis.cadre(trace, start):VectorToObjectSpace(Chassis.cadre(trace, distance).LookVector).Z > -0.88
		-- La fin d'un long bout droit
		local straight = inside and distance > start + 1 and Chassis.cadre(trace, start).LookVector:Dot(Chassis.cadre(trace, distance).LookVector) > 0.9999
		if turns or straight then
			wall(start, distance)
			start = distance
		end
	end
	wall(start, to)
end

-- Le châssis et ses sols, de from à to. nom : ses formes ; appuis : ceux qui le portent
local function troncon(model: Model, base: CFrame, trace: Trace, nom: string, from: number, to: number, appuis: { Convoyeurs.Appui })
	local count = math.max(1, math.round((to - from) / PLANCHE))
	local step = (to - from) / count
	-- Une dizaine de longerons par forme
	local pieces = math.ceil(count / 11)
	for piece = 1, pieces do
		local i0, i1 = math.floor((piece - 1) * count / pieces), math.floor(piece * count / pieces)
		local a, b = from + i0 * step, from + i1 * step
		Bloc.moule(model, `convoyeur:{nom}:{piece}`, base, function(m)
			for i = i0, i1 - 1 do
				Chassis.planche(m, trace, from + i * step, from + (i + 1) * step, i, i == 0, i == count - 1)
			end
			for _, plage in plages(a, b, function(distance)
				return Chassis.hauteur(trace, distance) > HAUT
			end) do
				Chassis.gardeCorps(m, trace, plage[1], plage[2])
			end
			for _, plage in plages(a, b, function(distance)
				local at = Convoyeurs.lieu(trace, distance)
				return at[2] > 8 and Chassis.surChemin(at[1], at[3], 0.4)
			end) do
				Chassis.gabarit(m, trace, plage[1], plage[2])
			end
			for _, spot in appuis do
				if spot.at >= a and spot.at < b then
					Chassis.chevalet(m, spot)
				end
			end
		end, { fondre = { "metal", "pierre" } })
	end
	porteurs(model, base, trace, from, to)
end

-- key : voir Config.Belts ; base : repère de la ferme
function Convoyeur.build(parent: Instance, base: CFrame, key: string): Model
	local item = Config.Belts[key].item
	local trace = Convoyeurs.trace(Config, key)
	local model = Bloc.model(parent, "Convoyeur")
	local appuis = Convoyeurs.appuis(Config, key)
	local function lampes(parts: { [string]: BasePart })
		if parts.lumiere then
			parts.lumiere:AddTag("Lampe")
		end
	end
	-- Une dérivation part de la plateforme de l'autre tapis. Celui qui la porte garde à cet endroit un morceau à part, que
	-- l'aiguillage remplace (voir Convoyeur.raccord)
	local fourche = Convoyeurs.fourche(Config, key)
	local derivation = Convoyeurs.derivation(Config, key)
	for v, visible in visibles(trace) do
		local from, to = visible[1], visible[2]
		if fourche and v == 1 then
			from = fourche.bord
		end
		if derivation and v == 1 then
			local a, b = Aiguillage.fenetre(Convoyeurs.fourche(Config, derivation) :: Convoyeurs.Fourche)
			-- Les appuis restent, qu'il y ait ou non une dérivation
			local porte = {}
			for _, spot in appuis do
				if spot.at >= a and spot.at < b then
					table.insert(porte, spot)
				end
			end
			Bloc.moule(model, `convoyeur:{key}:porte`, base, function(m)
				for _, spot in porte do
					Chassis.chevalet(m, spot)
				end
			end, { fondre = { "metal", "pierre" } })
			troncon(model, base, trace, `{key}:tronc`, from, a, appuis)
			troncon(Bloc.model(model, "Raccord"), base, trace, `{key}:raccord`, a, b, {})
			from = b
			for _, part in model:GetDescendants() do
				if part.Name == "Tapis" then
					part:SetAttribute("Tronc", true)
				end
			end
		end
		troncon(model, base, trace, `{key}:{v}`, from, to, appuis)
	end
	if fourche then
		Aiguillage.build(model, base, key, Convoyeur.ARRET)
	end
	for _, spot in appuis do
		local foot = V(spot.x, 0, spot.z)
		local top = spot.y - LOOK.beam
		Bloc.mur(model, V(4.4, top, 0.8), base * CFrame.lookAt(foot, foot + V(spot.dx, 0, spot.dz)) * CF(0, top / 2, 0), Enum.Material.Wood)
	end

	-- Tranchées : personne n'y descend
	local width, long = LOOK.trench[1], LOOK.trench[2]
	for _, spot in Convoyeurs.tranchees(Config, key) do
		local at = V(spot.x, 0, spot.z)
		local cf = base * CFrame.lookAt(at, at - V(spot.dx, 0, spot.dz))
		lampes(Bloc.moule(model, if spot.nue then "convoyeur:tranchee:nue" else "convoyeur:tranchee", cf, function(m)
			tranchee(m, spot.nue)
		end, { fondre = { "metal", "pierre" } }))
		-- Bouche nue : on doit pouvoir marcher sur le tapis qui passe au-dessus
		local first = if spot.nue then 1.5 else -0.5
		for _, s in { -1, 1 } do
			Bloc.mur(model, V(0.8, 5, long + 0.5 - first), cf * CF(s * (width / 2 - 0.2), 2.5, (long + 0.5 + first) / 2), Enum.Material.Slate)
		end
		for _, z in { first + 0.25, long - 0.6 } do
			Bloc.mur(model, V(width, 5, 0.8), cf * CF(0, 2.5, z), Enum.Material.Slate)
		end
	end

	-- Un moteur au bas de chaque montée, et sa poulie
	for _, spot in Convoyeurs.moteurs(Config, key) do
		local foot = V(spot.x, 0, spot.z)
		local cf = base * CFrame.lookAt(foot, foot + V(spot.dx, 0, spot.dz) * spot.side)
		Bloc.moule(model, "convoyeur:moteur", cf, moteur, { fondre = { "metal", "pierre" } })
		for _, part in Bloc.moule(model, "convoyeur:poulie", cf * CF(1.95, MOTEUR - 0.2, 0), poulie, { fondre = { "metal" }, mobile = true }) do
			part.Name = "Poulie"
			part:SetAttribute("Side", spot.side)
		end
		Bloc.mur(model, V(1.9, 2, 2.7), cf * CF(2.95, 1, -0.15), Enum.Material.Metal)
	end

	-- Un carter à chaque bout, l'ouverture vers le tapis, et son témoin ; une dérivation n'en a qu'à l'arrivée
	local bouts = if fourche then { trace.length } else { 0, trace.length }
	for _, distance in bouts do
		local at, sens = Convoyeurs.lieu(trace, distance)
		local toward = if distance == 0 then 1 else -1
		local foot = V(at[1], 0, at[3])
		local cf = base * CFrame.lookAt(foot, foot + V(sens[1], 0, sens[3]) * toward)
		Bloc.moule(model, "convoyeur:carter:" .. item, cf, carter(item), { fondre = { "metal" } })
		for _, part in Bloc.moule(model, "convoyeur:temoin", cf * CF(0, LOOK.low + 2.86, -CARTER / 2), temoin, { teinte = { lumiere = Convoyeur.ARRET } }) do
			part.Name = "Temoin"
			part:SetAttribute("Tronc", distance == 0)
		end
		Bloc.mur(model, V(BORD * 2 + 0.6, 4, CARTER), cf * CF(0, 2, -CARTER / 2), Enum.Material.Metal)
	end
	return model
end

-- Le tapis tourne-t-il ? Les témoins passent au vert, et qui est dessus se laisse porter. tronc : ce que fait la partie commune à
-- deux tapis, jusqu'à leur aiguillage
function Convoyeur.tourne(model: Model, active: boolean, tronc: boolean)
	for _, part in model:GetDescendants() do
		local on = if part:GetAttribute("Tronc") then tronc else active
		if part.Name == "Tapis" then
			(part :: BasePart).AssemblyLinearVelocity = if on then (part :: BasePart).CFrame.LookVector * LOOK.speed else Vector3.zero
		elseif part.Name == "Temoin" then
			(part :: BasePart).Color = if on then Convoyeur.MARCHE else Convoyeur.ARRET
		end
	end
end

-- Barrette du tapis, une flèche jaune au milieu : on voit d'un coup d'œil où il va. Origine : sur le tapis, l'avant vers -Z
function Convoyeur.tasseau(parent: Instance): Model
	local model = Bloc.model(parent, "Tasseau")
	Bloc.moule(model, "convoyeur:tasseau", CFrame.identity, function(m)
		m.lisse:pave(V(LOOK.width - 0.24, 0.1, 0.2), CF(0, 0.05, 0.62), clair(TAPIS, 0.22), { uni = true })
		for _, s in { -1, 1 } do
			m.lisse:face({ V(0, 0.03, -0.62), V(s * 0.62, 0.03, 0.06), V(s * 0.62, 0.03, 0.42), V(0, 0.03, -0.26) }, V(0, 1, 0), C.jaune)
		end
	end)
	return model
end

-- La pelouse là où les tunnels d'un convoyeur ne sont pas encore creusés
function Convoyeur.bouchons(parent: Instance, base: CFrame, key: string): Model
	local model = Bloc.model(parent, "Bouchons")
	local green, tone = clair(C.herbe, 0.07), Voirie.LISIERE
	local color = Color3.new(green.R * tone, green.G * tone, green.B * tone * 0.98)
	for _, hole in Convoyeurs.trous(Config, key) do
		Bloc.ghost(Bloc.part(model, V(hole[2] - hole[1], 0.1, hole[4] - hole[3]), base * CF((hole[1] + hole[2]) / 2, SOL - 0.05, (hole[3] + hole[4]) / 2), color))
	end
	return model
end

return Convoyeur
