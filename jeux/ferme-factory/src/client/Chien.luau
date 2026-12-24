-- Le chien de la promeneuse : une figurine en sept pièces (voir Figurine), qui trotte, s'assoit et remue la queue.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Palette = require(ReplicatedStorage.Shared.Palette)
local Visage = require(ReplicatedStorage.Shared.Visage)
local Figurine = require(script.Parent.Figurine)

local Chien = {}

local C = Palette.couleurs
local clair, sombre = Palette.clair, Palette.sombre
local V, CF = Vector3.new, CFrame.new
local rad = math.rad
local POIL, TACHE = clair(C.creme, 0.35), C.bois

-- Pivots, debout, les pattes à l'origine ; il regarde vers -Z
local PIVOTS: { [string]: Vector3 } = {
	corps = V(0, 0.95, 0),
	tete = V(0, 1.42, -0.66),
	queue = V(0, 1.3, 0.76),
	avantG = V(-0.26, 0.84, -0.5),
	avantD = V(0.26, 0.84, -0.5),
	arriereG = V(-0.26, 0.84, 0.52),
	arriereD = V(0.26, 0.84, 0.52),
}

local function corps(l: any)
	l:pave(V(0.88, 0.84, 1.66), CF(0, 1.1, 0.02), POIL, { arete = 0.15 })
	l:pave(V(0.76, 0.78, 0.44), CF(0, 1.14, -0.7), clair(POIL, 0.4), { arete = 0.14 })
	l:pave(V(0.94, 0.52, 0.76), CF(0, 1.3, 0.3), TACHE, { arete = 0.13 })
	-- Collier et sa médaille
	l:pave(V(0.8, 0.18, 0.72), CF(0, 1.52, -0.6) * CFrame.Angles(rad(-24), 0, 0), C.rouge, { arete = 0.05 })
	l:pave(V(0.2, 0.22, 0.07), CF(0, 1.28, -0.99), C.jaune, { arete = 0.05 })
end

local function tete(l: any)
	l:pave(V(0.96, 0.86, 0.86), CF(0, 2, -0.84), POIL, { arete = 0.15 })
	l:pave(V(0.54, 0.42, 0.5), CF(0, 1.8, -1.4), clair(POIL, 0.4), { arete = 0.1 })
	l:pave(V(0.26, 0.19, 0.14), CF(0, 1.98, -1.65), C.encre, { arete = 0.05 })
	l:pave(V(0.2, 0.05, 0.26), CF(0.05, 1.57, -1.56) * CFrame.Angles(rad(-18), 0, 0), C.rose, { uni = true })
	-- Tache autour d'un œil
	l:pave(V(0.42, 0.5, 0.05), CF(0.25, 2.1, -1.275), TACHE, { arete = 0.02 })
	for _, side in { -1, 1 } do
		Visage.oeil(l, CF(side * 0.25, 2.1, if side > 0 then -1.31 else -1.28), 0.72)
		l:pave(V(0.17, 0.66, 0.46), CF(side * 0.54, 1.98, -0.76) * CFrame.Angles(rad(8), 0, side * rad(9)), if side > 0 then TACHE else sombre(TACHE, 0.2), { arete = 0.07 })
	end
end

local function queue(l: any)
	l:tube({ V(0, 1.28, 0.72), V(0, 1.55, 1.02), V(0, 1.98, 1.14) }, 0.24, TACHE, { rayon = 0.2, segments = 3, pans = 6 })
	l:pave(V(0.22, 0.26, 0.22), CF(0, 2.06, 1.15), POIL, { arete = 0.07 })
end

local function patte(l: any)
	l:pave(V(0.3, 0.72, 0.32), CF(0, 0.5, 0), POIL, { arete = 0.06 })
	l:pave(V(0.34, 0.22, 0.44), CF(0, 0.11, -0.05), clair(POIL, 0.4), { arete = 0.07 })
end

function Chien.build(parent: Instance?): (Model, { Figurine.Piece })
	local model = Instance.new("Model")
	model.Name = "Chien"
	local pieces: { Figurine.Piece } = {}
	local function add(joint: string, key: string, draw: (any) -> (), from: Vector3, shadow: boolean)
		Figurine.mouler(pieces, model, joint, "chien:" .. key, draw, CF(-from), 1, shadow)
	end
	add("corps", "corps", corps, PIVOTS.corps, true)
	add("tete", "tete", tete, PIVOTS.tete, true)
	add("queue", "queue", queue, PIVOTS.queue, false)
	for _, name in { "avantG", "avantD", "arriereG", "arriereD" } do
		add(name, "patte", patte, V(0, PIVOTS[name].Y, 0), false)
	end
	model.Parent = parent
	return model, pieces
end

-- Repère de chaque articulation. base : entre ses pattes ; phase : où en est son pas, de 0 à 1 ; trot : de 0, arrêté, à 1 ; sit :
-- de 0, debout, à 1, assis ; look : degrés dont il tourne la tête
function Chien.solve(base: CFrame, phase: number, trot: number, sit: number, clock: number, look: number): { [string]: CFrame }
	local turn = math.sin(phase * math.pi * 2)
	local at = PIVOTS.corps
	local body = base * CF(0, at.Y + math.abs(turn) * 0.1 * trot - sit * 0.3, sit * 0.12) * CFrame.Angles(rad(sit * 36), 0, 0)
	local function on(name: string): CFrame
		return body * CF(PIVOTS[name] - at)
	end
	local breath = math.sin(clock * 5) * 1.6 * (1 - trot)
	local function leg(name: string, swing: number): CFrame
		return CF(on(name).Position) * base.Rotation * CFrame.Angles(rad(swing), 0, 0)
	end
	return {
		corps = body,
		tete = on("tete") * CFrame.Angles(rad(-sit * 34 + breath + turn * 3 * trot), 0, 0) * CFrame.Angles(0, rad(look), 0),
		queue = on("queue") * CFrame.Angles(rad(sit * 20), rad(math.sin(clock * (9 + trot * 4)) * 34), 0),
		avantG = leg("avantG", turn * 38 * trot),
		avantD = leg("avantD", -turn * 38 * trot),
		arriereG = leg("arriereG", -turn * 38 * trot + sit * 72),
		arriereD = leg("arriereD", turn * 38 * trot + sit * 72),
	}
end

return Chien
