local Config = require("../src/shared/Config")
local Donnees = require("../src/shared/Donnees")
local Lang = require("../src/shared/Lang")
local Reglages = require("../src/shared/Reglages")

local settings = Donnees.new(Config).settings
assert(settings.master == 1 and settings.language == "" and settings.steering == "vehicle", "réglages de départ : conduite au guidon")
assert(Reglages.set(Config, settings, "music", 0.4) and settings.music == 0.4, "volume")
assert(Reglages.set(Config, settings, "music", 7) and settings.music == 1, "volume borné")
assert(not Reglages.set(Config, settings, "music", 0 / 0) and not Reglages.set(Config, settings, "music", "fort"), "volume impossible")
assert(Reglages.set(Config, settings, "steering", "camera") and settings.steering == "camera", "conduite")
assert(not Reglages.set(Config, settings, "steering", "avion") and not Reglages.set(Config, settings, "money", 1), "refusé")
assert(Reglages.set(Config, settings, "language", "fr") and not Reglages.set(Config, settings, "language", "xx"), "langue")

-- Chaque langue proposée a tous ses textes, avec les mêmes valeurs à insérer
local function marks(text: string): string
	local found = {}
	for mark in string.gmatch(text, "{%d+}") do
		table.insert(found, mark)
	end
	table.sort(found)
	return table.concat(found)
end
local languages: { [string]: { [string]: string } } = Lang :: any
for _, language in Config.Languages do
	local texts = languages[language.code]
	assert(texts, "langue absente : " .. language.code)
	for key, text in languages.en do
		assert(texts[key], language.code .. " : texte absent : " .. key)
		assert(marks(texts[key]) == marks(text), language.code .. " : valeurs à insérer différentes : " .. key)
	end
	for key in texts do
		assert(languages.en[key], language.code .. " : texte en trop : " .. key)
	end
end

-- Et chaque langue écrite est proposée au joueur
for code in languages do
	assert(Reglages.set(Config, settings, "language", code), "langue pas proposée : " .. code)
end

-- Changer de langue en jeu retrouve un texte par ce qui est affiché (voir client/Contexte) : deux clés
-- écrites pareil dans une langue doivent l'être dans toutes
for _, from in Config.Languages do
	local keys: { [string]: string } = {}
	for key, text in languages[from.code] do
		local twin = keys[text]
		keys[text] = key
		if twin then
			for _, to in Config.Languages do
				assert(languages[to.code][twin] == languages[to.code][key], `{from.code} « {text} » : {twin} et {key} diffèrent en {to.code}`)
			end
		end
	end
end

-- La radio : cinq morceaux différents d'environ deux minutes, et des fondus bien plus courts
local tracks: { [number]: boolean } = {}
for _, track in Config.Music.tracks do
	assert(track.id > 0 and not tracks[track.id], "morceau absent ou en double")
	assert(track.level > 0 and track.level * Config.Music.volume <= 1, "niveau d'un morceau")
	assert(track.seconds >= 100 and track.seconds <= 140, "durée d'un morceau")
	tracks[track.id] = true
end
assert(#Config.Music.tracks == 5 and Config.Music.skip <= Config.Music.fade and Config.Music.fade < 30, "radio")

print("Reglages OK")
