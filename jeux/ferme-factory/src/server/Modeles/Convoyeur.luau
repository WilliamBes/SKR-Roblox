-- Un convoyeur, du bâtiment qui produit à celui qui s'en sert : un tapis sombre entre deux longerons de bois, des rouleaux,
-- des pieds de fer et, au bas des montées, un moteur. Au-dessus d'un chemin de terre, c'est un pont sur chevalets, avec
-- garde-corps et gabarit rayé ; sous une route, il plonge dans une tranchée maçonnée. On marche et on se laisse porter
-- dessus. Ce qu'il porte est dessiné par chaque appareil (client/Convoyeurs). Repère : celui de la ferme.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Convoyeurs = require(ReplicatedStorage.Shared.Convoyeurs)
local Palette = require(ReplicatedStorage.Shared.Palette)
local Plan = require(ReplicatedStorage.Shared.Plan)
local Bloc = require(script.Parent.Bloc)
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
local DEMI = LOOK.width / 2 -- du milieu au bord du tapis
local BORD = DEMI + 0.35 -- à la face dehors d'un longeron
local RAMPE = 1.35 -- hauteur du garde-corps au-dessus du tapis
local TAPIS = sombre(C.boisSombre, 0.45)
local PLANCHE = 6.2 -- longueur d'un longeron
local HAUT = 2.6 -- à partir de cette hauteur, il porte sur des chevalets
local SOL = Config.Ground.lawn

type Trace = Convoyeurs.Trace

----------------------------------------------------------------------------------------------------
-- Le long du tracé

local function cadre(trace: Trace, distance: number): CFrame
	local at, sens = Convoyeurs.lieu(trace, distance)
	local position = V(at[1], at[2], at[3])
	return CFrame.lookAt(position, position + V(sens[1], sens[2], sens[3]))
end

local function hauteur(trace: Trace, distance: number): number
	local at = Convoyeurs.lieu(trace, distance)
	return at[2]
end

-- Tire un profil { x, y }, depuis le milieu du tapis, de from à to : il suit chaque virage
local function tirer(couche: any, trace: Trace, from: number, to: number, profil: { { number } }, color: Color3, o: any?)
	local sections = {}
	local function add(distance: number)
		local cf, ring = cadre(trace, distance), {}
		for i, p in profil do
			ring[i] = cf * V(p[1], p[2], 0)
		end
		table.insert(sections, ring)
	end
	add(from)
	for _, start in trace.starts do
		if start > from + 0.05 and start < to - 0.05 then
			add(start)
		end
	end
	add(to)
	local options = o or {}
	couche:peau(sections, color, { boucle = true, bouts = options.bouts, uni = options.uni ~= false, teintes = options.teintes })
end

-- Coupe d'une barre de largeur w et de hauteur h centrée sur (x, y)
local function barre(x: number, y: number, w: number, h: number): { { number } }
	return { { x - w / 2, y - h / 2 }, { x + w / 2, y - h / 2 }, { x + w / 2, y + h / 2 }, { x - w / 2, y + h / 2 } }
end

-- Passe-t-il au-dessus d'un chemin à cet endroit ? marge : élargit le chemin
local function surChemin(x: number, z: number, marge: number): boolean
	for _, sol in Plan.ferme(Config, true) do
		if sol.genre == "chemin" and Plan.dans(sol, x, z, marge) then
			return true
		end
	end
	return false
end

----------------------------------------------------------------------------------------------------
-- Morceaux du châssis

-- Pied de fer sous la ferrure d'un longeron, croisillonné quand il est haut. cf : milieu du dessus du tapis
local function pied(m: any, cf: CFrame)
	local flat = CFrame.lookAt(cf.Position, cf.Position + V(cf.LookVector.X, 0, cf.LookVector.Z))
	local high = cf.Y - 0.5 - SOL
	local x = BORD - 0.17
	for _, s in { -1, 1 } do
		m.metal:pave(V(0.24, high, 0.34), flat * CF(s * x, -0.5 - high / 2, 0), C.fer, { uni = true })
		m.metal:pave(V(0.56, 0.12, 0.7), flat * CF(s * x, SOL + 0.05 - cf.Y, 0), sombre(C.fer, 0.2), { uni = true })
		if high > 1.4 then
			local a, b = flat * V(-s * x, SOL + 0.35 - cf.Y, s * 0.08), flat * V(s * x, -0.8, s * 0.08)
			m.metal:pave(V(0.12, (b - a).Magnitude, 0.16), CFrame.lookAt((a + b) / 2, b) * tourne(-90, 0, 0), C.fer, { uni = true })
		end
	end
	m.metal:pave(V(LOOK.width, 0.16, 0.2), flat * CF(0, -0.62, 0), C.fer, { uni = true })
end

