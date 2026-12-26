-- Les étals du village : le marchand qui achète les récoltes, la grainetière et ses tiroirs, et les trois petits étals du
-- marché. Une même charpente (auvent moulé en blanc, teinté à la pose), des marchandises propres à chacun.
-- cf : au sol, au milieu ; la façade regarde vers -Z.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Palette = require(ReplicatedStorage.Shared.Palette)
local Batir = require(script.Parent.Batir)
local Bloc = require(script.Parent.Bloc)
local Decor = require(script.Parent.Decor)
local Jardins = require(script.Parent.Jardins)
local Marquage = require(script.Parent.Marquage)
local Mobilier = require(script.Parent.Mobilier)
local Personnage = require(script.Parent.Personnage)
local Place = require(script.Parent.Place)

local Etals = {}

local C = Palette.couleurs
local V, CF = Vector3.new, CFrame.new
local clair, sombre = Palette.clair, Palette.sombre
local BLANC = Batir.BLANC
local FANIONS = { C.rouge, C.jaune, C.bleu, C.feuille, C.orange }

local function tourne(x: number, y: number, z: number): CFrame
	return CFrame.Angles(math.rad(x), math.rad(y), math.rad(z))
end

local function P(x: number, y: number): Vector2
	return Vector2.new(x, y)
end

