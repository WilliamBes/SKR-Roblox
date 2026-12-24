local Config = require("../src/shared/Config")
local Journee = require("../src/shared/Journee")

local settings = Config.DayNight
local at = Journee.new(Config)
local total, bright = 0, 0
for _, step in settings.steps do
	total += step.seconds
	bright += if step.look == "day" then step.seconds else 0
end
assert(total >= 15 * 60 and total <= 30 * 60, "un tour dure de 15 à 30 minutes")
assert(bright / total > 0.6, "il fait surtout jour")
assert((settings.start + 24) % 24 == settings.steps[#settings.steps].hour % 24, "le tour se referme")

-- Un joueur qui ouvre le serveur voit l'éclairage choisi pour le jeu
local hour, look = at(0)
assert(hour == settings.start and look.lamps == 0, "le serveur s'ouvre de jour")
for key, value in Config.Light :: any do
	if type(value) == "number" and key ~= "clockTime" then
		assert(math.abs(look[key] - value) < 1e-9, "le jour garde l'éclairage du jeu : " .. key)
	end
end
assert(math.abs(Config.Light.clockTime - 15) < 2, "l'heure choisie est dans le jour")

-- Écart le plus grand entre deux valeurs, de table en table. Les couleurs vont jusqu'à 255
local function gap(a: any, b: any): number
	if type(a) == "number" then
		return math.abs(a - b) / (if math.max(a, b) > 24 then 255 else 1)
	end
	local worst = 0
	for key, value in a do
		worst = math.max(worst, gap(value, b[key]))
	end
	return worst
end

-- Rien ne saute, et on y voit toujours : la nuit est claire, même sous la pluie
local before, last = at(0)
local lit = 0
for tick = 1, total * 4 do
	local now, values = at(tick / 4)
	local moved = (now - before) % 24
	assert(moved < 0.06, "le soleil saute à " .. tick / 4)
	assert(gap(values, last) < 0.05, "les couleurs sautent à " .. tick / 4)
	local wet = Journee.rain(Config, values, 1)
	for _, sky in { values, wet } do
		local shade = (sky.outdoorAmbient[1] + sky.outdoorAmbient[2] + sky.outdoorAmbient[3]) / 3
		assert(shade * 2 ^ sky.exposure > 105, "trop sombre à " .. tick / 4)
	end
	assert(values.lamps >= 0 and values.lamps <= 1, "lampes")
	if now > 20 or now < 5 then
		lit += 1
		assert(values.lamps > 0.9, "lampes éteintes la nuit, à " .. now)
	end
	before, last = now, values
end
assert(lit > 0, "il y a une nuit")
assert(select(2, at(total + 5)).lamps == 0 and math.abs(at(total + 5) - at(5)) < 1e-9, "le tour recommence")

-- Le grand soleil éclaire et écarte les nuages, puis s'en va
local day = select(2, at(10))
local sunny = Journee.sun(Config, day, 1)
assert(sunny.brightness > day.brightness and sunny.clouds.cover < day.clouds.cover and sunny.sunRays.intensity > day.sunRays.intensity, "ciel éclatant")
assert(sunny.sunRays.spread == day.sunRays.spread and sunny.lamps == 0, "le reste ne change pas")
assert(Journee.sun(Config, day, 0) == day, "un jour ordinaire")

-- La pluie assombrit et couvre, puis s'en va
local dry = select(2, at(10))
local wet = Journee.rain(Config, dry, 1)
assert(wet.brightness < dry.brightness and wet.clouds.cover > dry.clouds.cover, "ciel couvert")
assert(Journee.rain(Config, dry, 0) == dry, "beau temps")
assert(math.abs(Journee.rain(Config, dry, 0.5).brightness - (wet.brightness + dry.brightness) / 2) < 1e-9, "entre les deux")
print("Journee : OK")
