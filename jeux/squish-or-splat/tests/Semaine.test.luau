-- Le jouet de la semaine : changement automatique, chance affichée, garantie, album.
local Collection = require("../src/shared/Collection")
local Config = require("../src/shared/Config")
local Donnees = require("../src/shared/Donnees")
local Duel = require("../src/shared/Duel")
local Economie = require("../src/shared/Economie")
local Jouets = require("../src/shared/Jouets")
local Presse = require("../src/shared/Presse")
local Semaine = require("../src/shared/Semaine")
local Dessins = require("../src/client/Dessins/Semaine") :: any

local WEEK = 7 * 86400
local info = Config.Weekly
local function fixed(value: number): () -> number
	return function()
		return value
	end
end

assert(#Jouets.Weekly == info.count and #Dessins == info.count, "un nom et un dessin par jouet")
assert(Config.Rarities[info.rarity].key == "weekly", "sa couleur et son étiquette")
assert((info.start // 86400 + 4) % 7 == 5 and info.start % 86400 == 0, "change un vendredi à minuit")

-- Changement
local data = Donnees.new(Config)
assert(Semaine.refresh(Config, data, info.start) and data.weekly.week == 0 and Semaine.toy(Config, 0) == 1, "première semaine")
assert(not Semaine.refresh(Config, data, info.start + WEEK - 1), "toute la semaine")
assert(Semaine.left(Config, info.start) == WEEK and Semaine.left(Config, info.start + WEEK - 1) == 1, "temps restant")
assert(Semaine.toy(Config, Semaine.number(Config, info.start - 1)) == info.count, "avant la première semaine")
assert(Semaine.toy(Config, info.count) == 1, "ils reviennent à tour de rôle")

-- Chance et garantie
assert(Semaine.draw(Config, data, 0, "rich", fixed(0.5)) == nil and data.weekly.blocks == 1, "raté, compté")
for _ = 1, info.sure - 2 do
	assert(Semaine.draw(Config, data, 0, "rich", fixed(0.999)) == nil, "pas encore")
end
local toy: any = Semaine.draw(Config, data, 0, "rich", fixed(0.999))
assert(toy and toy.f == 1 and toy.r == info.rarity and data.weekly.found, "garanti")
assert(toy.v == Presse.value(Config, 0, info.like) * info.value, "son gain")
assert(Semaine.draw(Config, data, 0, "rich", fixed(0.999)) == nil and data.weekly.blocks == info.sure, "une seule garantie par semaine")
assert(Semaine.draw(Config, data, 0, "rich", fixed(0)), "la chance reste la même ensuite")
math.randomseed(4)
local hits, runs = 0, 300000
data.weekly.found = true
for _ = 1, runs do
	local first = Presse.first(Config, 0, { kind = "rich", family = 1 }, math.random)
	if first.r ~= Config.Secret.rarity and Semaine.draw(Config, data, 0, "rich", math.random) then
		hits += 1
	end
end
assert(math.abs(hits / runs / info.chance - 1) < 0.1, "la chance affichée")

-- Rien après lui : ni pression, ni version rare, ni fusion, ni échange
assert(Presse.odds(Config, 2, toy.r) == nil and not Presse.variant(Config, toy, fixed(0)), "il se garde tel quel")
data.shelf = { toy, table.clone(toy) }
assert(not Economie.fuses(Config, data, toy), "pas de fusion")
assert(Collection.parse(Config, Collection.key(1, info.rarity)) == nil, "pas d'échange")
assert(Duel.score(Config, toy) == info.like, "sa valeur en duel")

-- Album
local bonus, total = Collection.bonus(Config, data), Collection.count(Config, data)
assert(Collection.discover(data, toy.f, toy.r) and Collection.hasWeekly(Config, data, 1) and Collection.weeklyCount(Config, data) == 1, "noté")
assert(math.abs(Collection.bonus(Config, data) - bonus - Config.Collection.perWeekly) < 1e-9, "bonus")
assert(Collection.count(Config, data) == total, "hors du total de la collection")

assert(Semaine.refresh(Config, data, info.start + WEEK) and data.weekly.blocks == 0 and not data.weekly.found, "nouvelle semaine")

print("Semaine OK")
