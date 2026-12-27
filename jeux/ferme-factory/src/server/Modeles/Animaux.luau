-- Les animaux de la ferme. cf : au sol, entre les pattes ; ils regardent vers -Z.
-- Même famille que les personnages : blocs à arête cassée, yeux noirs à deux reflets.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Palette = require(ReplicatedStorage.Shared.Palette)
local Bloc = require(script.Parent.Bloc)
local Roues = require(script.Parent.Roues)

local Animaux = {}

local C = Palette.couleurs
local V, CF = Vector3.new, CFrame.new
local clair, sombre = Palette.clair, Palette.sombre
local tourne = Roues.tourne

local TOUT = { "bois", "metal", "pierre", "terre" }

-- Œil rond et ses deux reflets, comme ceux des personnages. cf : sur la tête, face vers -Z
local function oeil(m: any, cf: CFrame, size: number)
	m.lisse:cylindre(0.05, size, cf * Roues.DEVANT, C.encre, 8, { uni = true })
	m.lisse:pave(V(size * 0.36, size * 0.36, 0.03), cf * CF(size * 0.16, size * 0.18, -0.035), clair(C.creme, 0.6), { uni = true })
	m.lisse:pave(V(size * 0.18, size * 0.18, 0.03), cf * CF(-size * 0.18, -size * 0.2, -0.035), clair(C.creme, 0.6), { uni = true })
end

-- Plumages : corps, ailes, bout des plumes et camail
local PLUMAGES = {
	{ C.creme, sombre(C.creme, 0.1), C.creme, clair(C.creme, 0.3) },
	{ C.boisClair, C.bois, sombre(C.bois, 0.3), clair(C.boisClair, 0.12) },
	{ sombre(C.acier, 0.3), sombre(C.acier, 0.45), C.creme, C.creme },
}

local function poule(m: any, tones: { Color3 })
	local body, wing, tip, neck = tones[1], tones[2], tones[3], tones[4]
	-- Corps en deux blocs arrondis, poitrail et cou
	m.lisse:pave(V(1.14, 0.94, 1.36), CF(0, 0.92, 0.08), body, { arete = 0.2, force = 0.5 })
	m.lisse:pave(V(0.94, 0.7, 0.6), CF(0, 0.94, -0.52), body, { arete = 0.18, force = 0.4 })
	m.lisse:pave(V(0.8, 0.84, 0.72), CF(0, 1.5, -0.44), neck, { arete = 0.16, haut = { 0.82, 0.84 }, uni = true })
	m.lisse:pave(V(0.72, 0.62, 0.68), CF(0, 2, -0.46), body, { arete = 0.15, uni = true })
	-- Bec, barbillons et crête à trois pointes
	m.lisse:pave(V(0.3, 0.36, 0.26), CF(0, 1.98, -0.94) * tourne(-90, 0, 0), C.orange, { haut = { 0.35, 0.4 }, uni = true })
	for _, s in { -1, 1 } do
		m.lisse:losange(V(0.14, 0.32, 0.14), CF(s * 0.1, 1.68, -0.82), C.rouge, { uni = true })
	end
	for i = 0, 2 do
		m.lisse:pave(V(0.15, 0.36 - math.abs(i - 1) * 0.08, 0.2), CF(0, 2.38, -0.68 + i * 0.2) * tourne(-12 + i * 12, 0, 0), C.rouge, { haut = { 0.8, 0.4 }, uni = true })
	end
	-- Queue : trois plumes en éventail
	for i = -1, 1 do
		m.lisse:pave(V(0.3, 0.98, 0.24), CF(i * 0.22, 1.5, 0.82) * tourne(38, 0, -i * 16), if i == 0 then wing else tip, { arete = 0.08, haut = { 0.7, 0.7 }, uni = true })
	end
	for _, s in { -1, 1 } do
		-- Aile en trois rangs de plumes
		for i = 0, 2 do
			m.lisse:pave(V(0.12, 0.3, 0.92 - i * 0.16), CF(s * (0.6 + i * 0.03), 1.16 - i * 0.2, 0.08 + i * 0.12) * tourne(8, 0, 0), if i == 2 then tip else wing, { arete = 0.05, uni = true })
		end
		-- Pattes à trois doigts
		m.lisse:pave(V(0.11, 0.5, 0.11), CF(s * 0.27, 0.28, 0.02), C.orange, { uni = true })
		for i = -1, 1 do
			m.lisse:pave(V(0.09, 0.08, 0.36), CF(s * 0.27, 0.05, 0) * tourne(0, i * 32, 0) * CF(0, 0, -0.16), C.orange, { uni = true })
		end
		oeil(m, CF(s * 0.37, 2.06, -0.54) * tourne(0, -s * 90, 0), 0.24)
	end
