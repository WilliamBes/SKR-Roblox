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

local seen = {}
for date = 20000, 20060 do
	local picked = Regles.dailyPick(date, 6, 3)
	assert(#picked == 3, "trois quêtes par jour")
	assert(picked[1] ~= picked[2] and picked[1] ~= picked[3] and picked[2] ~= picked[3], "quêtes différentes")
	assert(table.concat(Regles.dailyPick(date, 6, 3), ",") == table.concat(picked, ","), "tirage stable dans la journée")
	for _, index in picked do
		assert(index >= 1 and index <= 6, "numéro dans la liste")
		seen[index] = true
	end
end
for index = 1, 6 do
	assert(seen[index], "chaque quête sort au moins une fois")
end

assert(Regles.giantHealth(0, 40, 1.75) == 40, "au moins un joueur")
assert(Regles.giantHealth(1, 40, 1.75) == 40, "un joueur : hitsPerPlayer coups")
assert(Regles.giantHealth(2, 40, 1.75) == 70, "deux joueurs : 1,75 fois la vie")
assert(Regles.giantHealth(8, 40, 1.75) == 214, "trois doublements : 1,75 puissance 3")
assert(Regles.giantHealth(3, 40, 2) == 120, "avec un facteur 2, la vie est proportionnelle aux joueurs")
assert(Regles.giantHealth(10, 40, 1.75) < 400 and Regles.giantHealth(10, 40, 1.75) > Regles.giantHealth(9, 40, 1.75), "croît avec les joueurs, moins vite que proportionnellement")
assert(Regles.giantShare(0, 20) == 0, "rien sans coup")
assert(Regles.giantShare(10, 20) == 0.5, "la moitié des coups, la moitié de la récompense")
assert(Regles.giantShare(50, 20) == 1, "récompense plafonnée")

local specialOrder = { "A", "B", "C" }
local specialWeights = { A = 1, B = 2, C = 1 }
assert(Regles.pickWeighted(specialOrder, specialWeights, 0) == "A", "tirage au plus bas : le premier")
assert(Regles.pickWeighted(specialOrder, specialWeights, 0.3) == "B", "le poids double la part de B")
assert(Regles.pickWeighted(specialOrder, specialWeights, 0.99) == "C", "tirage au plus haut : le dernier")
assert(Regles.specialDelay(10, 30, 0) == 10 and Regles.specialDelay(10, 30, 1) == 30, "délai entre min et max")
assert(Regles.specialDelay(10, 30, 0.5) == 20, "délai au milieu")
assert(Regles.shootingDuration(72, 30, 6) == 11, "6 s sur l'usine plus le trajet hors de l'usine, à vitesse constante")
assert(Regles.shootingDuration(72, 0, 6) == 6, "sans marge, la durée est le temps de traversée")

local team = Regles.cleanTeam({ "Comet", "Comet", "Nova" }, { Comet = 1, Nova = 2 }, 3)
assert(table.concat(team, ",") == "Comet,Nova", "pas plus de copies que possédé")
assert(#Regles.cleanTeam({ "Nova", "Nova", "Nova", "Nova" }, { Nova = 9 }, 3) == 3, "pas plus que les places")
assert(#Regles.cleanTeam({ "Inconnu" }, { Nova = 1 }, 3) == 0, "familier non possédé ignoré")

assert(Regles.hasPet({ GoldenA = 1 }, "A"), "la version dorée compte comme découverte")
assert(Regles.discoveredPets({ GoldenA = 1, B = 1 }, order) == 2, "index avec un familier fusionné")

local bag: { [string]: number } = { A = 4 }
assert(Regles.fuse(bag, "A", "GoldenA", 3) and bag.A == 1 and bag.GoldenA == 1, "fusion de trois exemplaires")
assert(not Regles.fuse(bag, "A", "GoldenA", 3) and bag.A == 1 and bag.GoldenA == 1, "pas assez d'exemplaires")
bag = { A = 3 }
Regles.fuse(bag, "A", "GoldenA", 3)
assert(bag.A == nil, "plus aucun original")

assert(Regles.offlineMinutes(0, 100000, 10, 8, 1.25) == 0, "première visite")
assert(Regles.offlineMinutes(1000, 1000 + 599, 10, 8, 1.25) == 0, "absence trop courte")
assert(Regles.offlineMinutes(1000, 1000 + 3600, 10, 8, 1.25) == 1.25, "une heure d'absence")
assert(Regles.offlineMinutes(1000, 1000 + 3600 * 24, 10, 8, 1.25) == 10, "plafonné à huit heures")

local after = Regles.teamAfterFusion({ "A", "A", "A" }, { GoldenA = 1, B = 5 }, "GoldenA", 3)
assert(table.concat(after, ",") == "GoldenA", "le doré remplace les exemplaires consommés")
after = Regles.teamAfterFusion({ "B", "B", "B" }, { GoldenA = 1, B = 5 }, "GoldenA", 3)
assert(table.concat(after, ",") == "B,B,B", "équipe pleine et intacte : inchangée")

local tiers = {
	{ key = "C", chance = 0.8, rebirths = 0 },
	{ key = "R", chance = 0.15, rebirths = 0 },
	{ key = "M", chance = 0.05, rebirths = 8 },
}
assert(Regles.rollRarity(tiers, 0.01, 1, 8).key == "M", "la plus rare sort en premier")
assert(Regles.rollRarity(tiers, 0.01, 1, 7).key == "R", "rareté verrouillée ignorée")
assert(Regles.rollRarity(tiers, 0.5, 1, 8).key == "C", "le reste va à la commune")
assert(Regles.rollRarity(tiers, 0.3, 2, 8).key == "R", "la chance élargit les tranches rares")

local function near(a: number, b: number): boolean
	return math.abs(a - b) < 1e-9
end
local odds = Regles.rarityOdds(tiers, 1, 8)
assert(near(odds[1], 0.8) and near(odds[2], 0.15) and near(odds[3], 0.05), "chances de base")
odds = Regles.rarityOdds(tiers, 1, 7)
assert(near(odds[1], 0.85) and odds[3] == 0, "la part d'une rareté verrouillée revient à la commune")
odds = Regles.rarityOdds(tiers, 10, 8)
assert(near(odds[3], 0.5) and near(odds[2], 0.5) and near(odds[1], 0), "le total ne dépasse jamais 100 %")

-- Les chances affichées sont bien celles du tirage
odds = Regles.rarityOdds(tiers, 3, 8)
local drawn: { [string]: number } = { C = 0, R = 0, M = 0 }
for i = 0, 999 do
	local key = Regles.rollRarity(tiers, (i + 0.5) / 1000, 3, 8).key
	drawn[key] += 1
end
for i, tier in tiers do
	assert(near(drawn[tier.key] / 1000, odds[i]), "chance affichée différente du tirage : " .. tier.key)
end

assert(Regles.meteorLuck(false, false, 3, 2) == 1, "aucun bonus")
assert(Regles.meteorLuck(true, false, 3, 2) == 3, "pass seul")
assert(Regles.meteorLuck(true, true, 3, 2) == 6, "pass et tempête se cumulent")

assert(Regles.percent(0.853) == "85.3%", "une décimale")
assert(Regles.percent(0.002) == "0.2%", "petite chance")
assert(Regles.percent(1 - 0.441) == "55.9%", "les restes de calcul sont arrondis")
assert(Regles.percent(0) == "0%", "rareté verrouillée")

-- Reçus Robux : donner une seule fois, confirmer seulement quand c'est sauvegardé
local purchases: { [string]: number } = {}
local given, saveWorks = 0, false
local function give()
	given += 1
	return true
end
local function save()
	return saveWorks
end
assert(not Regles.processReceipt(purchases, "a", 10, give, save), "sauvegarde en échec : pas de confirmation")
assert(given == 1 and purchases.a == 10, "achat donné et noté")
assert(not Regles.processReceipt(purchases, "a", 20, give, save), "toujours pas sauvegardé")
saveWorks = true
assert(Regles.processReceipt(purchases, "a", 30, give, save), "confirmé une fois sauvegardé")
assert(given == 1 and purchases.a == 10, "jamais donné deux fois")
assert(
	not Regles.processReceipt(purchases, "b", 40, function()
		return false
	end, save),
	"rien de donné : pas de confirmation"
)
assert(purchases.b == nil, "un achat non donné reste à donner")

-- Série quotidienne : (dernier jour, aujourd'hui, série, grâce, max, graceMax, graceEvery)
local streak, grace, saved = Regles.nextDailyStreak(0, 100, 0, 1, 30, 1, 7)
assert(streak == 1 and grace == 1 and not saved, "première récompense")
streak, grace, saved = Regles.nextDailyStreak(100, 101, 3, 1, 30, 1, 7)
assert(streak == 4 and grace == 1 and not saved, "jour suivant : la série continue")
streak, grace, saved = Regles.nextDailyStreak(100, 102, 3, 1, 30, 1, 7)
assert(streak == 4 and grace == 0 and saved, "un jour manqué : le jour de grâce sauve la série")
streak, grace, saved = Regles.nextDailyStreak(100, 102, 3, 0, 30, 1, 7)
assert(streak == 1 and grace == 1 and not saved, "sans jour de grâce, la série repart à 1")
streak, grace, saved = Regles.nextDailyStreak(100, 101, 0, 1, 30, 1, 7)
assert(streak == 1 and grace == 1 and not saved, "jour 2 d'un nouveau joueur : première récompense, série à 1")
streak, grace, saved = Regles.nextDailyStreak(100, 102, 0, 1, 30, 1, 7)
assert(streak == 1 and grace == 1 and not saved, "série à 0 : pas de jour de grâce à consommer")
streak, grace, saved = Regles.nextDailyStreak(100, 103, 9, 1, 30, 1, 7)
assert(streak == 1 and grace == 1 and not saved, "deux jours manqués : la série repart à 1")
streak, grace, saved = Regles.nextDailyStreak(100, 102, 6, 1, 30, 1, 7)
assert(streak == 7 and grace == 1 and saved, "le jour 7 redonne le jour de grâce qui vient de servir")
streak, grace, saved = Regles.nextDailyStreak(100, 101, 6, 0, 30, 1, 7)
assert(streak == 7 and grace == 1 and not saved, "le jour 7 redonne un jour de grâce")
streak, grace, saved = Regles.nextDailyStreak(100, 101, 13, 1, 30, 1, 7)
assert(streak == 14 and grace == 1, "jamais plus de graceMax jours de grâce")
streak, grace, saved = Regles.nextDailyStreak(100, 101, 30, 0, 30, 1, 7)
assert(streak == 1 and grace == 0, "après le jour 30, le calendrier recommence sans gain de grâce")

local milestones = { [7] = true, [14] = true, [30] = true }
assert(Regles.nextMilestone(0, milestones, 30) == 7, "premier jour clé")
assert(Regles.nextMilestone(7, milestones, 30) == 14, "le jour clé du jour est déjà passé")
assert(Regles.nextMilestone(14, milestones, 30) == 30, "dernier jour clé")
assert(Regles.nextMilestone(30, milestones, 30) == nil, "plus de jour clé après le dernier")

-- Rappels : le plus proche des deux, rien pour un joueur qui n'a encore rien gagné
local rappelJour = 20000
local rappelMaintenant = rappelJour * 86400 + 3600 -- 01:00 UTC
local rappel, rappelHeure =
	Regles.pickNotification({ totalEarned = 0, lastDaily = 0, dailyStreak = 0 }, rappelMaintenant, 1000, 28800, 3, 3600)
assert(rappel == nil, "pas de rappel pour un joueur qui n'a rien gagné")
rappel, rappelHeure =
	Regles.pickNotification({ totalEarned = 5000, lastDaily = 0, dailyStreak = 0 }, rappelMaintenant, 1000, 28800, 3, 3600)
assert(rappel == "offline" and rappelHeure == rappelMaintenant + 28800, "revenus hors ligne au maximum")
rappel = Regles.pickNotification({ totalEarned = 5000, lastDaily = rappelJour, dailyStreak = 2 }, rappelMaintenant, 1000, 28800, 3, 3600)
assert(rappel == "offline", "série trop courte : pas de rappel de série")
rappel = Regles.pickNotification({ totalEarned = 5000, lastDaily = rappelJour, dailyStreak = 5 }, rappelMaintenant, 1000, 28800, 3, 3600)
assert(rappel == "offline", "départ à 01:00 : les revenus hors ligne (09:00) passent avant 01:00 le lendemain")
rappel, rappelHeure =
	Regles.pickNotification({ totalEarned = 5000, lastDaily = rappelJour, dailyStreak = 5 }, rappelJour * 86400 + 80000, 1000, 28800, 3, 3600)
assert(rappel == "streak" and rappelHeure == (rappelJour + 1) * 86400 + 3600, "départ tard le soir : la récompense du lendemain passe avant")
rappel = Regles.pickNotification({ totalEarned = 5000, lastDaily = rappelJour - 1, dailyStreak = 5 }, rappelMaintenant, 1000, 28800, 3, 3600)
assert(rappel == "offline", "récompense du jour pas encore prise : pas de rappel de série")

-- Expéditions : places selon les rebirths, familiers libres
local places = { 0, 2, 5, 9, 14 }
assert(Regles.expeditionSlots(0, places) == 1, "une place dès le départ")
assert(Regles.expeditionSlots(2, places) == 2, "deuxième place à 2 rebirths")
assert(Regles.expeditionSlots(8, places) == 3, "troisième place, pas encore la quatrième")
assert(Regles.expeditionSlots(14, places) == 5, "cinq places au maximum")
assert(Regles.expeditionSlots(99, places) == 5, "jamais plus de cinq places")
local libres = Regles.availablePets({ Comet = 2, Nova = 1 }, { { pet = "Comet" }, { pet = "Nova" } })
assert(libres.Comet == 1 and libres.Nova == 0, "chaque expédition retire un exemplaire")
libres = Regles.availablePets({ Comet = 1 }, nil)
assert(libres.Comet == 1, "sans expédition, tout est libre")
local original = { Comet = 1 }
Regles.availablePets(original, { { pet = "Comet" } })
assert(original.Comet == 1, "les familiers possédés ne sont pas modifiés")

-- Rappel d'expédition : le retour le plus proche, prioritaire sur les revenus hors ligne à égalité ou avant
local voyage = { totalEarned = 5000, lastDaily = 0, dailyStreak = 0, expeditions = { { endsAt = rappelMaintenant + 900 }, { endsAt = rappelMaintenant + 7200 } } }
rappel, rappelHeure = Regles.pickNotification(voyage, rappelMaintenant, 1000, 28800, 3, 3600, true)
assert(rappel == "expedition" and rappelHeure == rappelMaintenant + 900, "retour d'expédition le plus proche")
rappel = Regles.pickNotification(voyage, rappelMaintenant, 1000, 28800, 3, 3600, false)
assert(rappel == "offline", "rappel d'expédition désactivé : retour au rappel hors ligne")
voyage.expeditions = { { endsAt = rappelMaintenant + 28800 } }
rappel = Regles.pickNotification(voyage, rappelMaintenant, 1000, 28800, 3, 3600, true)
assert(rappel == "expedition", "à égalité avec le hors ligne, l'expédition passe devant")
voyage.expeditions = { { endsAt = rappelMaintenant + 40000 } }
rappel = Regles.pickNotification(voyage, rappelMaintenant, 1000, 28800, 3, 3600, true)
assert(rappel == "offline", "expédition plus tardive que le hors ligne : hors ligne d'abord")
voyage.expeditions = { { endsAt = rappelMaintenant - 10 } }
rappel = Regles.pickNotification(voyage, rappelMaintenant, 1000, 28800, 3, 3600, true)
assert(rappel == "offline", "expédition déjà terminée : pas de rappel d'expédition")
voyage.totalEarned = 0
voyage.expeditions = { { endsAt = rappelMaintenant + 900 } }
rappel = Regles.pickNotification(voyage, rappelMaintenant, 1000, 28800, 3, 3600, true)
assert(rappel == "expedition", "l'expédition seule suffit, même sans revenu hors ligne")

-- Pluie de météores : (nombre, légendaires, x légendaire, x moyen, valeur d'un météore, minutes de revenu, revenu par seconde)
-- Valeur naturelle : 10 × (3 × 40 + 27 × 2) = 1 740 ; objectif : 25 min × 60 × 10 = 15 000
local pluieFacteur, pluieTotal = Regles.shower(30, 3, 40, 2, 10, 25, 10)
assert(math.abs(pluieFacteur - 15000 / 1740) < 1e-9 and math.abs(pluieTotal - 15000) < 1e-6, "la pluie vaut le nombre de minutes de revenu demandé")
pluieFacteur, pluieTotal = Regles.shower(30, 3, 40, 2, 10, 25, 0.1)
assert(pluieFacteur == 1 and pluieTotal == 1740, "revenu faible : la pluie garde sa valeur normale, jamais moins")
pluieFacteur, pluieTotal = Regles.shower(30, 3, 40, 2, 0, 25, 10)
assert(pluieFacteur == 1 and pluieTotal == 0, "valeur nulle : pas de division par zéro")
