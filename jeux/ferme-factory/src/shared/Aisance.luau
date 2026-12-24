-- Aisance d'un appareil : jusqu'où il peut montrer tous les détails sans perdre sa fluidité, de rhythm.nearest à 1. Elle
-- baisse dès que le jeu ralentit, et ne remonte qu'après un long moment sans accroc : à chaque rechute, elle attend deux fois
-- plus longtemps. Logique pure (voir client/Lointain et Config.Far.rhythm).
local Aisance = {}

export type Aisance = {
	level: number,
	seconds: number, -- depuis le début de la mesure en cours
	frames: number,
	calm: number, -- mesures sans accroc, à la suite
	patience: number, -- combien il en faut pour remonter
}

function Aisance.new(rhythm: any): Aisance
	return { level = 1, seconds = 0, frames = 0, calm = 0, patience = rhythm.patience }
end

-- À chaque image, avec sa durée. Renvoie l'aisance
function Aisance.step(state: Aisance, rhythm: any, dt: number): number
	state.seconds += dt
	state.frames += 1
	if state.seconds < rhythm.window then
		return state.level
	end
	local rate = state.frames / state.seconds
	state.seconds, state.frames = 0, 0
	if rate < rhythm.slow then
		if state.level < 1 and state.calm > 0 then
			state.patience *= 2
		end
		state.calm = 0
		state.level = math.max(rhythm.nearest, state.level - rhythm.step)
	elseif rate < rhythm.smooth then
		state.calm = 0
	else
		state.calm += 1
		if state.calm >= state.patience and state.level < 1 then
			state.calm = 0
			state.level = math.min(1, state.level + rhythm.step)
		end
	end
	return state.level
end

return Aisance