-- Chevalet de bois sous un pont : deux poteaux écartés sur leurs plots, moises, croix, chapeau et contrefiches
local function chevalet(m: any, spot: Convoyeurs.Appui)
	local foot = V(spot.x, 0, spot.z)
	local cf = CFrame.lookAt(foot, foot + V(spot.dx, 0, spot.dz))
	local top = spot.y - LOOK.beam
	local wide, narrow = 1.36 + 0.54 * math.min(1, top / 7), 1.36
	local function side(y: number): number
		return wide + (narrow - wide) * (y - 0.4) / (top - 0.4)
	end
	for _, s in { -1, 1 } do
		local a, b = cf * V(s * wide, 0.4, 0), cf * V(s * narrow, top - 0.05, 0)
		m.pierre:pave(V(1.15, 0.56, 1.15), cf * CF(s * wide, 0.2, 0), if s > 0 then C.pierre else clair(C.pierre, 0.08), { arete = 0.13, uni = true })
		m.bois:pave(V(0.46, (b - a).Magnitude, 0.5), CFrame.lookAt((a + b) / 2, b, cf.RightVector) * tourne(-90, 0, 0), C.bois, { axe = 2, arete = 0.08, uni = true })
		m.metal:pave(V(0.6, 0.2, 0.64), cf * CF(s * side(0.62), 0.62, 0), C.fer, { uni = true })
		-- Contrefiches le long du tapis, sauf au-dessus d'un chemin
		for _, t in { -1, 1 } do
			local reach = cf * V(0, 0, t * 1.9)
			if top > 4 and not surChemin(reach.X, reach.Z, 0.3) then
				-- Le tapis monte ou descend : la contrefiche s'arrête sous lui
				local under = top - 0.12 - t * 1.6 * spot.pente
				local low = math.min(top - 1.6, under - 1.2)
				local from, to = cf * V(s * side(low), low, 0), cf * V(s * narrow, under, t * 1.6)
				m.bois:pave(V(0.26, (to - from).Magnitude, 0.3), CFrame.lookAt((from + to) / 2, to, cf.RightVector) * tourne(-90, 0, 0), C.boisSombre, { uni = true })
			end
		end
	end
	m.bois:pave(V(narrow * 2 + 0.95, 0.4, 0.62), cf * CF(0, top - 0.2, 0), C.boisSombre, { axe = 1, arete = 0.07, uni = true })
	-- Panneaux en croix, d'une moise à l'autre
	local panels = math.max(1, math.round((top - 1.2) / 3.2))
	local low, step = 1.1, (top - 1.7) / panels
	for i = 0, panels do
		local y = low + i * step
		if i < panels or panels > 1 then
			m.bois:pave(V(side(y) * 2 + 0.5, 0.34, 0.2), cf * CF(0, y, -0.3), if i % 2 == 0 then C.boisClair else C.bois, { uni = true })
		end
		if i < panels and top > 3 then
			for _, s in { -1, 1 } do
				local from, to = cf * V(-s * side(y), y + 0.2, s * 0.2), cf * V(s * side(y + step), y + step - 0.2, s * 0.2)
				m.bois:pave(V(0.16, (to - from).Magnitude, 0.3), CFrame.lookAt((from + to) / 2, to) * tourne(-90, 0, 0), C.bois, { uni = true })
			end
		end
	end
end

-- Un longeron et ce qui l'entoure, de from à to : tapis, rouleaux, et selon la hauteur, pieds ou garde-corps
local function planche(m: any, trace: Trace, from: number, to: number, i: number, first: boolean, last: boolean)
	local middle = hauteur(trace, (from + to) / 2)
	local raised = middle > HAUT
	tirer(m.lisse, trace, from, to, barre(0, -0.07, LOOK.width, 0.14), TAPIS, { bouts = first or last })
	for _, s in { -1, 1 } do
		local x0, x1 = s * DEMI, s * BORD
		local tint = C.boisClair:Lerp(C.bois, ((i * 3 + (if s > 0 then 1 else 0)) % 4) * 0.12)
		tirer(m.bois, trace, from, to, { { x0, -0.5 }, { x1, -0.5 }, { x1, 0.06 }, { x1 - s * 0.08, 0.15 }, { x0 + s * 0.05, 0.15 }, { x0, 0.09 } }, tint, { bouts = first or last })
		if raised then
			tirer(m.bois, trace, from, to, barre(s * (BORD - 0.16), -0.68, 0.26, 0.36), C.boisSombre, { bouts = first or last })
		end
	end
	if raised then
		tirer(m.lisse, trace, from, to, barre(0, -0.46, LOOK.width - 0.3, 0.08), sombre(TAPIS, 0.2))
	end
	-- Ferrure au joint, son boulon ; les bouts des rouleaux entre deux joints
	local step = (to - from) / 3
	for k = 0, 2 do
		local cf = cadre(trace, from + k * step)
		for _, s in { -1, 1 } do
			if k == 0 then
				m.metal:pave(V(0.44, 0.8, 0.46), cf * CF(s * (DEMI + 0.18), -0.17, 0), C.fer, { uni = true })
				m.lisse:losange(V(0.14, 0.2, 0.2), cf * CF(s * (BORD + 0.05), -0.2, 0), C.acier, { uni = true })
			else
				m.lisse:tour({ { 0.18, 0 }, { 0.18, 0.08 }, { 0.08, 0.14 } }, cf * CF(s * BORD, -0.2, 0) * tourne(0, 0, -90 * s), C.acier, { pans = 6, uni = true })
			end
		end
		if raised then
			m.bois:pave(V(LOOK.width + 0.1, 0.2, 0.32), cf * CF(0, -0.7, 0), C.boisSombre, { uni = true })
		end
	end
	local start = cadre(trace, from)
	if start.Y < LOOK.legs - 0.2 and start.Y > 0.9 then
		pied(m, start)
	end
