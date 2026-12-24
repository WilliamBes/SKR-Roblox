-- Les couleurs du jeu (voir direction-artistique.md). Tout modèle pioche ici : c'est ce qui rend les
-- objets de la même famille. Une nuance se fait avec clair, sombre ou varie, pas avec une couleur en dur.
local rgb = Color3.fromRGB

local Palette = {
	-- Couleurs franches
	rouge = rgb(212, 48, 40), -- grange, chemises, alertes
	rougeSombre = rgb(186, 36, 36),
	bleu = rgb(44, 124, 214), -- cuves, accents
	bleuClair = rgb(70, 150, 232),
	jaune = rgb(255, 200, 48), -- machines, guidage, or
	orange = rgb(250, 130, 36), -- carottes, boutons
	turquoise = rgb(36, 168, 160), -- corps des machines
	violet = rgb(150, 92, 210), -- accent rare
	rose = rgb(250, 164, 156), -- museaux, joues, fleurs
	petale = rgb(255, 142, 186), -- arbres en fleurs
	creme = rgb(255, 240, 212), -- encadrements, blancs chauds (jamais de blanc pur)

	-- Nature
	herbe = rgb(134, 190, 72),
	feuille = rgb(112, 190, 58),
	sapin = rgb(58, 150, 84),
	ble = rgb(255, 200, 48),
	paille = rgb(244, 200, 104),
	tronc = rgb(150, 92, 58),
	chemin = rgb(196, 144, 92), -- terre battue
	terre = rgb(122, 80, 56), -- terre des champs
	pierre = rgb(198, 190, 182),
	eau = rgb(70, 176, 232),
	roche = rgb(176, 166, 162), -- falaises et montagnes
	neige = rgb(232, 240, 248), -- jamais de blanc pur : le soleil efface alors toutes les facettes

	-- Constructions
	bois = rgb(206, 124, 62),
	boisClair = rgb(236, 168, 96),
	boisSombre = rgb(132, 80, 50),
	vieuxBois = rgb(168, 140, 112), -- ruines, clôtures usées
	toit = rgb(122, 78, 62),
	toitClair = rgb(150, 98, 76),
	brique = rgb(196, 92, 66),
	goudron = rgb(96, 92, 104),
	acier = rgb(178, 188, 200),
	fer = rgb(78, 80, 96), -- pieds, cadres, caoutchouc
	vitre = rgb(160, 222, 244),
	lampe = rgb(255, 214, 130), -- toujours en Neon

	-- Personnages
	encre = rgb(46, 28, 34), -- yeux, contour : jamais de noir pur
	peau = rgb(246, 174, 122),
	cheveux = rgb(214, 98, 40),
	jean = rgb(52, 104, 178),
	jeanClair = rgb(122, 168, 222),
	cuir = rgb(140, 82, 48),
}

local Nuances = {}

-- Éclaircit vers la lumière chaude. t : 0 à 1, rarement plus de 0.4
function Nuances.clair(color: Color3, t: number): Color3
	return color:Lerp(rgb(255, 248, 222), t)
end

-- Fonce vers la prune, jamais vers le noir
function Nuances.sombre(color: Color3, t: number): Color3
	return color:Lerp(rgb(60, 30, 44), t)
end

-- Teinte au hasard entre deux couleurs : deux planches voisines ne sont jamais identiques
function Nuances.varie(random: Random, from: Color3, to: Color3): Color3
	return from:Lerp(to, random:NextNumber())
end

-- Terre du champ, en matière Ground. Cette matière assombrit : la terre est éclaircie d'autant (light). Arrosée, elle
-- l'est moins, pour qu'on voie d'un coup d'œil ce qui reste à arroser.
local function earth(color: Color3, light: number?): Color3
	local by = light or 1.7
	return Color3.new(math.min(1, color.R * by), math.min(1, color.G * by), math.min(1, color.B * by))
end
local DRY = Palette.terre:Lerp(Palette.chemin, 0.35)
local Sols = {
	brute = earth(Palette.terre:Lerp(Palette.chemin, 0.6)),
	seche = earth(DRY),
	sillonSec = earth(Nuances.clair(DRY, 0.06)),
	mouillee = earth(Palette.terre, 1.4),
	sillonMouille = earth(Palette.terre, 1.5),
}

return { couleurs = Palette, sols = Sols, clair = Nuances.clair, sombre = Nuances.sombre, varie = Nuances.varie }
