-- Le châssis d'un convoyeur, morceau par morceau : longerons, tapis, rouleaux, pieds, chevalets, garde-corps et gabarit rayé.
-- Chacun suit le tracé, de from à to (voir shared/Convoyeurs). Dans le repère d'un point du tapis : -Z est le sens de la marche, X
-- la droite, y = 0 le dessus du tapis. Assemblés par Convoyeur, et par Aiguillage là où deux tapis se séparent.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Convoyeurs = require(ReplicatedStorage.Shared.Convoyeurs)
local Palette = require(ReplicatedStorage.Shared.Palette)
local Plan = require(ReplicatedStorage.Shared.Plan)
local Roues = require(script.Parent.Roues)

local Chassis = {}

local C = Palette.couleurs
local V, CF = Vector3.new, CFrame.new
local clair, sombre = Palette.clair, Palette.sombre
local tourne = Roues.tourne

local LOOK = Config.BeltLook
local DEMI = LOOK.width / 2 -- du milieu au bord du tapis
local BORD = DEMI + 0.35 -- à la face dehors d'un longeron
local RAMPE = 1.35 -- hauteur du garde-corps au-dessus du tapis
local TAPIS = sombre(C.boisSombre, 0.45)
local HAUT = 2.6 -- à partir de cette hauteur, il porte sur des chevalets
local SOL = Config.Ground.lawn

Chassis.DEMI, Chassis.BORD, Chassis.RAMPE, Chassis.TAPIS, Chassis.HAUT = DEMI, BORD, RAMPE, TAPIS, HAUT

type Trace = Convoyeurs.Trace

----------------------------------------------------------------------------------------------------
-- Le long du tracé

function Chassis.cadre(trace: Trace, distance: number): CFrame
	local at, sens = Convoyeurs.lieu(trace, distance)
	local position = V(at[1], at[2], at[3])
	return CFrame.lookAt(position, position + V(sens[1], sens[2], sens[3]))
end

function Chassis.hauteur(trace: Trace, distance: number): number
	local at = Convoyeurs.lieu(trace, distance)
	return at[2]
end

-- Tire un profil { x, y }, depuis le milieu du tapis, de from à to : il suit chaque virage
function Chassis.tirer(couche: any, trace: Trace, from: number, to: number, profil: { { number } }, color: Color3, o: any?)
	local sections = {}
	local function add(distance: number)
		local cf, ring = Chassis.cadre(trace, distance), {}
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
function Chassis.barre(x: number, y: number, w: number, h: number): { { number } }
	return { { x - w / 2, y - h / 2 }, { x + w / 2, y - h / 2 }, { x + w / 2, y + h / 2 }, { x - w / 2, y + h / 2 } }
end

-- Passe-t-il au-dessus d'un chemin à cet endroit ? marge : élargit le chemin
function Chassis.surChemin(x: number, z: number, marge: number): boolean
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
function Chassis.chevalet(m: any, spot: Convoyeurs.Appui)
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
			if top > 4 and not Chassis.surChemin(reach.X, reach.Z, 0.3) then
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

-- Un longeron du côté s, et sa poutre dessous là où il est haut. rang : change un peu la teinte de son bois ; bouts : fermé à ses
-- deux extrémités
function Chassis.longeron(m: any, trace: Trace, from: number, to: number, s: number, rang: number, raised: boolean, bouts: boolean)
	local x0, x1 = s * DEMI, s * BORD
	local tint = C.boisClair:Lerp(C.bois, (rang % 4) * 0.12)
	Chassis.tirer(m.bois, trace, from, to, { { x0, -0.5 }, { x1, -0.5 }, { x1, 0.06 }, { x1 - s * 0.08, 0.15 }, { x0 + s * 0.05, 0.15 }, { x0, 0.09 } }, tint, { bouts = bouts })
	if raised then
		Chassis.tirer(m.bois, trace, from, to, Chassis.barre(s * (BORD - 0.16), -0.68, 0.26, 0.36), C.boisSombre, { bouts = bouts })
	end
