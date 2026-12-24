-- Les maisons du village : sept façons de bâtir, chacune avec sa forme, son toit et sa façade, puis des couleurs qui
-- changent d'une maison à l'autre (l'enduit et le toit sont moulés en blanc et teintés à la pose). Chacune a son jardin.
-- cf : au sol, au centre de la maison, façade vers -Z. Murs : moins de 13 studs de large et 11 de profondeur.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Palette = require(ReplicatedStorage.Shared.Palette)
local Batir = require(script.Parent.Batir)
local Bloc = require(script.Parent.Bloc)

local Maisons = {}

local C = Palette.couleurs
local V, CF = Vector3.new, CFrame.new
local clair, sombre = Palette.clair, Palette.sombre
local BLANC = Batir.BLANC
local GRIS = Color3.fromRGB(226, 226, 230) -- blanc un peu ombré, à teinter
local ID = CFrame.identity

-- Repère d'un point { x, y } d'une face
local function sur(face: { any }, x: number, y: number): CFrame
	return (face[1] :: CFrame) * CF(x, y, 0)
end

-- Fumée d'une cheminée allumée. at : au-dessus de la mitre
local function fumee(parent: Instance, cf: CFrame)
	local part = Bloc.ghost(Bloc.part(parent, V(0.4, 0.4, 0.4), cf, C.pierre))
	part.Name = "Fumee"
	part.Transparency = 1
	local smoke = Instance.new("ParticleEmitter")
	smoke.Texture = "rbxasset://textures/particles/smoke_main.dds"
	smoke.Color = ColorSequence.new(clair(C.creme, 0.5))
	smoke.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.7), NumberSequenceKeypoint.new(1, 3.4) })
	smoke.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.45), NumberSequenceKeypoint.new(1, 1) })
	smoke.Lifetime = NumberRange.new(4, 6)
	smoke.Rate = 2
	smoke.Speed = NumberRange.new(1.6, 2.4)
	smoke.SpreadAngle = Vector2.new(9, 9)
	smoke.Acceleration = V(0.35, 0.2, 0)
	smoke.RotSpeed = NumberRange.new(-20, 20)
	smoke.Parent = part
end

----------------------------------------------------------------------------------------------------
-- Les sept modèles

