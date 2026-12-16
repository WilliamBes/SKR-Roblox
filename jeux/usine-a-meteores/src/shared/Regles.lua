-- Règles de calcul pures, sans API Roblox, testées hors Studio (voir tests/).
-- Les nombres viennent toujours de l'appelant, qui les lit dans Config.
local Regles = {}

-- Multiplicateur de gains selon le nombre d'amis présents sur le serveur
function Regles.friendMultiplier(count: number, bonusPerFriend: number, maxFriends: number): number
	return 1 + math.clamp(count, 0, maxFriends) * bonusPerFriend
end

-- Compteur de parrainages du jour. Renvoie : récompense permise, jour à retenir, nouveau compteur.
function Regles.inviteQuota(day: number, count: number, today: number, maxPerDay: number): (boolean, number, number)
	if day ~= today then
		count = 0
	end
	if count >= maxPerDay then
		return false, today, count
	end
	return true, today, count + 1
end

-- Un familier est découvert s'il est possédé, ou sa version dorée (la fusion consomme les originaux)
function Regles.hasPet(pets: { [string]: number }, key: string): boolean
	return (pets[key] or 0) > 0 or (pets["Golden" .. key] or 0) > 0
end

-- Nombre de familiers différents découverts
function Regles.discoveredPets(pets: { [string]: number }, order: { string }): number
	local found = 0
	for _, key in order do
		if Regles.hasPet(pets, key) then
			found += 1
		end
	end
	return found
end

-- Bonus de gains de l'index, à ajouter à 1
function Regles.indexBonus(found: number, total: number, bonusPerPet: number, completeBonus: number): number
	return found * bonusPerPet + (if found >= total then completeBonus else 0)
end

-- Clés des badges que le joueur mérite d'après sa sauvegarde (rattrape aussi les anciens joueurs)
function Regles.earnedBadges(data, badges, questCount: number): { string }
	local earned = {}
	for _, badge in badges do
		local ok = false
		if badge.type == "rebirths" then
			ok = data.rebirths >= badge.target
		elseif badge.type == "pet" then
			ok = Regles.hasPet(data.pets, badge.pet)
		elseif badge.type == "quests" then
			ok = data.questIndex > questCount
		elseif badge.type == "index" then
			ok = Regles.discoveredPets(data.pets, badge.pets) >= #badge.pets
		end
		if ok then
			table.insert(earned, badge.key)
		end
	end
	return earned
end

-- Cycle des tempêtes, en secondes depuis le démarrage du serveur. La première arrive après un intervalle.
-- Renvoie : tempête en cours, secondes avant sa fin (en cours) ou avant la suivante (sinon).
function Regles.stormPhase(elapsed: number, interval: number, duration: number): (boolean, number)
	local position = elapsed % interval
	if elapsed >= interval and position < duration then
		return true, duration - position
	end
	return false, interval - position
end

-- Combo : nombre de météores enchaînés après ce ramassage. Repart à 1 si le précédent est trop ancien.
function Regles.combo(count: number, last: number, now: number, window: number): number
	return if now - last <= window then count + 1 else 1
end

-- Multiplicateur du combo : 1 au premier météore, plafonné à max
function Regles.comboMultiplier(count: number, step: number, max: number): number
	return math.min(max, 1 + math.max(0, count - 1) * step)
end

