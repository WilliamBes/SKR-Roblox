local Achats = require("../src/shared/Achats")
local Bienfaits = require("../src/shared/Bienfaits")
local Boutique = require("../src/shared/Boutique")
local Config = require("../src/shared/Config")
local Donnees = require("../src/shared/Donnees")
local Progression = require("../src/shared/Progression")
local Recompenses = require("../src/shared/Recompenses")

local function new()
	local data = Donnees.new(Config)
	Donnees.migrate(Config, data)
	data.sales = 1 -- passé la première récolte, qui pousse toujours vite
	return data
end
local function near(a: number, b: number): boolean
	return math.abs(a - b) < 1e-6
end

-- Réglages : tous dans l'ordre d'affichage, un effet connu chacun, et jamais les chances, l'argent ni les graines
local KNOWN = { xp = true, sales = true, production = true, staff = true, growth = true, speed = true, rain = true }
local count = 0
for kind, boost in Config.ServerBoosts do
	count += 1
	assert(table.find(Config.ServerBoostOrder, kind), "absent de l'ordre : " .. kind)
	assert(boost.seconds > 0 and boost.price > 0 and next(boost.effects), "réglage : " .. kind)
	for effect, factor in boost.effects do
		assert(KNOWN[effect] and factor > 1 and factor <= 2, "effet inconnu ou trop fort : " .. kind)
	end
	assert(Config.Products["server_" .. kind].server == kind, "produit : " .. kind)
