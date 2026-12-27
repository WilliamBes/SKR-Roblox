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

-- Remise à zéro : même table, tout repart, les achats et les réglages restent
data.money, data.rebirths, data.settings.music = 500, 3, 0.4
data.capsules.paid, data.capsules.boost, data.capsules.tickets = 7, 2, 50
data.capsules.owned.gummy, data.passesOff.vip = 3, true
local same = data
Donnees.reset(Config, data)
local fresh = Donnees.new(Config)
assert(same == data and data.money == 0 and data.rebirths == 0 and data.tutorial == 1, "progression effacée")
assert(Collection.count(Config, data) == 0 and next(data.capsules.owned) == nil, "collection et familiers effacés")
assert(data.capsules.tickets == fresh.capsules.tickets and data.capsules.paid == 7 and data.capsules.boost == 2, "seuls les tirages payés restent")
assert(data.purchases.a and data.settings.music == 0.4 and data.passesOff.vip, "reçus, réglages et passes gardés")

-- Anciennes sauvegardes : allumé ou coupé devient un volume, et l'écran ne tremble plus d'office
local old = Donnees.new(Config)
old.settings.music, old.settings.effects, old.settings.shake = false, true, true
Donnees.upgrade(old)
assert(old.settings.music == 0 and old.settings.press == 1 and old.settings.effects == nil and not old.settings.shake, "volumes repris")
old.settings.shake, old.settings.press = true, 0.3
Donnees.upgrade(old)
assert(old.settings.shake and old.settings.press == 0.3, "reprise une seule fois")

-- Chaque son dépend d'un volume réglable
for key, info in Config.Sounds do
	assert(table.find(Config.SoundChannels, info.channel) and Config.Settings[info.channel] == 1, "volume du son " .. key)
end

-- Mode test éteint avant de livrer
for key, value in Config.Studio :: any do
	assert(value == false or value == 0 or (type(value) == "table" and next(value) == nil), "Config.Studio." .. key .. " doit être éteint")
end

print("Progres OK")