end

-- Un longeron de chaque côté et ce qui l'entoure, de from à to : tapis, rouleaux, et des pieds près du sol
function Chassis.planche(m: any, trace: Trace, from: number, to: number, i: number, first: boolean, last: boolean)
	local middle = Chassis.hauteur(trace, (from + to) / 2)
	local raised = middle > HAUT
	Chassis.tirer(m.lisse, trace, from, to, Chassis.barre(0, -0.07, LOOK.width, 0.14), TAPIS, { bouts = first or last })
	for _, s in { -1, 1 } do
		Chassis.longeron(m, trace, from, to, s, i * 3 + (if s > 0 then 1 else 0), raised, first or last)
	end
	if raised then
		Chassis.tirer(m.lisse, trace, from, to, Chassis.barre(0, -0.46, LOOK.width - 0.3, 0.08), sombre(TAPIS, 0.2))
	end
	-- Ferrure au joint, son boulon ; les bouts des rouleaux entre deux joints
	local step = (to - from) / 3
	for k = 0, 2 do
		local cf = Chassis.cadre(trace, from + k * step)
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
	local start = Chassis.cadre(trace, from)
	if start.Y < LOOK.legs - 0.2 and start.Y > 0.9 then
		pied(m, start)
	end
end

-- Une rampe jaune, sa lisse de fer et ses poteaux à ces distances-là, à x du milieu du tracé
function Chassis.rampe(m: any, trace: Trace, from: number, to: number, x: number, poteaux: { number })
	Chassis.tirer(m.lisse, trace, from, to, { { x - 0.1, RAMPE - 0.06 }, { x + 0.1, RAMPE - 0.06 }, { x + 0.1, RAMPE + 0.05 }, { x, RAMPE + 0.12 }, { x - 0.1, RAMPE + 0.05 } }, C.jaune, { bouts = true })
	Chassis.tirer(m.metal, trace, from, to, Chassis.barre(x, RAMPE * 0.52, 0.08, 0.1), C.fer, { bouts = true })
	for _, distance in poteaux do
		m.metal:pave(V(0.14, RAMPE + 0.36, 0.16), Chassis.cadre(trace, distance) * CF(x, (RAMPE - 0.36) / 2, 0), C.fer, { uni = true })
	end
end

-- Garde-corps des ponts et des montées, des deux côtés, de from à to
function Chassis.gardeCorps(m: any, trace: Trace, from: number, to: number)
	local count = math.max(1, math.round((to - from) / 3))
	local poteaux = {}
	for i = 0, count do
		table.insert(poteaux, from + (to - from) * i / count)
	end
	for _, s in { -1, 1 } do
		Chassis.rampe(m, trace, from, to, s * (BORD + 0.07), poteaux)
	end
end

-- Gabarit rayé de jaune et de noir sur les deux flancs du pont, au-dessus d'un chemin
function Chassis.gabarit(m: any, trace: Trace, from: number, to: number)
	local low, high = -LOOK.beam + 0.01, -0.3
	local n = math.max(3, math.round((to - from) / 1.05))
	local step = (to - from) / n
	for _, s in { -1, 1 } do
		Chassis.tirer(m.lisse, trace, from, to, Chassis.barre(s * (BORD + 0.03), (low + high) / 2, 0.1, high - low), C.jaune, { bouts = true })
		local x = s * (BORD + 0.09)
		for i = 0, n - 1 do
			local a = from + i * step + 0.05
			local function at(distance: number, y: number): Vector3
				return Chassis.cadre(trace, distance) * V(x, y, 0)
			end
			m.lisse:face({ at(a, low), at(a + step * 0.48, low), at(a + step * 0.92, high), at(a + step * 0.44, high) }, Chassis.cadre(trace, a).RightVector * s, C.encre)
		end
	end
end

return Chassis
