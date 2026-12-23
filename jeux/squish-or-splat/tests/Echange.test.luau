-- Tests de l'échange de crêpes : rien ne se crée, rien ne se perd, et tout changement annule les validations.
local Config = require("../src/shared/Config")
local Donnees = require("../src/shared/Donnees")
local Echange = require("../src/shared/Echange")

local a, b = Donnees.new(Config), Donnees.new(Config)
a.pancakes.f1r3 = 2
b.pancakes.f2r1 = 1
local trade = Echange.new()

assert(not Echange.ready(trade, "a"), "échange vide refusé")
assert(not Echange.set(Config, trade, "a", a, "f1r3", 3), "plus que la réserve")
assert(not Echange.set(Config, trade, "a", a, "f1r3", -1), "nombre négatif")
assert(not Echange.set(Config, trade, "a", a, "f1r3", 0.5), "nombre à virgule")
assert(not Echange.set(Config, trade, "a", a, "f1r3", 0 / 0), "NaN")
assert(not Echange.set(Config, trade, "a", a, "f9r9", 1), "jouet inconnu")
assert(not Echange.set(Config, trade, "a", a, {}, 1), "clé invalide")
assert(Echange.set(Config, trade, "a", a, "f1r3", 1), "offre")
assert(Echange.set(Config, trade, "b", b, "f2r1", 1), "offre de l'autre")

assert(not Echange.confirm(trade, "a"), "confirmer avant d'être prêts")
Echange.ready(trade, "a")
Echange.ready(trade, "b")
Echange.confirm(trade, "a")
Echange.set(Config, trade, "b", b, "f2r1", 0)
assert(not trade.a.confirmed and not trade.a.ready and not trade.b.ready, "un changement annule tout")

Echange.set(Config, trade, "b", b, "f2r1", 1)
for _, who in { "a", "b" } do
	Echange.ready(trade, who)
end
assert(not Echange.apply(Config, trade, a, b), "pas encore confirmé")
Echange.confirm(trade, "a")
Echange.confirm(trade, "b")
b.pancakes.f2r1 = nil
assert(not Echange.apply(Config, trade, a, b) and a.pancakes.f1r3 == 2, "crêpe disparue : rien ne bouge")
b.pancakes.f2r1 = 1
assert(Echange.apply(Config, trade, a, b), "échange fait")
assert(a.pancakes.f1r3 == 1 and b.pancakes.f1r3 == 1 and a.pancakes.f2r1 == 1 and b.pancakes.f2r1 == nil, "crêpes échangées")
assert(b.seen.f1r3p and a.seen.f2r1p, "la collection avance")

print("Echange OK")
