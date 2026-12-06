-- Historique des versions, de la plus récente à la plus ancienne. La première entrée donne la version du jeu.
-- Chaque branche ajoute une entrée en tête (règle dans le CLAUDE.md racine, contrôlée par outils/verifier.sh).
-- Les notes sont écrites en anglais seulement : elles s'affichent telles quelles dans l'onglet « What's new »
-- des Réglages, sans passer par Lang, pour ne pas traduire chaque version en 15 langues.
local Changelog = {}

Changelog.entries = {
	{
		version = "1.0.1",
		date = "2026-12-06",
		notes = {
			"Fixed unstable meteors that could stay on the field after they vanished, impossible to pick up.",
		},
	},
	{
		version = "1.0.0",
		date = "2026-12-06",
		notes = {
			"The game now has a version number and a changelog, shown in Settings > What's new.",
		},
	},
}

Changelog.version = Changelog.entries[1].version

return Changelog
