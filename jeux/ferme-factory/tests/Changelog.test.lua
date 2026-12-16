local Changelog = require("../src/shared/Changelog")

-- « 1.2.3 » devient { 1, 2, 3 }
local function parse(version: string): { number }
	local major, minor, patch = string.match(version, "^(%d+)%.(%d+)%.(%d+)$")
	assert(major, "version au format MAJEUR.MINEUR.CORRECTIF : " .. version)
	return { tonumber(major) :: number, tonumber(minor) :: number, tonumber(patch) :: number }
end

local function isNewer(a: { number }, b: { number }): boolean
	for i = 1, 3 do
		if a[i] ~= b[i] then
			return a[i] > b[i]
		end
	end
	return false
end

local known: { [string]: boolean } = {}
for _, section in Changelog.sections do
	known[section.key] = true
end

-- Vérifie les rubriques d'une version (ou du bloc à venir) et renvoie le nombre de notes
local function countNotes(block: any, label: string): number
	local count = 0
	for key, notes in block do
		if key ~= "version" and key ~= "date" then
			assert(known[key], "rubrique inconnue « " .. key .. " » : " .. label)
			for _, note in notes do
				assert(type(note) == "string" and note ~= "", "note non vide : " .. label)
				count += 1
			end
		end
	end
	return count
end

countNotes(Changelog.upcoming, "à venir")

if #Changelog.entries == 0 then
	assert(Changelog.version == nil, "pas de version avant la première publication")
else
	assert(Changelog.version == Changelog.entries[1].version, "la version du jeu est celle de la première entrée")
end

for i, entry in Changelog.entries do
	local version = parse(entry.version)
	assert(string.match(entry.date, "^%d%d%d%d%-%d%d%-%d%d$"), "date AAAA-MM-JJ : " .. entry.version)
	assert(countNotes(entry, entry.version) >= 1, "au moins une note : " .. entry.version)
	local previous = Changelog.entries[i + 1]
	if previous then
		assert(isNewer(version, parse(previous.version)), "versions classées de la plus récente à la plus ancienne : " .. entry.version)
	end
end

print("Changelog OK")