end

-- Garde-corps jaune des ponts et des montées, de from à to
local function gardeCorps(m: any, trace: Trace, from: number, to: number)
	local x = BORD + 0.07
	for _, s in { -1, 1 } do
		tirer(m.lisse, trace, from, to, { { s * x - 0.1, RAMPE - 0.06 }, { s * x + 0.1, RAMPE - 0.06 }, { s * x + 0.1, RAMPE + 0.05 }, { s * x, RAMPE + 0.12 }, { s * x - 0.1, RAMPE + 0.05 } }, C.jaune, { bouts = true })
		tirer(m.metal, trace, from, to, barre(s * x, RAMPE * 0.52, 0.08, 0.1), C.fer, { bouts = true })
		local count = math.max(1, math.round((to - from) / 3))
		for i = 0, count do
			local cf = cadre(trace, from + (to - from) * i / count)
			m.metal:pave(V(0.14, RAMPE + 0.36, 0.16), cf * CF(s * x, (RAMPE - 0.36) / 2, 0), C.fer, { uni = true })
		end
	end
end

-- Gabarit rayé de jaune et de noir sur les deux flancs du pont, au-dessus d'un chemin
local function gabarit(m: any, trace: Trace, from: number, to: number)
	local low, high = -LOOK.beam + 0.01, -0.3
	local n = math.max(3, math.round((to - from) / 1.05))
	local step = (to - from) / n
	for _, s in { -1, 1 } do
		tirer(m.lisse, trace, from, to, barre(s * (BORD + 0.03), (low + high) / 2, 0.1, high - low), C.jaune, { bouts = true })
		local x = s * (BORD + 0.09)
		for i = 0, n - 1 do
			local a = from + i * step + 0.05
			local function at(distance: number, y: number): Vector3
				return cadre(trace, distance) * V(x, y, 0)
			end
			m.lisse:face({ at(a, low), at(a + step * 0.48, low), at(a + step * 0.92, high), at(a + step * 0.44, high) }, cadre(trace, a).RightVector * s, C.encre)
		end
	end
end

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

