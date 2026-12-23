-- Historique des versions mises en ligne, de la plus récente à la plus ancienne. Une mise en ligne = une version.
-- Entre deux mises en ligne, les notes s'accumulent dans `upcoming`, que le joueur ne voit pas
-- (règle dans le CLAUDE.md racine). Notes en anglais seulement, affichées telles quelles dans les Réglages.
local Changelog = {}

Changelog.sections = {
	{ key = "features", title = "New" },
	{ key = "visuals", title = "Visuals" },
	{ key = "balance", title = "Balance" },
	{ key = "fixes", title = "Fixes" },
}

-- Pas encore en ligne
Changelog.upcoming = {
	features = {
		"Squish surprise blocks under your giant press and see which toy pops out.",
		"Keep your toy, or press again for a rarer one. Miss, and it goes SPLAT!",
		"Collect 40 toys, each in a normal and a pancake version.",
		"Rebirth to unlock new toy families and new presses.",
		"Trade your spare pancakes with players nearby.",
		"Vote KEEP or PRESS when another player hesitates.",
		"Step under the big press in the middle and get flattened for 10 seconds.",
		"Smash the giant block with the whole server: everyone gets a toy.",
	},
}

-- Vide tant que le jeu n'a pas été publié. La première publication crée la version 1.0.0.
Changelog.entries = {} :: { { version: string, date: string, [string]: any } }

Changelog.version = if Changelog.entries[1] then Changelog.entries[1].version else nil

return Changelog
