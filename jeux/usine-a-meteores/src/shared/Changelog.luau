-- Historique des versions, de la plus récente à la plus ancienne. La première entrée donne la version du jeu.
-- Chaque branche ajoute une entrée en tête (règle dans le CLAUDE.md racine, contrôlée par outils/verifier.sh).
-- Les notes sont écrites en anglais seulement : elles s'affichent telles quelles dans l'onglet « What's new »
-- des Réglages, sans passer par Lang, pour ne pas traduire chaque version en 15 langues.
local Changelog = {}

Changelog.entries = {
	{
		version = "1.8.1",
		date = "2026-12-09",
		notes = {
			"Internal improvements.",
		},
	},
	{
		version = "1.8.0",
		date = "2026-12-08",
		notes = {
			"Pet expeditions pay much more: x3 on the short trip, x10 on the long ones.",
			"New Supernova egg at 25 rebirths. Eggs now chain: the rarest pet of one egg is the most common of the next.",
			"Playtime gifts now show their reward. The 25 min gift gives a free egg and the 60 min gift gives 3.",
			"Later rebirths cost more.",
		},
	},
	{
		version = "1.7.2",
		date = "2026-12-08",
		notes = {
			"Internal improvements.",
		},
	},
	{
		version = "1.7.1",
		date = "2026-12-07",
		notes = {
			"Internal improvements.",
		},
	},
	{
		version = "1.7.0",
		date = "2026-12-06",
		notes = {
			"New leaderboard sign at the spawn: the players with the most playtime. Your playtime now counts from this update.",
		},
	},
	{
		version = "1.6.0",
		date = "2026-12-06",
		notes = {
			"Every game pass you own can now be switched ON or OFF in Settings > Game.",
		},
	},
	{
		version = "1.5.0",
		date = "2026-12-06",
		notes = {
			"New gift after 1 hour of play: a big cash reward plus a 10-minute boost.",
		},
	},
	{
		version = "1.4.0",
		date = "2026-12-06",
		notes = {
			"The Refinery earns much more: its passive income is now 67% higher at every level, so it finally rivals your meteors.",
			"Value upgrades grow a little slower, which makes the whole game progress at a calmer pace.",
		},
	},
	{
		version = "1.3.2",
		date = "2026-12-06",
		notes = {
			"The info \"i\" next to your multiplier no longer covers the number.",
		},
	},
	{
		version = "1.3.1",
		date = "2026-12-06",
		notes = {
			"Internal improvements.",
		},
	},
	{
		version = "1.3.0",
		date = "2026-12-06",
		notes = {
			"The giant meteor's health no longer grows in a straight line with the number of players: 2 players now means 1.75x the health instead of 2x.",
		},
	},
	{
		version = "1.2.0",
		date = "2026-12-06",
		notes = {
			"Value upgrades cost more: the price now grows faster with each level.",
		},
	},
	{
		version = "1.1.0",
		date = "2026-12-06",
		notes = {
			"The magnet range is now a blue circle outline instead of a filled disc.",
			"A small \"i\" on the multiplier shows you can tap it for the details.",
			"The Bonus window now lists every multiplier source; inactive ones are greyed out.",
			"The crystal meteor now shows a pickaxe instead of a diamond next to its remaining hits.",
		},
	},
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
