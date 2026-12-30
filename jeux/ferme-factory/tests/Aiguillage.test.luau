local Aiguillage = require("../src/shared/Aiguillage")
local Config = require("../src/shared/Config")
local Convoyeurs = require("../src/shared/Convoyeurs")

local plan = Aiguillage.plan(Config, "beltBranch") :: Aiguillage.Plan
assert(plan and Aiguillage.plan(Config, "beltFlour") == nil, "seule la dérivation a un aiguillage")
local gap, speed, fourche = plan.gap, Config.BeltLook.speed, plan.fourche
local traces = { Convoyeurs.trace(Config, fourche.on), Convoyeurs.trace(Config, "beltBranch") }

-- Fait tourner l'aiguillage image par image. actifs(t) : lesquels des deux tapis tournent. Vérifie que rien ne saute ni ne se
-- chevauche, et renvoie combien d'objets sont sortis de chaque côté
local function tourner(etat: Aiguillage.Etat, tronc: number, suites: { number }, seconds: number, actifs: (number) -> { boolean }): ({ number }, number)
	local sortis = { 0, 0 }
	local before: { [any]: { number } } = {}
	local dt = 1 / 30
	for step = 1, seconds / dt do
		local on = actifs(step * dt)
		for vers = 1, 2 do
			suites[vers] += if on[vers] then speed * dt else 0
		end
		tronc += if on[1] or on[2] then speed * dt else 0
		for _, objet in Aiguillage.avance(plan, etat, tronc, suites, on) do
			sortis[objet.vers :: number] += 1
			before[objet] = nil
		end
		local places: { Convoyeurs.Point } = {}
		for _, objet in etat.objets do
			local trace, distance = Aiguillage.place(plan, etat, objet, tronc, suites)
			local last = before[objet]
			assert(distance >= 0 and distance <= plan.longueurs[trace] + speed * dt, "sur son tapis")
			if last then
				local along = if trace == last[1] then distance else distance + fourche.depart
				assert(along - last[2] > -1e-6 and along - last[2] <= speed * dt + 1e-6, `il avance sans sauter ({last[1]} {last[2]} → {trace} {distance})`)
			end
			before[objet] = { trace, distance }
			table.insert(places, (Convoyeurs.lieu(traces[trace], distance)))
		end
		-- Un sac fait 2,3 sur 1,9 : à 3 l'un de l'autre, ils se croisent sans se toucher, même en tournant
		for i, a in places do
			for j = i + 1, #places do
				local b = places[j]
				assert((a[1] - b[1]) ^ 2 + (a[2] - b[2]) ^ 2 + (a[3] - b[3]) ^ 2 > 9, "ils ne se touchent pas")
			end
		end
	end
	return sortis, tronc
end

-- Tapis neufs : tout se remplit peu à peu, chacun son tour
local etat = Aiguillage.nouveau(plan, 0, { 0, 0 })
assert(#etat.objets == 1 and etat.objets[1].vers == nil, "un seul objet, au départ")
local suites = { 0, 0 }
local function ensemble(): { boolean }
	return { true, true }
end
local _, tronc = tourner(etat, 0, suites, 40, ensemble)
local sortis
sortis, tronc = tourner(etat, tronc, suites, 60, ensemble)
assert(math.abs(sortis[1] - sortis[2]) <= 1 and sortis[1] > 15, `la moitié de chaque côté ({sortis[1]}, {sortis[2]})`)

-- La boulangerie est pleine : ce qui y allait attend en place, tout le reste va à la pâtisserie
sortis, tronc = tourner(etat, tronc, suites, 40, function()
	return { false, true }
end)
assert(sortis[1] <= 1 and sortis[2] > 12, "tout part de côté")
assert(Aiguillage.bras(etat) == Aiguillage.COTE, "le bras reste en travers")
sortis, tronc = tourner(etat, tronc, suites, 40, function()
	return { true, false }
end)
assert(sortis[1] > 12 and sortis[2] <= 1 and Aiguillage.bras(etat) == Aiguillage.DROIT, "tout va tout droit")

-- Marche et arrêt sans cesse : rien ne se perd
sortis, tronc = tourner(etat, tronc, suites, 200, function(t)
	return { math.floor(t / 3) % 3 ~= 0, math.floor(t / 2) % 2 == 0 }
end)
assert(sortis[1] > 10 and sortis[2] > 10, "les deux avancent")

-- En arrivant dans une ferme déjà lancée, les deux sont chargés d'un bout à l'autre ; une dérivation tout juste achetée est vide
local longues = plan.longueurs
local plein = Aiguillage.nouveau(plan, longues[1] + 100, { longues[1] + 100, longues[2] + 100 })
local compte = { 0, 0 }
for _, objet in plein.objets do
	if objet.vers then
		compte[objet.vers] += 1
	end
end
assert(compte[1] >= 2 and compte[2] >= 5, `chargés tous les deux ({compte[1]}, {compte[2]})`)
local neuve = Aiguillage.nouveau(plan, longues[1] + 100, { longues[1] + 100, 0 })
for _, objet in neuve.objets do
	local trace, distance = Aiguillage.place(plan, neuve, objet, longues[1] + 100, { longues[1] + 100, 0 })
	assert(trace == Aiguillage.DROIT or distance <= fourche.bord, "rien encore sur la dérivation")
end
assert(#neuve.objets >= math.floor(longues[1] / gap) - 1, "le premier tapis garde les siens")

print("Aiguillage OK")
