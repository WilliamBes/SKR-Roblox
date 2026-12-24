-- Les petites bêtes que chaque appareil anime (voir Faune) : canards et canetons, moineaux, papillons, abeilles et poissons.
-- Chacune est une figurine (voir Figurine) de quelques pièces ; toutes regardent vers -Z.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Palette = require(ReplicatedStorage.Shared.Palette)
local Visage = require(ReplicatedStorage.Shared.Visage)
local Figurine = require(script.Parent.Figurine)

local Bestiaire = {}

export type Bete = { model: Model, pieces: { Figurine.Piece } }

local C = Palette.couleurs
local clair, sombre = Palette.clair, Palette.sombre
local V, CF = Vector3.new, CFrame.new
local rad = math.rad
local UP = Vector3.yAxis
local WHITE = Color3.new(1, 1, 1)

local function tourne(x: number, y: number, z: number): CFrame
	return CFrame.Angles(rad(x), rad(y), rad(z))
end

local function yeux(l: any, x: number, y: number, z: number, size: number)
	for _, s in { -1, 1 } do
		Visage.oeil(l, CF(s * x, y, z) * tourne(0, -s * 90, 0), size)
	end
end

----------------------------------------------------------------------------------------------------
-- Canards. y = 0 : la surface de l'eau

local COU = V(0, 0.62, -0.66) -- où la tête tourne
local PLUMES: { [string]: { [string]: Color3 } } = {
	canard = { corps = clair(C.acier, 0.42), ventre = clair(C.creme, 0.25), aile = C.acier, poitrail = C.toit, tete = C.sapin, collier = clair(C.creme, 0.4), bec = C.jaune },
	cane = { corps = C.boisClair, ventre = clair(C.boisClair, 0.28), aile = C.bois, poitrail = clair(C.bois, 0.1), tete = C.boisClair, collier = C.bois, bec = C.orange },
}

local function corpsCanard(t: { [string]: Color3 }): (any) -> ()
	return function(l)
		l:pave(V(1.16, 0.74, 1.66), CF(0, 0.3, 0.12), t.corps, { arete = 0.2, force = 0.5 })
		l:pave(V(1, 0.3, 1.5), CF(0, 0.02, 0.1), t.ventre, { arete = 0.1, uni = true })
		l:pave(V(0.96, 0.74, 0.62), CF(0, 0.36, -0.68), t.poitrail, { arete = 0.2, force = 0.4 })
		-- Queue relevée et ses plumes qui rebiquent
		l:pave(V(0.62, 0.26, 0.74), CF(0, 0.62, 1.06) * tourne(26, 0, 0), t.collier, { arete = 0.08, uni = true })
		l:pave(V(0.34, 0.2, 0.36), CF(0, 0.82, 1.02) * tourne(56, 0, 0), t.aile, { arete = 0.06, uni = true })
		for _, s in { -1, 1 } do
			for i = 0, 2 do
				l:pave(V(0.13, 0.26, 1.12 - i * 0.2), CF(s * (0.6 + i * 0.03), 0.66 - i * 0.17, 0.2 + i * 0.14) * tourne(7, 0, 0), if i == 1 then sombre(t.aile, 0.1) else t.aile, { arete = 0.05, uni = true })
			end
			l:pave(V(0.14, 0.2, 0.36), CF(s * 0.66, 0.5, 0.56) * tourne(7, 0, 0), C.bleu, { arete = 0.04, uni = true })
			-- Pattes palmées, sous l'eau : on les voit quand il plonge la tête
			l:pave(V(0.13, 0.44, 0.13), CF(s * 0.26, -0.28, 0.5), C.orange, { uni = true })
			l:pave(V(0.4, 0.08, 0.46), CF(s * 0.26, -0.5, 0.4), C.orange, { uni = true })
		end
	end
end

local function teteCanard(t: { [string]: Color3 }): (any) -> ()
	return function(l)
		l:pave(V(0.46, 0.72, 0.48), CF(0, 0.9, -0.76) * tourne(8, 0, 0), t.tete, { arete = 0.12, uni = true })
		l:pave(V(0.52, 0.13, 0.54), CF(0, 0.7, -0.73) * tourne(8, 0, 0), t.collier, { arete = 0.05, uni = true })
		l:pave(V(0.6, 0.56, 0.74), CF(0, 1.4, -0.9), t.tete, { arete = 0.16, force = 0.4 })
		l:pave(V(0.36, 0.13, 0.48), CF(0, 1.32, -1.44) * tourne(-5, 0, 0), t.bec, { arete = 0.05, uni = true })
		l:pave(V(0.32, 0.08, 0.36), CF(0, 1.22, -1.38), sombre(t.bec, 0.16), { uni = true })
		yeux(l, 0.305, 1.48, -1, 0.5)
	end
end

