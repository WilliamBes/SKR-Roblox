-- Abords du champ, le long de la clôture, tournés vers les parcelles (places : Config.Farm.edge) : la grainerie et sa réserve
-- de graines, la presse, la réserve de récolte, l'épouvantail, les doseurs d'engrais, le râtelier du fermier et sa maison.
-- Chaque modèle est dessiné autour de son origine, au sol, façade vers -Z.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Palette = require(ReplicatedStorage.Shared.Palette)
local Annexes = require(script.Parent.Annexes)
local Batir = require(script.Parent.Batir)
local Bloc = require(script.Parent.Bloc)
local Roues = require(script.Parent.Roues)

local Abords = {}

local C = Palette.couleurs
local V, CF = Vector3.new, CFrame.new
local clair, sombre = Palette.clair, Palette.sombre
local tourne = Roues.tourne
local COUCHE, DEVANT = Roues.COUCHE, Roues.DEVANT

local LAITON = C.jaune:Lerp(C.orange, 0.3)
local TOLE = clair(C.acier, 0.22)
local GRAIN = C.paille:Lerp(C.jaune, 0.45)
local TOILE = C.paille:Lerp(C.creme, 0.5)
local TOUT = { "bois", "metal", "pierre", "terre", "mur", "toit" }
local PIERRE = { "metal", "pierre", "terre" }