end

local function marquer(bird: Model, parts: { [string]: BasePart }): Model
	if parts.lisse then
		bird.PrimaryPart = parts.lisse
	end
	bird:AddTag("Poule") -- le client la fait picorer (voir client/Animations)
	return bird
end

-- kind : quel plumage, d'un nombre quelconque
function Animaux.poule(parent: Instance, cf: CFrame, kind: number): Model
	local n = kind % #PLUMAGES + 1
	local bird = Bloc.model(parent, "Poule")
	return marquer(bird, Bloc.moule(bird, "animal:poule" .. n, cf, function(m)
		poule(m, PLUMAGES[n])
	end, { fondre = TOUT, ombre = false, mobile = true }))
end

function Animaux.poussin(parent: Instance, cf: CFrame): Model
	local bird = Bloc.model(parent, "Poussin")
	return marquer(bird, Bloc.moule(bird, "animal:poussin", cf, function(m)
		m.lisse:pave(V(0.5, 0.44, 0.56), CF(0, 0.38, 0.04), C.jaune, { arete = 0.12, force = 0.4 })
		m.lisse:pave(V(0.4, 0.38, 0.38), CF(0, 0.74, -0.14), clair(C.jaune, 0.16), { arete = 0.1, uni = true })
		m.lisse:pave(V(0.13, 0.12, 0.16), CF(0, 0.7, -0.38), C.orange, { uni = true })
		m.lisse:pave(V(0.2, 0.16, 0.14), CF(0, 0.5, 0.34) * tourne(30, 0, 0), sombre(C.jaune, 0.1), { uni = true })
		for _, s in { -1, 1 } do
			m.lisse:pave(V(0.06, 0.2, 0.3), CF(s * 0.27, 0.4, 0.06), sombre(C.jaune, 0.1), { uni = true })
			m.lisse:pave(V(0.07, 0.18, 0.07), CF(s * 0.12, 0.1, 0), C.orange, { uni = true })
			oeil(m, CF(s * 0.205, 0.78, -0.2) * tourne(0, -s * 90, 0), 0.12)
		end
	end, { fondre = TOUT, ombre = false, mobile = true }))
end

----------------------------------------------------------------------------------------------------
-- Les vaches. Trois pièces : le corps, la tête et la queue, que le client anime chacune (voir client/Animations)

-- Robes : corps, taches, sabots
local ROBES = {
	{ C.creme, C.toit, C.boisSombre },
	{ clair(C.creme, 0.3), sombre(C.fer, 0.25), C.boisSombre },
	{ C.bois, C.creme, sombre(C.boisSombre, 0.3) },
}
local MUSEAU = C.rose
local TAILLE = 0.86 -- une vache dessinée pour une taille de 1

local function P(x: number, y: number): Vector2
	return Vector2.new(x, y)
end