local function corpsCaneton(l: any)
	l:pave(V(0.6, 0.46, 0.8), CF(0, 0.17, 0.04), C.jaune, { arete = 0.14, force = 0.4 })
	l:pave(V(0.44, 0.2, 0.62), CF(0, 0.4, 0.08), C.boisClair, { arete = 0.08, uni = true })
	l:pave(V(0.24, 0.14, 0.26), CF(0, 0.34, 0.5) * tourne(30, 0, 0), C.boisClair, { uni = true })
	for _, s in { -1, 1 } do
		l:pave(V(0.08, 0.2, 0.4), CF(s * 0.32, 0.24, 0.1) * tourne(10, 0, 0), sombre(C.jaune, 0.1), { uni = true })
	end
end

local function teteCaneton(l: any)
	l:pave(V(0.44, 0.42, 0.44), CF(0, 0.6, -0.3), clair(C.jaune, 0.12), { arete = 0.12, uni = true })
	l:pave(V(0.34, 0.12, 0.34), CF(0, 0.8, -0.26), C.boisClair, { arete = 0.05, uni = true })
	l:pave(V(0.2, 0.09, 0.22), CF(0, 0.53, -0.59), C.orange, { uni = true })
	yeux(l, 0.225, 0.64, -0.36, 0.36)
end

-- Le sillage : deux traits clairs qui s'écartent derrière lui
local function sillage(l: any)
	local tone = clair(C.eau, 0.62)
	for _, s in { -1, 1 } do
		for k = 0, 1 do
			local x, z = s * (0.5 + k * 0.05), -0.5 + k * 0.9
			l:face({ V(x, 0, z), V(x + s * 0.12, 0, z), V(x + s * (1.05 - k * 0.25), 0, z + 2.5 - k * 0.6) }, UP, tone)
		end
	end
end

local COU_CANETON = V(0, 0.36, -0.2)

-- name : canard, cane ou caneton
function Bestiaire.canard(parent: Instance?, name: string): Bete
	local model = Instance.new("Model")
	model.Name = "Canard"
	local pieces: { Figurine.Piece } = {}
	if name == "caneton" then
		Figurine.mouler(pieces, model, "corps", "bete:caneton", corpsCaneton, CFrame.identity, 1, false)
		Figurine.mouler(pieces, model, "tete", "bete:caneton:tete", teteCaneton, CF(-COU_CANETON), 1, false)
		Figurine.mouler(pieces, model, "sillage", "bete:sillage", sillage, CFrame.identity, 0.55, false)
	else
		Figurine.mouler(pieces, model, "corps", "bete:" .. name, corpsCanard(PLUMES[name]), CFrame.identity, 1, true)
		Figurine.mouler(pieces, model, "tete", `bete:{name}:tete`, teteCanard(PLUMES[name]), CF(-COU), 1, false)
		Figurine.mouler(pieces, model, "sillage", "bete:sillage", sillage, CFrame.identity, 1, false)
	end
	model.Parent = parent
	return { model = model, pieces = pieces }
end

-- base : sur l'eau ; speed : de 0, arrêté, à 1 ; dip : de 0 à 1, la tête sous l'eau et la queue en l'air ; sleep : de 0 à 1, la
-- tête posée sur le dos ; look : degrés dont il tourne la tête
function Bestiaire.nager(base: CFrame, small: boolean, clock: number, speed: number, dip: number, sleep: number, look: number): { [string]: CFrame }
	local neck = if small then COU_CANETON else COU
	local size = if small then 0.5 else 1
	local bob = math.sin(clock * 1.9) * 0.035 * size
	local body = base * CF(0, bob - dip * 0.12 * size, dip * 0.25 * size) * CFrame.Angles(rad(-dip * 74), 0, rad(math.sin(clock * 1.3) * 1.6))
	-- Il hoche la tête en nageant ; sous l'eau, il fouille
	local nod = math.sin(clock * 6) * 0.07 * size * speed
	local head = body * CF(neck + V(0, -sleep * 0.16 * size, nod + sleep * 0.3 * size))
	return {
		corps = body,
		tete = head * CFrame.Angles(rad(math.sin(clock * 9) * 7 * dip - sleep * 12), rad(look * (1 - sleep) + sleep * 158), 0),
		-- Arrêté, le sillage passe sous la surface
		sillage = base * CF(0, 0.03 - (1 - math.min(1, speed * 3)) * 0.3, 0),
	}
end

----------------------------------------------------------------------------------------------------
-- Moineau. y = 0 : le sol, entre ses pattes

local COU_MOINEAU, EPAULE = V(0, 0.56, -0.16), V(0.22, 0.52, 0)

