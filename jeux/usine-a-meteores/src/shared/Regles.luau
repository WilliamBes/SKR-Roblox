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

return Regles
