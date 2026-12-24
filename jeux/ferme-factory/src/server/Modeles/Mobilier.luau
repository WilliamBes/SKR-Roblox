-- Petit mobilier du village : bancs de fonte et de bois, charrette de citrouilles. cf : au sol, au milieu, façade vers -Z.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Palette = require(ReplicatedStorage.Shared.Palette)
local Bloc = require(script.Parent.Bloc)
local Decor = require(script.Parent.Decor)

local Mobilier = {}

local C = Palette.couleurs
local V, CF = Vector3.new, CFrame.new
local clair, sombre = Palette.clair, Palette.sombre
local OR = C.jaune:Lerp(C.orange, 0.35)

local function tourne(x: number, y: number, z: number): CFrame
	return CFrame.Angles(math.rad(x), math.rad(y), math.rad(z))
end

-- Banc public : deux flasques de fonte courbes, assise et dossier en lattes, un épi doré au milieu du dossier
local function banc(m: any)
	for _, s in { -1, 1 } do
		local x = s * 2.3
		-- Pied avant et accoudoir, d'un seul trait
		m.metal:tube({ V(x, 0.12, -1), V(x, 0.62, -0.7), V(x, 1.3, -0.82), V(x, 2.05, -0.98), V(x, 2.42, -0.7), V(x, 2.44, -0.1), V(x, 2.34, 0.86) }, 0.24, C.fer, { pans = 6 })
		-- Pied arrière et montant du dossier
		m.metal:tube({ V(x, 0.12, 1.12), V(x, 0.66, 0.74), V(x, 1.4, 0.66), V(x, 2.4, 0.92), V(x, 3.3, 1.26), V(x, 3.52, 1.14), V(x, 3.4, 0.96) }, 0.26, C.fer, { pans = 6 })
		m.metal:tube({ V(x, 1.34, -0.8), V(x, 1.26, 0.7) }, 0.2, C.fer, { pans = 4, uni = true })
		-- Volute sous l'assise
		m.metal:tube({ V(x, 0.62, -0.62), V(x, 0.98, -0.2), V(x, 0.86, 0.2), V(x, 0.62, 0.1), V(x, 0.7, -0.08) }, 0.14, C.fer, { pans = 4, uni = true })
		for _, z in { -1.02, 1.14 } do
			m.metal:pave(V(0.46, 0.16, 0.52), CF(x, 0.08, z), C.fer, { arete = 0.05, uni = true })
		end
		m.lisse:losange(V(0.34, 0.34, 0.34), CF(x, 2.46, -0.78), OR, { uni = true })
	end
	for i = 0, 3 do
		m.bois:pave(V(5.3, 0.17, 0.37), CF(0, 1.5 - (if i == 0 or i == 3 then 0 else 0.05), -0.74 + i * 0.43), if i % 2 == 0 then C.boisClair else C.bois, { axe = 1, arete = 0.05, force = 0.7 })
	end
	for i = 0, 3 do
		local t = i / 3
		m.bois:pave(V(5.3, 0.36, 0.16), CF(0, 1.94 + i * 0.43, 0.66 + t * 0.42) * tourne(16 + t * 5, 0, 0), if i % 2 == 0 then C.bois else C.boisClair, { axe = 1, arete = 0.05, force = 0.7 })
	end
	-- Plaque ovale et son épi
	local plaque = CF(0, 2.6, 0.74) * tourne(19, 0, 0)
	m.metal:tour({ { 0.62, -0.06 }, { 0.62, 0.04 }, { 0, 0.07 } }, plaque * tourne(-90, 0, 0), C.fer, { pans = 10, uni = true })
	m.lisse:tube({ plaque * V(0, -0.42, -0.1), plaque * V(0, 0.2, -0.1) }, 0.08, OR, { pans = 4, uni = true })
	for k = 0, 2 do
		for _, s in { -1, 1 } do
			m.lisse:losange(V(0.27, 0.16, 0.1), plaque * CF(s * 0.14, -0.06 + k * 0.17, -0.1) * tourne(0, 0, s * 40), OR, { uni = true })
		end
	end
end

-- De quoi s'asseoir à plusieurs, le dos vers +Z : une place à chaque x de places, à height studs du sol, et leur invite (voir
-- Services/BancService)
function Mobilier.assise(parent: Instance, cf: CFrame, height: number, places: { number })
	local model = Bloc.model(nil, "Assise")
	for _, x in places do
		local seat = Instance.new("Seat")
		seat.Size = V(1.8, 0.2, 1.4)
		seat.CFrame = cf * CF(x, height - 0.1, 0)
		seat.Transparency = 1
		seat.Anchored = true
		Bloc.ghost(seat) -- on ne s'y assoit pas en passant : seulement par l'invite
		seat.Parent = model
	end
	local spot = Bloc.ghost(Bloc.part(model, V(0.2, 0.2, 0.2), cf * CF(0, height + 1.4, -0.6), C.bois))
	spot.Transparency = 1
	Bloc.prompt(spot, "prompt_sit", "Asseoir").MaxActivationDistance = 6.5
	model:AddTag("Banc")
	model.Parent = parent
