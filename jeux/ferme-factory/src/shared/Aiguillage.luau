-- L'aiguillage d'une dérivation : ce qui avance sur le tronc commun, et le côté où part chaque objet. Quand les deux tapis d'après
-- tournent, c'est chacun son tour ; quand un seul tourne, tout va vers lui. Module pur, qui ne sert qu'au dessin : le serveur, lui,
-- compte les objets d'un bâtiment à l'autre (voir Convoyeurs.move).
local Convoyeurs = require("./Convoyeurs")

local Aiguillage = {}

Aiguillage.DROIT, Aiguillage.COTE = 1, 2

-- fourche : voir Convoyeurs ; gap : écart entre deux objets ; longueurs : du tapis tout entier, puis de la dérivation ; limites : où
-- le tapis d'après porte l'objet à lui seul, de chaque côté, compté depuis le départ de son tracé
export type Plan = { fourche: Convoyeurs.Fourche, gap: number, longueurs: { number }, limites: { number } }
-- n : son rang sur le tronc ; vers : DROIT ou COTE, nil tant que le bras n'a pas choisi ; cale : une fois sur le tapis d'après, sa
-- place dessus moins le chemin fait par ce tapis
export type Objet = { n: number, vers: number?, cale: number? }
-- tronc : où en était le tronc ; reste : le chemin que chaque tapis d'après a fait une fois arrêté, pour recevoir en entier l'objet
-- que le bras lui avait déjà donné
export type Etat = { objets: { Objet }, suivant: number, dernier: number, tronc: number, reste: { number } }

function Aiguillage.plan(config: any, key: string): Plan?
	local fourche = Convoyeurs.fourche(config, key)
	if not fourche then
		return nil
	end
	return {
		fourche = fourche,
		gap = config.BeltLook.gap,
		longueurs = { Convoyeurs.trace(config, fourche.on).length, Convoyeurs.trace(config, key).length },
		limites = { fourche.suite, fourche.bord + config.BeltLook.fork.clear },
	}
end

-- Le même endroit du tronc, compté depuis le départ du tracé de ce côté
local function depuis(plan: Plan, vers: number, distance: number): number
	return if vers == Aiguillage.DROIT then distance else distance - plan.fourche.depart
end

-- Chemin fait par le tapis d'après de ce côté, tel qu'on le montre. suites : ce qu'en dit le serveur, pour chacun des deux
function Aiguillage.chemin(etat: Etat, vers: number, suites: { number }): number
	return suites[vers] + etat.reste[vers]
end

-- Sur quel tracé est cet objet (DROIT : celui du tapis tout entier ; COTE : la dérivation), et à quelle distance de son départ.
-- tronc : chemin fait par le tronc
function Aiguillage.place(plan: Plan, etat: Etat, objet: Objet, tronc: number, suites: { number }): (number, number)
	local vers = objet.vers or Aiguillage.DROIT
	if objet.cale then
		return vers, Aiguillage.chemin(etat, vers, suites) + objet.cale
	end
	local distance = tronc - objet.n * plan.gap
	if vers == Aiguillage.COTE and distance < plan.fourche.depart then
		return Aiguillage.DROIT, distance
	end
	return vers, depuis(plan, vers, distance)
end

-- Les tapis tels qu'on les trouve en arrivant : déjà chargés, aussi loin que chacun a tourné
function Aiguillage.nouveau(plan: Plan, tronc: number, suites: { number }): Etat
	local etat: Etat = { objets = {}, suivant = math.floor(tronc / plan.gap) + 1, dernier = Aiguillage.COTE, tronc = tronc, reste = { 0, 0 } }
	for n = 0, etat.suivant - 1 do
		local distance = tronc - n * plan.gap
		if distance < plan.fourche.choix then
			table.insert(etat.objets, { n = n })
			continue
		end
		local other = 3 - etat.dernier
		for _, vers in { other, etat.dernier } do
			local at = depuis(plan, vers, distance)
			if at - plan.limites[vers] <= suites[vers] then
				if at <= plan.longueurs[vers] then
					table.insert(etat.objets, { n = n, vers = vers, cale = if at >= plan.limites[vers] then at - suites[vers] else nil })
				end
				etat.dernier = vers
				break
			end
		end
	end
	return etat
end

-- Le tronc et les tapis d'après ont avancé jusque-là. actifs : lesquels des deux tournent. Renvoie les objets arrivés au bout, qui
-- ne sont plus dans la liste
function Aiguillage.avance(plan: Plan, etat: Etat, tronc: number, suites: { number }, actifs: { boolean }): { Objet }
	while etat.suivant * plan.gap <= tronc do
		table.insert(etat.objets, { n = etat.suivant })
		etat.suivant += 1
	end
	local step = tronc - etat.tronc
	etat.tronc = tronc
	-- Un tapis qui s'arrête tourne encore, le temps de recevoir en entier ce que le bras lui avait déjà donné
	local attendus = { false, false }
	for _, objet in etat.objets do
		if objet.vers and not objet.cale then
			attendus[objet.vers] = true
		end
	end
	for vers, attendu in attendus do
		etat.reste[vers] += if attendu and not actifs[vers] then step else 0
	end
	local partis = {}
	for i = #etat.objets, 1, -1 do
		local objet = etat.objets[i]
		local vers = objet.vers
		if vers and objet.cale and Aiguillage.chemin(etat, vers, suites) + objet.cale > plan.longueurs[vers] then
			table.insert(partis, objet)
			table.remove(etat.objets, i)
		end
	end
	-- Du plus ancien au plus récent : le bras en traite un à la fois
	for _, objet in etat.objets do
		local distance = tronc - objet.n * plan.gap
		if not objet.vers and distance >= plan.fourche.choix then
			local other = 3 - etat.dernier
			objet.vers = if actifs[1] == actifs[2] or actifs[other] then other else etat.dernier
			etat.dernier = objet.vers :: number
		end
		local vers = objet.vers
		if vers and not objet.cale then
			local at = depuis(plan, vers, distance)
			if at >= plan.limites[vers] then
				objet.cale = at - Aiguillage.chemin(etat, vers, suites)
			end
		end
	end
	return partis
end

-- Le côté que montre le bras : celui du dernier objet qu'il a reçu
function Aiguillage.bras(etat: Etat): number
	return etat.dernier
end

return Aiguillage
