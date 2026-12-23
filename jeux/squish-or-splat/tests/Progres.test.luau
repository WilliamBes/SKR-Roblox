-- Tests de la collection, de la récompense du jour, des reçus et des réglages de publication.
local Achats = require("../src/shared/Achats")
local Collection = require("../src/shared/Collection")
local Config = require("../src/shared/Config")
local Donnees = require("../src/shared/Donnees")
local Quotidien = require("../src/shared/Quotidien")

local data = Donnees.new(Config)
assert(Collection.total(Config) == 85, "40 jouets en deux versions, et cinq secrets")
assert(Collection.discover(data, 1, 1) and not Collection.discover(data, 1, 1), "découverte une seule fois")
assert(Collection.count(Config, data) == 1, "un jouet trouvé")
for r = 1, Config.MaxRarity do
	Collection.discover(data, 1, r)
	Collection.discover(data, 1, r, true)
end
local expected = 16 * Config.Collection.perToy + Config.Collection.perFamily
assert(math.abs(Collection.bonus(Config, data) - expected) < 1e-9, "bonus de famille complète")

-- Récompense du jour
local DAY = 86400
local now = 20000 * DAY
assert(Quotidien.claim(Config, data, now, 0) == 1, "jour 1")
assert(Quotidien.claim(Config, data, now, 0) == nil, "une par jour")
for i = 2, 7 do
	assert(Quotidien.claim(Config, data, now + (i - 1) * DAY, 0) == i, "jour " .. i)
end
assert(Quotidien.claim(Config, data, now + 7 * DAY, 0) == 1, "la série recommence")
assert(Quotidien.claim(Config, data, now + 8 * DAY, 0) == 2, "puis continue")
assert(Quotidien.claim(Config, data, now + 11 * DAY, 0) == 1, "jour manqué : série perdue")
for i = 0, 9 do
	local family = Quotidien.toy(Config, i * DAY)
	assert(family >= 1 and family <= Config.Families, "jouet du jour")
end

-- Un achat est donné une seule fois, même si la sauvegarde échoue au premier essai
local given = 0
local function give()
	given += 1
end
assert(not Achats.receipt(data, "a", give, function()
	return false
end), "pas sauvegardé : pas clos")
assert(Achats.receipt(data, "a", give, function()
	return true
end), "clos")
assert(given == 1, "donné une seule fois")

-- Mode test éteint avant de livrer
for key, value in Config.Studio :: any do
	assert(value == false or value == 0 or (type(value) == "table" and next(value) == nil), "Config.Studio." .. key .. " doit être éteint")
end

print("Progres OK")
