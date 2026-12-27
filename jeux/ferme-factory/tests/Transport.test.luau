local Caisses = require("../src/shared/Caisses")
local Config = require("../src/shared/Config")
local Donnees = require("../src/shared/Donnees")
local Transport = require("../src/shared/Transport")

local function farm()
	local data = Donnees.new(Config)
	data.owned.coop, data.owned.barn, data.owned.porter = true, true, true
	return data
end

-- Parts de départ et réglages
local data = farm()
local shares = Transport.shares(Config, data, "field")
assert(shares.coop == 50 and shares.barn == 50, "moitié poulailler, moitié stockage au départ")
assert(Transport.shares(Config, data, "coop").barn == 100, "les œufs vont au stockage")
assert(Transport.setShare(Config, data, "field", "coop", 80) and data.flows.field.barn == 20, "le total reste à 100")
Transport.even(Config, data)
assert(data.flows.field.coop == 50 and data.flows.field.barn == 50 and data.flows.coop.barn == 100, "partage à égalité")
assert(not Transport.setShare(Config, data, "field", "mill", 50), "destination pas achetée")
-- Un bâtiment acheté après ces réglages reçoit tout de suite sa part de départ
data.owned.mill = true
shares = Transport.shares(Config, data, "field")
assert(shares.mill > 0 and shares.coop + shares.mill + shares.barn == 100, "le moulin a sa part, total 100")
data.owned.mill = nil
assert(not Transport.setShare(Config, data, "tank", "barn", 50), "pas une source")
assert(not Transport.setShare(Config, data, "field", "barn", 0 / 0), "valeur absurde")

-- Le maïs a son propre partage dès que l'étable est là, et le lait va au stockage
data = farm()
data.owned.dairy = true
shares = Transport.shares(Config, data, "corn")
assert(shares.dairy == 70 and shares.barn == 30, "le maïs nourrit d'abord les vaches")
assert(Transport.shares(Config, data, "field").dairy == nil, "pas de blé pour les vaches")
assert(Transport.shares(Config, data, "dairy").barn == 100, "le lait va au stockage")

-- La pâtisserie prend sa part de farine, d'œufs et de lait dès qu'elle est là
data.owned.bakery, data.owned.pastry = true, true
shares = Transport.shares(Config, data, "mill")
assert(shares.bakery == 45 and shares.pastry == 25 and shares.barn == 30, "la boulangerie reste servie la première")
assert(Transport.shares(Config, data, "coop").pastry == 60 and Transport.shares(Config, data, "dairy").pastry == 60, "œufs et lait vont d'abord aux gâteaux")

