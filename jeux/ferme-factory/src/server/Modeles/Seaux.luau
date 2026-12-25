-- Les seaux du joueur, un par rang de la branche « bucket » : du petit seau de bois à corde au grand seau doré. Le poing est
-- à l'origine, serré sur l'anse ; le seau pend dessous, +X vers l'avant du joueur, +Z vers l'extérieur. Plus il contient
-- d'eau, plus il est long : jamais plus large, il rentrerait dans la jambe.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Palette = require(ReplicatedStorage.Shared.Palette)
local Bloc = require(script.Parent.Bloc)
local Plomberie = require(script.Parent.Plomberie)
local Roues = require(script.Parent.Roues)

local Seaux = {}

local C = Palette.couleurs
local V, CF = Vector3.new, CFrame.new
local clair, sombre = Palette.clair, Palette.sombre
local tourne, COUCHE, DEVANT = Roues.tourne, Roues.COUCHE, Roues.DEVANT
local ID = CFrame.identity

local ZINC = clair(C.acier, 0.3)
local CUIVRE = C.orange:Lerp(C.bois, 0.55)
local OR = C.jaune
local PAROI = 0.08 -- épaisseur
local PLEIN = 0.2 -- du bord à l'eau, seau plein

-- haut, bas : le bord et le fond (un avatar de petite taille a la main à 1,85 du sol) ; large, etroit : rayons en haut et en
-- bas ; flancs : longueur droite entre les deux moitiés
type Taille = { haut: number, bas: number, large: number, etroit: number, flancs: number, pans: number }
local TAILLES: { Taille } = {
	{ haut = -0.64, bas = -1.54, large = 0.58, etroit = 0.45, flancs = 0, pans = 8 },
	{ haut = -0.58, bas = -1.76, large = 0.73, etroit = 0.55, flancs = 0, pans = 8 },
	{ haut = -0.56, bas = -1.77, large = 0.76, etroit = 0.58, flancs = 0.12, pans = 12 },
	{ haut = -0.56, bas = -1.77, large = 0.77, etroit = 0.6, flancs = 0.24, pans = 12 },
	{ haut = -0.56, bas = -1.77, large = 0.78, etroit = 0.62, flancs = 0.36, pans = 12 },
	{ haut = -0.56, bas = -1.78, large = 0.8, etroit = 0.64, flancs = 0.48, pans = 12 },
	{ haut = -0.56, bas = -1.78, large = 0.81, etroit = 0.65, flancs = 0.62, pans = 12 },
	{ haut = -0.56, bas = -1.78, large = 0.82, etroit = 0.66, flancs = 0.76, pans = 12 },
	{ haut = -0.56, bas = -1.79, large = 0.82, etroit = 0.74, flancs = 0.88, pans = 12 },
	{ haut = -0.56, bas = -1.79, large = 0.84, etroit = 0.7, flancs = 0.98, pans = 12 },
	{ haut = -0.56, bas = -1.8, large = 0.86, etroit = 0.64, flancs = 1.08, pans = 12 },
}
Seaux.RANGS = #TAILLES

local function rayon(t: Taille, y: number): number
	return t.etroit + (t.large - t.etroit) * (y - t.bas) / (t.haut - t.bas)
end

-- Du milieu du seau à sa paroi avant, à la hauteur y
local function longueur(t: Taille, y: number): number
	return t.flancs / 2 + rayon(t, y)
end

local function pente(t: Taille): number
	return math.atan((t.large - t.etroit) / (t.haut - t.bas))
end

-- L'intérieur, du bord au fond, et l'eau
local function dedans(couche: any, m: any, t: Taille, color: Color3)
	couche:tour({ { t.large - PAROI, t.haut }, { t.etroit - PAROI, t.bas + 0.12 }, { 0, t.bas + 0.12 } }, ID, color, { pans = t.pans, flancs = t.flancs, ouvert = true, uni = true })
	local y = t.haut - PLEIN
	local r = rayon(t, y) - PAROI
	m.eau:tour({ { r, y }, { 0, y } }, ID, C.eau, { pans = t.pans, flancs = t.flancs, ouvert = true, uni = true })
	for _, spot in { { -0.42, -0.3, 0.26, -24 }, { 0.3, 0.34, 0.16, 18 } } do
		local cf = CF(spot[1] * longueur(t, y), y + 0.008, spot[2] * r) * tourne(0, spot[4], 0)
		local half = spot[3]
		m.eau:face({ cf * V(-half, 0, 0), cf * V(0, 0, -half * 0.34), cf * V(half, 0, 0), cf * V(0, 0, half * 0.34) }, Vector3.yAxis, clair(C.eau, 0.62))
	end
