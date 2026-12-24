-- Textes du jeu dans toutes les langues : un fichier par langue dans Langues. Une clé absente d'une langue s'affiche en anglais.
-- Les codes de langue suivent Roblox (player.LocaleId). Une langue ajoutée ici se propose au joueur dans Config.Languages.
-- Deux clés écrites pareil dans une langue doivent l'être dans toutes (voir tests/Reglages). Garder les {1}, {2}… tels quels
-- dans les traductions.
return {
	en = require("./Langues/en"),
	fr = require("./Langues/fr"),
	es = require("./Langues/es"),
	pt = require("./Langues/pt"),
	de = require("./Langues/de"),
	it = require("./Langues/it"),
	pl = require("./Langues/pl"),
	tr = require("./Langues/tr"),
	ru = require("./Langues/ru"),
	id = require("./Langues/id"),
	vi = require("./Langues/vi"),
	th = require("./Langues/th"),
	ja = require("./Langues/ja"),
	ko = require("./Langues/ko"),
	zh = require("./Langues/zh"),
}