end

-- free : on peut s'y asseoir ; sinon il est à quelqu'un, ou hors d'atteinte
function Mobilier.banc(parent: Instance, cf: CFrame, free: boolean?)
	Bloc.moule(parent, "banc", cf, banc, { fondre = { "metal" } })
	Bloc.mur(parent, V(5.2, 1.55, 1.9), cf * CF(0, 0.78, -0.05), Enum.Material.Wood)
	Bloc.mur(parent, V(5.2, 1.9, 0.4), cf * CF(0, 2.5, 0.95), Enum.Material.Wood)
	if free then
		Mobilier.assise(parent, cf * CF(0, 0, -0.1), 1.58, { -1.15, 1.15 })
	end
end

-- Roue de charrette, debout. cf : son moyeu, l'axe selon X
local function roue(m: any, cf: CFrame, radius: number)
	local flat = cf * tourne(0, 0, 90)
	m.bois:anneau(radius - 0.14, 0.3, flat, C.bois, 14, 4, { uni = true })
	m.metal:tour({ { radius, -0.12 }, { radius + 0.04, 0 }, { radius, 0.12 } }, flat, C.fer, { pans = 14, ouvert = true, uni = true })
	for k = 0, 7 do
		local a = k * math.pi / 4
		local ray = V(0, math.cos(a), math.sin(a))
		m.bois:tube({ cf * (ray * 0.2), cf * (ray * (radius - 0.2)) }, 0.17, C.boisClair, { pans = 4, uni = true, ouvert = true })
	end
	m.bois:cylindre(0.56, 0.62, flat, C.boisSombre, 8, { uni = true })
	m.metal:cylindre(0.66, 0.26, flat, C.fer, 6, { uni = true })
end

-- Charrette à bras posée sur sa béquille, les brancards vers -Z
local function charrette(m: any)
	for i = 0, 4 do
		m.bois:pave(V(0.76, 0.18, 5.2), CF(-1.6 + i * 0.8, 1.72, 0), if i % 2 == 0 then C.bois else C.boisClair, { axe = 3, arete = 0.04, uni = true })
	end
	for _, s in { -1, 1 } do
		for k = 0, 1 do
			m.bois:pave(V(0.16, 0.5, 5.3), CF(s * (2.02 + k * 0.08), 2.1 + k * 0.56, 0) * tourne(0, 0, -s * 8), if k == 0 then C.boisClair else C.bois, { axe = 3, arete = 0.04, uni = true })
		end
		for _, z in { -2.4, 0, 2.4 } do
			m.bois:pave(V(0.22, 1.4, 0.26), CF(s * 2.2, 2.3, z) * tourne(0, 0, -s * 8), C.boisSombre, { axe = 2, uni = true })
		end
		m.bois:tube({ V(s * 1.2, 1.56, 1), V(s * 1.25, 1.62, -2.6), V(s * 1.35, 1.9, -5.2) }, 0.24, C.boisSombre, { pans = 5, uni = true })
		roue(m, CF(s * 2.62, 1.6, 0.5), 1.6)
	end
	m.bois:tube({ V(-2.6, 1.6, 0.5), V(2.6, 1.6, 0.5) }, 0.3, C.fer, { pans = 6, uni = true })
	m.bois:tube({ V(-1.35, 1.9, -5.1), V(1.35, 1.9, -5.1) }, 0.2, C.bois, { pans = 5, uni = true })
	m.bois:tube({ V(0, 1.6, -2.2), V(0, 0.05, -2.5) }, 0.26, C.boisSombre, { pans = 4, uni = true })
	for _, z in { -2.62, 2.62 } do
		m.bois:pave(V(4, 0.9, 0.16), CF(0, 2.2, z), C.boisClair, { axe = 1, arete = 0.04, uni = true })
	end
end

function Mobilier.charrette(parent: Instance, cf: CFrame)
	Bloc.moule(parent, "charrette", cf, charrette, { fondre = { "metal" } })
	for i, load in { { -1, 1.8, -1.5, 1.8 }, { 0.9, 1.8, -1.6, 2 }, { -0.9, 1.8, 0.4, 2.1 }, { 1, 1.8, 0.5, 1.8 }, { 0, 1.8, 1.8, 1.9 }, { 0, 3, -0.5, 1.7 } } do
		Decor.pumpkin(parent, cf * CF(load[1], load[2], load[3]) * tourne(0, i * 50, 0), load[4])
	end
	Bloc.mur(parent, V(5.4, 3, 6), cf * CF(0, 1.5, 0), Enum.Material.Wood)
end

return Mobilier
