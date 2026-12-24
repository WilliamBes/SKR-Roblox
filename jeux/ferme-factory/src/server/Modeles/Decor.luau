-- Petits décors d'une ferme : fleurs, cailloux, bottes de paille, tonneaux, brouette, citrouilles, boîte aux lettres,
-- souches, bordure de champ. Chacun est moulé en une pièce par matière ; les petits se traversent.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Palette = require(ReplicatedStorage.Shared.Palette)
local Bloc = require(script.Parent.Bloc)
local Voirie = require(script.Parent.Voirie)

local Decor = {}

local C = Palette.couleurs
local V, CF = Vector3.new, CFrame.new
local clair, sombre = Palette.clair, Palette.sombre
local CUT_WOOD = clair(C.boisClair, 0.25)

-- Bouquets : couleur des pétales, puis du cœur
local BOUQUETS = { { C.creme, C.jaune }, { C.jaune, C.orange }, { C.rose, C.jaune }, { C.violet, C.creme }, { C.rouge, C.jaune }, { C.bleuClair, C.creme } }

-- Une fleur à cinq pétales francs sur sa tige. at : son pied
local function flower(m: any, at: Vector3, height: number, petal: Color3, heart: Color3, seed: number)
	local lean = V(math.cos(seed * 2.1) * 0.16, 0, math.sin(seed * 2.1) * 0.16)
	local top = at + V(0, height, 0) + lean
	m.lisse:tube({ at, top }, 0.09, C.feuille, { pans = 3, uni = true, ouvert = true })
	local cf = CF(top) * CFrame.Angles(lean.Z * 1.6, seed, -lean.X * 1.6)
	m.lisse:tour({ { 0.06, -0.06 }, { 0.36, 0.08 }, { 0.12, 0.12 } }, cf, petal, { pans = 5, uni = true, ouvert = true })
	m.lisse:tour({ { 0.15, 0.1 }, { 0, 0.26 } }, cf, heart, { pans = 5, uni = true, ouvert = true })
	-- Une feuille à mi-hauteur
	local side = V(-lean.Z, 0, lean.X).Unit
	local low = at + V(0, height * 0.35, 0)
	m.lisse:face({ low, low + side * 0.28 + V(0, 0.18, 0), low + side * 0.42 + V(0, 0.05, 0) }, V(0, 1, 0), sombre(C.feuille, 0.05))
end