-- Tache aux bords taillés, posée sur le plan de cf ; size : sa largeur et sa hauteur ; flip : dessinée à l'envers
local function tache(m: any, cf: CFrame, size: Vector2, color: Color3, flip: boolean?)
	local points = { P(-0.5, -0.12), P(-0.2, -0.5), P(0.18, -0.4), P(0.5, -0.16), P(0.42, 0.3), P(0.12, 0.5), P(-0.3, 0.38) }
	local list = {}
	for i, p in points do
		list[i] = if flip then P(-points[#points + 1 - i].X * size.X, points[#points + 1 - i].Y * size.Y) else P(p.X * size.X, p.Y * size.Y)
	end
	m.lisse:contour(list, 0.08, cf, color, { uni = true })
end

local function corps(m: any, robe: { Color3 })
	local body, patch, hoof = robe[1], robe[2], robe[3]
	m.lisse:pave(V(2.3, 2.3, 3.7), CF(0, 2.65, 0.2), body, { arete = 0.24, force = 0.5 })
	-- Garrot, croupe et encolure
	m.lisse:pave(V(1.7, 0.3, 1.2), CF(0, 3.88, -0.8), body, { arete = 0.12, haut = { 0.8, 0.7 }, uni = true })
	m.lisse:pave(V(1.5, 0.24, 0.9), CF(0, 3.84, 1.3), body, { arete = 0.1, haut = { 0.8, 0.7 }, uni = true })
	m.lisse:pave(V(1.5, 1.6, 0.9), CF(0, 3.2, -1.85), body, { arete = 0.16, force = 0.3 })
	for _, s in { -1, 1 } do
		local side = CF(s * 1.17, 2.7, 0.2) * tourne(0, -s * 90, 0)
		tache(m, side * CF(s * 0.75, 0.3, 0), Vector2.new(1.5, 1.35), patch, s < 0)
		tache(m, side * CF(s * -1.05, if s > 0 then -0.3 else 0.35, 0), Vector2.new(1, 1.1), patch, s > 0)
		tache(m, CF(s * 0.55, 1.75, 2.07) * tourne(0, 180, 0), Vector2.new(0.7, 0.7), patch, s > 0)
		for _, z in { -1.12, 1.5 } do
			m.lisse:pave(V(0.72, 1.35, 0.72), CF(s * 0.7, 0.98, z), body, { arete = 0.1, force = 0.4 })
			m.lisse:pave(V(0.8, 0.36, 0.82), CF(s * 0.7, 0.18, z), hoof, { arete = 0.08, uni = true })
		end
	end
	tache(m, CF(0.1, 3.82, 0.35) * tourne(90, 20, 0), Vector2.new(1.5, 1.1), patch)
	-- Pis et ses quatre trayons
	m.lisse:pave(V(1.1, 0.5, 1), CF(0, 1.34, 0.85), MUSEAU, { arete = 0.14, uni = true })
	for _, x in { -0.3, 0.3 } do
		for _, z in { 0.6, 1.1 } do
			m.lisse:pave(V(0.18, 0.26, 0.18), CF(x, 0.98, z), sombre(MUSEAU, 0.12), { uni = true })
		end
	end
end

-- La tête, depuis l'encolure. bell : sa cloche au collier ; horns : ses cornes
local function tete(m: any, robe: { Color3 }, bell: boolean, horns: boolean)
	local body, patch = robe[1], robe[2]
	m.lisse:pave(V(1.05, 1.15, 0.9), CF(0, 0.05, -0.2), body, { arete = 0.12, uni = true })
	m.lisse:pave(V(1.75, 1.65, 1.5), CF(0, 0.5, -1.05), body, { arete = 0.18, force = 0.35 })
	-- Tache sur l'œil gauche, toupet et museau rose à deux naseaux
	m.lisse:pave(V(0.84, 1.46, 1.3), CF(-0.5, 0.56, -1.06), patch, { arete = 0.15, uni = true })
	m.lisse:pave(V(0.76, 0.26, 0.7), CF(0, 1.38, -1.15), clair(body, 0.25), { arete = 0.08, haut = { 0.8, 0.8 }, uni = true })
	m.lisse:pave(V(1.66, 0.86, 0.72), CF(0, -0.02, -1.9), MUSEAU, { arete = 0.16, uni = true })
	for _, s in { -1, 1 } do
		m.lisse:pastille(0.2, 0.26, CF(s * 0.44, 0.06, -2.27), sombre(MUSEAU, 0.4), 6)
		oeil(m, CF(s * 0.47, 0.74, -1.82), 0.5)
		-- Oreilles tombantes, roses dedans
		local ear = CF(s * 0.86, 0.86, -0.86) * tourne(0, 0, s * -14)
		m.lisse:pave(V(0.86, 0.46, 0.24), ear * CF(s * 0.4, 0, 0), patch, { arete = 0.08, uni = true })
		m.lisse:pave(V(0.56, 0.24, 0.06), ear * CF(s * 0.42, 0, -0.14), MUSEAU, { uni = true })
		if horns then
			m.lisse:tour({ { 0.17, 0 }, { 0.13, 0.36 }, { 0, 0.72 } }, CF(s * 0.6, 1.26, -0.86) * tourne(0, 0, s * -16), C.paille, { pans = 6, uni = true })
		end
	end
	if bell then
		m.lisse:pave(V(1.2, 0.22, 1.02), CF(0, -0.5, -0.24), C.rouge, { arete = 0.05, uni = true })
		m.lisse:tour({ { 0.34, 0 }, { 0.3, 0.1 }, { 0.2, 0.44 }, { 0.12, 0.5 }, { 0, 0.5 } }, CF(0, -1.06, -0.62), C.jaune, { pans = 8, uni = true })
		m.lisse:losange(V(0.16, 0.2, 0.16), CF(0, -1.08, -0.62), C.fer, { uni = true })
	end
end

-- Une tête de vache seule, qui remue. cf : à l'encolure
function Animaux.tete(parent: Instance, cf: CFrame, kind: number, calf: boolean?): Model
	local n = kind % #ROBES + 1
	local size = if calf then TAILLE * 0.62 else TAILLE
	local head = Bloc.model(parent, "TeteVache")
	local parts = Bloc.moule(head, "animal:tete" .. (if calf then "Veau" else "Vache") .. n, cf, function(m)
		tete(m, ROBES[n], not calf, not calf)
	end, { fondre = TOUT, ombre = false, mobile = true, echelle = size })
	if parts.lisse then
		head.PrimaryPart = parts.lisse
	end
	head:AddTag("Vache")
	return head
end

-- kind : quelle robe, d'un nombre quelconque ; calf : un veau
function Animaux.vache(parent: Instance, cf: CFrame, kind: number, calf: boolean?): Model
	local n = kind % #ROBES + 1
	local size = if calf then TAILLE * 0.62 else TAILLE
	local cow = Bloc.model(parent, "CorpsVache")
	Bloc.moule(cow, "animal:vache" .. n, cf, function(m)
		corps(m, ROBES[n])
	end, { fondre = TOUT, echelle = size })
	-- Queue à toupet, qui balance de gauche à droite
	local tail = Bloc.model(cow, "Queue")
	local parts = Bloc.moule(tail, "animal:queue" .. n, cf * CF(0, 3.5 * size, 2.08 * size) * tourne(0, 90, 0), function(m)
		m.lisse:tube({ V(0.02, 0, 0), V(-0.24, -0.1, 0), V(-0.34, -0.7, 0), V(-0.3, -1.6, 0) }, 0.17, ROBES[n][1], { pans = 5, uni = true })
		m.lisse:pave(V(0.32, 0.6, 0.32), CF(-0.3, -1.86, 0), ROBES[n][2], { arete = 0.08, uni = true })
	end, { fondre = TOUT, ombre = false, mobile = true, echelle = size })
	if parts.lisse then
		tail.PrimaryPart = parts.lisse
	end
	tail:SetAttribute("Balance", 0.32)
	tail:SetAttribute("Speed", 1.5 + (kind * 3 % 5) * 0.23)
	tail:AddTag("Helice")
	Animaux.tete(cow, cf * CF(0, 3.5 * size, -2.05 * size), kind, calf)
	return cow
end

return Animaux