local function corpsMoineau(l: any)
	l:pave(V(0.44, 0.4, 0.62), CF(0, 0.42, 0.02) * tourne(14, 0, 0), clair(C.creme, 0.1), { arete = 0.12, uni = true })
	l:pave(V(0.4, 0.18, 0.56), CF(0, 0.59, 0.08) * tourne(14, 0, 0), C.bois, { arete = 0.07, uni = true })
	l:pave(V(0.2, 0.08, 0.46), CF(0, 0.44, 0.5) * tourne(16, 0, 0), C.boisSombre, { uni = true })
	for _, s in { -1, 1 } do
		l:pave(V(0.05, 0.26, 0.05), CF(s * 0.1, 0.13, 0.02), C.orange, { uni = true })
		l:pave(V(0.09, 0.04, 0.2), CF(s * 0.1, 0.02, -0.04), C.orange, { uni = true })
	end
end

local function teteMoineau(l: any)
	l:pave(V(0.38, 0.34, 0.38), CF(0, 0.76, -0.26), clair(C.creme, 0.15), { arete = 0.1, uni = true })
	l:pave(V(0.4, 0.17, 0.42), CF(0, 0.89, -0.24), C.toit, { arete = 0.07, uni = true })
	l:pave(V(0.2, 0.16, 0.06), CF(0, 0.65, -0.44), C.encre, { uni = true })
	l:pave(V(0.1, 0.09, 0.18), CF(0, 0.76, -0.52), C.fer, { uni = true })
	yeux(l, 0.195, 0.79, -0.32, 0.28)
end

local function aileMoineau(l: any)
	-- Repliée le long du corps, depuis l'épaule
	l:pave(V(0.06, 0.26, 0.56), CF(0.02, -0.08, 0.18) * tourne(16, 0, 0), C.toit, { arete = 0.03, uni = true })
	l:pave(V(0.07, 0.07, 0.42), CF(0.03, -0.04, 0.16) * tourne(16, 0, 0), clair(C.creme, 0.1), { uni = true })
end

function Bestiaire.moineau(parent: Instance?): Bete
	local model = Instance.new("Model")
	model.Name = "Moineau"
	local pieces: { Figurine.Piece } = {}
	Figurine.mouler(pieces, model, "corps", "bete:moineau", corpsMoineau, CFrame.identity, 1, false)
	Figurine.mouler(pieces, model, "tete", "bete:moineau:tete", teteMoineau, CF(-COU_MOINEAU), 1, false)
	for _, name in { "aileG", "aileD" } do
		Figurine.mouler(pieces, model, name, "bete:moineau:aile", aileMoineau, CFrame.identity, 1, false)
	end
	model.Parent = parent
	return { model = model, pieces = pieces }
end

-- base : entre ses pattes ; peck : de 0 à 1, le bec au sol ; fly : de 0, posé, à 1, en vol ; look : degrés dont il tourne la tête
function Bestiaire.voleter(base: CFrame, clock: number, peck: number, fly: number, look: number): { [string]: CFrame }
	local body = base * CFrame.Angles(rad(-peck * 38 - fly * 8), 0, 0)
	local joints = {
		corps = body,
		tete = body * CF(COU_MOINEAU) * CFrame.Angles(rad(-peck * 34), rad(look), 0),
	}
	-- En vol, les ailes s'ouvrent à plat et battent
	local beat = math.sin(clock * 46) * 58
	for name, s in { aileG = -1, aileD = 1 } do
		joints[name] = body * CF(s * EPAULE.X, EPAULE.Y, EPAULE.Z) * CFrame.Angles(0, 0, rad(s * fly * beat)) * CFrame.Angles(0, rad(s * fly * 66), 0) * CFrame.Angles(0, 0, rad(fly * 90))
	end
	return joints
end

----------------------------------------------------------------------------------------------------
-- Papillon : son corps et ses deux ailes, moulées en blanc puis teintées

local function corpsPapillon(l: any)
	l:pave(V(0.07, 0.08, 0.42), CF(0, 0, 0), C.encre, { uni = true })
	for _, s in { -1, 1 } do
		l:tube({ V(0, 0.02, -0.2), V(s * 0.1, 0.12, -0.36) }, 0.025, C.encre, { pans = 3, uni = true, ouvert = true })
	end
end

local function ailePapillon(l: any)
	-- Vers +X : l'aile avant, l'aile arrière, leur bord sombre et une tache claire
	local rim = Color3.new(0.2, 0.16, 0.2)
	for _, out in { UP, -UP } do
		local y = out.Y * 0.004
		l:face({ V(0, y, -0.04), V(0.12, y, -0.34), V(0.44, y, -0.42), V(0.42, y, -0.08), V(0.1, y, 0.03) }, out, WHITE)
		l:face({ V(0.44, y, -0.42), V(0.54, y, -0.4), V(0.5, y, -0.1), V(0.42, y, -0.08) }, out, rim)
		l:face({ V(0.02, y, 0.03), V(0.34, y, 0.02), V(0.32, y, 0.26), V(0.12, y, 0.3) }, out, Color3.new(0.86, 0.86, 0.86))
		l:face({ V(0.34, y, 0.02), V(0.41, y, 0.08), V(0.36, y, 0.3), V(0.32, y, 0.26) }, out, rim)
		l:face({ V(0.28, y * 2, -0.3), V(0.35, y * 2, -0.26), V(0.31, y * 2, -0.18), V(0.24, y * 2, -0.22) }, out, clair(C.creme, 0.6))
	end