end
assert(count == #Config.ServerBoostOrder, "ordre des boosts de serveur")

-- Deux joueurs du même serveur
local alex, sam = new(), new()
local here = { [1] = alex, [2] = sam } :: { [number]: any }
local function buyer(by: number): any
	return here[by]
end
local LONG = Config.ServerBoosts.xp.seconds

-- Rien à lancer sans achat
local server = Bienfaits.new()
assert(not Bienfaits.launch(server, alex, "xp", 1, "Alex") and next(server.running) == nil, "rien à lancer")

-- Un achat : rangé, compté, lancé, puis il s'écoule
Bienfaits.buy(Config, alex, "xp")
assert(alex.serverBoosts.xp == LONG and alex.given == 1, "achat rangé")
assert(alex.title == Config.GiverTitle and sam.title == "", "le premier met son titre en avant")
assert(Bienfaits.waiting(server, alex, "xp", 1) == LONG, "prêt à lancer")
assert(Bienfaits.launch(server, alex, "xp", 1, "Alex"), "lancé")
assert(Bienfaits.waiting(server, alex, "xp", 1) == 0, "plus rien à lancer")
assert(Bienfaits.effects(Config, server).xp == 2, "effet")
assert(not Bienfaits.tick(server, 60, buyer), "toujours en cours")
assert(alex.serverBoosts.xp == LONG - 60, "la sauvegarde suit")

-- Racheter ajoute du temps, sans remettre le titre que le joueur a retiré
alex.title = ""
Bienfaits.buy(Config, alex, "xp")
Bienfaits.launch(server, alex, "xp", 1, "Alex")
assert(#server.running.xp == 1 and server.running.xp[1].left == 2 * LONG - 60 and alex.given == 2, "temps ajouté")
assert(alex.title == "", "son choix est respecté")

-- Un autre joueur offre le même : à la suite, sans doubler l'effet
Bienfaits.buy(Config, sam, "xp")
Bienfaits.launch(server, sam, "xp", 2, "Sam")
assert(Bienfaits.effects(Config, server).xp == 2, "même effet")
local list = Bienfaits.list(Config, server)
assert(#list == 1 and list[1].kind == "xp" and list[1].left == 3 * LONG - 60, "temps total")
assert(table.concat(list[1].names, ",") == "Alex,Sam", "ceux qui offrent")

-- Le temps de l'un s'épuise avant d'entamer celui de l'autre, même à cheval sur les deux
Bienfaits.tick(server, 2 * LONG - 70, buyer)
assert(alex.serverBoosts.xp == 10 and sam.serverBoosts.xp == LONG, "chacun son tour")
Bienfaits.tick(server, 30, buyer)
assert(alex.serverBoosts.xp == nil and near(sam.serverBoosts.xp, LONG - 20) and #server.running.xp == 1, "part suivante")

-- L'acheteur part : le serveur continue d'en profiter, et lui garde ce qui lui restait, à relancer ailleurs
here[2] = nil
Bienfaits.tick(server, 100, buyer)
assert(near(sam.serverBoosts.xp, LONG - 20) and near(server.running.xp[1].left, LONG - 120), "rien de perdu au départ")
assert(near(Bienfaits.waiting(Bienfaits.new(), sam, "xp", 2), LONG - 20), "temps retrouvé sur un autre serveur")
-- Il revient sur ce serveur-ci : ce que les autres ont utilisé est décompté, et sa part y court toujours
here[2] = sam
Bienfaits.back(server, sam, 2)
assert(near(sam.serverBoosts.xp, LONG - 120) and Bienfaits.waiting(server, sam, "xp", 2) == 0, "revenu ici")
Bienfaits.back(server, sam, 2)
assert(near(sam.serverBoosts.xp, LONG - 120), "décompté une seule fois")
-- Reparti jusqu'à la fin : ici, il ne lui reste rien
here[2] = nil
assert(Bienfaits.tick(server, LONG, buyer) and next(server.running) == nil, "fini")
here[2] = sam
Bienfaits.back(server, sam, 2)
assert(sam.serverBoosts.xp == nil, "tout a servi ici")
assert(next(Bienfaits.effects(Config, server)) == nil and #Bienfaits.list(Config, server) == 0, "plus d'effet")

-- Du temps payé ailleurs entre-temps ne se perd pas quand la part d'ici finit
Bienfaits.buy(Config, sam, "xp")
Bienfaits.launch(server, sam, "xp", 2, "Sam")
sam.serverBoosts.xp += 500
assert(Bienfaits.tick(server, LONG + 5, buyer) and near(Bienfaits.waiting(server, sam, "xp", 2), 500), "le reste se relance")

-- Deux boosts sur le même effet s'ajoutent, sans se multiplier
for _, kind in { "party", "sales" } do
	Bienfaits.buy(Config, alex, kind)
	Bienfaits.launch(server, alex, kind, 1, "Alex")
end
local effects = Bienfaits.effects(Config, server)
assert(effects.sales == 3 and effects.xp == 2 and effects.production == 2, "cumul ajouté")

-- Tout le serveur en profite, l'acheteur comme les autres, et cela se combine avec leurs propres bonus
local guest, plain = new(), new()
Recompenses.share(guest, effects)
assert(Progression.saleFactor(Config, guest) == 3 * Progression.saleFactor(Config, plain), "ventes")
assert(near(Progression.growSeconds(Config, guest), Progression.growSeconds(Config, plain) / 2), "pousse")
assert(near(Progression.pace(Config, guest, "coop"), 2 * Progression.pace(Config, plain, "coop")), "bâtiments")
Progression.addXp(Config, guest, "field", 10)
Progression.addXp(Config, plain, "field", 10)
assert(near(guest.xp.field, 2 * plain.xp.field) and plain.xp.field > 0, "XP")
Recompenses.boost(guest, "xp", 60)
assert(Recompenses.factor(Config, guest, "xp") == 2 * Config.Boosts.xp.factor, "avec le boost du joueur")
Achats.setPasses(guest, { sales = true })
assert(Progression.saleFactor(Config, guest) == 3 * Config.Passes.sales.factor, "avec le bonus permanent")
local factors = { wheat = 1, egg = 1, flour = 1, brioche = 1 }
for _, farm in { guest, plain } do
	farm.carried = { { item = "wheat", rarity = 1, n = 10, cap = 10 } }
end
assert(near(Boutique.sell(Config, guest, factors), 6 * Boutique.sell(Config, plain, factors)), "vente au comptoir")
assert(guest.server == nil and guest.serverBoosts.sales == nil, "rien dans la sauvegarde des autres")
Recompenses.share(guest, {})
assert(Recompenses.factor(Config, guest, "sales") == 1, "fini pour tous")

-- Pousse éclair, équipe rapide, vent en poupe
Recompenses.share(plain, { growth = 2, staff = 1.5, speed = 1.25 })
local bare = new()
assert(near(Progression.growSeconds(Config, plain), Progression.growSeconds(Config, bare) / 2), "pousse éclair")
assert(near(Progression.staffSpeed(Config, plain, "field", "worker"), 1.5 * Progression.staffSpeed(Config, bare, "field", "worker")), "équipe")
assert(near(Progression.walkSpeed(Config, plain), 1.25 * Progression.walkSpeed(Config, bare)), "marche")
assert(near(Progression.rideBoost(Config, plain), 1.25), "véhicules")
-- L'écran du joueur lit le même effet dans son état
assert(Recompenses.factor(Config, { server = { sales = 2 } }, "sales") == 2, "état du joueur")

-- Recommencer à zéro garde le temps payé et le compte
local fresh = Donnees.restart(Config, alex)
assert(fresh.serverBoosts == alex.serverBoosts and fresh.given == alex.given, "gardé en recommençant")

print("Bienfaits OK")
