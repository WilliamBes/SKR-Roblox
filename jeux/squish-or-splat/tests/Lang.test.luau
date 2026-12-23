-- Toutes les langues ont les mêmes clés et les mêmes emplacements {1}, {2}… que l'anglais.
local Config = require("../src/shared/Config")
local Lang = require("../src/shared/Lang")

local function slots(text: string): string
	local found = {}
	for slot in string.gmatch(text, "{%d}") do
		found[slot] = true
	end
	local list = {}
	for slot in found do
		table.insert(list, slot)
	end
	table.sort(list)
	return table.concat(list)
end

for _, language in Config.Languages do
	local texts = (Lang :: any)[language[1]]
	assert(texts, "langue absente : " .. language[1])
	for key, text in Lang.en do
		assert(texts[key], language[1] .. " : clé absente : " .. key)
		assert(slots(texts[key]) == slots(text), language[1] .. " : emplacements différents : " .. key)
	end
	for key in texts do
		assert((Lang.en :: any)[key], language[1] .. " : clé en trop : " .. key)
	end
end

print("Lang OK")