-- Un voyage du champ : la caisse quitte la sortie, puis arrive
data = farm()
data.output.field = { wheat = { 100, 0, 0 } }
local sent = {}
local job = Transport.choose(Config, data, sent)
assert(job and job.from == "field" and job.item == "wheat", "du blé à porter")
local crates = Transport.load(Config, data, "p1", job, 1, sent)
assert(#crates == 1 and Caisses.count(data.output.field) == 100 - crates[1].n, "chargé à la sortie")
local carried = crates[1].n
assert(Transport.unload(Config, data, "p1") == carried and data.hauling.p1 == nil, "déposé")
local arrived = Transport.count(data, "barn", "wheat") + Caisses.count(data.input.coop or {}, "wheat")
assert(arrived == carried, "rien de perdu")

-- Les parts sont suivies sur plusieurs voyages
data = farm()
Transport.setShare(Config, data, "field", "coop", 100)
data.output.field = { wheat = { 1000, 0, 0 } }
sent = {}
job = Transport.choose(Config, data, sent)
assert(job.to == "coop", "tout au poulailler")
Transport.load(Config, data, "p1", job, 2, sent)
assert(Transport.room(Config, data, "coop", "wheat") == 0, "ce qui est en route compte")
assert(Transport.choose(Config, data, sent).to == "barn", "poulailler servi : le reste au stockage")
Transport.unload(Config, data, "p1")
assert(Transport.full(Config, data, "coop", "wheat"), "poulailler plein")

-- Tout est plein : on attend
data = farm()
data.input.coop = { wheat = { 100, 0, 0 } }
data.output.field = { wheat = { 100, 0, 0 } }
for i = 1, 12 do
	data.barn[i] = { item = "egg", rarity = 1, n = 100, cap = 100 }
end
local none, blocked = Transport.choose(Config, data, {})
assert(none == nil and blocked, "plein partout")

-- Sorties vides : le stockage ravitaille le poulailler
data = farm()
data.barn = { { item = "wheat", rarity = 2, n = 150, cap = 250 } }
sent = {}
job = Transport.choose(Config, data, sent)
assert(job.from == "barn" and job.to == "coop", "ravitaillement")
Transport.load(Config, data, "p1", job, 4, sent)
Transport.unload(Config, data, "p1")
assert(Caisses.count(data.input.coop) == 100 and Transport.count(data, "barn", "wheat") == 50, "juste la place libre")
assert((data.xp.barn or 0) == 0, "pas d'expérience à vider le stockage")

-- Une seule case libre : le porteur n'emporte qu'une caisse, même avec une grande charrette
data = farm()
data.output.field = { wheat = { 40, 40, 40 } }
for i = 1, 11 do
	data.barn[i] = { item = "wheat", rarity = 1, n = 1, cap = 100 }
end
local last = { from = "field", to = "barn", item = "wheat" }
assert(#Transport.load(Config, data, "p1", last, 4, {}) == 1, "une case, une caisse")
assert(Transport.room(Config, data, "barn", "wheat") == 0, "la dernière case est réservée")
assert(Transport.unload(Config, data, "p1") == 40, "et elle a sa place")

-- Départ en plein voyage : la charge retourne d'où elle vient
data = farm()
data.output.field = { wheat = { 100, 0, 0 } }
sent = {}
job = Transport.choose(Config, data, sent)
Transport.load(Config, data, "p1", job, 2, sent)
Transport.recover(data)
assert(Caisses.count(data.output.field) == 100 and next(data.hauling) == nil, "rendue")

-- Le joueur range et reprend ; il reprend d'abord ce qui vaut le plus
data = farm()
data.carried = { { item = "wheat", rarity = 1, n = 100, cap = 100 } }
assert(Transport.store(Config, data) == 100 and #data.carried == 0 and #data.barn == 1, "rangé")
data.barn[2] = { item = "egg", rarity = 3, n = 10, cap = 100 }
assert(Transport.take(Config, data).item == "egg", "les œufs légendaires d'abord")
assert(select(2, Transport.take(Config, data)) == "hands", "une caisse dans les bras")
data.carried = {}
table.insert(data.barn, { item = "egg", rarity = 1, n = 5, cap = 100 })
local poor = data.barn[#data.barn]
assert(Transport.take(Config, data, poor) == poor and not table.find(data.barn, poor), "la caisse choisie d'abord")
-- Une caisse entamée se complète avec celles du stockage de la même rareté, les moins remplies d'abord
data.carried = { { item = "wheat", rarity = 1, n = 20, cap = 50 } }
data.barn = { { item = "wheat", rarity = 1, n = 50, cap = 50 }, { item = "wheat", rarity = 2, n = 9, cap = 50 }, { item = "wheat", rarity = 1, n = 12, cap = 50 } }
assert(Transport.canTopUp(Config, data), "de quoi la compléter")
assert(select(2, Transport.takeAll(Config, data)) == nil and data.carried[1].n == 50, "complétée, même les mains pleines")
assert(#data.barn == 2 and data.barn[1].n == 32 and data.barn[2].n == 9, "la moins remplie s'est vidée")
assert(not Transport.canTopUp(Config, data) and select(2, Transport.takeAll(Config, data)) == "hands", "pleine : les mains sont pleines")
-- Devant les étagères : compléter ou prendre, sinon ranger
assert(Transport.offer(Config, data) == "store", "pleine : on la range")
data.carried[1].n = 20
assert(Transport.offer(Config, data) == "topup", "entamée : on la complète")
data.carried = {}
assert(Transport.offer(Config, data) == "take", "les mains vides : on prend")
data.barn = {}
assert(select(2, Transport.take(Config, data)) == "empty", "stockage vide")

-- Chacun son tour au même endroit : celui qui arriverait trop tôt patiente, sans jamais tomber sur le suivant
local here, there = { 1, 2 }, { 3, 4 }
assert(Transport.patience({}, here, 10, 1) == 0, "personne")
assert(Transport.patience({ { spot = there, from = 9, to = 12 } }, here, 10, 1) == 0, "quelqu'un, mais ailleurs")
assert(Transport.patience({ { spot = here, from = 9, to = 10 } }, here, 10, 1) == 0, "il vient de finir")
assert(Transport.patience({ { spot = here, from = 9, to = 10.5 } }, here, 10, 1) == 0.5, "il finit bientôt")
assert(Transport.patience({ { spot = here, from = 11, to = 12 }, { spot = here, from = 9, to = 10.5 } }, here, 10, 1) == 2, "après les deux")

print("Transport OK")