-- Chaumière : murs d'enduit, gros toit de paille, porte ronde, cheminée de pierre le long du mur
local function chaumiere(m: any)
	local w, d, top = 12, 9.2, 6.6
	local straw = C.paille:Lerp(C.chemin, 0.22)
	Batir.soubassement(m, w, d, 1.1, ID)
	m.mur:pave(V(w, top - 1, d), CF(0, 1 + (top - 1) / 2, 0), BLANC, { force = 0.4 })
	Batir.angles(m, w, d, top - 0.55, ID, C.boisSombre, 0.62)
	local faces = Batir.faces(w, d, ID)
	for _, face in faces do
		Batir.poutre(m, { -(face[2] :: number) / 2, top - 0.2 }, { (face[2] :: number) / 2, top - 0.2 }, 0.5, face[1], C.boisSombre)
	end
	for _, s in { -1, 1 } do
		Batir.poutre(m, { s * 5.6, 1.4 }, { s * 4.9, top - 0.5 }, 0.34, faces[1][1], C.boisSombre)
	end
	Batir.comble(m, w, d, top, { { 0, 5.4 }, { 1.6, 4.9 }, { d / 2 + 1.1, 0 } }, ID, straw, {
		couche = m.lisse,
		chaume = true,
		debord = 1.1,
		epais = 0.62,
		rives = sombre(straw, 0.12),
		rive = 0.95,
		faite = sombre(straw, 0.08),
		pignon = { m.bois, C.boisClair },
	})
	Batir.porte(m, faces[1][1], 2.6, 4.3, { cintre = true, vitre = true, marche = true })
	for _, x in { -3.7, 3.7 } do
		Batir.fenetre(m, sur(faces[1], x, 3.5), 1.7, 1.8, { volets = true, fleurs = x // 1 })
	end
	Batir.lanterne(m, sur(faces[1], 2, 4.1), 0.85)
	-- Côtés et arrière
	Batir.fenetre(m, sur(faces[2], 1.6, 3.5), 1.7, 1.8, { fleurs = 2 })
	Batir.fenetre(m, sur(faces[4], 0, 3.5), 2.2, 1.8, { volets = true, fleurs = 1 })
	Batir.fenetre(m, sur(faces[4], 0, 8.3), 1.2, 1.2, { appui = false })
	for _, x in { -3, 3 } do
		Batir.fenetre(m, sur(faces[3], x, 3.5), 1.7, 1.8, { volets = true })
	end
	Batir.cheminee(m, CF(w / 2 + 0.7, 0, 1.6), V(2, 11.4, 2.2), C.pierre, 1)
	Batir.lierre(m, { { -4.6, 1.6, 1.3 }, { -4.2, 2.7, 1.5 }, { -4.7, 3.9, 1.3 }, { -3.7, 4.9, 1.2 } }, faces[2][1], C.rose)
end

-- Maison à colombages : étage en encorbellement, pignon sur la rue
local function colombage(m: any)
	local w, d = 9.6, 9.4
	Batir.soubassement(m, w, d, 1.2, ID)
	m.pierre:pave(V(w, 3.9, d), CF(0, 3, 0), C.pierre:Lerp(C.creme, 0.35), { force = 0.4 })
	local low = Batir.faces(w, d, ID)
	for f, face in low do
		Batir.briques(m.pierre, { { -3.6, 1.9 + f % 2 * 0.4 }, { 3.7, 3.9 }, { -3.8, 4.1 }, { 3.5, 2 } }, face[1], C.pierre, Vector2.new(1.2, 0.6))
	end
	-- Étage, plus large que le rez-de-chaussée, porté par des corbeaux
	local W, D, floor, top = 11, 10.8, 5, 9.6
	m.bois:pave(V(W + 0.2, 0.5, D + 0.2), CF(0, floor, 0), C.boisSombre, { arete = 0.1, uni = true })
	m.mur:pave(V(W, top - floor, D), CF(0, (top + floor) / 2, 0), BLANC, { force = 0.3 })
	Batir.angles(m, W, D, top - floor - 0.55, ID, C.boisSombre, 0.62, floor)
	local high = Batir.faces(W, D, ID)
	for f, face in high do
		local half = (face[2] :: number) / 2
		local cf = face[1]
		Batir.poutre(m, { -half, top - 0.2 }, { half, top - 0.2 }, 0.46, cf, C.boisSombre)
		Batir.poutre(m, { -half, floor + 1.5 }, { half, floor + 1.5 }, 0.34, cf, C.boisSombre)
		for _, s in { -1, 1 } do
			Batir.poutre(m, { s * 1.5, floor + 0.2 }, { s * 1.5, top - 0.3 }, 0.34, cf, C.boisSombre)
			-- Croix de Saint-André dans les panneaux d'angle
			Batir.poutre(m, { s * 1.7, floor + 1.7 }, { s * (half - 0.3), top - 0.45 }, 0.3, cf, C.boisSombre)
			if f % 2 == 1 then
				Batir.poutre(m, { s * 1.7, top - 0.45 }, { s * (half - 0.3), floor + 1.7 }, 0.3, cf, C.boisSombre)
			end
		end
		for i = -2, 2 do
			m.bois:pave(V(0.4, 0.5, 0.9), cf * CF(i * 2.3, floor - 0.42, 0.25), C.bois, { uni = true })
		end
		Batir.fenetre(m, cf * CF(0, floor + 3, 0), 1.9, 1.7, { carreaux = { 2, 2 }, fleurs = if f == 1 or f == 3 then f else nil })
	end
	Batir.comble(m, D, W, top, { { 0, 6.6 }, { W / 2 + 1, 0 } }, CFrame.Angles(0, math.pi / 2, 0), GRIS, { debord = 1, pignon = { m.mur, BLANC }, rives = C.boisSombre })
	for _, z in { -D / 2, D / 2 } do
		local cf = CF(0, 0, z) * CFrame.Angles(0, if z > 0 then math.pi else 0, 0)
		Batir.poutre(m, { 0, top }, { 0, top + 4.7 }, 0.34, cf, C.boisSombre)
		for _, s in { -1, 1 } do
			Batir.poutre(m, { 0, top + 0.2 }, { s * 2.7, top + 2.7 }, 0.3, cf, C.boisSombre)
		end
	end
	Batir.porte(m, low[1][1] * CF(1.7, 0, 0), 2.7, 4.2, { cintre = true, marche = true })
	Batir.fenetre(m, sur(low[1], -2.4, 3), 2.2, 1.7, { cintre = false, carreaux = { 3, 2 } })
	Batir.lanterne(m, sur(low[1], -0.5, 4), 0.85)
	for _, i in { 2, 4 } do
		Batir.fenetre(m, sur(low[i], 0, 3), 2, 1.6, {})
	end
	Batir.porte(m, low[3][1] * CF(-1.6, 0, 0), 2.3, 3.8, {})
	Batir.cheminee(m, CF(2.7, 11, 2.4), V(1.5, 5, 1.5), C.brique, 2)
end

-- Maison de brique : toit à quatre pans, chaînes d'angle, deux lucarnes et un porche à colonnes
local function brique(m: any)
	local w, d, top = 12.4, 9.8, 6.6
	Batir.soubassement(m, w, d, 1.2, ID)
	m.mur:pave(V(w, top - 1, d), CF(0, 1 + (top - 1) / 2, 0), BLANC, { force = 0.4 })
	local faces = Batir.faces(w, d, ID)
	for f, face in faces do
		local half = (face[2] :: number) / 2
		local spots = {}
		for i = 0, 8 do
			table.insert(spots, { ((i * 37 + f * 11) % 20 / 20 - 0.5) * (face[2] :: number) * 0.86, 1.6 + (i * 13 + f * 5) % 11 * 0.44 })
		end
		Batir.briques(m.mur, spots, face[1], GRIS)
		-- Chaînes d'angle, en pierres longues et courtes
		for i = 0, 5 do
			local long = if i % 2 == 0 then 1.15 else 0.75
			for _, s in { -1, 1 } do
				m.pierre:carreau(V(long, 0.84, 0.2), (face[1] :: CFrame) * CF(s * (half - long / 2 + 0.06), 1.65 + i * 0.88, -0.04), if i % 2 == 0 then clair(C.pierre, 0.2) else C.pierre, { arete = 0.08, uni = true })
			end
		end
		m.pierre:pave(V((face[2] :: number) + 0.7, 0.4, 0.5), (face[1] :: CFrame) * CF(0, top - 0.05, 0.05), clair(C.pierre, 0.25), { axe = 1, arete = 0.1, uni = true })
	end
	Batir.croupe(m, w + 2, d + 2, 5, 4.6, CF(0, top, 0), GRIS)
	for _, x in { -2.9, 2.9 } do
		Batir.lucarne(m, CF(x, top + 0.9, -4.2), 2.4, 1.9, 2.6, BLANC, GRIS)
	end
	-- Porche
	for _, x in { -1.9, 1.9 } do
		m.pierre:tour({ { 0.44, 0 }, { 0.44, 0.4 }, { 0.3, 0.55 }, { 0.26, 3.9 }, { 0.44, 4.1 }, { 0.44, 4.4 } }, CF(x, 0.3, -d / 2 - 1.7), clair(C.creme, 0.2), { pans = 8, force = 0.35 })
	end
	m.pierre:pave(V(5.4, 0.36, 2.9), CF(0, 0.18, -d / 2 - 1.2), clair(C.pierre, 0.12), { arete = 0.1 })
	m.bois:pave(V(5, 0.5, 2.7), CF(0, 4.9, -d / 2 - 1.2), C.creme, { arete = 0.1, uni = true })
	Batir.comble(m, 2.7, 4.6, 5.1, { { 0, 1.5 }, { 2.7, 0 } }, CF(0, 0, -d / 2 - 1.2) * CFrame.Angles(0, math.pi / 2, 0), GRIS, { debord = 0.25, rangs = 2, rive = 0.4, pignon = { m.bois, C.creme } })
	Batir.porte(m, faces[1][1] * CF(0, 0.36, 0), 2.6, 4, { vitre = true })
	for _, x in { -4.1, 4.1 } do
		Batir.fenetre(m, sur(faces[1], x, 3.6), 1.8, 2.4, { carreaux = { 2, 3 }, fleurs = 3 })
	end
	for _, i in { 2, 4 } do
		for _, x in { -2.3, 2.3 } do
			Batir.fenetre(m, sur(faces[i], x, 3.6), 1.7, 2.3, { carreaux = { 2, 3 } })
		end
	end
	for _, x in { -3.6, 0, 3.6 } do
		Batir.fenetre(m, sur(faces[3], x, 3.6), 1.7, 2.3, { carreaux = { 2, 3 }, fleurs = if x == 0 then 1 else nil })
	end
	Batir.cheminee(m, CF(-3.6, top + 1.6, 1.6), V(1.6, 5, 1.5), C.brique, 2)
end

-- Chalet : rez-de-chaussée de pierre, étage en planches et balcon fleuri sous un large toit
local function chalet(m: any)
	local w, d, floor, top = 11, 9.6, 4.4, 8.8
	Batir.soubassement(m, w, d, 1.2, ID)
	m.pierre:pave(V(w, floor - 1, d), CF(0, 1 + (floor - 1) / 2, 0), C.pierre:Lerp(C.creme, 0.25), { force = 0.4 })
	local faces = Batir.faces(w, d, ID)
	for f, face in faces do
		Batir.briques(m.pierre, { { -4, 1.8 }, { 4.1, 2.7 }, { -4.2, 3.6 }, { 1.6, 3.8 } }, face[1], if f % 2 == 0 then C.pierre else sombre(C.pierre, 0.06), Vector2.new(1.3, 0.62))
		Batir.bardage(m.bois, (face[2] :: number) + 0.3, top - floor, (face[1] :: CFrame) * CF(0, 0, -0.12), C.bois, { y = floor, graine = f, large = 0.86 })
	end
	m.bois:pave(V(w, top - floor, d), CF(0, (top + floor) / 2, 0), C.boisSombre, { uni = true })
	Batir.angles(m, w + 0.3, d + 0.3, top - floor - 0.5, ID, C.boisSombre, 0.6, floor)
	-- Large toit, faîte vers la rue, pierres posées dessus
	local turned = CFrame.Angles(0, math.pi / 2, 0)
	Batir.comble(m, d, w, top, { { 0, 3.9 }, { w / 2 + 2, 0 } }, turned, GRIS, { debord = 1.9, pignon = { m.bois, C.bois }, rives = C.boisSombre, rive = 0.8, large = 1.7 })
	for i, spot in { { -3.6, -3 }, { -5, 2 }, { 3.4, 0.4 }, { 5.2, -4 }, { 4.4, 4.4 } } do
		local y = top + 3.9 * (1 - math.abs(spot[1]) / (w / 2 + 2)) - 0.72
		m.pierre:boule(V(1, 0.6, 0.9), CF(spot[1], y, spot[2]), C.pierre, "rocher", { graine = i, finesse = 0 })
	end
	-- Balcon : plancher, jambes de force, garde-corps découpé, jardinières
	local z = -d / 2 - 1.1
	m.bois:pave(V(w + 0.4, 0.34, 2.3), CF(0, floor + 0.1, z), C.boisClair, { arete = 0.08, uni = true })
	for _, x in { -w / 2 + 0.3, 0, w / 2 - 0.3 } do
		m.bois:tube({ V(x, floor - 1.7, -d / 2), V(x, floor - 0.1, z - 0.9) }, 0.4, C.boisSombre, { pans = 4, uni = true, ouvert = true })
	end
	local rail = z - 1.05
	Batir.gardeCorps(m, V(-w / 2, floor + 0.25, rail), V(w / 2, floor + 0.25, rail), 1.7, C.boisClair)
	for _, x in { -w / 2, w / 2 } do
		Batir.gardeCorps(m, V(x, floor + 0.25, rail), V(x, floor + 0.25, -d / 2 - 0.2), 1.7, C.boisClair)
	end
	for i, x in { -3.5, 0, 3.5 } do
		Batir.jardiniere(m, CF(x, floor + 1.45, rail - 0.12), 2.9, i, C.boisSombre)
	end
	Batir.porte(m, sur(faces[1], 0, floor + 0.25) * CF(0, 0, -0.2), 2.2, 3.4, { vitre = true })
	for _, x in { -3.4, 3.4 } do
		Batir.fenetre(m, sur(faces[1], x, floor + 2.3) * CF(0, 0, -0.2), 1.6, 1.7, { volets = true })
		Batir.fenetre(m, sur(faces[1], x, 2.7), 1.7, 1.5, {})
	end
	Batir.porte(m, faces[1][1], 2.4, 3.6, { marche = true })
	for _, i in { 2, 4 } do
		Batir.fenetre(m, sur(faces[i], 0, floor + 2.3) * CF(0, 0, -0.2), 1.8, 1.7, { volets = true, fleurs = i })
	end
	for _, x in { -2.6, 2.6 } do
		Batir.fenetre(m, sur(faces[3], x, floor + 2.3) * CF(0, 0, -0.2), 1.8, 1.7, { volets = true, fleurs = 4 })
		Batir.fenetre(m, sur(faces[3], x, 2.7), 1.7, 1.5, {})
	end
	-- Bûches rangées sous le balcon
	for i = 0, 8 do
		local row = i // 4
		m.bois:cylindre(1.1, 0.62, CF(-4.6 + (i % 4) * 0.66 + row * 0.33, 0.34 + row * 0.56, -d / 2 - 0.8) * CFrame.Angles(math.pi / 2, 0, 0), if i % 2 == 0 then C.tronc else clair(C.boisClair, 0.1), 6, { uni = true })
	end
	Batir.cheminee(m, CF(2.8, top + 1.4, 1.8), V(1.5, 4.4, 1.5), C.pierre, 1)
end

-- Maison à tourelle : corps à deux niveaux, tour ronde à flèche, balcon rond
local function tourelle(m: any)
	local w, d, top = 9.2, 9, 8.4
	local shift = CF(-1.5, 0, 0.4)
	Batir.soubassement(m, w, d, 1.2, shift)
	m.mur:pave(V(w, top - 1, d), shift * CF(0, 1 + (top - 1) / 2, 0), BLANC, { force = 0.4 })
	local faces = Batir.faces(w, d, shift)
	for _, face in faces do
		m.bois:pave(V((face[2] :: number) + 0.5, 0.4, 0.5), (face[1] :: CFrame) * CF(0, 4.9, 0.05), C.creme, { axe = 1, arete = 0.1, uni = true })
	end
	Batir.angles(m, w, d, top - 0.55, shift, C.creme, 0.6)
	Batir.comble(m, w, d, top, { { 0, 5.4 }, { d / 2 + 1, 0 } }, shift, GRIS, { pignon = { m.mur, BLANC } })
	-- Tourelle à huit pans, à l'angle
	local tower = CF(4, 0, -3.1)
	local high = 11.2
	m.pierre:tour({ { 3, 0 }, { 3, 1.3 }, { 2.75, 1.45 } }, tower, C.pierre, { pans = 8 })
	m.mur:tour({ { 2.66, 1.3 }, { 2.66, high } }, tower, BLANC, { pans = 8, force = 0.4, ouvert = true })
	for _, y in { 4.9, high - 0.2 } do
		m.bois:tour({ { 2.7, y - 0.2 }, { 2.92, y - 0.1 }, { 2.92, y + 0.18 }, { 2.7, y + 0.26 } }, tower, C.creme, { pans = 8, uni = true, ouvert = true })
	end
	Batir.fleche(m, 3.6, 6.6, 8, tower * CF(0, high, 0), GRIS)
	-- Fenêtres de la tourelle : un pan sur deux
	local apothem = 2.66 * math.cos(math.pi / 8)
	for _, turn in { 0, -90, 90 } do
		local pan = tower * CFrame.Angles(0, math.rad(turn), 0) * CF(0, 0, -apothem)
		for _, y in { 3.1, 7.8 } do
			if turn ~= 90 or y > 5 then
				Batir.fenetre(m, pan * CF(0, y, 0), 1.1, 1.9, { cintre = true, carreaux = { 2, 2 } })
			end
		end
	end
	Batir.porte(m, faces[1][1] * CF(1.1, 0, 0), 2.5, 4.2, { cintre = true, vitre = true, marche = true })
	Batir.lanterne(m, sur(faces[1], 3, 3.9), 0.85)
	Batir.fenetre(m, sur(faces[1], -2.6, 3.2), 1.8, 1.9, { volets = true, fleurs = 1 })
	Batir.fenetre(m, sur(faces[1], -2.6, 6.8), 1.6, 1.7, { volets = true })
	Batir.fenetre(m, sur(faces[1], 1.1, 6.8), 1.6, 1.7, {})
	for _, i in { 2, 4 } do
		Batir.fenetre(m, sur(faces[i], if i == 2 then 2.4 else 0, 3.2), 1.7, 1.9, { fleurs = 3 })
		Batir.fenetre(m, sur(faces[i], if i == 2 then 2.4 else 0, 6.9), 1.5, 1.6, {})
	end
	for _, x in { -2.4, 2.4 } do
		Batir.fenetre(m, sur(faces[3], x, 3.2), 1.7, 1.9, { volets = true })
		Batir.fenetre(m, sur(faces[3], x, 6.8), 1.6, 1.7, { fleurs = 2 })
	end
	Batir.cheminee(m, shift * CF(-2.8, top + 1.6, 1.6), V(1.5, 5.2, 1.5), C.brique, 2)
end

-- Petite grange aménagée : toit brisé, grande porte vitrée, poutre de levage
local function grange(m: any)
	local w, d, top = 11.4, 10.2, 5.4
	Batir.soubassement(m, w, d, 1, ID)
	m.mur:pave(V(w, top - 0.9, d), CF(0, 0.9 + (top - 0.9) / 2, 0), GRIS, { uni = true })
	local faces = Batir.faces(w, d, ID)
	for _, face in faces do
		Batir.planches(m.mur, (face[2] :: number), top - 1, (face[1] :: CFrame) * CF(0, 0, -0.1), BLANC, { y = 1, sombre = Color3.fromRGB(214, 210, 214), large = 1.15 })
	end
	Batir.angles(m, w + 0.1, d + 0.1, top - 0.6, ID, C.creme, 0.62)
	local profil = { { 0, 6.4 }, { 3.6, 4.3 }, { w / 2 + 0.9, 0 } }
	local turned = CFrame.Angles(0, math.pi / 2, 0)
	Batir.comble(m, d, w, top, profil, turned, GRIS, { debord = 0.9, pignon = { m.mur, BLANC }, planche = 1.15 })
	-- Porte à deux battants, croisillons crème
	Batir.porte(m, faces[1][1], 4.2, 4.4, { double = true, bois = C.boisClair, marche = true })
	for _, s in { -1, 1 } do
		Batir.poutre(m, { s * 0.25, 0.3 }, { s * 1.95, 2.1 }, 0.24, faces[1][1] * CF(0, 0, -0.32), C.creme, 0.12)
		Batir.poutre(m, { s * 1.95, 2.3 }, { s * 0.25, 4.1 }, 0.24, faces[1][1] * CF(0, 0, -0.32), C.creme, 0.12)
		Batir.fenetre(m, sur(faces[1], s * 3.9, 3.2), 1.4, 1.7, { fleurs = 2 + s })
		Batir.lanterne(m, sur(faces[1], s * 2.7, 4.3), 0.8)
	end
	-- Fenêtre ronde du grenier et poutre de levage
	local attic = sur(faces[1], 0, 8) * CF(0, 0, -0.12)
	m.verre:tour({ { 1.15, 0 }, { 0, 0.03 } }, attic * CFrame.Angles(-math.pi / 2, 0, 0), C.vitre, { pans = 10, uni = true, ouvert = true })
	m.bois:tour({ { 1.15, -0.05 }, { 1.15, 0.24 }, { 1.45, 0.24 }, { 1.45, -0.05 } }, attic * CFrame.Angles(-math.pi / 2, 0, 0), C.creme, { pans = 10, uni = true, ouvert = true })
	m.bois:carreau(V(0.16, 2.3, 0.14), attic * CF(0, 0, -0.1), C.creme, { uni = true })
	m.bois:carreau(V(2.3, 0.16, 0.14), attic * CF(0, 0, -0.1), C.creme, { uni = true })
	m.bois:pave(V(0.5, 0.5, 2.4), sur(faces[1], 0, 10.6) * CF(0, 0, -0.9), C.boisSombre, { axe = 3, arete = 0.08, uni = true })
	m.metal:tube({ V(0, 10.4, -d / 2 - 1.7), V(0, 9.6, -d / 2 - 1.7) }, 0.1, C.fer, { pans = 4, uni = true })
	m.metal:tube({ V(0, 9.6, -d / 2 - 1.7), V(0.25, 9.35, -d / 2 - 1.7), V(0, 9.1, -d / 2 - 1.7), V(-0.22, 9.25, -d / 2 - 1.7) }, 0.12, C.jaune, { pans = 4, uni = true })
	for _, i in { 2, 4 } do
		for _, x in { -2.6, 2.6 } do
			Batir.fenetre(m, sur(faces[i], x, 3.2), 1.6, 1.7, { fleurs = i + x // 1 })
		end
	end
	Batir.porte(m, faces[3][1], 2.4, 4, { bois = C.boisClair })
	for _, x in { -3.6, 3.6 } do
		Batir.fenetre(m, sur(faces[3], x, 3.2), 1.6, 1.7, {})
	end
	Batir.fenetre(m, sur(faces[3], 0, 7.8), 1.8, 1.8, { fleurs = 1 })
	Batir.cheminee(m, CF(2.6, top + 3.6, 2.6), V(1.4, 4, 1.4), C.brique, 1)
end

-- Cottage à véranda : bardage couché, galerie couverte sur toute la façade, fauteuil à bascule
local function veranda(m: any)
	local w, d, top = 12.2, 7.6, 6
	local shift = CF(0, 0, 1.3)
	Batir.soubassement(m, w, d, 1, shift)
	m.mur:pave(V(w, top - 0.9, d), shift * CF(0, 0.9 + (top - 0.9) / 2, 0), GRIS, { uni = true })
	local faces = Batir.faces(w, d, shift)
	for f, face in faces do
		Batir.bardage(m.mur, face[2], top - 1, face[1], BLANC, { y = 1, graine = f * 2, large = 0.72, sombre = Color3.fromRGB(222, 220, 226) })
	end
	Batir.angles(m, w + 0.1, d + 0.1, top - 0.55, shift, C.creme, 0.6)
	Batir.comble(m, w, d, top, { { 0, 4.8 }, { d / 2 + 0.9, 0 } }, shift, GRIS, { pignon = { m.mur, BLANC } })
	Batir.lucarne(m, shift * CF(0, top + 0.7, -d / 2 + 0.5), 3, 2.2, 3, BLANC, GRIS)
	-- Galerie : plancher, poteaux tournés, garde-corps et son toit
	local front = -d / 2 + 1.3
	m.bois:pave(V(w + 0.4, 0.8, 3), CF(0, 0.4, front - 1.5), C.boisClair, { arete = 0.1, force = 0.3 })
	for i = 0, 10 do
		m.bois:carreau(V(1.06, 2.9, 0.1), CF(-w / 2 + 0.6 + i * 1.1, 0.83, front - 1.5) * CFrame.Angles(math.pi / 2, 0, 0), C.boisClair:Lerp(C.bois, (i * 3 % 4) / 5), { arete = 0.05, uni = true })
	end
	for _, x in { -w / 2 + 0.2, -2, 2, w / 2 - 0.2 } do
		Batir.poteau(m, CF(x, 0.8, front - 2.7), 4.1, 0.46, C.creme, { socle = false, jambes = { 90, -90 }, jambe = 0.8 })
	end
	for _, s in { -1, 1 } do
		Batir.gardeCorps(m, V(s * 2.2, 0.85, front - 2.7), V(s * (w / 2 - 0.3), 0.85, front - 2.7), 1.5, C.creme)
	end
	local cover = CF(0, 5.35, front - 1.45) * CFrame.Angles(math.rad(-16), 0, 0)
	Batir.pan(m.toit, cover, 3.7, (w + 1.4) / 2, GRIS, { rangs = 3 })
	m.bois:pave(V(w + 0.9, 0.42, 0.42), CF(0, 4.85, front - 2.72), C.creme, { axe = 1, arete = 0.08, uni = true })
	m.pierre:pave(V(3.6, 0.42, 1), CF(0, 0.21, front - 3.4), clair(C.pierre, 0.12), { arete = 0.1 })
	Batir.porte(m, faces[1][1] * CF(0, 0.8, 0), 2.4, 4, { vitre = true })
	for _, x in { -4, 4 } do
		Batir.fenetre(m, sur(faces[1], x, 3.7), 2.1, 2, { volets = true })
	end
	-- Fauteuil à bascule et pot de fleurs
	local chair = CF(-4, 0.9, front - 1.3) * CFrame.Angles(0, 0.5, 0)
	for _, x in { -0.6, 0.6 } do
		m.bois:tube({ chair * V(x, 0.28, -1), chair * V(x, 0.06, -0.2), chair * V(x, 0.12, 0.6), chair * V(x, 0.42, 1.2) }, 0.16, C.bois, { pans = 4, uni = true })
	end
	m.bois:pave(V(1.4, 0.16, 1.2), chair * CF(0, 1, -0.1), C.boisClair, { uni = true })
	m.bois:pave(V(1.4, 1.7, 0.16), chair * CF(0, 1.8, 0.6) * CFrame.Angles(math.rad(14), 0, 0), C.boisClair, { uni = true })
	m.lisse:tour({ { 0.4, 0 }, { 0.56, 0.8 }, { 0.62, 0.9 } }, CF(4.6, 0.86, front - 1.4), C.brique, { pans = 8 })
	Batir.lierre(m, { { 4.6, 2.2, 1.4 } }, CF(0, 0, front - 1.2), C.jaune)
	for _, i in { 2, 4 } do
		Batir.fenetre(m, sur(faces[i], 0, 3.6), 2, 2, { volets = true, fleurs = i })
	end
	for _, x in { -3.6, 0, 3.6 } do
		Batir.fenetre(m, sur(faces[3], x, 3.6), 1.7, 1.9, { fleurs = if x ~= 0 then 2 else nil })
	end
	Batir.cheminee(m, shift * CF(-w / 2 - 0.6, 0, 1), V(1.7, 11, 1.9), C.brique, 1)
end

-- height : du corps de la maison qui arrête les joueurs ; smoke : sortie de la cheminée
Maisons.MODELES = {
	{ name = "chaumiere", make = chaumiere, body = V(12.6, 9, 9.8), smoke = V(6.7, 12.6, 1.6) },
	{ name = "colombage", make = colombage, body = V(10, 12, 9.8), smoke = V(2.7, 17.4, 2.4) },
	{ name = "brique", make = brique, body = V(12.8, 9, 10.2), smoke = V(-3.6, 14.6, 1.6) },
	{ name = "tourelle", make = tourelle, body = V(9.6, 11, 9.4), shift = V(-1.5, 0, 0.4), smoke = V(-4.3, 16.6, 2) },
	{ name = "chalet", make = chalet, body = V(11.4, 11, 10), smoke = V(2.8, 16, 1.8) },
	{ name = "grange", make = grange, body = V(11.8, 9, 10.6), smoke = V(2.6, 14.4, 2.6) },
	{ name = "veranda", make = veranda, body = V(12.6, 9, 8), shift = V(0, 0, 1.3), smoke = V(-6.7, 12.4, 2.3) },
}

-- Une maison. model : numéro du modèle ; wall, roof : couleurs de l'enduit et du toit ; lit : fumée à la cheminée
function Maisons.maison(parent: Instance, cf: CFrame, model: number, wall: Color3, roof: Color3, lit: boolean?): Model
	local kind = Maisons.MODELES[model]
	local house = Bloc.model(parent, "Maison")
	local shift = kind.shift or Vector3.zero
	Bloc.mur(house, kind.body, cf * CF(shift.X, kind.body.Y / 2, shift.Z), Enum.Material.Wood)
	local parts = Bloc.moule(house, `maison:{kind.name}`, cf, kind.make, { fondre = { "metal", "terre" }, teinte = { mur = wall, toit = roof } })
	for _, matiere in { "verre", "lumiere" } do
		if parts[matiere] then
			parts[matiere]:AddTag("Fenetre") -- elles s'allument le soir
		end
	end
	if lit then
		fumee(house, cf * CF(kind.smoke))
	end
	return house
end

return Maisons
