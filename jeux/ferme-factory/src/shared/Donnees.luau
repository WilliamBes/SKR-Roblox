-- Forme de la sauvegarde d'un joueur. Module pur : la simulation part de la même sauvegarde que le jeu.
-- Un champ ajouté ici apparaît chez les anciens joueurs (voir commun/server/PlayerData).
-- DataStore : pas de tableau à trous, pas de clé numérique isolée.
local Donnees = {}

function Donnees.new(_config: any): any
	return {
		lastSeen = 0, -- heure de la dernière visite
	}
end

return Donnees
