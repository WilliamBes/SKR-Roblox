-- Tests de la fusion, des niveaux ouverts par les rebirths, des familles complètes, du jouet secret et du duel.
local Collection = require("../src/shared/Collection")
local Config = require("../src/shared/Config")
local Donnees = require("../src/shared/Donnees")
local Duel = require("../src/shared/Duel")
local Economie = require("../src/shared/Economie")
local Presse = require("../src/shared/Presse")

local none = { passes = {}, friends = 0 }

-- Fusion : trois identiques en font un gros, qui rapporte plus que les trois
local data = Donnees.new(Config)
Economie.place(Config, data, none, { f = 1, r = 1, v = 1 })
Economie.place(Config, data, none, { f = 2, r = 1, v = 5 })
Economie.place(Config, data, none, { f = 1, r = 1, v = 2 })
assert(#data.shelf == 3 and Economie.fuses(Config, data, { f = 1, r = 1, v = 3 }), "deux jumeaux en attente")
assert(not Economie.fuses(Config, data, { f = 1, r = 1, v = 3, s = "big" }), "une autre version ne fusionne pas")
assert(not Economie.fuses(Config, data, { f = 1, r = 1, v = 3, flat = true }), "une crêpe ne fusionne pas avec un jouet")
local slot, old, fused = Economie.place(Config, data, none, { f = 1, r = 1, v = 3 })
assert(#data.shelf == 2 and slot == 2 and old == nil, "deux places libérées")
assert(fused.s == "big" and fused.v == 6 * Config.Fusion.bonus and data.shelf[2] == fused, "la somme, plus un bonus")
assert(data.shelf[1].f == 2, "les autres jouets restent")

-- En chaîne : le troisième gros devient doré ; un arc-en-ciel ne fusionne plus
data.shelf = { { f = 1, r = 1, v = 9, s = "big" }, { f = 1, r = 1, v = 1 }, { f = 1, r = 1, v = 1 }, { f = 1, r = 1, v = 9, s = "big" } }
local _, _, gold = Economie.place(Config, data, none, { f = 1, r = 1, v = 1 })
assert(gold.s == "gold" and #data.shelf == 1, "fusion en chaîne")
data.shelf = { { f = 1, r = 1, v = 9, s = "rainbow" }, { f = 1, r = 1, v = 9, s = "rainbow" } }
local _, _, more = Economie.place(Config, data, none, { f = 1, r = 1, v = 9, s = "rainbow" })
assert(more == nil and #data.shelf == 3, "l'arc-en-ciel est le sommet")

data.shelf = { { f = 1, r = 3, v = 1, flat = true }, { f = 1, r = 3, v = 1, flat = true } }
local _, _, whole = Economie.place(Config, data, none, { f = 1, r = 3, v = 1, flat = true })
assert(whole and not whole.flat and not whole.s and #data.shelf == 1, "trois crêpes redeviennent un jouet")

-- Étagère pleine de jouets plus forts : la fusion passe quand même
data = Donnees.new(Config)
for i = 1, Economie.slots(Config, data, none) do
	data.shelf[i] = { f = if i <= 2 then 1 else 2, r = if i <= 2 then 1 else i % 8 + 1, v = 100, s = if i > 2 then "rainbow" else nil }
end
local _, _, saved = Economie.place(Config, data, none, { f = 1, r = 1, v = 1 })
assert(saved and saved.s == "big", "fusion sur une étagère pleine")

-- Les rebirths ouvrent les niveaux
for _, key in Config.UpgradeOrder do
	local info = Config.Upgrades[key]
	data = Donnees.new(Config)
	data.upgrades[key] = info.gate[1]
	data.money = math.huge
	assert(Economie.cost(Config, data, key) == nil and not Economie.buy(Config, data, key), key .. " : bloqué")
	assert(Economie.lock(Config, data, key) == 1, key .. " : premier rebirth")
	data.rebirths = 1
	assert(Economie.lock(Config, data, key) == nil and Economie.cost(Config, data, key), key .. " : débloqué")
	data.rebirths = 99
	data.upgrades[key] = info.max
	assert(Economie.lock(Config, data, key) == nil and Economie.cost(Config, data, key) == nil, key .. " : maximum")
end
data.upgrades.shelf = Config.Upgrades.shelf.max
data.shelfMissions = #Config.ShelfMissions
assert(Economie.slots(Config, data, { passes = { shelf = true }, friends = 0 }) == Config.ShelfMax, "toutes les places dessinées servent")

-- Familles : un jouet acheté ne compte pas tant que la presse ne l'a pas donné
data = Donnees.new(Config)
for r = 1, Config.MaxRarity do
	Collection.discover(data, 1, r, false, r == 6)
end
local step, found, goal = Collection.nextSet(Config, data, 1)
assert(step == 1 and found == 7 and goal == 8 and not Collection.claim(Config, data, 1), "il manque celui qui est acheté")
Collection.discover(data, 1, 6)
Collection.discover(data, 1, 6, false, true)
local tickets = data.capsules.tickets
assert(Collection.claim(Config, data, 1) and data.capsules.tickets == tickets + Config.Collection.sets[1].tickets, "récompense prise")
assert(#data.gifts == 1 and not Collection.claim(Config, data, 1), "une seule fois")
for r = 1, Config.MaxRarity do
	Collection.discover(data, 1, r, true)
end
assert(Collection.claim(Config, data, 1) and Collection.nextSet(Config, data, 1) == nil, "puis les crêpes, puis plus rien")
for _, wrong in { 0, 1.5, 99, "1", false } :: { any } do
	assert(not Collection.claim(Config, data, wrong), "famille inconnue refusée")
end

-- Jouet secret : seulement à la première pression, au plus bas tirage, et sans suite
local secret = Presse.first(Config, 0, { kind = "bubble", family = 3 }, function()
	return 0
end)
assert(secret.r == Config.Secret.rarity and secret.f == 3, "secret tiré")
assert(Presse.odds(Config, 2, secret.r) == nil and not Presse.variant(Config, secret, function()
	return 0
end), "ni pression ni version de plus")
assert(Presse.first(Config, 0, { kind = "bubble", family = 3 }, function()
	return Config.Secret.chance
end).r <= Config.MaxRarity, "juste au-dessus de sa chance : jouet ordinaire")
assert(not Collection.hasSecret(Config, data, 3) and Collection.discover(data, 3, secret.r) and Collection.hasSecret(Config, data, 3), "secret noté")
assert(#Collection.key(1, 9) == 4 and Collection.parse(Config, "f1r9") == nil, "un secret ne s'échange pas")

-- Duel
assert(Duel.score(Config, { r = 4, s = "gold" }) > Duel.score(Config, { r = 4 }), "la version rare départage")
assert(Duel.score(Config, { r = 8, flat = true }) < Duel.score(Config, { r = 1 }), "une crêpe perd contre tout")
assert(Duel.winner(3, 2) == "a" and Duel.winner(2, 3) == "b" and Duel.winner(2, 2) == nil, "gagnant")
assert(Duel.prize(Config, true, 100) > Duel.prize(Config, false, 100) and Duel.prize(Config, false, 0) == Config.Duel.floor, "prime")

print("Fusion OK")
