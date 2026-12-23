-- Les codes à saisir dans la fenêtre des récompenses, en majuscules. Gardés sur le serveur : personne ne peut les lire
-- dans le jeu. Récompense : voir shared/Recompenses. Pour arrêter un code, le retirer d'ici.
return {
	WELCOME = { seeds = { 40, 8, 1 } },
	BRIOCHE = { money = 5, boost = { "xp", 600 } },
	WINDMILL = { boost = { "production", 600 } },
} :: { [string]: any }