-- Série quotidienne. lastDay et today : numéros de jour. Renvoie la nouvelle série, les jours de grâce restants
-- et true si un jour de grâce a sauvé la série (un seul jour manqué). Après maxStreak, le calendrier recommence à 1.
-- Une série cassée repart à 1 avec graceMax jours de grâce. graceEvery jours de série en redonnent un (jusqu'à graceMax).
function Regles.nextDailyStreak(lastDay: number, today: number, streak: number, grace: number, maxStreak: number, graceMax: number, graceEvery: number): (number, number, boolean)
	local gap = today - lastDay
	local newStreak, newGrace, saved = 1, graceMax, false
	if lastDay > 0 and gap == 1 then
		newStreak, newGrace = streak + 1, grace
	elseif lastDay > 0 and gap == 2 and grace > 0 and streak > 0 then
		newStreak, newGrace, saved = streak + 1, grace - 1, true
	end
	if newStreak > maxStreak then
		newStreak = 1
	elseif newStreak > 1 and newStreak % graceEvery == 0 then
		newGrace = math.min(newGrace + 1, graceMax)
	end
	return newStreak, newGrace, saved
end

-- Prochain jour clé strictement après streak (nil s'il n'en reste pas dans le calendrier)
function Regles.nextMilestone(streak: number, milestones: { [number]: any }, maxStreak: number): number?
	for day = streak + 1, maxStreak do
		if milestones[day] then
			return day
		end
	end
	return nil
end

-- Quêtes du jour : count numéros différents entre 1 et poolSize, toujours les mêmes pour un jour donné
function Regles.dailyPick(day: number, poolSize: number, count: number): { number }
	local indices = {}
	for i = 1, poolSize do
		indices[i] = i
	end
	-- Mélange avec un générateur simple (Park-Miller), identique sur tous les serveurs
	local seed = day % 2147483646 + 1
	for _ = 1, 3 do
		seed = seed * 48271 % 2147483647
	end
	local picked = {}
	for i = 1, math.min(count, poolSize) do
		seed = seed * 48271 % 2147483647
		local j = i + seed % (poolSize - i + 1)
		indices[i], indices[j] = indices[j], indices[i]
		picked[i] = indices[i]
	end
	return picked
end

-- Points de vie du météore géant : hitsPerPlayer coups pour un joueur, puis la vie est multipliée par
-- healthPerDoubling à chaque doublement du nombre de joueurs (2 = proportionnel aux joueurs, moins = moins que ça)
function Regles.giantHealth(players: number, hitsPerPlayer: number, healthPerDoubling: number): number
	return math.floor(hitsPerPlayer * math.max(1, players) ^ math.log(healthPerDoubling, 2) + 0.5)
end

-- Part de la récompense du météore géant, de 0 à 1 : complète à partir de fullHits coups
function Regles.giantShare(hits: number, fullHits: number): number
	return math.clamp(hits / fullHits, 0, 1)
end

-- Tire une clé de order selon ses poids (weights) : roll va de 0 (inclus) à 1 (exclu)
function Regles.pickWeighted(order: { string }, weights: { [string]: number }, roll: number): string
	local total = 0
	for _, key in order do
		total += weights[key]
	end
	local target = roll * total
	for _, key in order do
		target -= weights[key]
		if target < 0 then
			return key
		end
	end
	return order[#order]
end

-- Délai avant le prochain météore spécial : roll (0 à 1) place le délai entre min et max secondes
function Regles.specialDelay(min: number, max: number, roll: number): number
	return min + (max - min) * math.clamp(roll, 0, 1)
end

-- Durée totale du trajet d'un météore filant : il met crossSeconds à franchir l'usine (plotSize studs) et part et
-- finit margin studs hors de l'usine de chaque côté, à la même vitesse
function Regles.shootingDuration(plotSize: number, margin: number, crossSeconds: number): number
	return (plotSize + 2 * margin) / (plotSize / crossSeconds)
end

-- Équipe choisie à la main : ne garde que les familiers possédés, sans dépasser leur nombre ni les places
function Regles.cleanTeam(team: { string }, pets: { [string]: number }, slots: number): { string }
	local used: { [string]: number } = {}
	local clean = {}
	for _, key in team do
		if #clean >= slots then
			break
		end
		local count = (used[key] or 0) + 1
		if count <= (pets[key] or 0) then
			used[key] = count
			table.insert(clean, key)
		end
	end
	return clean
end

-- Fusion : retire count exemplaires de key et ajoute un golden. Renvoie false (sans rien changer) s'il en manque.
function Regles.fuse(pets: { [string]: number }, key: string, golden: string, count: number): boolean
	local owned = pets[key] or 0
	if owned < count then
		return false
	end
	pets[key] = if owned > count then owned - count else nil
	pets[golden] = (pets[golden] or 0) + 1
	return true
end

-- Gains hors ligne : minutes de revenu à verser (0 si l'absence est trop courte ou la dernière visite inconnue)
function Regles.offlineMinutes(lastSeen: number, now: number, minMinutes: number, maxHours: number, perHour: number): number
	local away = now - lastSeen
	if lastSeen <= 0 or away < minMinutes * 60 then
		return 0
	end
	return math.min(away, maxHours * 3600) / 3600 * perHour
end

-- Expéditions : nombre de places débloquées selon les rebirths (thresholds : rebirths requis, place par place)
function Regles.expeditionSlots(rebirths: number, thresholds: { number }): number
	local count = 0
	for _, needed in thresholds do
		if rebirths >= needed then
			count += 1
		end
	end
	return count
end

-- Familiers libres : ceux possédés moins ceux partis en expédition (une entrée par familier parti)
function Regles.availablePets(pets: { [string]: number }, trips: { { pet: string } }?): { [string]: number }
	local free = table.clone(pets)
	for _, trip in ipairs(trips or {}) do
		free[trip.pet] = math.max(0, (free[trip.pet] or 0) - 1)
	end
	return free
end

-- Rappel à programmer quand le joueur quitte : « expedition » (un familier rentre), « offline » (revenus hors ligne au maximum) ou « streak »
-- (récompense du lendemain prête, pour une série déjà commencée). Un seul rappel, le plus proche.
-- Renvoie le type et l'heure d'envoi (os.time), ou nil si rien ne s'applique.
function Regles.pickNotification(
	data: { totalEarned: number, lastDaily: number, dailyStreak: number, expeditions: { { endsAt: number } }? },
	now: number,
	minEarned: number,
	offlineSeconds: number,
	streakMin: number,
	streakOffsetSeconds: number,
	expeditionsOn: boolean?
): (string?, number)
	local kind, due = nil, 0
	if data.totalEarned >= minEarned then
		kind, due = "offline", now + offlineSeconds
	end
	local day = now // 86400
	if data.lastDaily == day and data.dailyStreak >= streakMin then
		local streakDue = (day + 1) * 86400 + streakOffsetSeconds
		if kind == nil or streakDue < due then
			kind, due = "streak", streakDue
		end
	end
	-- Expédition en cours : rappel à son retour (le plus proche), prioritaire à égalité
	if expeditionsOn then
		local soonest = nil
		for _, trip in ipairs(data.expeditions or {}) do
			if trip.endsAt > now and (soonest == nil or trip.endsAt < soonest) then
				soonest = trip.endsAt
			end
		end
		if soonest and (kind == nil or soonest <= due) then
			kind, due = "expedition", soonest
		end
	end
	return kind, due
end

-- Équipe choisie à la main après une fusion : retire les exemplaires consommés, puis ajoute le doré s'il reste une place
function Regles.teamAfterFusion(team: { string }, petsAfter: { [string]: number }, golden: string, slots: number): { string }
	local clean = Regles.cleanTeam(team, petsAfter, slots)
	if #clean < slots then
		table.insert(clean, golden)
		clean = Regles.cleanTeam(clean, petsAfter, slots)
	end
	return clean
end

-- Tirage d'une rareté : roll entre 0 et 1, des plus rares aux plus communes, en ignorant les verrouillées.
-- rarities est rangée de la plus commune (qui prend tout le reste) à la plus rare.
function Regles.rollRarity<T>(rarities: { T }, roll: number, luck: number, rebirths: number): T
	for i = #rarities, 2, -1 do
		local rarity = rarities[i] :: any
		if rebirths >= rarity.rebirths then
			local chance = rarity.chance * luck
			if roll < chance then
				return rarities[i]
			end
			roll -= chance
		end
	end
	return rarities[1]
end

-- Chances réelles de chaque rareté (même ordre que rarities, total 1), avec les mêmes règles que rollRarity.
-- Elles sont affichées au joueur avant l'achat (règle Roblox sur les tirages aléatoires payants).
function Regles.rarityOdds<T>(rarities: { T }, luck: number, rebirths: number): { number }
	local odds = table.create(#rarities, 0)
	local rest = 1
	for i = #rarities, 2, -1 do
		local rarity = rarities[i] :: any
		if rebirths >= rarity.rebirths then
			odds[i] = math.min(rarity.chance * luck, rest)
			rest -= odds[i]
		end
	end
	odds[1] = rest
	return odds
end

-- Chance des météores rares : le pass « Météores chanceux » et la tempête se multiplient
function Regles.meteorLuck(lucky: boolean, storm: boolean, passLuck: number, stormLuck: number): number
	return (if lucky then passLuck else 1) * (if storm then stormLuck else 1)
end

-- Reçu d'un developer product. purchases note les reçus déjà donnés (id -> heure).
-- give donne l'achat et renvoie false s'il n'a rien pu donner ; save renvoie false si la sauvegarde a échoué.
-- Renvoie true seulement quand l'achat est donné ET sauvegardé : sinon Roblox redemandera, sans second don.
function Regles.processReceipt(
	purchases: { [string]: number },
	id: string,
	time: number,
	give: () -> boolean,
	save: () -> boolean
): boolean
	if purchases[id] == nil then
		if not give() then
			return false
		end
		purchases[id] = time
	end
	return save()
end

-- Pluie de météores : facteur de valeur des météores pour que la pluie vaille incomeMinutes minutes de revenu
-- (jamais moins que leur valeur normale, donc au moins 1), et valeur de base totale de la pluie (avant les
-- multiplicateurs de gains). Sans cela, la pluie rapportait de moins en moins face au revenu qui grandit.
-- natural = valeur des météores sans ce facteur : les légendaires garantis, puis les autres à la valeur moyenne.
function Regles.shower(count: number, legendaries: number, legendaryMultiplier: number, averageMultiplier: number, meteorValue: number, incomeMinutes: number, incomePerSecond: number): (number, number)
	local natural = meteorValue * (legendaries * legendaryMultiplier + (count - legendaries) * averageMultiplier)
	if natural <= 0 then
		return 1, 0
	end
	local scale = math.max(1, incomeMinutes * 60 * incomePerSecond / natural)
	return scale, natural * scale
end

-- Probabilité entre 0 et 1 écrite en pourcentage, à 4 décimales au plus
function Regles.percent(value: number): string
	return string.format("%g%%", math.floor(value * 1000000 + 0.5) / 10000)
end

return Regles