local function choix<T>(list: { T }, i: number): T
	return list[i % #list + 1]
end

----------------------------------------------------------------------------------------------------
-- Marchandises. couche m, repère au centre du dessous de chaque objet

-- Cagette inclinée vers le client, garnie de fruits ronds. feuille : une fane sur chacun
local function cagette(m: any, cf: CFrame, width: number, depth: number, fruit: Color3, shape: string?)
	for i = 0, 2 do
		m.bois:pave(V(width, 0.12, depth / 3 - 0.05), cf * CF(0, 0.08, (i - 1) * depth / 3), C.boisClair, { uni = true })
	end
	for _, s in { -1, 1 } do
		for k = 0, 1 do
			m.bois:pave(V(width, 0.22, 0.12), cf * CF(0, 0.22 + k * 0.3, s * depth / 2), if k == 0 then C.bois else C.boisClair, { axe = 1, arete = 0.03, uni = true })
			m.bois:pave(V(0.12, 0.22, depth), cf * CF(s * width / 2, 0.22 + k * 0.3, 0), if k == 0 then C.boisClair else C.bois, { axe = 3, arete = 0.03, uni = true })
		end
		for _, t in { -1, 1 } do
			m.bois:pave(V(0.2, 0.7, 0.2), cf * CF(s * width / 2, 0.35, t * depth / 2), C.boisSombre, { axe = 2, arete = 0.04, uni = true })
		end
	end
	local columns, rows = math.max(2, math.round(width / 0.62)), math.max(2, math.round(depth / 0.6))
	for i = 0, columns - 1 do
		for j = 0, rows - 1 do
			local n = i * 3 + j * 5
			local at = cf * CF(((i + 0.5) / columns - 0.5) * (width - 0.2), 0.56 + (n % 3) * 0.05, ((j + 0.5) / rows - 0.5) * (depth - 0.2)) * tourne(n * 20, n * 50, n * 10)
			local tint = choix({ fruit, clair(fruit, 0.1), sombre(fruit, 0.08) }, n)
			if shape == "carotte" then
				m.lisse:tronc(0.95, 0.34, 0.2, at * tourne(80, 0, 0), tint, 5, { uni = true })
				m.lisse:losange(V(0.26, 0.5, 0.26), at * CF(0, 0.05, -0.62), C.feuille, { uni = true })
			elseif shape == "chou" then
				m.lisse:losange(V(0.74, 0.6, 0.74), at, tint, { uni = true })
				m.lisse:losange(V(0.5, 0.62, 0.5), at * tourne(0, 45, 0), clair(tint, 0.2), { uni = true })
			elseif shape == "pain" then
				m.lisse:pave(V(0.95, 0.34, 0.42), at.Rotation * CF() + at.Position, tint, { arete = 0.13, uni = true })
			else
				m.lisse:boule(V(0.62, 0.58, 0.62), at, tint, "boule", { finesse = 0 })
				if n % 2 == 0 and shape ~= "oeuf" then
					m.lisse:losange(V(0.16, 0.2, 0.16), CF(at.Position + V(0, 0.3, 0)), C.feuille, { uni = true })
				end
			end
		end
	end
end

-- Bocal de verre rempli de graines, bouchon de liège
local function bocal(m: any, cf: CFrame, size: number, seeds: Color3)
	m.lisse:cylindre(0.66 * size, 0.74 * size, cf * CF(0, 0.33 * size, 0), seeds, 8, { uni = true })
	m.verre:cylindre(0.3 * size, 0.76 * size, cf * CF(0, 0.81 * size, 0), C.vitre, 8, { uni = true })
	m.lisse:cylindre(0.2 * size, 0.58 * size, cf * CF(0, 1.04 * size, 0), C.cuir, 7, { uni = true })
	m.lisse:pave(V(0.42, 0.26, 0.04) * size, cf * CF(0, 0.36 * size, -0.38 * size), C.creme, { uni = true })
end

-- Sac de toile ouvert, plein à ras bord. cf : au sol
local function sac(m: any, cf: CFrame, size: number, seeds: Color3, tie: Color3)
	local cloth = C.paille:Lerp(C.creme, 0.25)
	m.lisse:tour({ { 0.62 * size, 0 }, { 0.86 * size, 0.35 * size }, { 0.8 * size, 1.15 * size }, { 0.62 * size, 1.5 * size }, { 0.8 * size, 1.72 * size }, { 0.66 * size, 1.74 * size }, { 0.52 * size, 1.54 * size } }, cf, cloth, { pans = 8, ouvert = true })
	m.lisse:tour({ { 0.62 * size, 1.52 * size }, { 0.34 * size, 1.76 * size }, { 0, 1.84 * size } }, cf, seeds, { pans = 8, ouvert = true, uni = true })
	m.lisse:anneau(0.66 * size, 0.14 * size, cf * CF(0, 1.46 * size, 0), tie, 8, 4, { uni = true })
	-- Étiquette : une pousse
	local label = cf * CF(0, 0.82 * size, -0.8 * size) * tourne(-4, 0, 0)
	m.lisse:pave(V(0.72, 0.62, 0.06) * size, label, C.creme, { uni = true })
	m.lisse:pave(V(0.08, 0.3, 0.05) * size, label * CF(0, -0.08 * size, -0.05 * size), C.feuille, { uni = true })
	for _, s in { -1, 1 } do
		m.lisse:losange(V(0.28, 0.16, 0.08) * size, label * CF(s * 0.12 * size, 0.1 * size, -0.05 * size) * tourne(0, 0, s * 30), C.feuille, { uni = true })
	end
end

-- Petite pousse en godet
local function pousse(m: any, at: Vector3, size: number, seed: number)
	m.lisse:tronc(0.3 * size, 0.3 * size, 1.3, CF(at + V(0, 0.15 * size, 0)), C.brique, 5, { uni = true })
	m.lisse:tube({ at + V(0, 0.28 * size, 0), at + V(0, 0.62 * size, 0) }, 0.07 * size, C.feuille, { pans = 3, uni = true, ouvert = true })
	for _, s in { -1, 1 } do
		m.lisse:losange(V(0.34, 0.14, 0.2) * size, CF(at + V(0, 0.62 * size, 0)) * tourne(0, seed * 60, 0) * CF(s * 0.14 * size, 0, 0) * tourne(0, 0, s * 28), if seed % 2 == 0 then C.feuille else clair(C.feuille, 0.15), { uni = true })
	end
end

-- Tresse d'ail, d'oignons ou d'épis pendue au-dessus du comptoir
local function tresse(m: any, at: Vector3, color: Color3)
	m.lisse:tube({ at, at - V(0, 1.7, 0) }, 0.09, C.paille, { pans = 3, uni = true, ouvert = true })
	for i = 0, 4 do
		m.lisse:losange(V(0.42, 0.44, 0.42), CF(at + V(if i % 2 == 0 then 0.14 else -0.14, -0.4 - i * 0.29, 0)) * tourne(0, i * 40, 0), choix({ color, clair(color, 0.12) }, i), { uni = true })
	end
end

----------------------------------------------------------------------------------------------------
-- Charpente

-- Auvent bombé, rayé : une bande sur deux dans la couche teintée. De z0 (haut, y0) à z1 (bas, y1), largeur w
local function toile(m: any, w: number, bands: number, path: { { number } }, lip: number)
	local wide = w / bands
	for i = 0, bands - 1 do
		local couche, tint = m.lisse, C.creme
		if i % 2 == 0 then
			couche, tint = m.toit, BLANC
		end
		local x0, x1 = -w / 2 + i * wide, -w / 2 + (i + 1) * wide
		for k = 1, #path - 1 do
			local a, b = path[k], path[k + 1]
			local shade = Batir.nuance(tint, 0.93 + k * 0.035)
			local quad = { V(x0, a[2], a[1]), V(x1, a[2], a[1]), V(x1, b[2], b[1]), V(x0, b[2], b[1]) }
			local normal = V(0, a[1] - b[1], a[2] - b[2])
			local up = V(0, math.abs(normal.Y), -math.abs(normal.Z))
			couche:face(quad, up, shade)
			couche:face({ V(x0, a[2] - 0.12, a[1]), V(x1, a[2] - 0.12, a[1]), V(x1, b[2] - 0.12, b[1]), V(x0, b[2] - 0.12, b[1]) }, -up, Batir.nuance(tint, 0.7))
		end
		local last = path[#path]
		couche:contour({ P(x0, 0.02), P(x0, -lip * 0.55), P(x0 + wide * 0.24, -lip), P(x1 - wide * 0.24, -lip), P(x1, -lip * 0.55), P(x1, 0.02) }, 0.14, CF(0, last[2], last[1]), Batir.nuance(tint, 0.95), { uni = true })
	end
end

-- Charpente des deux grands étals : 14 × 10 studs, plancher, comptoir, toit de tuiles derrière et toile devant
local function charpente(m: any)
	-- Plancher sur un cadre
	m.bois:pave(V(14.2, 0.3, 10.2), CF(0, 0.15, 0), C.boisSombre, { arete = 0.08, uni = true })
	for i = 0, 11 do
		m.bois:carreau(V(1.12, 9.8, 0.12), CF(-6.4 + i * 1.164, 0.36, 0) * tourne(-90, 0, 0), choix({ C.bois, clair(C.bois, 0.08), sombre(C.bois, 0.08), C.boisClair:Lerp(C.bois, 0.5) }, i * 3), { arete = 0.04, uni = true })
	end
	-- Poteaux et leurs jambes de force
	for _, x in { -6.4, 6.4 } do
		Batir.poteau(m, CF(x, 0.3, -4.2), 7.9, 0.62, C.boisSombre, { jambes = { if x < 0 then -90 else 90 }, jambe = 1.5 })
		Batir.poteau(m, CF(x, 0.3, 4.2), 9.6, 0.62, C.boisSombre, { jambes = { if x < 0 then -90 else 90 }, jambe = 1.5 })
		m.bois:tube({ V(x, 8.1, -4.2), V(x, 9.7, 4.2) }, 0.5, C.bois, { pans = 4, uni = true, ouvert = true })
	end
	for _, bar in { { 8.2, -4.2 }, { 9.8, 4.2 } } do
		m.bois:pave(V(14, 0.5, 0.5), CF(0, bar[1], bar[2]), C.bois, { axe = 1, arete = 0.09, uni = true })
	end
	-- Fond en planches jusqu'à mi-hauteur
	Batir.planches(m.bois, 12.4, 4.6, CF(0, 0.4, 4.3) * tourne(0, 180, 0), C.bois, { large = 1.1 })
	Batir.planches(m.bois, 12.4, 4.6, CF(0, 0.4, 4.1), C.boisClair:Lerp(C.bois, 0.4), { large = 1.1 })
	m.bois:pave(V(13, 0.3, 0.5), CF(0, 5.1, 4.2), C.boisSombre, { axe = 1, arete = 0.06, uni = true })
	-- Comptoir : planches, socle, corbeaux et plateau
	m.bois:pave(V(11, 0.5, 1.9), CF(0, 0.55, -3), C.boisSombre, { arete = 0.08, uni = true })
	Batir.planches(m.bois, 10.8, 2.4, CF(0, 0.8, -3.82), C.bois, { large = 1.05 })
	for _, x in { -5.35, -1.8, 1.8, 5.35 } do
		m.bois:pave(V(0.34, 2.6, 0.3), CF(x, 2, -3.98), C.boisSombre, { axe = 2, arete = 0.06, uni = true })
		m.bois:contour({ P(0, 0), P(0.62, 0), P(0.5, -0.24), P(0.2, -0.36), P(0, -0.78) }, 0.3, CF(x, 3.36, -4.02) * tourne(0, 90, 0), C.boisSombre, { uni = true })
	end
	m.bois:pave(V(10.7, 2.5, 1.5), CF(0, 2, -2.95), sombre(C.bois, 0.25), { uni = true })
	m.bois:pave(V(12, 0.34, 2.5), CF(0, 3.55, -3.05), C.boisClair, { axe = 1, arete = 0.1, uni = true })
	-- Toile rayée, du faîte vers l'avant et vers l'arrière
	toile(m, 14.8, 9, { { 0.4, 11.6 }, { -2.6, 10.1 }, { -6, 7.9 } }, 0.95)
	toile(m, 14.8, 9, { { 0.4, 11.6 }, { 3, 10.6 }, { 5, 9.7 } }, 0.5)
	for _, x in { -7.1, 7.1 } do
		m.bois:tube({ V(x, 7.8, -5.9), V(x, 10, -2.6), V(x, 11.5, 0.4), V(x, 10.5, 3), V(x, 9.6, 4.9) }, 0.26, C.bois, { pans = 4, uni = true })
	end
	m.bois:pave(V(15, 0.36, 0.4), CF(0, 11.66, 0.4), C.bois, { axe = 1, arete = 0.1, uni = true })
	for _, s in { -1, 1 } do
		m.lisse:losange(V(0.6, 0.8, 0.6), CF(s * 7.5, 11.95, 0.4), C.jaune, { uni = true })
		Batir.lanterne(m, CF(s * 6.4, 6.2, -4.52), 1.05)
	end
	-- Cadre de l'enseigne, posé sur le bas de la toile : l'écran peint se glisse dedans (voir etal)
	m.bois:pave(V(8.9, 0.34, 0.6), CF(0, 9.36, -4.6), C.boisSombre, { axe = 1, arete = 0.08, uni = true })
	m.bois:pave(V(9.3, 0.36, 0.7), CF(0, 11.74, -4.6), C.boisSombre, { axe = 1, arete = 0.08, uni = true })
	m.bois:contour({ P(-4.45, 0), P(4.45, 0), P(4.1, 0.42), P(2.7, 0.56), P(1.7, 1.3), P(0.8, 1.72), P(-0.8, 1.72), P(-1.7, 1.3), P(-2.7, 0.56), P(-4.1, 0.42) }, 0.5, CF(0, 11.9, -4.6), C.bois, { arete = 0.08, uni = true })
	for _, s in { -1, 1 } do
		m.bois:pave(V(0.42, 2.3, 0.6), CF(s * 4.24, 10.5, -4.6), C.boisSombre, { axe = 2, arete = 0.08, uni = true })
		m.bois:tube({ V(s * 3.4, 11.4, -4.4), V(s * 3.4, 10.9, -1) }, 0.24, C.boisSombre, { pans = 4, uni = true })
		m.lisse:losange(V(0.5, 0.5, 0.3), CF(s * 3.3, 12.16, -4.9), C.jaune, { uni = true })
	end
end

-- Balance à deux plateaux
local function balance(m: any, cf: CFrame)
	m.metal:tour({ { 0.62, 0 }, { 0.5, 0.18 }, { 0.12, 0.28 }, { 0.1, 1.5 } }, cf, C.jaune:Lerp(C.orange, 0.3), { pans = 8 })
	m.metal:tube({ cf * V(-1, 1.6, 0), cf * V(0, 1.72, 0), cf * V(1, 1.42, 0) }, 0.14, C.jaune:Lerp(C.orange, 0.3), { pans = 5, uni = true })
	for _, s in { -1, 1 } do
		local top = cf * V(s, if s < 0 then 1.6 else 1.42, 0)
		for k = 0, 2 do
			local a = k * math.pi * 2 / 3
			m.metal:tube({ top, top + V(math.cos(a) * 0.42, -0.9, math.sin(a) * 0.42) }, 0.04, C.fer, { pans = 3, uni = true, ouvert = true })
		end
		m.metal:tour({ { 0.12, -0.12 }, { 0.5, 0 }, { 0.44, 0 }, { 0.1, -0.08 } }, CF(top - V(0, 0.9, 0)), clair(C.acier, 0.2), { pans = 8, uni = true, ouvert = true })
	end
	m.lisse:boule(V(0.46, 0.44, 0.46), CF(cf * V(-1, 0.86, 0)), C.rouge, "boule", { finesse = 0 })
end

-- Caisse enregistreuse
local function caisse(m: any, cf: CFrame)
	m.lisse:pave(V(1.5, 0.5, 1.2), cf * CF(0, 0.25, 0), C.rougeSombre, { arete = 0.08 })
	m.lisse:pave(V(1.3, 0.8, 0.7), cf * CF(0, 0.85, -0.12) * tourne(0, 0, 0), C.rouge, { arete = 0.1, haut = { 0.9, 0.6 } })
	m.lisse:pave(V(0.9, 0.46, 0.1), cf * CF(0, 1.5, -0.12), C.creme, { arete = 0.03, uni = true })
	m.lisse:pave(V(0.74, 0.3, 0.06), cf * CF(0, 1.5, -0.2), C.sapin, { uni = true })
	for i = 0, 8 do
		m.lisse:pave(V(0.18, 0.1, 0.16), cf * CF((i % 3 - 1) * 0.3, 0.72 + i // 3 * 0.17, 0.32 - i // 3 * 0.07), choix({ C.creme, C.jaune }, i), { uni = true })
	end
	m.metal:tube({ cf * V(0.7, 0.7, 0), cf * V(0.98, 0.9, 0.1), cf * V(0.98, 1.3, 0.2) }, 0.1, C.acier, { pans = 5, uni = true })
	m.lisse:losange(V(0.24, 0.24, 0.24), cf * CF(0.98, 1.4, 0.22), C.encre, { uni = true })
end

-- Ardoise sur chevalet, avec des traits de craie
local function ardoise(m: any, cf: CFrame, chalk: Color3)
	for _, s in { -1, 1 } do
		m.bois:pave(V(0.2, 3.4, 0.2), cf * CF(s * 0.95, 1.65, 0) * tourne(9, 0, 0), C.boisClair, { axe = 2, arete = 0.04, uni = true })
		m.bois:pave(V(0.18, 3.2, 0.18), cf * CF(s * 0.8, 1.55, 0.95) * tourne(-14, 0, 0), C.bois, { axe = 2, uni = true })
	end
	local board = cf * CF(0, 1.95, 0.02) * tourne(9, 0, 0)
	m.lisse:pave(V(1.8, 2.1, 0.14), board, sombre(C.sapin, 0.4), { uni = true })
	for _, s in { -1, 1 } do
		m.bois:pave(V(2.1, 0.18, 0.24), board * CF(0, s * 1.1, 0), C.boisClair, { axe = 1, arete = 0.04, uni = true })
	end
	for i, w in { 1.1, 0.7, 1, 0.5 } do
		m.lisse:pave(V(w, 0.1, 0.02), board * CF((w - 1.2) / 2, 0.68 - i * 0.32, -0.08), if i == 1 then chalk else C.creme, { uni = true })
	end
	m.lisse:tour({ { 0.26, -0.02 }, { 0, 0.03 } }, board * CF(0.5, -0.4, -0.08) * tourne(-90, 0, 0), chalk, { pans = 7, uni = true, ouvert = true })
end

-- Marchandises du marchand : récoltes, œufs, pains, fromages et outils de vente
local function recoltes(m: any)
	balance(m, CF(-3.4, 3.74, -2.7) * tourne(0, 12, 0))
	caisse(m, CF(3.6, 3.74, -2.6) * tourne(0, 186, 0))
	-- Fromages, œufs et pains sur le plateau
	m.lisse:tour({ { 0.62, 0 }, { 0.62, 0.42 }, { 0, 0.42 } }, CF(-0.9, 3.74, -3.2), C.jaune, { pans = 9 })
	m.lisse:tour({ { 0.5, 0 }, { 0.5, 0.36 }, { 0, 0.36, C.paille } }, CF(-0.8, 4.16, -3.1), C.rouge, { pans = 5, de = 0, a = 290 })
	m.lisse:pave(V(1.5, 0.2, 1), CF(1.1, 3.84, -3.2), sombre(C.paille, 0.2), { arete = 0.06, uni = true })
	for i = 0, 5 do
		m.lisse:tour({ { 0.16, 0 }, { 0.2, 0.12 }, { 0.12, 0.34 }, { 0, 0.4 } }, CF(0.62 + (i % 3) * 0.48, 3.92, -3.42 + i // 3 * 0.44), if i % 2 == 0 then C.creme else C.peau, { pans = 6, uni = true, ouvert = true })
	end
	-- Cagettes devant, posées en pente de chaque côté du client
	for i, item in { { C.rouge, "rond" }, { C.feuille, "chou" } } do
		local x = -4.9 + (i - 1) * 2.1
		m.bois:pave(V(1.9, 0.9, 0.24), CF(x, 0.45, -5.3), C.boisSombre, { uni = true })
		m.bois:pave(V(1.9, 1.7, 0.24), CF(x, 0.85, -4.4), C.boisSombre, { uni = true })
		cagette(m, CF(x, 1.24, -4.86) * tourne(-30, 0, 0), 1.9, 1.5, item[1] :: Color3, item[2] :: string)
	end
	for i, item in { { C.orange, "carotte" }, { C.jaune:Lerp(C.orange, 0.4), "pain" } } do
		local x = 2.9 + (i - 1) * 2.1
		m.bois:pave(V(1.9, 0.9, 0.24), CF(x, 0.45, -5.3), C.boisSombre, { uni = true })
		m.bois:pave(V(1.9, 1.7, 0.24), CF(x, 0.85, -4.4), C.boisSombre, { uni = true })
		cagette(m, CF(x, 1.24, -4.86) * tourne(-30, 0, 0), 1.9, 1.5, item[1] :: Color3, item[2] :: string)
	end
	for i, color in { C.creme, C.orange, C.jaune, C.creme, C.rouge } do
		tresse(m, V(-4.8 + i * 1.6, 8, -4), color)
	end
	-- Derrière : étagère de bocaux, caisses, bidons de lait
	for k = 0, 1 do
		m.bois:pave(V(6, 0.2, 1.1), CF(-3, 2.3 + k * 1.7, 3.5), C.boisClair, { axe = 1, arete = 0.05, uni = true })
	end
	for i = 0, 4 do
		m.lisse:tour({ { 0.34, 0 }, { 0.36, 0.55 }, { 0.26, 0.7 } }, CF(-5.4 + i * 1.15, 2.4, 3.5), choix({ C.rouge, C.orange, C.violet, C.jaune, C.feuille }, i), { pans = 7 })
		m.lisse:tronc(0.18, 0.62, 0.9, CF(-5.4 + i * 1.15, 3.18, 3.5), C.creme, 7, { uni = true })
		m.lisse:pave(V(0.9, 0.42, 0.42), CF(-5.3 + i * 1.15, 4.3, 3.5) * tourne(0, i * 9 - 18, 0), choix({ C.paille, C.jaune:Lerp(C.orange, 0.5) }, i), { arete = 0.14, uni = true })
	end
	for i = 0, 1 do
		local x = 2.4 + i * 1.7
		m.metal:tour({ { 0.62, 0 }, { 0.66, 1.3 }, { 0.36, 1.75 }, { 0.36, 2 }, { 0.5, 2.05 }, { 0.5, 2.25 } }, CF(x, 0.42, 3.1), clair(C.acier, 0.18), { pans = 9 })
		m.metal:tube({ V(x - 0.62, 1.6, 3.1), V(x - 0.86, 1.9, 3.1), V(x - 0.62, 2.2, 3.1) }, 0.1, C.acier, { pans = 4, uni = true })
	end
	m.bois:pave(V(2, 1.7, 2), CF(5.3, 1.27, 1.7) * tourne(0, 12, 0), C.bois, { arete = 0.1 })
	m.bois:pave(V(2.12, 0.3, 2.12), CF(5.3, 0.72, 1.7) * tourne(0, 12, 0), C.boisClair, { uni = true })
	m.bois:pave(V(2.12, 0.3, 2.12), CF(5.3, 1.82, 1.7) * tourne(0, 12, 0), C.boisClair, { uni = true })
	cagette(m, CF(5.3, 2.14, 1.7) * tourne(0, 12, 0), 1.8, 1.5, C.orange, "carotte")
	ardoise(m, CF(7.9, 0, -4.6) * tourne(0, 24, 0), C.jaune)
	-- La pièce d'or au fronton de l'enseigne
	for i = 0, 1 do
		m.lisse:tour({ { 0.74 - i * 0.14, -0.1 - i * 0.03 }, { 0.74 - i * 0.14, 0.1 + i * 0.03 }, { 0, 0.1 + i * 0.03 } }, CF(0, 12.74, -4.9) * tourne(-90, 0, 0), if i == 0 then C.jaune:Lerp(C.orange, 0.45) else C.jaune, { pans = 12, uni = true })
	end
	m.lisse:pave(V(0.14, 0.78, 0.1), CF(0, 12.74, -5.06), C.creme, { uni = true })
	for _, y in { 12.52, 12.96 } do
		m.lisse:pave(V(0.42, 0.14, 0.1), CF(0, y, -5.06), C.creme, { uni = true })
	end
end

-- Marchandises de la grainetière : un mur de petits tiroirs, des bocaux, des sacs et des semis
local function graines(m: any)
	local SEEDS = { C.jaune, C.tronc, C.orange, C.creme, C.feuille, C.rouge, C.violet, C.paille }
	-- Meuble à tiroirs
	m.bois:pave(V(9.6, 6.2, 1.5), CF(0, 3.5, 3.3), C.boisSombre, { arete = 0.1, uni = true })
	for row = 0, 5 do
		for i = 0, 7 do
			local at = CF(-4.02 + i * 1.15, 1.1 + row * 0.98, 2.5)
			m.bois:carreau(V(1.04, 0.88, 0.16), at, choix({ C.boisClair, clair(C.boisClair, 0.08), C.boisClair:Lerp(C.bois, 0.3) }, i * 3 + row), { arete = 0.05, uni = true })
			m.lisse:losange(V(0.16, 0.16, 0.2), at * CF(0, -0.2, -0.1), C.jaune, { uni = true })
			if (i + row) % 2 == 0 then
				m.lisse:pave(V(0.42, 0.24, 0.04), at * CF(0, 0.16, -0.1), choix(SEEDS, i + row * 3), { uni = true })
			end
		end
	end
	m.bois:pave(V(10, 0.3, 1.8), CF(0, 6.75, 3.25), C.bois, { axe = 1, arete = 0.08, uni = true })
	-- Bocaux sur le meuble et sur le comptoir
	for i = 0, 5 do
		bocal(m, CF(-3.9 + i * 1.55, 6.9, 3.2), 1.05, choix(SEEDS, i))
	end
	for i = 0, 3 do
		bocal(m, CF(-4.9 + i * 0.95, 3.74, -2.7 - (i % 2) * 0.35), 0.95 + (i % 2) * 0.14, choix(SEEDS, i * 3 + 1))
	end
	-- Pelle et petits sachets
	for i = 0, 4 do
		local at = CF(1.2 + i * 0.55, 3.74, -3.1) * tourne(14, 0, 0)
		m.lisse:pave(V(0.46, 0.7, 0.08), at * CF(0, 0.36, 0), choix({ C.creme, clair(C.jaune, 0.3), clair(C.rose, 0.3), clair(C.bleuClair, 0.3) }, i), { uni = true })
		m.lisse:losange(V(0.28, 0.28, 0.06), at * CF(0, 0.36, -0.06), choix({ C.rouge, C.orange, C.violet, C.jaune, C.rose }, i), { uni = true })
	end
	m.metal:tour({ { 0.3, 0 }, { 0.42, 0.5 }, { 0.36, 0.5 }, { 0.24, 0.08 } }, CF(4.7, 3.74, -2.9) * tourne(0, 0, 0), clair(C.acier, 0.15), { pans = 7, uni = true })
	-- Semis dans des bacs inclinés, de chaque côté du client
	for _, s in { -1, 1 } do
		local x = s * 3.95
		m.bois:pave(V(3.6, 0.7, 0.24), CF(x, 0.35, -5.5), C.boisSombre, { uni = true })
		m.bois:pave(V(3.6, 1.5, 0.24), CF(x, 0.75, -4.4), C.boisSombre, { uni = true })
		m.bois:pave(V(3.8, 0.16, 1.5), CF(x, 1.14, -4.95) * tourne(-32, 0, 0), C.boisClair, { uni = true })
		for i = 0, 9 do
			local z = i // 5
			pousse(m, V(x - 1.46 + (i % 5) * 0.73, 0.92 + z * 0.4, -5.28 + z * 0.62), 1.05, i)
		end
	end
	-- Gros sacs ouverts
	for i, spot in { { -5.4, -0.9, 1.25 }, { -5.2, 1, 1.4 }, { 5.3, -0.7, 1.3 }, { 5.4, 1.3, 1.45 } } do
		sac(m, CF(spot[1], 0.42, spot[2]) * tourne(0, (i - 2.5) * 16, 0), spot[3], choix(SEEDS, i * 2 + 1), choix({ C.sapin, C.bleu, C.rouge, C.jaune }, i))
	end
	sac(m, CF(-7.9, 0, -4.2) * tourne(0, 14, 0), 1.35, C.jaune, C.rouge)
	-- Arrosoir et outils contre le poteau
	local can = CF(8, 0, -3.6) * tourne(0, 30, 0)
	m.metal:tour({ { 0.62, 0 }, { 0.54, 1.05 }, { 0.42, 1.05 } }, can, C.turquoise, { pans = 8 })
	m.metal:tube({ can * V(0, 0.35, -0.5), can * V(0, 0.95, -1.25), can * V(0, 1.15, -1.5) }, 0.2, C.turquoise, { pans = 6, uni = true })
	m.metal:tronc(0.24, 0.3, 1.7, can * CF(0, 1.2, -1.58) * tourne(-52, 0, 0), clair(C.turquoise, 0.2), 7, { uni = true })
	m.metal:tube({ can * V(0, 1, -0.35), can * V(0, 1.6, 0), can * V(0, 1.2, 0.62), can * V(0, 0.3, 0.58) }, 0.14, sombre(C.turquoise, 0.15), { pans = 5, uni = true })
	for i = 0, 1 do
		m.bois:tube({ V(7.3 + i * 0.5, 0.1, -1.4 + i * 1.5), V(6.9, 5, -1.2 + i * 1.4) }, 0.2, C.boisClair, { pans = 5, uni = true })
	end
	m.metal:pave(V(0.12, 0.9, 1.1), CF(7.36, 0.5, -1.42) * tourne(0, 0, 5), C.acier, { arete = 0.03, haut = { 1, 0.8 }, uni = true })
	-- La pousse au fronton de l'enseigne
	m.lisse:tour({ { 0.62, 0 }, { 0.5, 0.22 }, { 0, 0.3 } }, CF(0, 12.06, -4.94), C.terre, { pans = 8, uni = true, ouvert = true })
	m.lisse:tube({ V(0, 12.2, -4.96), V(0, 12.86, -4.96) }, 0.18, C.feuille, { pans = 5, uni = true })
	for _, s in { -1, 1 } do
		m.lisse:contour({ P(0, 0), P(0.36, 0.02), P(0.9, 0.34), P(1.1, 0.8), P(0.6, 0.74), P(0.16, 0.42) }, 0.2, CF(0, 12.62, -4.98) * tourne(0, if s < 0 then 180 else 0, 0), if s > 0 then C.feuille else clair(C.feuille, 0.12), { arete = 0.05, uni = true })
	end
end

-- Un grand étal. look : nom, couleur de l'auvent, enseigne, chemise, chapeau et marchandises
type Look = { name: string, awning: Color3, board: string, shirt: Color3, hat: string, key: string, goods: (any) -> () }
local LOOKS: { [string]: Look } = {
	marchand = { name = "Marchand", awning = C.rouge, board = "🌾 🥚 🍞", shirt = C.sapin, hat = "straw", key = "recoltes", goods = recoltes },
	grainetier = { name = "Grainetier", awning = C.sapin, board = "🌱 🌱 🌱", shirt = C.orange, hat = "fleurs", key = "graines", goods = graines },
}

-- Renvoie le comptoir (panneau et invite) ; « Zone » marque où se tenir
function Etals.etal(parent: Instance, cf: CFrame, kind: string): Part
	local look = LOOKS[kind]
	local model = Bloc.model(parent, look.name)
	Bloc.moule(model, "etal:charpente", cf, charpente, { fondre = { "metal", "pierre" }, teinte = { toit = look.awning } })
	Bloc.moule(model, `etal:{look.key}`, cf, look.goods, { fondre = { "metal" } })
	-- Ce qui arrête le joueur
	Bloc.mur(model, V(14, 0.4, 10), cf * CF(0, 0.2, 0), Enum.Material.Wood)
	local counter = Bloc.mur(model, V(11, 3.4, 2), cf * CF(0, 2, -3), Enum.Material.Wood)
	counter.Name = "Comptoir"
	Bloc.mur(model, V(12.6, 6, 0.8), cf * CF(0, 3.2, 4), Enum.Material.Wood)
	for _, x in { -6.4, 6.4 } do
		for _, z in { -4.2, 4.2 } do
			Bloc.mur(model, V(0.7, 8, 0.7), cf * CF(x, 4.2, z), Enum.Material.Wood)
		end
	end
	local board = Bloc.part(model, V(8, 2, 0.3), cf * CF(0, 10.55, -4.66), C.creme, Enum.Material.Wood)
	board.Name = "Enseigne"
	Bloc.ghost(board)
	Bloc.dessins(model, board, look.board)
	Personnage.build(model, "Vendeur", look.shirt, look.hat):PivotTo(cf * CF(0, 0.42, 0))
	Marquage.build(model, cf * CF(0, 0, -7.5), 11, 5).Name = "Zone"
	return counter
end

----------------------------------------------------------------------------------------------------
-- Petits étals du marché : 9 × 5 studs

local function petit(m: any)
	for _, x in { -4.1, 4.1 } do
		Batir.poteau(m, CF(x, 0, -2.2), 6.6, 0.46, C.boisSombre, {})
		Batir.poteau(m, CF(x, 0, 2.2), 7.9, 0.46, C.boisSombre, {})
	end
	Batir.planches(m.bois, 8.2, 2.1, CF(0, 0.3, -2.3), C.bois, { large = 0.95 })
	m.bois:pave(V(8, 2.1, 2.5), CF(0, 1.45, -0.95), sombre(C.bois, 0.3), { uni = true })
	m.bois:pave(V(8.8, 0.3, 3.2), CF(0, 2.6, -1), C.boisClair, { axe = 1, arete = 0.08, uni = true })
	toile(m, 9.4, 7, { { 2.7, 8.4 }, { 0.2, 7.9 }, { -3.4, 6.4 } }, 0.8)
	for _, x in { -4.5, 4.5 } do
		m.bois:tube({ V(x, 8.3, 2.7), V(x, 7.8, 0.2), V(x, 6.3, -3.3) }, 0.2, C.bois, { pans = 4, uni = true })
	end
	m.bois:pave(V(9, 0.3, 0.3), CF(0, 8.2, 2.5), C.bois, { axe = 1, uni = true })
end

local PETITS: { [string]: (any) -> () } = {
	fruits = function(m)
		for i, item in { { C.rouge, "rond" }, { C.jaune, "rond" }, { C.orange, "rond" } } do
			cagette(m, CF(-2.8 + (i - 1) * 2.8, 2.78, -1) * tourne(-14, 0, 0), 2.4, 2.1, item[1] :: Color3, item[2] :: string)
		end
		tresse(m, V(-3.2, 7, -1.6), C.creme)
		tresse(m, V(3.2, 7, -1.6), C.orange)
	end,
	fleurs = function(m)
		for i = 0, 4 do
			local x = -3.4 + i * 1.7
			m.metal:tour({ { 0.42, 0 }, { 0.56, 0.95 }, { 0.46, 0.95 } }, CF(x, 2.75, -1.1 + (i % 2) * 0.5), choix({ clair(C.acier, 0.2), C.turquoise, C.creme }, i), { pans = 7 })
			for k = 0, 6 do
				local a = k * 0.9
				local at = V(x + math.cos(a) * 0.36, 3.5, -1.1 + (i % 2) * 0.5 + math.sin(a) * 0.36)
				local head = at + V(math.cos(a) * 0.3, 0.75 + (k % 3) * 0.2, math.sin(a) * 0.3)
				m.lisse:tube({ at, head }, 0.07, C.feuille, { pans = 3, uni = true, ouvert = true })
				m.lisse:tour({ { 0.1, -0.05 }, { 0.3, 0.1 }, { 0.13, 0.13 }, { 0, 0.22, C.jaune } }, CF(head) * tourne(math.sin(a) * 20, 0, -math.cos(a) * 20), choix({ C.rose, C.violet, C.rouge, C.jaune, C.creme }, i), { pans = 6, uni = true, ouvert = true })
			end
		end
	end,
	fromages = function(m)
		for i, color in { C.jaune, C.creme, C.jaune:Lerp(C.orange, 0.5) } do
			local x = -2.9 + (i - 1) * 2.1
			m.lisse:tour({ { 0.8, 0 }, { 0.8, 0.55 }, { 0, 0.55, clair(color, 0.15) } }, CF(x, 2.76, -1.2), color, { pans = 10 })
			m.lisse:tour({ { 0.62, 0 }, { 0.62, 0.44 }, { 0, 0.44, clair(color, 0.15) } }, CF(x + 0.1, 3.31, -1.1), if i == 2 then C.rouge else color, { pans = 7, de = 20, a = 310 })
		end
		m.bois:pave(V(1.9, 0.14, 1.4), CF(2.9, 2.84, -1.3) * tourne(0, 12, 0), C.boisSombre, { uni = true })
		for i = 0, 2 do
			m.lisse:pave(V(1.5, 0.5, 0.5), CF(2.9, 3.16 + (i == 2 and 0.46 or 0), -1.6 + i % 2 * 0.62) * tourne(0, 12, 0), choix({ C.paille, C.jaune:Lerp(C.orange, 0.5) }, i), { arete = 0.17, uni = true })
		end
		for i = 0, 2 do
			m.lisse:tube({ V(-2.6 + i * 1.1, 7, -1.4), V(-2.6 + i * 1.1, 6.3, -1.4) }, 0.06, C.paille, { pans = 3, uni = true, ouvert = true })
			m.lisse:tour({ { 0, 0 }, { 0.3, 0.12 }, { 0.34, 0.5 }, { 0.12, 0.86 } }, CF(-2.6 + i * 1.1, 5.45, -1.4), choix({ C.creme, C.jaune }, i), { pans = 7 })
		end
	end,
}

-- Ce que vend l'étal d'une ferme : une cagette d'œufs, des gerbes couchées, un sac de farine et des pains
PETITS.ferme = function(m)
	cagette(m, CF(-2.9, 2.78, -1) * tourne(-14, 0, 0), 2.3, 2.1, C.creme, "oeuf")
	for i = 0, 4 do
		local x = -0.75 + (i % 3) * 0.75 + (i // 3) * 0.38
		local tie = V(x, 3 + (i // 3) * 0.42, -1.05)
		m.lisse:tube({ tie + V(0, 0, 0.95), tie, tie - V(0, -0.05, 0.6) }, 0.3, C.paille, { pans = 6, uni = true, rayon = 0.2, segments = 1 })
		m.lisse:anneau(0.3, 0.1, CF(tie) * tourne(90, 0, 0), C.cuir, 7, 4, { uni = true })
		for k = 0, 4 do
			local a = k * math.pi * 2 / 5 + i
			m.lisse:losange(V(0.22, 0.62, 0.22), CF(tie + V(math.cos(a) * 0.2, 0.05 + math.sin(a) * 0.2, -0.78)) * tourne(-90 + math.sin(a) * 16, 0, -math.cos(a) * 16), choix({ C.jaune, clair(C.jaune, 0.15), C.paille }, k), { uni = true })
		end
	end
	cagette(m, CF(2.9, 2.78, -1) * tourne(-14, 0, 0), 2.3, 2.1, C.orange:Lerp(C.bois, 0.4), "pain")
	sac(m, CF(-3.1, 0, -3.3), 0.85, C.creme, C.rouge)
	sac(m, CF(3.2, 0, -3.2) * tourne(0, 24, 0), 0.7, C.jaune, C.sapin)
	tresse(m, V(-3.2, 7, -1.6), C.creme)
	tresse(m, V(3.2, 7, -1.6), C.jaune)
end

local function petitEtal(parent: Instance, cf: CFrame, goods: string, awning: Color3)
	Bloc.moule(parent, "etal:petit", cf, petit, { fondre = { "pierre" }, teinte = { toit = awning } })
	Bloc.moule(parent, `etal:{goods}`, cf, PETITS[goods], { fondre = { "metal" } })
	Bloc.mur(parent, V(8.8, 2.8, 3.2), cf * CF(0, 1.4, -1), Enum.Material.Wood)
	for _, x in { -4.1, 4.1 } do
		Bloc.mur(parent, V(0.6, 7, 0.6), cf * CF(x, 3.5, 2.2), Enum.Material.Wood)
	end
end

-- Le petit marché : trois étals en arc sur une esplanade pavée, une charrette de citrouilles, du foin et des tonneaux
function Etals.marche(parent: Instance, base: CFrame)
	local model = Bloc.model(parent, "Marche")
	Place.esplanade(model, base, 48, 34)
	local floor = base * CF(0, Place.ESPLANADE, 0)
	petitEtal(model, floor * CF(-14.5, 0, 5) * tourne(0, -24, 0), "fruits", C.sapin)
	petitEtal(model, floor * CF(0, 0, 9), "fleurs", C.rouge)
	petitEtal(model, floor * CF(14.5, 0, 5) * tourne(0, 24, 0), "fromages", C.bleu)
	-- Quatre mâts, leurs lanternes et leurs guirlandes, au-dessus des clients
	Bloc.moule(model, "marche:guirlandes", floor, function(m)
		local poles = { V(-22.4, 0, -14.6), V(22.4, 0, -14.6), V(22.4, 0, 14.4), V(-22.4, 0, 14.4) }
		for i, at in poles do
			m.bois:tronc(12.8, 0.52, 0.72, CF(at + V(0, 6.4, 0)), C.boisSombre, 7)
			m.lisse:tour({ { 0.9, 0 }, { 0.84, 0.5 }, { 0.5, 0.72 } }, CF(at), C.pierre, { pans = 8 })
			m.lisse:boule(V(0.8, 0.8, 0.8), CF(at + V(0, 13, 0)), C.jaune, "boule", { finesse = 0 })
			Batir.lanterne(m, CF(at + V(0, 6.6, 0)) * tourne(0, if at.X < 0 then -90 else 90, 0), 0.95)
			Batir.fanions(m, at + V(0, 12.3, 0), poles[i % 4 + 1] + V(0, 12.3, 0), if i == 1 then 1.3 else 1.5, FANIONS, if i % 2 == 1 then 24 else 16)
		end
	end, { fondre = { "metal" } })
	for i, spot in { { -21.4, 9 }, { -20.8, 6 }, { 21.6, 8.6 }, { 8.2, 11.6 }, { -8, 11.8 } } do
		Decor.barrel(model, floor * CF(spot[1], 0, spot[2]) * tourne(0, i * 25, 0))
	end
	for _, spot in { { 20.4, -4.6, 80, 0 }, { 20.6, -1, 96, 0 }, { 20.5, -2.8, 88, 1.9 }, { -7.4, 14, 4, 0 } } do
		Decor.hayBale(model, floor * CF(spot[1], spot[4], spot[2]) * tourne(0, spot[3], 0))
	end
	for i, spot in { { -14.6, -8.6, 2 }, { -13, -7.4, 1.5 }, { 17.2, -7.4, 1.8 }, { 18.2, -9, 1.4 } } do
		Decor.pumpkin(model, floor * CF(spot[1], 0, spot[2]) * tourne(0, i * 70, 0), spot[3])
	end
	Mobilier.charrette(model, floor * CF(-19, 0, -5.4) * tourne(0, 158, 0))
	-- Au milieu, un bac fleuri où l'on se donne rendez-vous
	Jardins.bac(model, floor * CF(0, 0, -5))
end

-- L'étal d'une ferme et sa marchande. cf : au sol, au milieu. « Comptoir » porte ce qui s'écrit au-dessus (voir client/Etal)
function Etals.ferme(parent: Instance, cf: CFrame): Model
	local model = Bloc.model(parent, "Etal")
	petitEtal(model, cf, "ferme", C.orange)
	local ground = Bloc.model(model, "Ardoise")
	Bloc.moule(ground, "etal:ferme:ardoise", cf * CF(-5.4, 0, -2.6) * tourne(0, 14, 0), function(m)
		ardoise(m, CFrame.identity, C.jaune)
	end, { fondre = { "metal" } })
	Personnage.build(model, "Vendeur", C.turquoise, "fleurs"):PivotTo(cf * CF(0, 0, 1.6))
	local top = Bloc.ghost(Bloc.part(model, V(1, 1, 1), cf * CF(0, 8.6, -0.5), C.creme))
	top.Name, top.Transparency = "Haut", 1
	return model
end

-- Marchandises et ardoise, pour garnir d'autres lieux (voir Stations)
Etals.cagette, Etals.sac, Etals.ardoise = cagette, sac, ardoise

return Etals