local function choix<T>(list: { T }, i: number): T
	return list[i % #list + 1]
end

local function P(x: number, y: number): Vector2
	return Vector2.new(x, y)
end

-- Point d'un mur : x vers la droite de la façade (à gauche quand on la regarde), y au-dessus de son pied
local function sur(face: { any }, x: number, y: number): CFrame
	return (face[1] :: CFrame) * CF(x, y, 0)
end

local objets: { [string]: (any) -> () } = {}

----------------------------------------------------------------------------------------------------
-- La pousse, emblème des graines

local FEUILLE = { P(0, 0), P(0.12, 0.3), P(0.42, 0.52), P(0.8, 0.56), P(0.72, 0.22), P(0.4, -0.02) }

-- Une tige et ses deux feuilles. cf : au pied, face vers -Z ; size : hauteur
local function pousse(m: any, cf: CFrame, size: number, color: Color3, thick: number?)
	local t = thick or 0.12
	m.lisse:pave(V(0.13, 0.62, t) * V(size, size, 1), cf * CF(0, 0.3 * size, 0), sombre(color, 0.16), { uni = true })
	for i, s in { -1, 1 } do
		local leaf = {}
		for k, p in FEUILLE do
			leaf[k] = P(p.X * s * size * 0.74, p.Y * size * 0.74)
		end
		m.lisse:contour(leaf, t, cf * CF(0, (0.44 + i * 0.05) * size, -0.02 * i), if i == 1 then color else clair(color, 0.14), { uni = true })
	end
end

-- La pousse sur un disque crème cerclé de vert. cf : au centre, face vers -Z ; r : rayon
local function ecusson(m: any, cf: CFrame, r: number)
	m.lisse:cylindre(0.22, r * 2.2, cf * DEVANT, sombre(C.feuille, 0.12), 12, { uni = true })
	m.lisse:cylindre(0.32, r * 1.84, cf * DEVANT, C.creme, 12, { uni = true })
	pousse(m, cf * CF(0, -r * 0.62, -0.2), r * 1.24, C.feuille)
end

-- Meuble à graines encastré dans un mur : tiroirs étiquetés, boutons de laiton. cf : au milieu de son pied, sur le mur
local function tiroirs(m: any, cf: CFrame, cols: number, rows: number, wood: Color3)
	local w, h = cols * 0.86, rows * 0.96
	m.bois:pave(V(w + 0.1, h + 0.1, 0.1), cf * CF(0, h / 2, -0.04), sombre(wood, 0.45), { uni = true })
	for r = 0, rows - 1 do
		for c = 0, cols - 1 do
			local at = cf * CF(-w / 2 + (c + 0.5) * 0.86, (r + 0.5) * 0.96, -0.12)
			local open = (c * 3 + r * 5) % 11 == 4
			local out = if open then -0.3 else 0
			m.bois:carreau(V(0.78, 0.86, 0.14), at * CF(0, 0, out), Batir.nuance(wood, 0.92 + ((c * 5 + r * 3) % 4) * 0.05), { arete = 0.05, uni = true })
			if open then
				-- Un tiroir tiré, plein de graines
				m.bois:pave(V(0.74, 0.6, 0.34), at * CF(0, -0.1, -0.1), sombre(wood, 0.2), { uni = true })
				m.lisse:pave(V(0.62, 0.2, 0.3), at * CF(0, 0.26, -0.1), GRAIN, { haut = { 0.7, 0.6 }, uni = true })
			end
			m.lisse:carreau(V(0.44, 0.26, 0.06), at * CF(0, 0.16, out - 0.09), C.creme, { uni = true })
			m.lisse:losange(V(0.17, 0.17, 0.17), at * CF(0, -0.16, out - 0.12), LAITON, { uni = true })
		end
	end
	for _, s in { -1, 1 } do
		m.bois:pave(V(0.3, h + 0.2, 0.44), cf * CF(s * (w / 2 + 0.15), h / 2, -0.12), C.creme, { axe = 2, arete = 0.06, uni = true })
	end
	for _, y in { -0.05, h + 0.12 } do
		m.bois:pave(V(w + 0.9, 0.3, 0.56), cf * CF(0, y, -0.14), C.creme, { axe = 1, arete = 0.07, uni = true })
	end
end

-- Potence d'un grenier : poutre, poulie, corde et sac de graines qui monte. cf : sur le mur, à l'attache ; drop : longueur de corde
local function potence(m: any, cf: CFrame, reach: number, drop: number)
	m.bois:pave(V(0.46, 0.5, reach), cf * CF(0, 0, -reach / 2), C.boisSombre, { axe = 3, arete = 0.07, uni = true })
	m.bois:tube({ cf * V(0, -1.5, -0.05), cf * V(0, -0.2, -reach * 0.6) }, 0.3, C.boisSombre, { pans = 4, uni = true })
	local pulley = cf * CF(0, -0.55, -reach + 0.35)
	m.metal:cylindre(0.24, 0.72, pulley * COUCHE, LAITON, 9, { uni = true })
	m.metal:pave(V(0.42, 0.5, 0.16), pulley * CF(0, 0.26, 0), C.fer, { uni = true })
	m.lisse:tube({ pulley * V(0, 0, -0.34), pulley * V(0, -drop, -0.34) }, 0.09, C.boisClair, { pans = 3, uni = true, ouvert = true })
	m.lisse:tube({ pulley * V(0, 0.1, 0.34), cf * V(0.1, -drop - 0.4, -0.12) }, 0.09, C.boisClair, { pans = 3, uni = true, ouvert = true })
	Annexes.sac(m, pulley * CF(0, -drop - 1.42, -0.34) * tourne(0, 25, 0), V(1.15, 1.4, 1.05), TOILE, C.feuille)
end

----------------------------------------------------------------------------------------------------
-- La grainerie, en trois allures. Façade à z = -2.6 environ, le fond contre la clôture

-- Cabane sur champignons de pierre : les souris ne montent pas jusqu'aux graines
function objets.grainerie1(m)
	local w, d, floor, high = 8, 6.2, 1.7, 5.4
	local at = CF(0, 0, 0.8)
	local wood = C.boisClair:Lerp(C.bois, 0.3)
	for i, x in { -w / 2 + 0.7, w / 2 - 0.7 } do
		for k, z in { -d / 2 + 0.7, d / 2 - 0.7 } do
			m.pierre:tour({ { 0.72, 0 }, { 0.44, 0.92 }, { 0.95, 1 }, { 0.78, 1.32 }, { 0, 1.4 } }, at * CF(x, 0, z) * tourne(0, i * 20 + k * 11, 0), choix({ C.pierre, clair(C.pierre, 0.12) }, i + k), { pans = 8, uni = true })
		end
	end
	m.bois:pave(V(w + 0.5, 0.4, d + 0.5), at * CF(0, floor - 0.14, 0), C.boisSombre, { arete = 0.08, uni = true })
	local turned = at * tourne(0, 90, 0)
	local roof = { { 0, 4.1 }, { w / 2 + 0.95, 0 } }
	Batir.noyau(m, d, w, floor, floor + high, roof, turned, sombre(wood, 0.5))
	local faces = Batir.faces(w, d, at * CF(0, floor, 0))
	for i, face in faces do
		Batir.bardage(m.bois, face[2], high, face[1], wood, { graine = i * 2, large = 0.86 })
	end
	Batir.angles(m, w, d, high - 0.35, at, C.boisSombre, 0.55, floor)
	Batir.comble(m, d, w, floor + high, roof, turned, C.toit, { rive = 0.46, pignon = { m.bois, sombre(wood, 0.05) }, rangs = 4, large = 1.5, debord = 0.8 })
	-- Porte et son petit escalier
	local front = faces[1]
	Batir.porte(m, sur(front, 2, 0.04), 2.3, 4.4, { couleur = C.turquoise, saillie = 0.12 })
	for i = 0, 2 do
		m.bois:pave(V(2.7, 0.24, 0.72), sur(front, 2, -1.3 + i * 0.46) * CF(0, 0, -1.9 + i * 0.56), choix({ C.bois, C.boisClair }, i), { arete = 0.05, uni = true })
	end
	for _, s in { -1, 1 } do
		m.bois:contour({ P(-0.4, 0), P(2.3, 0), P(0, 1.75), P(-0.4, 1.75) }, 0.18, sur(front, 2 + s * 1.2, -floor) * tourne(0, 90, 0), C.boisSombre, { uni = true })
	end
	-- Trémie à graines : on tire la trappe, le sac se remplit
	local chute = sur(front, -1.75, 2.9)
	m.lisse:pave(V(1.5, 1.2, 0.9), chute * CF(0, 0, -0.5), C.feuille, { haut = { 1.35, 1.4 }, uni = true })
	m.lisse:pave(V(2.2, 0.2, 1.5), chute * CF(0, 0.7, -0.56), sombre(C.feuille, 0.18), { arete = 0.05, uni = true })
	m.lisse:tube({ chute * V(0, -0.5, -0.5), chute * V(0, -1.3, -0.8), chute * V(0, -1.9, -1.25) }, 0.56, C.fer, { pans = 6, uni = true })
	Annexes.sac(m, sur(front, -1.75, -floor) * CF(0, 0, -1.5), V(1.5, 1.8, 1.35), TOILE, nil, GRAIN)
	Annexes.sac(m, sur(front, -3.5, -floor) * CF(0, 0, -0.8) * tourne(0, 30, 0), V(1.4, 1.5, 1.25), TOILE, C.feuille)
	Annexes.sac(m, sur(front, -3.1, -floor) * CF(0, 0, 0.6) * tourne(0, -20, 0), V(1.3, 1.4, 1.2), sombre(TOILE, 0.08), C.rouge)
	ecusson(m, sur(front, 0, high + 1.55) * CF(0, 0, -0.28), 0.95)
	Batir.lanterne(m, sur(front, 0.1, 3.9), 0.8)
end

-- Grenier à graines : colombages, meuble à tiroirs sous un auvent, potence dans le pignon
function objets.grainerie2(m)
	local w, d, stone, top = 10, 7, 1.2, 8.2
	local at = CF(0, 0, 0.9)
	Batir.soubassement(m, w, d, stone, at, { pas = 1.8 })
	m.mur:pave(V(w, top - stone, d), at * CF(0, (top + stone) / 2, 0), C.creme, { force = 0.4 })
	Batir.angles(m, w, d, top - 0.5, at, C.boisSombre, 0.75)
	local faces = Batir.faces(w, d, at)
	for i, face in faces do
		local half = (face[2] :: number) / 2
		for _, y in { stone + 0.22, 6.5, top - 0.5 } do
			Batir.poutre(m, { -half, y }, { half, y }, 0.46, face[1], C.boisSombre)
		end
		if i ~= 1 then
			for _, s in { -1, 1 } do
				Batir.poutre(m, { s * (half - 0.4), stone + 0.4 }, { s * half * 0.45, 6.3 }, 0.38, face[1], C.boisSombre)
				Batir.poutre(m, { s * half * 0.42, stone }, { s * half * 0.42, top - 0.5 }, 0.38, face[1], C.boisSombre)
			end
		end
	end
	local turned = at * tourne(0, 90, 0)
	local roof = { { 0, 5.2 }, { w / 2 + 1, 0 } }
	Batir.comble(m, d, w, top, roof, turned, C.rouge, { pignon = { m.mur, C.creme }, rangs = 5, large = 1.5, debord = 1 })
	local front = faces[1]
	-- Pignon : colombages, porte du grenier et potence
	for _, s in { -1, 1 } do
		Batir.poutre(m, { s * 1.35, top - 0.3 }, { s * 1.35, top + 2.9 }, 0.36, front[1], C.boisSombre)
		Batir.poutre(m, { s * 3.9, top }, { s * 1.5, top + 2.1 }, 0.36, front[1], C.boisSombre)
	end
	m.lisse:pave(V(2.3, 2.5, 0.12), sur(front, 0, top + 1.2) * CF(0, 0, -0.06), sombre(C.bois, 0.55), { uni = true })
	m.lisse:boule(V(1.7, 1, 0.7), sur(front, 0, top + 0.5), GRAIN, "caillou", { graine = 4, finesse = 0 })
	m.bois:pave(V(2.7, 0.3, 0.5), sur(front, 0, top + 2.6) * CF(0, 0, -0.1), C.creme, { axe = 1, arete = 0.06, uni = true })
	potence(m, sur(front, 0, top + 3.4), 2.6, 1.5)
	-- Meuble à graines et son auvent
	tiroirs(m, sur(front, -2.1, stone + 0.25) * CF(0, 0, -0.12), 5, 4, C.bois)
	Batir.auvent(m, sur(front, -2.1, 6.9) * CF(0, 0, -0.2), 5.4, 1.7, 0.9, C.feuille, { bandes = 5 })
	Batir.porte(m, sur(front, 2.9, 0), 2.4, 5, { couleur = C.turquoise, cintre = true, marche = true, vitre = true })
	Batir.lanterne(m, sur(front, 1, 5.3), 0.85)
	for i = 0, 1 do
		Annexes.sac(m, sur(front, -4.4 + i * 1.5, 0) * CF(0, 0, -0.9 - i * 0.12) * tourne(0, i * 35, 0), V(1.35, 1.2, 1.2), TOILE, nil, choix({ GRAIN, C.feuille }, i))
	end
	for _, i in { 2, 4 } do
		Batir.fenetre(m, sur(faces[i], 0, 4.4), 1.9, 2, { volets = C.feuille, fleurs = i })
	end
	ecusson(m, sur(front, 0.55, 7.35) * CF(0, 0, -0.4), 0.72)
end

-- Graineterie à deux étages : grand meuble, galerie, toit bleu et lanterneau
function objets.grainerie3(m)
	local w, d, stone, mid, top = 11, 7.4, 1.3, 6.9, 11.4
	local at = CF(0, 0, 0.9)
	Batir.soubassement(m, w, d, stone, at, { pas = 1.9 })
	m.mur:pave(V(w, mid - stone, d), at * CF(0, (mid + stone) / 2, 0), C.creme, { force = 0.35 })
	-- L'étage déborde sur une corniche à corbeaux
	local upper = at * CF(0, 0, -0.35)
	m.mur:pave(V(w + 0.7, top - mid, d + 0.7), upper * CF(0, (top + mid) / 2, 0), C.turquoise:Lerp(C.creme, 0.72), { force = 0.25 })
	Batir.angles(m, w, d, mid, at, C.boisSombre, 0.75)
	Batir.angles(m, w + 0.7, d + 0.7, top - mid - 0.5, upper, C.boisSombre, 0.7, mid)
	local low, high = Batir.faces(w, d, at), Batir.faces(w + 0.7, d + 0.7, upper)
	for i, face in low do
		Batir.poutre(m, { -(face[2] :: number) / 2, stone + 0.22 }, { (face[2] :: number) / 2, stone + 0.22 }, 0.44, face[1], C.boisSombre)
	end
	for i, face in high do
		local half = (face[2] :: number) / 2
		for _, y in { mid + 0.2, top - 0.6 } do
			Batir.poutre(m, { -half - 0.1, y }, { half + 0.1, y }, 0.56, face[1], C.boisSombre, 0.5)
		end
		for k = 0, if i % 2 == 1 then 5 else 3 do
			m.bois:pave(V(0.36, 0.5, 0.7), sur(face, -half + 0.7 + k * (half * 2 - 1.4) / (if i % 2 == 1 then 5 else 3), mid - 0.24) * CF(0, 0, 0.12), C.bois, { arete = 0.06, uni = true })
		end
		if i ~= 1 then
			for _, s in { -1, 1 } do
				Batir.poutre(m, { s * (half - 0.4), mid + 0.5 }, { s * half * 0.5, top - 0.8 }, 0.36, face[1], C.boisSombre)
			end
		end
	end
	local turned = upper * tourne(0, 90, 0)
	local roof = { { 0, 5.4 }, { w / 2 + 1.45, 0 } }
	local ridge = Batir.comble(m, d + 0.7, w + 0.7, top, roof, turned, C.bleu, { pignon = { m.mur, C.creme }, rangs = 5, large = 1.5, debord = 1 })
	Annexes.lanterneau(m, at * CF(0, ridge - 0.25, 0.8), 2, C.creme, C.bleu, 0)
	-- Rez-de-chaussée : porte, meuble à tiroirs, auvent, sacs ouverts
	local front, floor = low[1], high[1]
	tiroirs(m, sur(front, -2.3, stone + 0.25) * CF(0, 0, -0.12), 6, 4, C.bois)
	Batir.auvent(m, sur(front, -2.3, 6.7) * CF(0, 0, -0.55), 6, 1.6, 0.9, C.feuille, { bandes = 5 })
	Batir.porte(m, sur(front, 3.2, 0), 2.6, 5, { couleur = C.rouge, cintre = true, marche = true, vitre = true })
	Batir.lanterne(m, sur(front, 1.15, 5), 0.85)
	for i = 0, 2 do
		Annexes.sac(m, sur(front, -4.9 + i * 1.45, 0) * CF(0, 0, -0.95 - (i % 2) * 0.12) * tourne(0, i * 28, 0), V(1.3, 1.15 + (i % 2) * 0.2, 1.2), TOILE, nil, choix({ GRAIN, C.feuille, C.orange }, i))
	end
	-- Étage : fenêtres fleuries autour de la porte du grenier et de sa potence
	for _, x in { -3.7, 3.7 } do
		Batir.fenetre(m, sur(floor, x, 9.1), 1.7, 2.1, { volets = C.feuille, fleurs = 2 })
	end
	Batir.porte(m, sur(floor, 0, mid + 0.35), 2.2, 3.4, { couleur = C.feuille, double = true, saillie = 0.02 })
	potence(m, sur(floor, 0, top + 1.1), 2.5, 1.7)
	ecusson(m, sur(floor, 0, top + 2.7) * CF(0, 0, -0.28), 1.05)
	for _, s in { -1, 1 } do
		Batir.poutre(m, { s * 4.6, top - 0.1 }, { s * 1.9, top + 2.5 }, 0.36, floor[1], C.boisSombre)
	end
	for _, i in { 2, 4 } do
		Batir.fenetre(m, sur(low[i], 0, 4.2), 1.9, 2, { volets = C.rouge, fleurs = i })
		Batir.fenetre(m, sur(high[i], 0, 9.1), 1.7, 1.9, { cadre = C.creme })
	end
end

-- Serre adossée, pleine de jeunes plants. Origine : au pied du mur qui la porte ; elle s'étend vers +X
function objets.serre(m)
	local w, d, low, high = 5, 6.4, 5, 7
	Batir.soubassement(m, w, d, 1.3, CF(w / 2, 0, 0), { saillie = 0, pas = 1.7 })
	local frame = C.creme
	local function roof(x: number): number
		return high + (low - high) * x / w
	end
	local panes = 4
	for i = 0, panes do
		local z = -d / 2 + 0.15 + i * (d - 0.3) / panes
		m.bois:pave(V(0.2, low - 1.3, 0.2), CF(w - 0.12, (low + 1.3) / 2, z), frame, { axe = 2, uni = true })
		m.bois:tube({ V(0, high, z), V(w + 0.25, roof(w + 0.25), z) }, 0.24, frame, { pans = 4, uni = true })
	end
	for _, z in { -d / 2 + 0.15, d / 2 - 0.15 } do
		for i = 1, 2 do
			local x = i * w / 3
			m.bois:pave(V(0.18, roof(x) - 1.3, 0.18), CF(x, (roof(x) + 1.3) / 2, z), frame, { axe = 2, uni = true })
		end
		m.bois:pave(V(w, 0.2, 0.22), CF(w / 2, 3.4, z), frame, { axe = 1, uni = true })
		m.bois:pave(V(w, 0.24, 0.3), CF(w / 2, 1.36, z), frame, { axe = 1, uni = true })
		-- Vitres du pignon
		m.verre:face({ V(0, 1.4, z), V(w, 1.4, z), V(w, low, z), V(0, high, z) }, V(0, 0, math.sign(z)), C.vitre)
	end
	for _, y in { 1.36, 3.2, low } do
		m.bois:pave(V(0.26, 0.24, d), CF(w - 0.12, y, 0), frame, { axe = 3, uni = true })
	end
	m.verre:face({ V(w - 0.1, 1.4, -d / 2), V(w - 0.1, 1.4, d / 2), V(w - 0.1, low, d / 2), V(w - 0.1, low, -d / 2) }, V(1, 0, 0), C.vitre)
	m.verre:face({ V(0, high + 0.1, -d / 2 - 0.1), V(w + 0.2, roof(w + 0.2) + 0.1, -d / 2 - 0.1), V(w + 0.2, roof(w + 0.2) + 0.1, d / 2 + 0.1), V(0, high + 0.1, d / 2 + 0.1) }, V(0.4, 1, 0), C.vitre)
	-- Gradins de semis
	for tier = 0, 1 do
		local x, y = 3.7 - tier * 2.1, 1.7 + tier * 1.2
		m.bois:pave(V(1.8, 0.2, d - 0.9), CF(x, y, 0), C.boisClair, { uni = true })
		for _, z in { -d / 2 + 0.7, d / 2 - 0.7 } do
			m.bois:pave(V(1.4, y, 0.16), CF(x, y / 2, z), C.bois, { uni = true })
		end
		for i = 0, 4 do
			local z = -d / 2 + 0.95 + i * (d - 1.9) / 4
			m.lisse:pave(V(1.4, 0.36, 0.86), CF(x, y + 0.28, z), choix({ C.brique, C.orange }, i + tier), { haut = { 1.08, 1.08 }, uni = true })
			for k = 0, 1 do
				m.lisse:losange(V(0.6, 0.8 + ((i + k) % 3) * 0.16, 0.6), CF(x - 0.32 + k * 0.64, y + 0.78, z) * tourne(0, i * 40 + k * 20, 0), Batir.nuance(C.feuille, 0.94 + ((i + k) % 3) * 0.1), { uni = true })
			end
			if (i + tier) % 3 == 1 then
				m.lisse:losange(V(0.3, 0.26, 0.3), CF(x, y + 1.25, z), choix({ C.rouge, C.jaune, C.rose }, i), { uni = true })
			end
		end
	end
end

-- Étal à gradins sous sa toile : une caisse de graines s'y ajoute à chaque rang
function objets.etal(m)
	for _, x in { -2.35, 2.35 } do
		m.bois:pave(V(0.32, 5.3, 0.32), CF(x, 2.65, -1.2), C.boisSombre, { axe = 2, arete = 0.06, uni = true })
		m.bois:pave(V(0.32, 6.3, 0.32), CF(x, 3.15, 1.1), C.boisSombre, { axe = 2, arete = 0.06, uni = true })
		m.bois:contour({ P(-1.3, 0.4), P(1.2, 0.4), P(1.2, 2.5), P(0.1, 2.5), P(0.1, 1.4), P(-1.3, 1) }, 0.18, CF(x * 0.94, 0, 0) * tourne(0, -90, 0), C.bois, { uni = true })
	end
	for i, y in { 0.86, 2.3 } do
		m.bois:pave(V(4.6, 0.2, 1.3), CF(0, y, -0.7 + (i - 1) * 1.25), C.boisClair, { arete = 0.05, uni = true })
	end
	m.bois:pave(V(4.4, 1.9, 0.14), CF(0, 1.5, -0.02), C.bois, { uni = true })
	Batir.auvent(m, CF(0, 6.3, 1.2), 5.2, 3.1, 1, C.feuille, { bandes = 5 })
	m.lisse:pave(V(2.4, 1, 0.16), CF(0, 5.9, 1.24), C.creme, { arete = 0.05, uni = true })
	pousse(m, CF(0, 5.5, 1.1), 0.84, C.feuille)
end

-- Caisse de graines penchée vers l'allée ; ses graines, moulées en blanc, prennent leur couleur à la pose
function objets.bac(m)
	m.lisse:pave(V(1.36, 0.16, 1.06), CF(0, 0.1, 0), sombre(C.bois, 0.2), { uni = true })
	for _, s in { -1, 1 } do
		m.lisse:pave(V(0.12, 0.62, 1.1), CF(s * 0.66, 0.36, 0), C.bois, { uni = true })
		m.lisse:pave(V(1.4, 0.62, 0.12), CF(0, 0.36, s * 0.5), if s < 0 then C.boisClair else C.bois, { arete = 0.03, uni = true })
	end
	m.lisse:carreau(V(0.6, 0.36, 0.06), CF(0, 0.36, -0.58), C.creme, { uni = true })
	pousse(m, CF(0, 0.2, -0.62), 0.32, C.feuille, 0.04)
	m.toit:boule(V(1.26, 0.7, 0.96), CF(0, 0.6, 0), Batir.BLANC, "caillou", { graine = 3, finesse = 1 })
end

-- Silo à graines sur pieds : jauge vitrée, trémie, sac en remplissage
function objets.silo(m)
	for i = 0, 3 do
		local turn = tourne(0, i * 90 + 45, 0)
		m.lisse:tube({ turn * V(0, 0, -2.1), turn * V(0, 4.4, -1.75) }, 0.3, C.fer, { pans = 4, uni = true })
		m.lisse:tour({ { 0.44, 0 }, { 0.34, 0.3 }, { 0, 0.3 } }, turn * CF(0, 0, -2.1), C.pierre, { pans = 6, uni = true })
		m.lisse:tube({ turn * V(0, 1.1, -2), turn * tourne(0, 90, 0) * V(0, 3.4, -1.84) }, 0.13, C.acier, { pans = 3, uni = true, ouvert = true })
	end
	m.lisse:tour({ { 0.34, 1.9 }, { 0.38, 2.2 }, { 1.85, 4.1 }, { 1.95, 4.3 } }, CFrame.identity, C.acier, { pans = 12, uni = true })
	m.lisse:tour({ { 1.95, 4.3 }, { 1.95, 5.9, C.creme }, { 1.95, 6.9, C.turquoise }, { 1.95, 8.9 } }, CFrame.identity, C.turquoise, { pans = 12, uni = true })
	for _, y in { 4.3, 5.9, 6.9, 8.9 } do
		m.lisse:anneau(1.98, 0.17, CF(0, y, 0), TOLE, 12, 4, { uni = true })
	end
	m.lisse:tour({ { 2.3, 8.85 }, { 1.35, 9.9, C.rouge }, { 0.42, 10.6, C.creme }, { 0.42, 10.95, C.rouge }, { 0, 11.3 } }, CFrame.identity, C.rouge, { pans = 12, uni = true })
	-- Jauge : on voit les graines derrière la vitre
	m.lisse:pave(V(0.66, 3.7, 0.2), CF(1.1, 6.6, -1.58) * tourne(0, -34, 0), C.fer, { arete = 0.05, uni = true })
	m.lisse:pave(V(0.4, 2.3, 0.24), CF(1.1, 6, -1.6) * tourne(0, -34, 0), GRAIN, { uni = true })
	m.lisse:pave(V(0.4, 1, 0.24), CF(1.1, 7.7, -1.6) * tourne(0, -34, 0), C.vitre, { uni = true })
	pousse(m, CF(-0.2, 5.95, -1.98), 0.92, C.feuille)
	-- Trappe et sac
	m.lisse:pave(V(0.9, 0.16, 0.9), CF(0, 1.96, -0.1), C.jaune, { uni = true })
	Annexes.sac(m, CF(0, 0, 0), V(1.5, 1.5, 1.4), TOILE, nil, GRAIN)
	Annexes.echelle(m.lisse, V(-2.05, 0.2, 0), V(-2.05, 9, 0), 1, V(-1, 0, 0), C.fer, 0.14)
end

-- Dernier rang : une grande pousse dorée au sommet et des fanions
function objets.couronne(m)
	m.lisse:tour({ { 0.62, 0 }, { 0.5, 0.3 }, { 0.2, 0.42 }, { 0.16, 0.9 }, { 0, 0.9 } }, CFrame.identity, C.jaune, { pans = 8, uni = true })
	pousse(m, CF(0, 0.7, 0), 2.6, C.jaune, 0.34)
	for _, s in { -1, 1 } do
		m.lisse:losange(V(0.44, 0.44, 0.44), CF(s * 1.54, if s < 0 then 3.1 else 3.24, 0), LAITON, { uni = true })
	end
end

----------------------------------------------------------------------------------------------------
-- L'épouvantail et les doseurs d'engrais

-- Chemise et chapeau sont moulés en blanc : leur couleur vient à la pose
function objets.epouvantail(m)
	m.lisse:pave(V(0.42, 4.6, 0.42), CF(0, 2.3, 0.12), C.boisSombre, { axe = 2, arete = 0.06, uni = true })
	m.lisse:pave(V(5, 0.36, 0.36), CF(0, 4.5, 0.14), C.boisSombre, { axe = 1, arete = 0.05, uni = true })
	m.lisse:boule(V(1.9, 0.7, 1.7), CF(0, 0.12, 0.1), C.terre, "caillou", { graine = 2, finesse = 0 })
	local function brins(at: CFrame, count: number, size: number)
		for i = 0, count - 1 do
			m.lisse:losange(V(0.2, size, 0.2), at * tourne((i * 37 % 40) - 20, i * 71, (i - (count - 1) / 2) * 17) * CF(0, -size * 0.4, 0), choix({ C.paille, C.jaune, sombre(C.paille, 0.12) }, i), { uni = true })
		end
	end
	for _, s in { -1, 1 } do
		-- Jambes de toile rapiécées, paille aux chevilles
		m.lisse:pave(V(0.72, 1.9, 0.7), CF(s * 0.42, 2.05, 0) * tourne(0, 0, s * 5), C.jean, { arete = 0.12, force = 0.4 })
		m.lisse:pave(V(0.8, 0.24, 0.78), CF(s * 0.5, 1.2, 0) * tourne(0, 0, s * 5), C.jeanClair, { arete = 0.05, uni = true })
		brins(CF(s * 0.5, 1.1, 0), 4, 0.8)
		-- Manches, poignets et mains de paille
		m.mur:pave(V(1.7, 0.86, 0.84), CF(s * 1.55, 4.42, 0) * tourne(0, 0, s * 6), Batir.BLANC, { arete = 0.14, force = 0.3 })
		m.lisse:pave(V(0.2, 0.92, 0.9), CF(s * 2.36, 4.5, 0) * tourne(0, 0, s * 6), C.creme, { arete = 0.05, uni = true })
		brins(CF(s * 2.5, 4.5, 0) * tourne(0, 0, s * 100), 5, 0.9)
	end
	m.mur:pave(V(1.8, 1.9, 1.05), CF(0, 3.85, 0), Batir.BLANC, { arete = 0.18, haut = { 1.1, 1 }, force = 0.4 })
	m.lisse:pave(V(1.86, 0.26, 1.12), CF(0, 2.98, 0), C.boisClair, { arete = 0.05, uni = true })
	m.lisse:pave(V(0.5, 0.5, 0.08), CF(-0.45, 3.6, -0.54) * tourne(0, 0, 8), C.jaune, { uni = true })
	m.lisse:pave(V(0.44, 0.4, 0.08), CF(0.45, 2.1, -0.36) * tourne(0, 0, -10), C.rouge, { uni = true })
	for i = 0, 2 do
		m.lisse:cylindre(0.08, 0.17, CF(0.1, 3.35 + i * 0.5, -0.57) * DEVANT, C.creme, 6, { uni = true })
	end
	-- Foulard noué
	m.lisse:pave(V(1.3, 0.34, 1.1), CF(0, 4.92, -0.02), C.rouge, { arete = 0.1, haut = { 0.8, 0.8 }, uni = true })
	m.lisse:contour({ P(-0.5, 0), P(0.5, 0), P(0, -0.62) }, 0.12, CF(0, 4.86, -0.56) * tourne(14, 0, 0), C.rouge, { uni = true })
	-- Tête de toile, bien ronde ; yeux ronds, joues roses, nez carotte
	local head = CF(0, 5.86, -0.02) * tourne(0, 0, 4)
	m.lisse:boule(V(1.75, 1.7, 1.6), head, TOILE, "boule", { finesse = 1 })
	for _, s in { -1, 1 } do
		local eye = head * tourne(3, -s * 25, 0) * CF(0, 0.06, -0.8)
		m.lisse:cylindre(0.05, 0.32, eye * DEVANT, C.encre, 10, { uni = true })
		m.lisse:pave(V(0.11, 0.11, 0.03), eye * CF(0.06, 0.07, -0.035), clair(C.creme, 0.6), { uni = true })
		m.lisse:cylindre(0.05, 0.34, head * tourne(-16, -s * 40, 0) * CF(0, 0, -0.8) * DEVANT, C.rose, 8, { uni = true })
	end
	m.lisse:tour({ { 0.15, 0 }, { 0.09, 0.36 }, { 0, 0.6 } }, head * tourne(-6, 0, 0) * CF(0, 0, -0.76) * DEVANT, C.orange, { pans = 6, uni = true })
	-- Grand sourire cousu, relevé aux deux bouts
	local mouth = {}
	for i = -3, 3 do
		mouth[i + 4] = head * tourne(-27 + math.abs(i) ^ 1.6 * 2.1, -i * 9, 0) * V(0, 0, -0.815)
	end
	m.lisse:tube(mouth, 0.07, C.rougeSombre, { pans = 4, uni = true })
	for _, i in { -3, 3 } do
		m.lisse:pave(V(0.05, 0.2, 0.05), head * tourne(-15, -i * 9, 0) * CF(0, 0, -0.81) * tourne(0, 0, i * 8), C.rougeSombre, { uni = true })
	end
	brins(head * CF(-0.62, 0.4, 0.1) * tourne(0, 0, -30), 4, 0.8)
	brins(head * CF(0.62, 0.4, 0.1) * tourne(0, 0, 30), 4, 0.8)
	-- Chapeau cabossé, son ruban et une fleur
	local hat = head * CF(0, 0.58, 0) * tourne(-5, 0, -6)
	m.toit:tour({ { 0, -0.1 }, { 1.5, 0 }, { 1.56, 0.1 }, { 0.86, 0.22 }, { 0.72, 0.95 }, { 0.36, 1.35 }, { 0, 1.3 } }, hat, Batir.BLANC, { pans = 10, uni = true })
	m.lisse:tour({ { 0.88, 0.22 }, { 0.83, 0.5 } }, hat, C.rougeSombre, { pans = 10, uni = true })
	local bloom = hat * CF(0.44, 0.42, -0.78) * tourne(0, -28, 0)
	for i = 0, 4 do
		m.lisse:losange(V(0.2, 0.3, 0.12), bloom * tourne(0, 0, i * 72) * CF(0, 0.18, 0), C.creme, { uni = true })
	end
	m.lisse:losange(V(0.2, 0.2, 0.2), bloom * CF(0, 0, -0.06), C.orange, { uni = true })
	-- Un corbeau, pas du tout effrayé
	local crow = CF(-1.75, 4.86, 0) * tourne(0, 35, 0)
	m.lisse:pave(V(0.5, 0.5, 0.86), crow * CF(0, 0.34, 0) * tourne(18, 0, 0), C.encre, { arete = 0.13, uni = true })
	m.lisse:pave(V(0.42, 0.42, 0.44), crow * CF(0, 0.76, -0.3), clair(C.encre, 0.08), { arete = 0.11, uni = true })
	m.lisse:pave(V(0.16, 0.34, 0.16), crow * CF(0, 0.74, -0.62) * tourne(-90, 0, 0), C.jaune, { haut = { 0.3, 0.3 }, uni = true })
	m.lisse:pave(V(0.32, 0.1, 0.5), crow * CF(0, 0.2, 0.56) * tourne(24, 0, 0), C.encre, { uni = true })
	for _, s in { -1, 1 } do
		m.lisse:pave(V(0.05, 0.1, 0.1), crow * CF(s * 0.21, 0.82, -0.36), C.creme, { uni = true })
	end
end

-- Doseur d'engrais : cuve verte sur trépied, jauge, et sa crosse au-dessus de la parcelle
function objets.engrais(m)
	m.lisse:tour({ { 0.95, 0 }, { 0.84, 0.24 }, { 0, 0.24 } }, CFrame.identity, C.pierre, { pans = 9 })
	for i = 0, 2 do
		local turn = tourne(0, i * 120, 0)
		m.lisse:tube({ turn * V(0, 0.2, -0.72), turn * V(0, 1.6, -0.52) }, 0.16, C.fer, { pans = 4, uni = true })
	end
	m.lisse:tour({ { 0.18, 0.9 }, { 0.22, 1.1 }, { 0.72, 1.6 }, { 0.74, 2.8 }, { 0.5, 3.15, C.creme }, { 0.24, 3.24 }, { 0.24, 3.4 }, { 0, 3.4 } }, CFrame.identity, C.feuille, { pans = 10, uni = true })
	for _, y in { 1.62, 2.78 } do
		m.lisse:anneau(0.75, 0.13, CF(0, y, 0), C.creme, 10, 4, { uni = true })
	end
	pousse(m, CF(0, 1.72, -0.76), 0.72, C.creme, 0.08)
	m.lisse:pave(V(0.18, 1, 0.14), CF(0.62, 2.2, -0.42) * tourne(0, -56, 0), C.jaune, { uni = true })
	-- La crosse et son pommeau, vers la parcelle
	m.lisse:tube({ V(0, 1, 0), V(0, 0.75, -0.5), V(-0.55, 0.75, -0.8), V(-0.55, 2.4, -1.05), V(-0.55, 2.75, -1.7), V(-0.55, 2.35, -2.15) }, 0.17, C.turquoise, { rayon = 0.3, segments = 2, pans = 5, uni = true })
	m.lisse:tour({ { 0.34, 0 }, { 0.3, 0.12 }, { 0.12, 0.3 }, { 0, 0.32 } }, CF(-0.55, 2.1, -2.3) * tourne(-28, 0, 0), C.turquoise, { pans = 8, uni = true })
	for i = 0, 2 do
		m.lisse:losange(V(0.12, 0.26, 0.12), CF(-0.75 + i * 0.2, 1.75 - (i % 2) * 0.24, -2.44 - i * 0.04), clair(C.feuille, 0.35), { uni = true })
	end
	Annexes.volant(m.lisse, CF(-0.55, 1.3, -1.02) * DEVANT, 0.26, C.rouge)
end

----------------------------------------------------------------------------------------------------
-- Le râtelier du fermier

-- L'abri, son établi et les manches ; les fers viennent à part, à la couleur de leur rang
function objets.ratelier(m)
	for _, x in { -3.6, 3.6 } do
		m.bois:pave(V(0.5, 6.3, 0.5), CF(x, 3.15, 0.7), C.boisSombre, { axe = 2, arete = 0.08, force = 0.4 })
		m.pierre:pave(V(1, 0.44, 1), CF(x, 0.22, 0.7), C.pierre, { arete = 0.1 })
		m.bois:tube({ V(x, 4.4, 0.7), V(x, 6.1, -0.8) }, 0.28, C.boisSombre, { pans = 4, uni = true })
	end
	-- Fond en planches, deux lisses à crochets
	Batir.planches(m.bois, 7, 3.7, CF(0, 1.5, 0.86), C.boisClair, { large = 0.9, fond = true })
	for _, y in { 2.1, 4.5 } do
		m.bois:pave(V(7.4, 0.32, 0.3), CF(0, y, 0.6), C.bois, { axe = 1, arete = 0.05, uni = true })
	end
	Batir.toit(m, 8.6, { { 0, 1.35 }, { 1.9, 0 } }, CF(0, 5.5, 0.1), C.rouge, { rive = 0.36, rangs = 2, large = 1.2 })
	for i, x in { 2.5, -0.35 } do
		m.lisse:pave(V(0.5, 0.14, 0.4), CF(x, 4.52 - (i - 1) * 0.5, 0.36), C.fer, { uni = true })
	end
	-- Manche de la houe et de la faucille
	m.bois:tube({ V(2.5, 0.5, 0.2), V(2.5, 4.9, 0.42) }, 0.24, C.boisClair, { pans = 6, uni = true })
	m.lisse:cylindre(0.5, 0.32, CF(2.5, 0.75, 0.21), C.rouge, 6, { uni = true })
	m.bois:tube({ V(-0.35, 1.9, 0.34), V(-0.35, 3, 0.36) }, 0.3, C.boisClair, { pans = 6, uni = true })
	for i = 0, 1 do
		m.lisse:cylindre(0.12, 0.36, CF(-0.35, 2.15 + i * 0.5, 0.35), C.rouge, 6, { uni = true })
	end
	-- Le seau : douelles et anse
	local pail = CF(-2.7, 0, -0.35)
	for i = 0, 7 do
		m.lisse:tour({ { 0.62, 0.06 }, { 0.84, 1.5 } }, pail, choix({ C.bois, C.boisClair, C.bois:Lerp(C.boisClair, 0.5) }, i), { pans = 1, de = i * 45, a = i * 45 + 45, ouvert = true, tranches = false, uni = true })
	end
	m.lisse:tour({ { 0.84, 1.5 }, { 0.74, 1.5 }, { 0.7, 1.2 } }, pail * tourne(0, 22.5, 0), C.boisClair, { pans = 8, uni = true, ouvert = true })
	m.lisse:tour({ { 0.76, 1.3 }, { 0, 1.31 } }, pail * tourne(0, 22.5, 0), C.eau, { pans = 8, uni = true, ouvert = true })
	m.lisse:tube({ pail * V(-0.82, 1.4, 0), pail * V(-0.7, 2.3, 0.1), pail * V(0.7, 2.3, 0.1), pail * V(0.82, 1.4, 0) }, 0.1, C.fer, { rayon = 0.4, segments = 2, pans = 4, uni = true })
	m.lisse:cylindre(0.8, 0.22, pail * CF(0, 2.3, 0.1) * COUCHE, C.boisClair, 6, { uni = true })
	-- Le semoir à roue : brancards, roue et béquille
	local drill = CF(0.95, 0, -0.75)
	for _, s in { -1, 1 } do
		m.bois:tube({ drill * V(s * 0.26, 0.62, -0.9), drill * V(s * 0.34, 0.95, -0.1), drill * V(s * 0.5, 2.5, 1) }, 0.16, C.bois, { pans = 5, uni = true })
	end
	m.lisse:tour({ { 0.4, -0.12 }, { 0.6, -0.1 }, { 0.62, 0.1 }, { 0.4, 0.12 } }, drill * CF(0, 0.62, -0.9) * COUCHE, C.fer, { pans = 11, boucle = true, uni = true })
	for i = 0, 2 do
		m.lisse:pave(V(0.1, 1, 0.1), drill * CF(0, 0.62, -0.9) * tourne(i * 60, 0, 0), C.rouge, { uni = true })
	end
	m.lisse:cylindre(0.34, 0.26, drill * CF(0, 0.62, -0.9) * COUCHE, C.jaune, 6, { uni = true })
	m.lisse:tube({ drill * V(0, 0.8, 0.2), drill * V(0, 0.05, 0.1) }, 0.16, C.fer, { pans = 4, uni = true })
	Batir.lanterne(m, CF(-3.6, 4.6, 0.45), 0.7)
end

-- Les fers, moulés en blanc
function objets.houe(m)
	local neck = CF(2.5, 4.9, 0.42)
	m.toit:cylindre(0.5, 0.34, neck * CF(0, -0.1, 0), Batir.nuance(Batir.BLANC, 0.7), 7, { uni = true })
	m.toit:tube({ neck * V(0, 0.1, 0), neck * V(0, 0.34, -0.2), neck * V(0, 0.2, -0.62) }, 0.2, Batir.nuance(Batir.BLANC, 0.7), { pans = 5, uni = true })
	m.toit:contour({ P(-0.72, 0), P(0.72, 0), P(0.92, -1.05), P(-0.92, -1.05) }, 0.12, neck * CF(0, 0.32, -0.66) * tourne(16, 0, 0), Batir.BLANC, { arete = 0.04, uni = true })
	m.toit:pave(V(1.8, 0.12, 0.16), neck * CF(0, 0.32, -0.66) * tourne(16, 0, 0) * CF(0, -1.04, 0), Batir.nuance(Batir.BLANC, 1), { uni = true })
end

function objets.faucille(m)
	local at = CF(-0.35, 3, 0.36)
	m.toit:cylindre(0.3, 0.38, at, Batir.nuance(Batir.BLANC, 0.7), 7, { uni = true })
	-- Lame en croissant
	local outer, inner = {}, {}
	for i = 0, 8 do
		local angle = math.rad(-70 + i * 26)
		local thick = 0.36 * math.sin(math.rad(18 + i * 20))
		table.insert(outer, P(math.cos(angle) * 0.95, math.sin(angle) * 0.95))
		table.insert(inner, 1, P(math.cos(angle) * (0.95 - thick), math.sin(angle) * (0.95 - thick)))
	end
	local shape = {}
	for _, list in { outer, inner } do
		for _, p in list do
			table.insert(shape, p)
		end
	end
	m.toit:contour(shape, 0.09, at * CF(-0.34, 1.02, -0.06), Batir.BLANC, { uni = true })
end

function objets.cerclage(m)
	local pail = CF(-2.7, 0, -0.35)
	for _, y in { 0.34, 1.1 } do
		m.toit:anneau(0.62 + 0.22 * y / 1.44 + 0.04, 0.15, pail * CF(0, y, 0), Batir.nuance(Batir.BLANC, 0.86), 8, 4, { uni = true })
	end
	m.toit:anneau(0.86, 0.18, pail * CF(0, 1.5, 0), Batir.BLANC, 8, 4, { uni = true })
end

function objets.tremie(m)
	local drill = CF(0.95, 0, -0.75)
	m.toit:pave(V(0.62, 0.9, 0.62), drill * CF(0, 1.5, 0.05), Batir.BLANC, { haut = { 1.6, 1.5 }, arete = 0.06, uni = true })
	m.toit:pave(V(1.1, 0.16, 1.04), drill * CF(0, 1.98, 0.05), Batir.nuance(Batir.BLANC, 0.8), { arete = 0.04, uni = true })
end

----------------------------------------------------------------------------------------------------
-- La maison du fermier, en trois allures

-- Un rondin et ses deux bouts clairs, le long de X
local function rondin(m: any, cf: CFrame, length: number, diam: number, color: Color3)
	m.bois:tour({ { diam * 0.4, -length / 2 }, { diam / 2, -length / 2 + 0.06 }, { diam / 2, length / 2 - 0.06, clair(C.boisClair, 0.2) }, { diam * 0.4, length / 2 } }, cf * COUCHE, color, { pans = 8, uni = true })
end

-- Tas de bûches entre deux piquets. cf : au sol, au milieu, contre le mur
local function bucher(m: any, cf: CFrame, cols: number, rows: number)
	for r = 0, rows - 1 do
		for c = 0, cols - 1 - r % 2 do
			local at = cf * CF(-cols * 0.31 + 0.31 + c * 0.62 + (r % 2) * 0.31, 0.32 + r * 0.54, -0.6) * DEVANT
			m.bois:tour({ { 0.3, -0.55, C.tronc }, { 0.3, 0.55, clair(C.boisClair, 0.15) }, { 0, 0.56 } }, at * tourne(0, (r * 3 + c) * 40, 0), C.tronc, { pans = 6, uni = true })
		end
	end
	for _, s in { -1, 1 } do
		m.bois:pave(V(0.2, rows * 0.54 + 0.5, 0.2), cf * CF(s * (cols * 0.31 + 0.12), (rows * 0.54 + 0.5) / 2, -0.6), C.boisSombre, { uni = true })
	end
end

-- Cabane de rondins au toit de chaume
function objets.maison1(m)
	local w, d, stone, top = 10, 7, 0.9, 6.4
	local at = CF(0, 0, 0.9)
	Batir.soubassement(m, w + 0.3, d + 0.3, stone, at, { pas = 1.9 })
	m.lisse:pave(V(w - 0.5, top - stone, d - 0.5), at * CF(0, (top + stone) / 2, 0), sombre(C.bois, 0.5), { uni = true })
	local rows = 7
	local step = (top - stone) / rows
	for i = 0, rows - 1 do
		local y = stone + (i + 0.5) * step
		for k, z in { -d / 2, d / 2 } do
			rondin(m, at * CF(0, y, z), w + 1.1, step + 0.08, choix({ C.bois, C.bois:Lerp(C.boisClair, 0.35), sombre(C.bois, 0.08) }, i * 2 + k))
		end
		for k, x in { -w / 2, w / 2 } do
			-- Le dernier s'arrête sous le chaume
			local last = i == rows - 1
			rondin(m, at * CF(x, y + step * (if last then 0 else 0.5), 0) * tourne(0, 90, 0), if last then d - 0.6 else d + 1.1, step + 0.08, choix({ C.bois:Lerp(C.boisClair, 0.2), C.bois, sombre(C.bois, 0.06) }, i + k))
		end
	end
	local roof = { { 0, 4.3 }, { d / 2 + 1.2, 0 } }
	Batir.tympans(m, w, d, top, roof, at, sombre(C.bois, 0.5))
	Batir.comble(m, w, d, top, roof, at, C.paille, { chaume = true, rive = 0.5, rives = C.bois, pignon = { m.bois, C.boisClair }, debord = 1.1 })
	local front = Batir.faces(w + 0.6, d + 0.6, at)[1]
	Batir.porte(m, sur(front, -1.6, 0.1), 2.7, 5, { bois = C.boisSombre, cadre = C.boisClair, marche = true })
	Batir.fenetre(m, sur(front, 2.3, 3.7), 2, 2, { volets = C.rouge, fleurs = 1, cadre = C.creme })
	Batir.lanterne(m, sur(front, 0.35, 4.6), 0.85)
	Batir.cheminee(m, CF(w / 2 + 1.3, 0, 1.2), V(2.2, 10.6, 2.4), C.pierre, 1)
	bucher(m, sur(front, 4.2, 0) * CF(0, 0, 0.1), 3, 4)
end

-- Maisonnette à colombages, toit de tuiles et porche fleuri
function objets.maison2(m)
	local w, d, stone, top = 11, 7, 1.2, 7.6
	local at = CF(0, 0, 0.9)
	Batir.soubassement(m, w, d, stone, at)
	m.mur:pave(V(w, top - stone, d), at * CF(0, (top + stone) / 2, 0), C.creme, { force = 0.4 })
	Batir.angles(m, w, d, top - 0.55, at, C.boisSombre, 0.8)
	local faces = Batir.faces(w, d, at)
	for i, face in faces do
		local half = (face[2] :: number) / 2
		for _, y in { stone + 0.22, top - 0.5 } do
			Batir.poutre(m, { -half, y }, { half, y }, 0.48, face[1], C.boisSombre)
		end
		local posts: { number } = if i % 2 == 1 then { -3.4, 0.2, 3.4 } else { -1.6, 1.6 }
		for _, x in posts do
			if i ~= 1 or x ~= 0.2 then
				Batir.poutre(m, { x, stone }, { x, top - 0.4 }, 0.4, face[1], C.boisSombre)
			end
		end
		for _, s in { -1, 1 } do
			Batir.poutre(m, { s * (half - 0.35), stone + 0.4 }, { s * (if i % 2 == 1 then 3.5 else 1.7), top - 0.7 }, 0.36, face[1], C.boisSombre)
		end
	end
	local roof = { { 0, 4.8 }, { d / 2 + 1.2, 0 } }
	Batir.comble(m, w, d, top, roof, at, C.rouge, { pignon = { m.mur, C.creme }, rangs = 4, large = 1.6, debord = 1 })
	local front = faces[1]
	Batir.porte(m, sur(front, -1.7, 0), 2.6, 5, { couleur = C.bleu, cintre = true, vitre = true, marche = true })
	Batir.fenetre(m, sur(front, 1.8, 4.3), 2.1, 2.1, { volets = C.bleu, fleurs = 3 })
	for _, i in { 2, 4 } do
		Batir.fenetre(m, sur(faces[i], 0, 4.3), 1.9, 2, { volets = C.bleu, fleurs = i })
	end
	-- Porche : deux poteaux tournés et leur petit toit
	local porch = sur(front, -1.7, 6.35)
	for _, s in { -1, 1 } do
		m.bois:tube({ porch * V(s * 1.8, -1.7, 0.1), porch * V(s * 1.8, 0, -1.4) }, 0.3, C.boisSombre, { pans = 4, uni = true })
		m.bois:pave(V(0.3, 0.3, 1.9), porch * CF(s * 1.8, 0, -0.85), C.boisSombre, { axe = 3, uni = true })
	end
	Batir.toit(m, 1.9, { { 0, 1.2 }, { 2.25, 0 } }, porch * CF(0, 0.1, -0.95) * tourne(0, 90, 0), C.rouge, { rive = 0.32, rangs = 2, large = 0.95 })
	Batir.lucarne(m, at * CF(2, top + 0.5, -d / 2 + 0.6), 2.4, 1.9, 2.4, C.creme, C.rouge, { poteaux = C.boisSombre })
	Batir.cheminee(m, at * CF(-3.6, top + 1.6, 1.6), V(1.5, 4.6, 1.5), C.brique, 1)
	Batir.lierre(m, { { -4.9, 1.8, 1.5 }, { -5.1, 3.2, 1.6 }, { -4.8, 4.6, 1.4 }, { -5.2, 5.8, 1.2 } }, front[1], C.rose)
	-- Banc sous la fenêtre
	local bench = sur(front, 1.8, 0) * CF(0, 0, -0.9)
	m.bois:pave(V(3, 0.2, 0.9), bench * CF(0, 1.4, 0), C.boisClair, { arete = 0.06, uni = true })
	for _, s in { -1, 1 } do
		m.bois:pave(V(0.24, 1.3, 0.76), bench * CF(s * 1.2, 0.65, 0), C.boisSombre, { uni = true })
	end
end

-- Belle demeure : étage à balcon, avancée vitrée, toit bleu et girouette
function objets.maison3(m)
	local w, d, stone, mid, top = 12, 7, 1.3, 6.9, 11.2
	local at = CF(0, 0, 0.9)
	Batir.soubassement(m, w, d, stone, at)
	m.mur:pave(V(w, mid - stone, d), at * CF(0, (mid + stone) / 2, 0), C.creme, { force = 0.35 })
	m.mur:pave(V(w, top - mid, d), at * CF(0, (top + mid) / 2, 0), clair(C.bleuClair, 0.62), { force = 0.2 })
	Batir.angles(m, w, d, top - 0.55, at, C.boisSombre, 0.8)
	local faces = Batir.faces(w, d, at)
	for i, face in faces do
		local half = (face[2] :: number) / 2
		for _, y in { stone + 0.22, mid, top - 0.5 } do
			Batir.poutre(m, { -half - 0.1, y }, { half + 0.1, y }, if y == mid then 0.6 else 0.46, face[1], C.boisSombre, if y == mid then 0.5 else nil)
		end
		if i ~= 1 then
			for _, s in { -1, 1 } do
				Batir.poutre(m, { s * (half - 0.4), mid + 0.4 }, { s * (half - 2), top - 0.7 }, 0.36, face[1], C.boisSombre)
			end
		end
	end
	local roof = { { 0, 4.9 }, { d / 2 + 1.2, 0 } }
	local ridge = Batir.comble(m, w, d, top, roof, at, C.bleu, { pignon = { m.mur, C.creme }, rangs = 4, large = 1.6, debord = 1 })
	local front = faces[1]
	-- Rez-de-chaussée : porte et baie vitrée en avancée
	Batir.porte(m, sur(front, -2.4, 0), 2.7, 5, { couleur = C.rouge, cintre = true, vitre = true, marche = true })
	Batir.lanterne(m, sur(front, -0.35, 5), 0.85)
	local bay = sur(front, 3, 0)
	m.pierre:pave(V(4.2, 2.2, 1), bay * CF(0, 1.1, -0.4), C.pierre, { arete = 0.1, force = 0.4 })
	m.mur:pave(V(3.9, 3.6, 0.8), bay * CF(0, 4, -0.35), C.creme, { uni = true })
	for _, x in { -1, 1 } do
		Batir.fenetre(m, bay * CF(x * 0.96, 3.95, -0.75), 1.35, 2.5, { carreaux = { 2, 3 }, appui = false })
	end
	Batir.toit(m, 4.4, { { 0, 0.9 }, { 1.2, 0 } }, bay * CF(0, 5.9, -0.1), C.bleu, { rive = 0.26, rangs = 1, large = 1.1 })
	Batir.jardiniere(m, bay * CF(0, 2.3, -0.9), 3.6, 4)
	-- Balcon sur ses consoles
	local deck = sur(front, -2.4, mid + 0.2)
	m.bois:pave(V(4.6, 0.26, 1.7), deck * CF(0, 0, -0.95), C.boisClair, { arete = 0.05, uni = true })
	for _, s in { -1, 1 } do
		m.bois:tube({ deck * V(s * 1.9, -1.5, -0.05), deck * V(s * 1.9, -0.1, -1.5) }, 0.28, C.boisSombre, { pans = 4, uni = true })
		Batir.gardeCorps(m, deck * V(s * 2.2, 0.12, -0.2), deck * V(s * 2.2, 0.12, -1.7), 1.5, C.creme)
	end
	Batir.gardeCorps(m, deck * V(-2.2, 0.12, -1.7), deck * V(2.2, 0.12, -1.7), 1.5, C.creme)
	Batir.jardiniere(m, deck * CF(0, 1.1, -1.8), 3, 2)
	Batir.porte(m, deck * CF(0, 0.12, 0), 2, 3.3, { couleur = C.bleu, double = true, saillie = 0.02 })
	Batir.fenetre(m, sur(front, 3, 9.1), 2, 2.1, { volets = C.rouge, fleurs = 1 })
	for _, i in { 2, 4 } do
		Batir.fenetre(m, sur(faces[i], 0, 4.2), 2, 2.1, { volets = C.rouge, fleurs = i })
		Batir.fenetre(m, sur(faces[i], 0, 9.1), 1.8, 1.9, { volets = C.rouge })
	end
	Batir.cheminee(m, at * CF(3.8, top + 1.6, 1.6), V(1.7, 4.9, 1.6), C.brique, 2)
	Annexes.girouette(m, at * CF(-3.4, ridge + 0.1, 0), 0.75)
	Batir.lierre(m, { { -5.3, 1.8, 1.6 }, { -5.6, 3.3, 1.7 }, { -5.2, 4.8, 1.5 }, { -5.6, 6.3, 1.5 }, { -5.3, 7.9, 1.3 } }, front[1], C.rose)
end

-- Petit jardin du fermier : clôture blanche, carottes et choux bien rangés. Origine : au milieu, au sol
function objets.potager(m)
	local w, d = 5.6, 7
	m.terre:pave(V(w - 0.8, 0.34, d - 0.8), CF(0, 0.12, 0), C.terre, { arete = 0.1 })
	for row = 0, 2 do
		local x = -1.6 + row * 1.6
		m.terre:pave(V(0.9, 0.3, d - 1.4), CF(x, 0.36, 0), sombre(C.terre, 0.12), { haut = { 0.6, 0.96 }, uni = true })
		for i = 0, 4 do
			local at = CF(x, 0.5, -2.3 + i * 1.15)
			if row == 1 then
				m.lisse:boule(V(0.95, 0.7, 0.95), at * CF(0, 0.24, 0), Batir.nuance(C.feuille, 1 + (i % 2) * 0.12), "feuillage", { graine = i + 1, finesse = 0 })
			else
				m.lisse:tour({ { 0.2, 0 }, { 0.24, 0.16 }, { 0, 0.2 } }, at, C.orange, { pans = 6, uni = true })
				for k = 0, 2 do
					m.lisse:losange(V(0.12, 0.7, 0.16), at * tourne(0, k * 120 + i * 30, 0) * tourne(24, 0, 0) * CF(0, 0.42, 0), choix({ C.feuille, clair(C.feuille, 0.12) }, k), { uni = true })
				end
			end
		end
	end
	-- Piquets blancs à pointe, ouverts vers -Z
	for _, face in Batir.faces(w, d, CFrame.identity) do
		local wide = face[2] :: number
		for _, y in { 0.7, 1.5 } do
			m.lisse:pave(V(wide, 0.16, 0.1), (face[1] :: CFrame) * CF(0, y, 0.06), C.creme, { uni = true })
		end
		local n = math.round(wide / 0.72)
		for i = 0, n - 1 do
			m.lisse:contour({ P(-0.2, 0), P(0.2, 0), P(0.2, 1.75), P(0, 2.05), P(-0.2, 1.75) }, 0.12, (face[1] :: CFrame) * CF(-wide / 2 + (i + 0.5) * wide / n, 0.1, -0.05), C.creme, { uni = true })
		end
	end
end

----------------------------------------------------------------------------------------------------
-- Pose

local function poser(parent: Instance, name: string, cf: CFrame, o: any?): { [string]: BasePart }
	local options = o or {}
	local parts = Bloc.moule(parent, "abord:" .. name, cf, objets[name], {
		fondre = options.fondre or TOUT,
		echelle = options.echelle,
		teinte = options.teinte,
		ombre = options.ombre,
	})
	if parts.lumiere then
		parts.lumiere:AddTag("Lampe")
	end
	if parts.verre and name ~= "serre" then
		parts.verre:AddTag("Fenetre")
	end
	return parts
end

local function obstacle(parent: Instance, cf: CFrame, width: number, height: number, depth: number)
	Bloc.mur(parent, V(width, height, depth), cf * CF(0, height / 2, 0), Enum.Material.Wood)
end

local function rarete(index: number): Color3
	return Color3.fromRGB(table.unpack(Config.Rarities[index].color))
end

-- Réserve de graines du joueur, rank de 0 à 6 : le bâtiment grandit tous les deux rangs ; l'étal gagne une caisse à chaque
-- rang ; un silo arrive au troisième, un autre au cinquième, la serre au quatrième et la pousse dorée au dernier
function Abords.grainerie(parent: Instance, cf: CFrame, rank: number)
	local look = if rank >= 4 then 3 elseif rank >= 2 then 2 else 1
	poser(parent, "grainerie" .. look, cf, { fondre = PIERRE })
	local width, height = ({ 8, 10, 11 })[look], ({ 8, 9, 12 })[look]
	obstacle(parent, cf * CF(0, 0, 0.9), width + 0.4, height, 7.2)
	if rank >= 1 then
		local stand = cf * CF(-8.9, 0, 0.4)
		poser(parent, "etal", stand)
		obstacle(parent, stand, 5, 3.4, 2.6)
		for i = 1, rank do
			local col, row = (i - 1) % 3, (i - 1) // 3
			local tint = if i <= 2 then GRAIN else rarete((i - 1) // 2 + 1)
			poser(parent, "bac", stand * CF((col - 1) * 1.48, 0.94 + row * 1.44, -0.72 + row * 1.25) * tourne(-9, 0, 0), { teinte = { toit = tint }, ombre = false, fondre = PIERRE })
		end
	end
	if rank >= 3 then
		local bin = cf * CF(-14, 0, 0.9)
		poser(parent, "silo", bin)
		obstacle(parent, bin, 4.4, 9, 4.4)
	end
	if rank >= 5 then
		local bin = cf * CF(-18.8, 0, 0.7)
		poser(parent, "silo", bin * tourne(0, 14, 0), { echelle = 1.16 })
		obstacle(parent, bin, 5, 10, 5)
	end
	if rank >= 4 then
		local glass = cf * CF(width / 2, 0, 0.9)
		poser(parent, "serre", glass, { fondre = PIERRE })
		obstacle(parent, glass * CF(2.5, 0, 0), 5, 6, 6.4)
	end
	if rank >= 6 then
		poser(parent, "couronne", cf * CF(0, 18.8, 1.7), { ombre = false })
	end
end

-- Les fers du râtelier : acier, turquoise, puis or
local FERS = { clair(C.acier, 0.3), C.turquoise, C.jaune }

function Abords.ratelier(parent: Instance, cf: CFrame, ranks: { [string]: number })
	poser(parent, "ratelier", cf)
	obstacle(parent, cf * CF(0, 0, 0.7), 7.6, 6, 1)
	obstacle(parent, cf * CF(-0.9, 0, -0.5), 5.4, 2, 1.8)
	for name, key in { houe = "farmerHoe", tremie = "farmerSeed", faucille = "farmerSickle", cerclage = "farmerCan" } do
		poser(parent, name, cf, { teinte = { toit = FERS[math.clamp((ranks[key] or 0) + 1, 1, #FERS)] }, ombre = false, fondre = { "bois" } })
	end
end

-- Chemise et chapeau changent avec l'engrais ; un doseur par rang au bord des parcelles
function Abords.epouvantail(parent: Instance, cf: CFrame, speed: number)
	poser(parent, "epouvantail", cf, {
		fondre = { "bois", "metal", "pierre", "terre" },
		teinte = { mur = if speed >= 3 then C.bleu else C.rouge, toit = if speed >= 5 then C.jaune else C.cuir },
	})
	obstacle(parent, cf, 1.8, 6, 1.2)
end

function Abords.doseur(parent: Instance, cf: CFrame)
	poser(parent, "engrais", cf)
	obstacle(parent, cf, 1.7, 3.2, 1.7)
end

-- La maison grandit avec la vitesse du fermier, rank de 0 à 5 ; ses étoiles sont au tableau d'honneur
function Abords.maison(parent: Instance, cf: CFrame, rank: number)
	local look = if rank >= 4 then 3 elseif rank >= 2 then 2 else 1
	poser(parent, "maison" .. look, cf, { fondre = PIERRE })
	obstacle(parent, cf * CF(0, 0, 0.9), ({ 10.6, 11.4, 12.4 })[look], ({ 7, 8, 11.6 })[look], 7.4)
	if look == 1 then
		obstacle(parent, cf * CF(6.3, 0, 1.2), 2.4, 10, 2.6)
	end
	Bloc.fumee(parent, cf * CF(V(table.unpack(({ { 6.3, 11.4, 1.2 }, { -3.6, 14.6, 2.5 }, { 3.8, 18.4, 2.5 } })[look]))), 0.8)
	if rank >= 1 then
		poser(parent, "potager", cf * CF(-10.4, 0, 0.6), { ombre = false })
	end
	Annexes.honneur(parent, cf * CF(9.8, 0, -1.2) * tourne(0, -12, 0), rank)
end

-- Tous les abords. farm : centre de la ferme, au sol ; ranks : améliorations du champ ; seeds : rang de la réserve de graines
function Abords.build(parent: Instance, farm: CFrame, ranks: { [string]: number }, owned: any, seeds: number)
	local edge = Config.Farm.edge
	local function at(spot: { number }): CFrame
		return farm * CF(spot[1], 0, spot[2]) * tourne(0, 90, 0)
	end
	local function rank(key: string): number
		return ranks[key] or 0
	end
	Abords.grainerie(parent, at(edge.seeds), seeds)
	Annexes.presse(parent, at(edge.press), rank("compactor") + 1)
	Annexes.sortie(parent, at(edge.output), rank("output"))
	Abords.epouvantail(parent, at(edge.scarecrow), rank("speed"))
	for i = 1, rank("speed") do
		Abords.doseur(parent, at({ edge.fertilizer.x, edge.fertilizer.z[i] }))
	end
	Abords.ratelier(parent, at(edge.tools), ranks)
	if owned.farmer then
		Abords.maison(parent, at(edge.farmer), rank("worker"))
	end
end

return Abords
