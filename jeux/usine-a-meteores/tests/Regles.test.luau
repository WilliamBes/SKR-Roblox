local Regles = require("../src/shared/Regles")

assert(Regles.friendMultiplier(0, 0.1, 3) == 1, "sans ami, pas de bonus")
assert(math.abs(Regles.friendMultiplier(2, 0.1, 3) - 1.2) < 1e-9, "deux amis donnent +20 %")
assert(math.abs(Regles.friendMultiplier(10, 0.1, 3) - 1.3) < 1e-9, "plafonné au maximum d'amis")

local ok, day, count = Regles.inviteQuota(0, 0, 100, 2)
assert(ok and day == 100 and count == 1, "premier parrainage du jour")
ok, day, count = Regles.inviteQuota(100, 2, 100, 2)
assert(not ok and count == 2, "quota du jour atteint")
ok, day, count = Regles.inviteQuota(100, 2, 101, 2)
assert(ok and day == 101 and count == 1, "le compteur repart le lendemain")

local badges = {
	{ key = "Quetes", type = "quests" },
	{ key = "Rebirth", type = "rebirths", target = 1 },
	{ key = "Phenix", type = "pet", pet = "Phoenix" },
}
local earned = Regles.earnedBadges({ rebirths = 0, pets = {}, questIndex = 8 }, badges, 8)
assert(#earned == 0, "rien de mérité au début")
earned = Regles.earnedBadges({ rebirths = 2, pets = { Phoenix = 1 }, questIndex = 9 }, badges, 8)
assert(table.concat(earned, ",") == "Quetes,Rebirth,Phenix", "tous les badges mérités")

local active, left = Regles.stormPhase(0, 900, 45)
assert(not active and left == 900, "pas de tempête au démarrage")
active, left = Regles.stormPhase(900, 900, 45)
assert(active and left == 45, "la première tempête commence après un intervalle")
active, left = Regles.stormPhase(945, 900, 45)
assert(not active and left == 855, "fin de tempête, puis attente de la suivante")
active, left = Regles.stormPhase(1810, 900, 45)
assert(active and left == 35, "la tempête revient à chaque intervalle")

local order = { "A", "B", "C" }
assert(Regles.discoveredPets({ A = 2, C = 0 }, order) == 1, "seuls les familiers obtenus comptent")
assert(math.abs(Regles.indexBonus(2, 3, 0.02, 0.1) - 0.04) < 1e-9, "bonus par familier")
assert(math.abs(Regles.indexBonus(3, 3, 0.02, 0.1) - 0.16) < 1e-9, "bonus d'index complet")
local indexBadge = { { key = "Index", type = "index", pets = order } }
assert(#Regles.earnedBadges({ pets = { A = 1, B = 1 } }, indexBadge, 8) == 0, "index incomplet")
assert(#Regles.earnedBadges({ pets = { A = 1, B = 1, C = 1 } }, indexBadge, 8) == 1, "index complet")

assert(Regles.combo(0, -math.huge, 10, 4) == 1, "premier météore")
assert(Regles.combo(3, 10, 14, 4) == 4, "enchaîné dans la fenêtre")
assert(Regles.combo(3, 10, 14.1, 4) == 1, "trop tard, le combo repart")
assert(Regles.comboMultiplier(1, 0.05, 2) == 1, "pas de bonus au premier")
assert(math.abs(Regles.comboMultiplier(11, 0.05, 2) - 1.5) < 1e-9, "dix enchaînements")
assert(Regles.comboMultiplier(100, 0.05, 2) == 2, "plafonné à x2")