-- Tranchée maçonnée. Origine : au sol, au milieu de la bouche du tunnel ; elle remonte vers +Z
local function tranchee(m: any)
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
		local rail = half + 0.28
		for i = 1, 2 do
			m.metal:pave(V(0.14, 1.1, 0.14), CF(s * rail, 0.95, long * i / 3), C.fer, { uni = true })
		end
		m.lisse:pave(V(0.18, 0.18, long - 0.6), CF(s * rail, 1.46, long / 2), C.jaune, { uni = true })
		m.metal:pave(V(0.09, 0.1, long - 0.6), CF(s * rail, 0.92, long / 2), C.fer, { uni = true })
	end
	-- Tête du tunnel : linteau clavé, parapet, logo entre deux lanternes
	local wide = half + 0.72
	for i = -2, 2 do
		m.pierre:pave(V(half * 2 / 5 - 0.05, 0.74 + (if i == 0 then 0.16 else 0), 0.56), CF(i * half * 2 / 5, y1 + 0.37 + (if i == 0 then 0.04 else 0), -0.24), shade(i + 5, 0), { haut = { 1.12, 1 }, arete = 0.06, uni = true })
	end
	for _, s in { -1, 1 } do
		m.pierre:pave(V(0.78, 1.72, 0.84), CF(s * (half + 0.28), 0.86, -0.24), clair(C.pierre, 0.05), { arete = 0.1, force = 0.4 })
		m.pierre:pave(V(0.96, 0.22, 1.02), CF(s * (half + 0.28), 1.82, -0.24), clair(C.pierre, 0.2), { arete = 0.06, uni = true })
		m.metal:tour({ { 0.16, 0 }, { 0.12, 0.16 }, { 0.3, 0.2 } }, CF(s * (half + 0.28), 1.92, -0.24), C.fer, { pans = 6, uni = true })
		m.lumiere:tour({ { 0.24, 2.12 }, { 0.3, 2.62 } }, CF(s * (half + 0.28), 0, -0.24), C.lampe, { pans = 6, uni = true })
		m.metal:tour({ { 0.4, 2.62 }, { 0.36, 2.72 }, { 0.12, 2.96 }, { 0, 3 } }, CF(s * (half + 0.28), 0, -0.24), C.fer, { pans = 6, uni = true })
	end
	m.pierre:pave(V(half * 2 - 0.2, 0.86, 0.5), CF(0, 0.8, -0.24), C.pierre, { arete = 0.08, force = 0.4 })
	m.pierre:pave(V(wide * 2 - 1.5, 0.2, 0.7), CF(0, 1.32, -0.24), clair(C.pierre, 0.2), { arete = 0.06, uni = true })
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
		local buried = hauteur(trace, distance) < LOOK.under + 0.02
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
		local p, q = cadre(trace, a).Position, cadre(trace, b).Position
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
		local turns = inside and cadre(trace, start):VectorToObjectSpace(cadre(trace, distance).LookVector).Z > -0.88
		-- La fin d'un long bout droit
		local straight = inside and distance > start + 1 and cadre(trace, start).LookVector:Dot(cadre(trace, distance).LookVector) > 0.9999
		if turns or straight then
			wall(start, distance)
			start = distance
		end
	end
	wall(start, to)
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
	for v, visible in visibles(trace) do
		local from, to = visible[1], visible[2]
		local count = math.max(1, math.round((to - from) / PLANCHE))
		local step = (to - from) / count
		-- Une dizaine de longerons par forme
		local pieces = math.ceil(count / 11)
		for piece = 1, pieces do
			local i0, i1 = math.floor((piece - 1) * count / pieces), math.floor(piece * count / pieces)
			local a, b = from + i0 * step, from + i1 * step
			Bloc.moule(model, `convoyeur:{key}:{v}:{piece}`, base, function(m)
				for i = i0, i1 - 1 do
					planche(m, trace, from + i * step, from + (i + 1) * step, i, i == 0, i == count - 1)
				end
				for _, plage in plages(a, b, function(distance)
					return hauteur(trace, distance) > HAUT
				end) do
					gardeCorps(m, trace, plage[1], plage[2])
				end
				for _, plage in plages(a, b, function(distance)
					local at = Convoyeurs.lieu(trace, distance)
					return at[2] > 8 and surChemin(at[1], at[3], 0.4)
				end) do
					gabarit(m, trace, plage[1], plage[2])
				end
				for _, spot in appuis do
					if spot.at >= a and spot.at < b then
						chevalet(m, spot)
					end
				end
			end, { fondre = { "metal", "pierre" } })
		end
		porteurs(model, base, trace, from, to)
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
		lampes(Bloc.moule(model, "convoyeur:tranchee", cf, tranchee, { fondre = { "metal", "pierre" } }))
		for _, s in { -1, 1 } do
			Bloc.mur(model, V(0.8, 5, long + 1), cf * CF(s * (width / 2 - 0.2), 2.5, long / 2), Enum.Material.Slate)
		end
		for _, z in { -0.25, long - 0.6 } do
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

	-- Un carter à chaque bout, l'ouverture vers le tapis, et son témoin
	for _, distance in { 0, trace.length } do
		local at, sens = Convoyeurs.lieu(trace, distance)
		local toward = if distance == 0 then 1 else -1
		local foot = V(at[1], 0, at[3])
		local cf = base * CFrame.lookAt(foot, foot + V(sens[1], 0, sens[3]) * toward)
		Bloc.moule(model, "convoyeur:carter:" .. item, cf, carter(item), { fondre = { "metal" } })
		for _, part in Bloc.moule(model, "convoyeur:temoin", cf * CF(0, LOOK.low + 2.86, -CARTER / 2), temoin, { teinte = { lumiere = Convoyeur.ARRET } }) do
			part.Name = "Temoin"
		end
		Bloc.mur(model, V(BORD * 2 + 0.6, 4, CARTER), cf * CF(0, 2, -CARTER / 2), Enum.Material.Metal)
	end
	return model
end

-- Le tapis tourne-t-il ? Les témoins passent au vert, et qui est dessus se laisse porter
function Convoyeur.tourne(model: Model, active: boolean)
	for _, part in model:GetChildren() do
		if part.Name == "Tapis" then
			(part :: BasePart).AssemblyLinearVelocity = if active then (part :: BasePart).CFrame.LookVector * LOOK.speed else Vector3.zero
		elseif part.Name == "Temoin" then
			(part :: BasePart).Color = if active then Convoyeur.MARCHE else Convoyeur.ARRET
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