end

function Bestiaire.papillon(parent: Instance?, tint: Color3): Bete
	local model = Instance.new("Model")
	model.Name = "Papillon"
	local pieces: { Figurine.Piece } = {}
	Figurine.mouler(pieces, model, "corps", "bete:papillon", corpsPapillon, CFrame.identity, 1, false)
	for _, name in { "aileG", "aileD" } do
		Figurine.mouler(pieces, model, name, "bete:papillon:aile", ailePapillon, CFrame.identity, 1, false)
	end
	for _, piece in pieces do
		if piece.joint ~= "corps" then
			piece.part.Color = tint
		end
	end
	model.Parent = parent
	return { model = model, pieces = pieces }
end

-- open : de 0, les ailes dressées l'une contre l'autre, à 1, grandes ouvertes
function Bestiaire.battre(base: CFrame, open: number): { [string]: CFrame }
	local lift = rad(84 - open * 96)
	return {
		corps = base,
		aileD = base * CFrame.Angles(0, 0, lift),
		aileG = base * CFrame.Angles(0, 0, math.pi - lift),
	}
end

----------------------------------------------------------------------------------------------------
-- Abeille et poisson : une seule pièce

local function abeille(l: any)
	l:pave(V(0.26, 0.24, 0.22), CF(0, 0, 0.03), C.jaune, { arete = 0.06, uni = true })
	l:pave(V(0.24, 0.22, 0.09), CF(0, 0, 0.18), C.encre, { arete = 0.05, uni = true })
	l:pave(V(0.18, 0.17, 0.1), CF(0, 0, 0.27), C.jaune, { arete = 0.05, uni = true })
	l:pave(V(0.22, 0.2, 0.14), CF(0, 0, -0.14), C.encre, { arete = 0.05, uni = true })
	for _, s in { -1, 1 } do
		for _, out in { UP, -UP } do
			l:face({ V(s * 0.05, 0.12, 0), V(s * 0.36, 0.3, 0.02), V(s * 0.38, 0.3, 0.2), V(s * 0.07, 0.13, 0.12) }, out, clair(C.vitre, 0.55))
		end
	end
end

local function poisson(l: any)
	l:pave(V(0.32, 0.5, 0.86), CF(0, 0, 0), C.orange, { arete = 0.13, force = 0.4 })
	l:pave(V(0.26, 0.2, 0.7), CF(0, -0.17, -0.02), clair(C.creme, 0.2), { arete = 0.07, uni = true })
	l:pave(V(0.28, 0.4, 0.3), CF(0, 0, -0.5), clair(C.orange, 0.16), { arete = 0.1, uni = true })
	for _, s in { -1, 1 } do
		for _, k in { -1, 1 } do
			-- Queue fourchue, vue des deux côtés
			l:face({ V(s * 0.02, 0, 0.4), V(s * 0.02, k * 0.38, 0.82), V(s * 0.02, k * 0.08, 0.66) }, V(s, 0, 0), sombre(C.orange, 0.1))
		end
		l:face({ V(s * 0.02, 0.22, -0.2), V(s * 0.02, 0.48, 0.12), V(s * 0.02, 0.22, 0.26) }, V(s, 0, 0), sombre(C.orange, 0.1))
		Visage.oeil(l, CF(s * 0.145, 0.06, -0.52) * tourne(0, -s * 90, 0), 0.3)
	end
end

local SEULS = { abeille = abeille, poisson = poisson }

-- name : abeille ou poisson
function Bestiaire.seul(parent: Instance?, name: string): Bete
	local model = Instance.new("Model")
	model.Name = name
	local pieces: { Figurine.Piece } = {}
	Figurine.mouler(pieces, model, "corps", "bete:" .. name, SEULS[name], CFrame.identity, 1, false)
	model.Parent = parent
	return { model = model, pieces = pieces }
end

-- Tout construire à blanc (voir FormesAppareil)
function Bestiaire.prechauffer()
	for _, name in { "canard", "cane", "caneton" } do
		Bestiaire.canard(nil, name).model:Destroy()
	end
	Bestiaire.moineau(nil).model:Destroy()
	Bestiaire.papillon(nil, WHITE).model:Destroy()
	for name in SEULS do
		Bestiaire.seul(nil, name).model:Destroy()
	end
end

return Bestiaire
