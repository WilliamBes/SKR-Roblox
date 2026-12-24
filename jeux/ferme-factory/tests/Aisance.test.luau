-- Tests de Aisance (luau tests/Aisance.test.luau) : les distances raccourcissent quand le jeu ralentit, et se rallongent
-- prudemment.
local Aisance = require("../src/shared/Aisance")

local rhythm = { window = 3, slow = 42, smooth = 54, step = 0.15, nearest = 0.4, patience = 5 }

local function near(a: number, b: number): boolean
	return math.abs(a - b) < 1e-9
end

-- Joue seconds secondes à rate images par seconde
local function play(state: Aisance.Aisance, rate: number, seconds: number): number
	for _ = 1, math.ceil(rate * seconds) + 1 do
		Aisance.step(state, rhythm, 1 / rate)
	end
	return state.level
end

local state = Aisance.new(rhythm)
assert(state.level == 1, "tous les détails au départ")
assert(play(state, 60, 30) == 1, "un jeu fluide ne change rien")
assert(play(state, 48, 30) == 1, "ni un jeu presque fluide")

-- Un ralentissement
assert(near(play(state, 30, 3.2), 0.85), "un pas de moins après une mesure lente")
play(state, 30, 60)
assert(near(state.level, rhythm.nearest), "jamais plus près que nearest")

-- Le retour, un pas toutes les patience mesures
play(state, 60, 3.1 * 4)
assert(near(state.level, rhythm.nearest), "il attend avant de remonter")
play(state, 60, 3.1 * 2)
assert(state.level > rhythm.nearest, "puis remonte d'un pas")
play(state, 60, 300)
assert(near(state.level, 1), "jusqu'à tous les détails")

-- Une rechute le rend plus patient
local shaky = Aisance.new(rhythm)
play(shaky, 30, 3.2)
play(shaky, 60, 3.1 * 2)
play(shaky, 30, 3.2)
assert(shaky.patience == rhythm.patience * 2, "deux fois plus patient après une rechute")
print("Aisance : OK")