-- Bouquet de cinq fleurs serrées et son herbe. position : au sol ; kind : couleur imposée (1 à 6)
function Decor.flowers(parent: Instance, position: Vector3, random: Random, kind: number?)
	local look = kind or random:NextInteger(1, #BOUQUETS)
	local cf = CF(position) * CFrame.Angles(0, random:NextNumber(0, 6.28), 0)
	Bloc.moule(parent, `fleurs:{look}`, cf, function(m)
		for i = 0, 4 do
			local angle, reach = i * 2.4 + look, 0.25 + i * 0.2
			flower(m, V(math.cos(angle) * reach, 0, math.sin(angle) * reach), 0.62 + (i * 3 % 4) * 0.13, BOUQUETS[look][1], BOUQUETS[look][2], i + look)
		end
		Voirie.touffe(m.lisse, V(0.5, 0, -0.5), 0.75, look)
		Voirie.touffe(m.lisse, V(-0.55, 0, 0.35), 0.65, look + 1)
	end, { ombre = false, echelle = random:NextNumber(0.85, 1.2) })
end
Decor.BOUQUETS = #BOUQUETS

-- Trois cailloux
function Decor.pebble(parent: Instance, position: Vector3, random: Random)
	local kind = random:NextInteger(1, 2)
	Bloc.moule(parent, `cailloux:{kind}`, CF(position) * CFrame.Angles(0, random:NextNumber(0, 6.28), 0), function(m)
		for i = 0, 1 + kind do
			local size = 0.85 - i * 0.2
			local angle = i * 2.2 + kind
			m.pierre:boule(V(size, size * 0.6, size * 0.8), CF(math.cos(angle) * i * 0.45, size * 0.14, math.sin(angle) * i * 0.45), if i == 1 then clair(C.pierre, 0.2) else C.pierre, "rocher", { graine = kind * 4 + i, finesse = 0 })
		end
	end, { ombre = false, echelle = random:NextNumber(0.6, 1) })
end

-- Botte de paille ficelée. cf : au sol, au centre
function Decor.hayBale(parent: Instance, cf: CFrame)
	Bloc.moule(parent, "botte", cf, function(m)
		m.lisse:pave(V(3.4, 1.9, 2.1), CF(0, 0.95, 0), C.paille, { arete = 0.22 })
		for _, x in { -0.9, 0.9 } do
			m.lisse:pave(V(0.16, 1.98, 2.18), CF(x, 0.95, 0), C.boisSombre, { uni = true })
		end
		-- Couches de paille pressée sur les flancs, brins qui dépassent
		for row = 0, 2 do
			for i = 0, 2 do
				local z = 1.06
				for _, s in { -1, 1 } do
					local at = CF((i - 1) * 1.05 + (row % 2) * 0.22, 0.45 + row * 0.5, s * z) * CFrame.Angles(0, 0, (i * row % 3 - 1) * 0.06)
					m.lisse:pave(V(0.85, 0.09, 0.06), at, if (i + row) % 2 == 0 then C.jaune else sombre(C.paille, 0.14), { uni = true })
				end
			end
		end
		for i = 0, 9 do
			local s = if i % 2 == 0 then 1 else -1
			local at = V(s * 1.68, 0.4 + (i * 7 % 5) * 0.3, (i % 5 - 2) * 0.36)
			local tip = at + V(s * 0.42, 0.12 - (i % 3) * 0.1, (i % 3 - 1) * 0.12)
			for _, face in { 1, -1 } do
				m.lisse:face({ at - V(0, 0.07, 0), at + V(0, 0.07, 0), tip }, V(0, 0, face), C.jaune)
			end
		end
	end, { solide = { "lisse" } })
end

-- Tonneau bombé, douelles apparentes, cerclé de fer. cf : au sol
function Decor.barrel(parent: Instance, cf: CFrame)
	Bloc.moule(parent, "tonneau", cf, function(m)
		for i = 0, 9 do
			local tint = clair(C.bois, (i * 7 % 4) * 0.05)
			m.bois:tour({ { 0.8, 0 }, { 0.98, 0.8 }, { 1.02, 1.25 }, { 0.98, 1.7 }, { 0.82, 2.45 } }, CFrame.identity, tint, { pans = 1, de = i * 36 + 0.8, a = i * 36 + 35.2, force = 0.5 })
		end
		for _, band in { { 0.3, 0.9 }, { 0.95, 1.04 }, { 1.6, 1.03 }, { 2.18, 0.9 } } do
			m.metal:tour({ { band[2], band[1] - 0.09 }, { band[2] + 0.02, band[1] + 0.09 } }, CFrame.identity, C.fer, { pans = 10, uni = true })
		end
		m.bois:tour({ { 0.74, 2.3 }, { 0.74, 2.38 } }, CFrame.identity, C.boisSombre, { pans = 10, uni = true })
		m.bois:pave(V(1.4, 0.1, 0.26), CF(0, 2.4, 0), C.bois, { uni = true })
	end, { solide = { "bois" } })
end

-- Brouette pleine de paille et sa fourche, roue vers -Z. cf : au sol
function Decor.wheelbarrow(parent: Instance, cf: CFrame)
	Bloc.moule(parent, "brouette", cf, function(m)
		m.lisse:pave(V(1.9, 0.16, 2.3), CF(0, 1.12, 0), C.rougeSombre, { uni = true })
		for _, s in { -1, 1 } do
			m.lisse:pave(V(0.16, 1, 2.75), CF(s * 1.13, 1.6, 0) * CFrame.Angles(0, 0, -s * 0.24), C.rouge, { arete = 0.05, force = 0.6 })
			m.lisse:pave(V(2.2, 1, 0.16), CF(0, 1.6, s * 1.38) * CFrame.Angles(s * 0.24, 0, 0), C.rouge, { arete = 0.05, force = 0.6 })
			-- Brancards d'un seul tenant, de la roue aux poignées
			m.bois:tube({ V(s * 0.3, 0.62, -2.1), V(s * 0.82, 1.02, -0.6), V(s * 0.86, 1.16, 1.4), V(s * 0.9, 1.5, 3.3) }, 0.2, C.bois, { pans = 5, uni = true, rayon = 0.4, segments = 2 })
			m.lisse:tube({ V(s * 0.89, 1.4, 2.75), V(s * 0.9, 1.52, 3.45) }, 0.3, C.fer, { pans = 6, uni = true })
			m.metal:tube({ V(s * 0.82, 1.1, 0.7), V(s * 0.86, 0, 1.3), V(s * 0.86, 0, 1.75) }, 0.14, C.fer, { pans = 5, uni = true })
		end
		m.metal:tube({ V(-0.85, 0.5, 1.12), V(0.85, 0.5, 1.12) }, 0.1, C.fer, { pans = 5, uni = true })
		-- Roue pleine à moyeu jaune
		local wheel = CF(0, 0.66, -2.1) * CFrame.Angles(0, 0, math.rad(90))
		m.lisse:tour({ { 0.44, -0.2 }, { 0.62, -0.17 }, { 0.68, 0 }, { 0.62, 0.17 }, { 0.44, 0.2 } }, wheel, C.fer, { pans = 12, uni = true })
		m.metal:cylindre(0.5, 0.42, wheel, C.jaune, 8, { uni = true })
		for i = 0, 3 do
			m.lisse:boule(V(1.35, 0.8, 1.2), CF((i % 2 - 0.5) * 0.85, 1.85 + (i % 3) * 0.12, (i // 2 - 0.5) * 1.2), if i % 2 == 0 then C.paille else clair(C.paille, 0.12), "caillou", { graine = i, finesse = 0 })
		end
		-- Fourche plantée dans la paille
		m.bois:tube({ V(0.35, 1.6, -0.3), V(0.95, 4.1, 0.9) }, 0.13, C.boisClair, { pans = 5, uni = true })
	end, { fondre = { "metal" } })
	Bloc.mur(parent, V(2.6, 2.1, 4.6), cf * CF(0, 1.05, -0.3), Enum.Material.Metal)
end

-- Citrouille à côtes, sa queue et sa feuille. cf : au sol
function Decor.pumpkin(parent: Instance, cf: CFrame, size: number)
	Bloc.moule(parent, "citrouille", cf, function(m)
		for i = 0, 7 do
			local turn = CFrame.Angles(0, i * math.pi / 4, 0)
			m.lisse:boule(V(0.5, 0.74, 0.62), turn * CF(0, 0.37, -0.25), if i % 2 == 0 then C.orange else clair(C.orange, 0.1), "boule", { finesse = 0, force = 0.7 })
		end
		m.bois:tube({ V(0, 0.66, 0), V(0.02, 0.84, 0.02), V(0.12, 0.96, 0.05) }, 0.14, C.boisSombre, { pans = 5, uni = true, bout = 0.09 })
		m.lisse:face({ V(0.05, 0.75, 0), V(0.32, 0.8, 0.12), V(0.46, 0.7, 0), V(0.3, 0.76, -0.14) }, V(0, 1, 0), C.feuille)
	end, { echelle = size })
end

-- Boîte aux lettres en maison, sur son poteau fleuri, ouverture vers -Z
function Decor.mailbox(parent: Instance, cf: CFrame)
	Bloc.moule(parent, "boite", cf, function(m)
		m.bois:pave(V(0.46, 2.9, 0.46), CF(0, 1.45, 0), C.boisSombre, { arete = 0.06 })
		m.bois:pave(V(0.3, 1.1, 0.3), CF(0, 2.35, 0.55) * CFrame.Angles(math.rad(45), 0, 0), C.boisSombre, { uni = true })
		m.bois:pave(V(1.5, 0.16, 2.2), CF(0, 2.95, 0), C.bois, { uni = true })
		-- Corps au toit rond, à pans
		local arch = { Vector2.new(-0.62, 0), Vector2.new(0.62, 0) }
		for i = 0, 6 do
			local angle = math.rad(i * 30)
			table.insert(arch, Vector2.new(math.cos(angle) * 0.62, 0.62 + math.sin(angle) * 0.62))
		end
		m.lisse:contour(arch, 1.95, CF(0, 3.03, 0), C.rouge, { arete = 0.06, force = 0.6 })
		local door = {}
		for i, p in arch do
			door[i] = Vector2.new(p.X * 0.84, 0.1 + p.Y * 0.84)
		end
		m.lisse:contour(door, 0.08, CF(0, 3.03, -1), C.creme, { uni = true })
		m.metal:pave(V(0.34, 0.12, 0.14), CF(0, 3.98, -1.08), C.jaune, { uni = true })
		-- Drapeau levé, et une lettre qui dépasse
		m.metal:pave(V(0.1, 1.15, 0.12), CF(0.72, 3.85, 0.3), C.fer, { uni = true })
		m.lisse:pave(V(0.1, 0.42, 0.62), CF(0.72, 4.24, 0.05), C.jaune, { uni = true })
		for i = 0, 2 do
			flower(m, V(-0.5 + i * 0.5, 0, -0.45 + (i % 2) * 0.2), 0.7 + i * 0.12, if i == 1 then C.jaune else C.rose, C.creme, i)
		end
		Voirie.touffe(m.lisse, V(0.4, 0, 0.5), 1.1, 3)
		Voirie.touffe(m.lisse, V(-0.5, 0, 0.35), 0.9, 5)
	end, { fondre = { "metal" } })
	Bloc.mur(parent, V(1.3, 4.3, 1.6), cf * CF(0, 2.15, 0), Enum.Material.Wood)
end

-- Cadre de planches autour d'une parcelle : piquets d'angle à pointe, lisse claire, ferrures. cf : au sol, au centre
function Decor.fieldBorder(parent: Instance, cf: CFrame, width: number)
	local half = width / 2 + 0.3
	for turn = 0, 3 do
		Bloc.moule(parent, `bordure-champ:{width}`, cf * CFrame.Angles(0, turn * math.pi / 2, 0) * CF(0, 0, half), function(m)
			-- Planches bout à bout, de teintes voisines, coiffées d'une lisse claire
			local n = math.max(2, math.round(width / 6))
			for i = 1, n do
				local x = -half + (i - 0.5) * half * 2 / n
				m.bois:pave(V(half * 2 / n - 0.05, 0.56, 0.42), CF(x, 0.3, 0), C.bois:Lerp(C.boisClair, (i * 3 % 4) / 6), { force = 0.6 })
				m.bois:pave(V(half * 2 / n - 0.03, 0.13, 0.58), CF(x, 0.64, 0), clair(C.boisClair, (i % 2) * 0.07), { uni = true })
				if i > 1 then
					local joint = -half + (i - 1) * half * 2 / n
					m.bois:pave(V(0.42, 1.05, 0.66), CF(joint, 0.5, 0), C.boisClair, { arete = 0.09, axe = 2 })
					m.metal:pave(V(0.62, 0.14, 0.05), CF(joint, 0.36, 0.35), C.fer, { uni = true })
				end
			end
			m.bois:pave(V(0.78, 1.5, 0.78), CF(half, 0.75, 0), C.boisClair, { arete = 0.11, axe = 2, bouts = false })
			m.bois:tour({ { 0.62, 1.5 }, { 0.62, 1.58 }, { 0, 1.98 } }, CF(half, 0, 0), C.bois, { pans = 4, uni = true, ouvert = true })
			for i = -1, 1, 2 do
				Voirie.touffe(m.lisse, V(i * half * 0.55, 0, 0.5), 0.8, i + 3)
			end
		end, { ombre = false })
	end
end

-- Souche : cernes, racines, champignons et mousse. position : au sol
function Decor.stump(parent: Instance, position: Vector3, random: Random)
	Bloc.moule(parent, "souche", CF(position) * CFrame.Angles(0, random:NextNumber(0, 6.28), 0), function(m)
		m.bois:tour({ { 1.45, 0 }, { 1.15, 0.35 }, { 1.05, 1.3, CUT_WOOD }, { 0.72, 1.32, C.boisClair }, { 0.66, 1.33, CUT_WOOD }, { 0.34, 1.34, C.boisClair }, { 0, 1.35 } }, CFrame.identity, C.tronc, { pans = 9, force = 0.5 })
		for i = 0, 4 do
			local turn = CFrame.Angles(0, i * 1.3, 0)
			m.bois:tronc(1.7, 0.62, 0.2, turn * CF(0, 0.2, -1.6) * CFrame.Angles(math.rad(-78), 0, 0), sombre(C.tronc, 0.06), 5, { uni = true })
		end
		for i = 0, 2 do
			local at = CF(1.05 + (i % 2) * 0.22, 0.2 + i * 0.05, -0.5 + i * 0.42)
			m.lisse:tour({ { 0.08, 0 }, { 0.07, 0.3 + i * 0.08 } }, at, C.creme, { pans = 5, uni = true })
			m.lisse:tour({ { 0.27, 0.28 + i * 0.08 }, { 0.2, 0.42 + i * 0.08 }, { 0, 0.5 + i * 0.08 } }, at, C.rouge, { pans = 6, uni = true })
		end
		m.lisse:boule(V(0.9, 0.35, 0.8), CF(-0.7, 1.28, 0.3), C.feuille, "feuillage", { graine = 2, finesse = 0 })
	end, { echelle = random:NextNumber(0.85, 1.1) })
end

-- Tronc couché, moussu, une branche cassée et des champignons
function Decor.log(parent: Instance, position: Vector3, random: Random)
	Bloc.moule(parent, "tronc-couche", CF(position) * CFrame.Angles(0, random:NextNumber(0, 6.28), 0), function(m)
		local flat = CF(0, 0.66, 0) * CFrame.Angles(0, 0, math.rad(90))
		m.bois:tour({ { 0.62, -2.6, CUT_WOOD }, { 0.7, -2.55 }, { 0.72, 0 }, { 0.6, 2.55, CUT_WOOD }, { 0.52, 2.6 } }, flat, C.tronc, { pans = 9, force = 0.5 })
		m.bois:tube({ V(1, 1.1, 0), V(1.4, 1.7, 0.2) }, 0.36, C.tronc, { pans = 5, uni = true, bout = 0.26 })
		for i = -1, 1 do
			m.lisse:boule(V(1.5, 0.45, 1), CF(i * 1.5 - 0.4, 1.28, i * 0.15), C.feuille, "feuillage", { graine = i + 2, finesse = 0 })
		end
		for i = 0, 2 do
			m.lisse:tour({ { 0.1, 0 }, { 0.3, 0.08 }, { 0, 0.2 } }, CF(-0.6 + i * 0.42, 0.72 + (i % 2) * 0.16, -0.72), if i == 1 then clair(C.orange, 0.2) else C.orange, { pans = 6, uni = true })
		end
		Voirie.touffe(m.lisse, V(1.9, 0, 0.8), 1.2, 1)
		Voirie.touffe(m.lisse, V(-1.8, 0, -0.8), 1.1, 2)
	end)
end

return Decor
