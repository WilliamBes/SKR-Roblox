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

return Animaux