end

-- Cuve en métal ou en émail. bandes, de bas en haut : { jusqu'à quelle part de la hauteur, couleur, saillie }
local function cuve(m: any, t: Taille, bandes: { { any } }, bord: Color3, fond: Color3)
	local profil, from = { { 0, t.bas, bandes[1][2] } }, 0
	for _, bande in bandes do
		for _, part in { from, bande[1] } do
			local y = t.bas + (t.haut - t.bas) * part
			table.insert(profil, { rayon(t, y) + (bande[3] or 0), y, bande[2] })
		end
		from = bande[1]
	end
	m.lisse:tour(profil, ID, ZINC, { pans = t.pans, flancs = t.flancs, ouvert = true, force = 0.45 })
	m.lisse:tour({ { t.large - 0.02, t.haut - 0.05 }, { t.large + 0.07, t.haut - 0.02 }, { t.large + 0.07, t.haut + 0.07 }, { t.large - 0.01, t.haut + 0.1 }, { t.large - PAROI, t.haut + 0.04 }, { t.large - PAROI, t.haut - 0.05 } }, ID, bord, { pans = t.pans, flancs = t.flancs, ouvert = true, uni = true })
	dedans(m.lisse, m, t, fond)
end

-- Lattes évasées côte à côte, à la place des pans de la cuve. teintes : tour à tour ; dents : ce que chacune dépasse du bord
local function lattes(m: any, t: Taille, teintes: { Color3 }, dents: { number })
	local tall = (t.haut - t.bas) / math.cos(pente(t))
	local side, apotheme = 2 * math.tan(math.pi / t.pans), math.cos(math.pi / t.pans)
	for i = 0, t.pans - 1 do
		local up = dents[i % #dents + 1]
		local cf = tourne(0, i * 360 / t.pans, 0) * CF(0, (t.haut + t.bas) / 2, -(t.large + t.etroit) / 2 * apotheme + 0.05) * tourne(-math.deg(pente(t)), 0, 0) * CF(0, up / 2, 0)
		m.bois:pave(V(t.etroit * apotheme * side - 0.02, tall + up, 0.1), cf, teintes[i % #teintes + 1], { haut = { t.large / t.etroit, 1 }, arete = 0.025, force = 0.4 })
	end
end

-- Cerclage : un ruban autour des lattes ou de la cuve, à la hauteur y
local function cercle(couche: any, t: Taille, y: number, height: number, thick: number, color: Color3)
	local low, high = rayon(t, y - height / 2), rayon(t, y + height / 2)
	couche:tour({ { low, y - height / 2 }, { low + thick, y - height / 2 }, { high + thick, y + height / 2 }, { high, y + height / 2 } }, ID, color, { pans = t.pans, flancs = t.flancs, ouvert = true, uni = true })
end

-- Oreilles rivetées, anse et poignée au poing. La poignée dépasse de la main devant et derrière, pour qu'on voie qu'elle la serre
local function anse(m: any, t: Taille, wire: Color3, thick: number, ears: Color3, wood: Color3, rings: Color3)
	local reach = longueur(t, t.haut) + 0.1
	for _, side in { -1, 1 } do
		m.lisse:pave(V(0.12, 0.36, 0.34), CF(side * (reach - 0.03), t.haut - 0.09, 0), ears, { arete = 0.04, uni = true })
		m.lisse:cylindre(0.1, 0.16, CF(side * (reach + 0.06), t.haut - 0.04, 0) * COUCHE, C.jaune, 6, { uni = true })
		m.lisse:tube({ V(side * (reach + 0.02), t.haut - 0.04, 0), V(side * (reach - 0.01), t.haut + 0.34, 0), V(side * 0.6, 0, 0) }, thick, wire, { rayon = 0.16, segments = 2, pans = 6, uni = true })
	end
	m.lisse:cylindre(1.2, 0.27, COUCHE, wood, 8, { uni = true })
	for _, x in { -0.62, 0.62 } do
		m.lisse:cylindre(0.11, 0.36, CF(x, 0, 0) * COUCHE, rings, 8, { uni = true })
	end
end

-- Poignée fixe à l'arrière, pour verser
local function poignee(m: any, t: Taille, color: Color3)
	local top, low = t.haut - 0.22, t.bas + 0.42
	local a, b = -longueur(t, top), -longueur(t, low)
	m.lisse:tube({ V(a + 0.05, top, 0), V(a - 0.4, top + 0.02, 0), V(a - 0.36, low + 0.12, 0), V(b + 0.05, low, 0) }, 0.15, color, { rayon = 0.2, segments = 3, pans = 6, uni = true })
end

-- Pomme d'arrosoir au bout d'un bec, percée de trous. cf : au bout du bec, tournée vers -Z
local function pomme(m: any, cf: CFrame, size: number, color: Color3)
	m.lisse:tour({ { size * 0.24, -size * 0.1 }, { size * 0.5, size * 0.42 }, { size * 0.5, size * 0.56 }, { size * 0.36, size * 0.64 } }, cf * DEVANT, color, { pans = 10, force = 0.3 })
	for i = 0, 5 do
		m.lisse:cylindre(0.03, size * 0.12, cf * tourne(0, 0, i * 60) * CF(0, size * 0.21, -size * 0.645) * DEVANT, C.fer, 5, { uni = true })
	end
	m.lisse:cylindre(0.03, size * 0.14, cf * CF(0, 0, -size * 0.645) * DEVANT, C.fer, 5, { uni = true })
end

-- Bec d'arrosoir : il part du bas de la cuve, devant, et monte plus haut que le bord. z : décalé de côté. Renvoie son bout.
local function bec(m: any, t: Taille, z: number, long: number, thick: number, color: Color3): CFrame
	local low = t.bas + 0.34
	local foot = V(longueur(t, low) - 0.02, low, z * 0.6)
	local knee = V(longueur(t, low) + long * 0.42, low + 0.3, z)
	local tip = V(longueur(t, t.haut) + long, t.haut + 0.02, z)
	m.lisse:tour({ { thick * 0.95, 0 }, { thick * 0.8, 0.1 } }, CFrame.lookAt(foot, knee) * CF(0, 0, -0.1) * DEVANT, sombre(color, 0.12), { pans = 8, uni = true })
	m.lisse:tube({ foot, knee, tip }, thick, color, { rayon = 0.22, segments = 3, pans = 8, bout = thick * 0.72, uni = true })
	return CFrame.lookAt(tip, tip + (tip - knee))
end

-- Écusson rond sur le flanc extérieur, qui suit la paroi. Renvoie sa place, face vers -Z, pour y poser un dessin
local function ecusson(m: any, t: Taille, part: number, size: number, fond: Color3, bord: Color3): CFrame
	local y = t.bas + (t.haut - t.bas) * part
	local cf = CF(0, y, rayon(t, y) * math.cos(math.pi / t.pans)) * tourne(0, 180, 0) * tourne(-math.deg(pente(t)), 0, 0)
	m.lisse:tour({ { size / 2 + 0.05, 0 }, { size / 2 + 0.05, 0.05 }, { size / 2, 0.075 } }, cf * DEVANT, bord, { pans = 14, uni = true })
	m.lisse:cylindre(0.02, size * 0.88, cf * CF(0, 0, -0.08) * DEVANT, fond, 14, { uni = true })
	return cf * CF(0, 0, -0.11)
end

-- Clous sur les deux longs côtés, count par côté, à la hauteur y. out : ce que la bande dépasse de la cuve
local function clous(m: any, t: Taille, y: number, count: number, size: Vector3, out: number, color: Color3)
	local r = rayon(t, y) + out
	local half = t.flancs / 2 + r * 0.2
	for _, s in { -1, 1 } do
		for i = 0, count - 1 do
			m.lisse:losange(size, CF((i / (count - 1) * 2 - 1) * half, y, s * r * math.cos(math.pi / t.pans)), color, { uni = true })
		end
	end
end

local modeles: { (any, Taille) -> () } = {
	-- Petit seau de bois : lattes de récupération, deux oreilles percées et une corde nouée
	function(m, t)
		lattes(m, t, { C.boisClair, C.vieuxBois, C.bois }, { 0.02, 0.05, 0, 0.04, 0.02, 0, 0.05, 0.03 })
		m.bois:tour({ { t.etroit, t.bas + 0.03 }, { t.etroit, t.bas + 0.1 } }, ID, C.boisSombre, { pans = 8, uni = true })
		dedans(m.bois, m, t, C.boisSombre)
		cercle(m.lisse, t, t.bas + 0.24, 0.13, 0.1, C.fer)
		for i = 0, 1 do
			cercle(m.lisse, t, t.haut - 0.3 + i * 0.09, 0.08, 0.1, if i == 0 then C.paille else sombre(C.paille, 0.12))
		end
		for _, side in { -1, 1 } do
			m.bois:pave(V(0.13, 0.46, 0.38), CF(side * (t.large + 0.02), t.haut + 0.1, 0), C.boisClair, { haut = { 1, 0.66 }, arete = 0.03, force = 0.3 })
			m.lisse:boule(V(0.2, 0.2, 0.2), CF(side * (t.large + 0.15), t.haut + 0.16, 0), sombre(C.paille, 0.1), nil, { finesse = 0, uni = true })
		end
		local reach = t.large + 0.1
		m.lisse:tube({ V(-reach, t.haut + 0.16, 0), V(-0.56, -0.12, 0), V(-0.36, 0, 0), V(0.36, 0, 0), V(0.56, -0.12, 0), V(reach, t.haut + 0.16, 0) }, 0.12, C.paille, { pans = 6, uni = true })
		m.lisse:cylindre(0.66, 0.21, COUCHE, C.rouge, 7, { uni = true })
		m.lisse:cylindre(0.12, 0.25, CF(0.24, 0, 0) * COUCHE, C.rougeSombre, 7, { uni = true })
	end,
	-- Seau de bois cerclé de fer, au bord clair
	function(m, t)
		lattes(m, t, { C.bois, C.boisClair }, { 0 })
		m.bois:tour({ { t.etroit, t.bas + 0.03 }, { t.etroit, t.bas + 0.1 } }, ID, C.boisSombre, { pans = 8, uni = true })
		m.lisse:tour({ { t.large - 0.07, t.haut - 0.06 }, { t.large + 0.11, t.haut - 0.04 }, { t.large + 0.11, t.haut + 0.05 }, { t.large + 0.05, t.haut + 0.09 }, { t.large - PAROI, t.haut + 0.09 }, { t.large - PAROI, t.haut - 0.04 } }, ID, C.creme, { pans = 8, ouvert = true, uni = true })
		dedans(m.bois, m, t, C.boisSombre)
		cercle(m.lisse, t, t.bas + 0.24, 0.15, 0.1, C.fer)
		cercle(m.lisse, t, t.haut - 0.32, 0.15, 0.1, C.fer)
		anse(m, t, C.fer, 0.1, C.fer, C.boisClair, C.rouge)
	end,
	-- Seau en zinc : deux nervures, une bande rouge
	function(m, t)
		cuve(m, t, { { 0.07, C.fer, 0.03 }, { 0.2, sombre(ZINC, 0.14) }, { 0.24, ZINC, 0.045 }, { 0.42, ZINC }, { 0.64, C.rouge, 0.02 }, { 0.82, ZINC }, { 0.86, ZINC, 0.045 }, { 1, ZINC } }, clair(ZINC, 0.3), sombre(ZINC, 0.22))
		anse(m, t, C.fer, 0.1, C.fer, C.boisClair, C.rouge)
		Plomberie.goutte(m, ecusson(m, t, 0.52, 0.56, clair(C.creme, 0.3), C.creme), 0.42, C.bleu, 0.05)
	end,
	-- Le zinc s'allonge : fond peint, bande verte et liseré clair
	function(m, t)
		cuve(m, t, { { 0.07, C.fer, 0.03 }, { 0.26, sombre(C.sapin, 0.12) }, { 0.3, clair(ZINC, 0.3), 0.045 }, { 0.44, ZINC }, { 0.7, C.sapin, 0.02 }, { 0.84, ZINC }, { 0.88, ZINC, 0.045 }, { 1, ZINC } }, clair(ZINC, 0.3), sombre(ZINC, 0.22))
		anse(m, t, C.fer, 0.1, C.fer, C.boisClair, C.sapin)
		Plomberie.goutte(m, ecusson(m, t, 0.55, 0.58, clair(C.creme, 0.3), C.jaune), 0.43, C.bleu, 0.05)
	end,
	-- Seau verseur : un bec à pomme de laiton et une poignée derrière
	function(m, t)
		cuve(m, t, { { 0.07, C.fer, 0.03 }, { 0.3, sombre(ZINC, 0.1) }, { 0.34, ZINC, 0.045 }, { 0.62, ZINC }, { 0.8, C.bleu, 0.02 }, { 1, ZINC } }, clair(ZINC, 0.3), sombre(ZINC, 0.22))
		anse(m, t, C.fer, 0.1, C.fer, C.boisClair, C.bleu)
		pomme(m, bec(m, t, 0, 0.5, 0.24, ZINC), 0.4, C.jaune)
		poignee(m, t, C.fer)
		Plomberie.goutte(m, ecusson(m, t, 0.46, 0.56, clair(C.creme, 0.3), C.jaune), 0.42, C.bleu, 0.05)
	end,
	-- Seau émaillé turquoise à liseré crème
	function(m, t)
		cuve(m, t, { { 0.08, C.fer, 0.04 }, { 0.2, sombre(C.turquoise, 0.18) }, { 0.7, C.turquoise }, { 0.8, C.creme, 0.025 }, { 1, C.turquoise } }, C.creme, sombre(C.creme, 0.1))
		anse(m, t, C.jaune, 0.11, C.fer, C.boisClair, C.jaune)
		pomme(m, bec(m, t, 0, 0.62, 0.27, C.turquoise), 0.48, C.jaune)
		poignee(m, t, C.jaune)
		Plomberie.goutte(m, ecusson(m, t, 0.4, 0.62, C.creme, C.jaune), 0.46, C.bleu, 0.05)
	end,
	-- Émail orange, au fond crème : la pomme s'élargit
	function(m, t)
		cuve(m, t, { { 0.08, C.fer, 0.04 }, { 0.3, sombre(C.creme, 0.08) }, { 0.38, C.jaune, 0.025 }, { 0.86, C.orange }, { 0.92, C.jaune, 0.025 }, { 1, C.orange } }, C.creme, sombre(C.creme, 0.1))
		anse(m, t, C.fer, 0.11, C.jaune, C.boisSombre, C.creme)
		pomme(m, bec(m, t, 0, 0.6, 0.3, C.creme), 0.58, C.jaune)
		poignee(m, t, C.fer)
		Plomberie.goutte(m, ecusson(m, t, 0.6, 0.62, C.creme, C.jaune), 0.46, C.bleu, 0.05)
	end,
	-- Grand seau rouge à deux becs
	function(m, t)
		cuve(m, t, { { 0.08, C.fer, 0.05 }, { 0.2, C.rougeSombre }, { 0.3, C.creme, 0.025 }, { 0.72, C.rouge }, { 0.82, C.creme, 0.025 }, { 1, C.rouge } }, C.creme, sombre(C.creme, 0.1))
		anse(m, t, C.fer, 0.12, C.jaune, C.boisSombre, C.jaune)
		for _, z in { -0.3, 0.3 } do
			pomme(m, bec(m, t, z, 0.56, 0.22, C.jaune), 0.42, C.creme)
		end
		poignee(m, t, C.jaune)
		Plomberie.goutte(m, ecusson(m, t, 0.52, 0.62, C.creme, C.jaune), 0.46, C.bleu, 0.05)
	end,
	-- Cuve de cuivre rivetée : jauge de verre sur le flanc, manomètre et rampe à trois pommes
	function(m, t)
		cuve(m, t, { { 0.1, C.fer, 0.05 }, { 0.2, C.jaune, 0.03 }, { 0.78, CUIVRE }, { 0.9, C.jaune, 0.03 }, { 1, CUIVRE } }, clair(C.jaune, 0.25), sombre(CUIVRE, 0.25))
		for _, part in { 0.15, 0.84 } do
			clous(m, t, t.bas + (t.haut - t.bas) * part, 6, V(0.1, 0.1, 0.08), 0.03, clair(C.jaune, 0.4))
		end
		anse(m, t, C.fer, 0.13, C.fer, C.boisSombre, C.rouge)
		local bout = bec(m, t, 0, 0.5, 0.26, CUIVRE)
		m.lisse:cylindre(1.14, 0.2, CF(bout.Position) * DEVANT, C.jaune, 8, { uni = true })
		for _, z in { -0.44, 0, 0.44 } do
			pomme(m, bout.Rotation + bout.Position + V(0.06, 0, z), 0.34, C.jaune)
		end
		poignee(m, t, C.fer)
		-- Jauge : un tube d'eau entre deux bouchons
		local low, high = t.bas + 0.36, t.haut - 0.3
		local z = rayon(t, (low + high) / 2) + 0.1
		m.lisse:cylindre(high - low, 0.15, CF(-0.36, (low + high) / 2, z), clair(C.eau, 0.15), 7, { uni = true })
		for _, y in { low, high } do
			m.lisse:cylindre(0.13, 0.23, CF(-0.36, y, z), C.jaune, 7, { uni = true })
		end
		Plomberie.manometre(m, CF(0.3, t.bas + 0.52, rayon(t, t.bas + 0.5) - 0.02) * tourne(0, 180, 0), 0.34)
	end,
	-- Réservoir violet cerclé d'acier : manomètre et trois becs
	function(m, t)
		local steel = clair(C.acier, 0.35)
		cuve(m, t, { { 0.1, C.fer, 0.06 }, { 0.18, steel, 0.03 }, { 0.46, C.violet }, { 0.54, steel, 0.035 }, { 0.84, C.violet }, { 0.92, steel, 0.035 }, { 1, C.violet } }, steel, sombre(C.violet, 0.3))
		clous(m, t, t.bas + (t.haut - t.bas) * 0.5, 7, V(0.1, 0.1, 0.08), 0.035, C.jaune)
		anse(m, t, steel, 0.13, C.jaune, C.fer, C.violet)
		for _, z in { -0.36, 0, 0.36 } do
			pomme(m, bec(m, t, z, if z == 0 then 0.62 else 0.46, 0.2, steel), 0.38, C.jaune)
		end
		poignee(m, t, steel)
		Plomberie.goutte(m, ecusson(m, t, 0.6, 0.6, C.creme, C.jaune), 0.44, C.bleu, 0.05)
		Plomberie.manometre(m, CF(-0.52, t.bas + 0.38, rayon(t, t.bas + 0.38) - 0.02) * tourne(0, 180, 0), 0.3)
	end,
	-- Grand seau doré : cerclages bleus, couronne, gouttes de cristal et épi
	function(m, t)
		cuve(m, t, { { 0.1, C.bleu, 0.06 }, { 0.18, clair(OR, 0.4), 0.02 }, { 0.7, OR }, { 0.84, C.bleu, 0.04 }, { 1, OR } }, clair(OR, 0.45), sombre(OR, 0.2))
		-- Couronne : une pointe sur chaque pan long, une perle dessus
		for _, s in { -1, 1 } do
			for i = -1, 1 do
				local cf = CF(i * 0.42, t.haut + 0.07, s * (t.large + 0.02) * math.cos(math.pi / t.pans))
				m.lisse:contour({ Vector2.new(-0.2, 0), Vector2.new(0.2, 0), Vector2.new(0.1, 0.09), Vector2.new(0, 0.2), Vector2.new(-0.1, 0.09) }, 0.1, cf, clair(OR, 0.25), { arete = 0.02, uni = true })
				m.lisse:boule(V(0.17, 0.17, 0.17), cf * CF(0, 0.24, 0), C.bleuClair, nil, { finesse = 0, uni = true })
			end
		end
		clous(m, t, t.bas + (t.haut - t.bas) * 0.77, 4, V(0.16, 0.18, 0.12), 0.04, clair(OR, 0.5))
		anse(m, t, OR, 0.14, C.bleu, C.bleu, clair(OR, 0.3))
		for _, z in { -0.36, 0, 0.36 } do
			pomme(m, bec(m, t, z, if z == 0 then 0.66 else 0.48, 0.2, OR), 0.38, C.bleuClair)
		end
		poignee(m, t, C.bleu)
		local place = ecusson(m, t, 0.42, 0.66, C.bleu, clair(OR, 0.45))
		Roues.epi(m.lisse, place, 0.5, clair(OR, 0.2))
	end,
}

-- Construit le seau de ce rang. Renvoie ses pièces par couche.
function Seaux.build(parent: Instance, cf: CFrame, rank: number): { [string]: BasePart }
	return Bloc.moule(parent, `outil:seau:{rank}`, cf, function(m)
		modeles[rank](m, TAILLES[rank])
	end, { ombre = false })
end

-- Où est l'eau du seau de ce rang, quand il en reste cette part : sa hauteur par rapport au seau plein, et sa taille
function Seaux.niveau(rank: number, share: number): (number, Vector3)
	local t = TAILLES[rank]
	local full, empty = t.haut - PLEIN, t.bas + 0.2
	local y = empty + (full - empty) * math.clamp(share, 0, 1)
	local now, before = rayon(t, y) - PAROI, rayon(t, full) - PAROI
	return y - full, V((now + t.flancs / 2) / (before + t.flancs / 2), 1, now / before)
end

return Seaux
