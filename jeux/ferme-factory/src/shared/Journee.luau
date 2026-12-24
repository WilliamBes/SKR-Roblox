-- Le jour et la nuit : l'heure et les couleurs du ciel à un instant donné (voir Config.DayNight). Calcul pur, testé dans
-- tests/Journee.test.luau ; le ciel est peint par client/Ciel.
local Journee = {}

-- Valeurs du ciel : les mêmes champs que Config.Light, plus lamps
export type Look = { [string]: any }

-- Entre deux valeurs : des nombres, ou des tables de nombres
local function mix(a: any, b: any, t: number): any
	if type(a) == "number" then
		return a + (b - a) * t
	end
	local out = {}
	for key, value in a do
		out[key] = mix(value, b[key], t)
	end
	return out
end

-- base, avec ce que change over
local function over(base: any, change: any): any
	local out = table.clone(base)
	for key, value in change do
		out[key] = if type(value) == "table" and #value == 0 then over(base[key], value) else value
	end
	return out
end

local function smooth(t: number): number
	return t * t * (3 - 2 * t)
end

-- Renvoie at(secondes depuis l'ouverture du serveur) → heure du ciel, entre 0 et 24, ses valeurs, et vrai si elles ne
-- changent pas pendant cette étape : c'est alors la même table à chaque appel
function Journee.new(config: any): (number) -> (number, Look, boolean)
	local settings = config.DayNight
	local looks: { [string]: Look } = {}
	for name, change in settings.looks do
		looks[name] = over(config.Light, change)
	end
	local total = 0
	for _, step in settings.steps do
		total += step.seconds
	end
	return function(seconds: number): (number, Look, boolean)
		local left = seconds % total
		local hour, look = settings.start, settings.steps[#settings.steps].look
		for _, step in settings.steps do
			if left < step.seconds then
				local t = left / step.seconds
				local now = (hour + (step.hour - hour) * (if step.ease then smooth(t) else t)) % 24
				if step.look == look then
					return now, looks[look], true
				end
				return now, mix(looks[look], looks[step.look], smooth(t)), false
			end
			left -= step.seconds
			hour, look = step.hour, step.look
		end
		return hour % 24, looks[look], true
	end
end

-- Les mêmes valeurs sous un grand soleil. shine : de 0, un jour ordinaire, à 1, le soleil éclatant
function Journee.sun(config: any, look: Look, shine: number): Look
	if shine == 0 then
		return look
	end
	local sun = config.DayNight.sun
	local bright = over(look, { clouds = sun.clouds, atmosphere = sun.atmosphere, sunRays = sun.sunRays, colors = sun.colors })
	bright.brightness = look.brightness * sun.brightness
	bright.exposure = look.exposure + sun.exposure
	return mix(look, bright, shine)
end

-- Les mêmes valeurs sous la pluie. wet : de 0, il fait beau, à 1, le ciel est couvert
function Journee.rain(config: any, look: Look, wet: number): Look
	if wet == 0 then
		return look
	end
	local rain = config.DayNight.rain
	local covered = over(look, { clouds = rain.clouds, atmosphere = rain.atmosphere })
	covered.brightness = look.brightness * rain.brightness
	covered.exposure = look.exposure + rain.exposure
	return mix(look, covered, wet)
end

return Journee
