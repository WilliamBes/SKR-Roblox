-- Le gyropode, premier véhicule du joueur : un plancher de bois entre deux grosses roues sous leurs ailes, un phare dans le
-- nez et une colonne réglable qui penche dans les virages. Le joueur y est debout, à la hauteur Config.Vehicles.gyro.lift.
-- Pas de porte-caisses : la caisse qu'il porte repose au-dessus du guidon.
-- base : au sol, au milieu, avant vers -Z.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Palette = require(ReplicatedStorage.Shared.Palette)
local Bloc = require(script.Parent.Bloc)
local Roues = require(script.Parent.Roues)

local Gyropode = {}

local C = Palette.couleurs
local V, CF = Vector3.new, CFrame.new
local clair, sombre = Palette.clair, Palette.sombre
local tourne, profil = Roues.tourne, Roues.profil

local RADIUS, WIDTH = 1, 0.52
local TRACK = 1.52 -- du milieu à chaque roue
local PAINT = C.turquoise
local OR = C.jaune:Lerp(C.orange, 0.3)

function Gyropode.racks(_half: number): { CFrame }
	return {}
end

local function corps(m: any)
	local lift = Config.Vehicles.gyro.lift
	-- Carter : ventre, plancher et nez où tient la colonne
	m.lisse:contour(profil(-0.92, 0.36, -0.7, 0.24, 0.72, 0.24, 1.14, 0.38, 1.3, 0.66, 1.22, 0.98, 0.94, 1.08, 0.74, 0.92, 0.64, 0.62, -0.92, 0.62), 1.96, Roues.PROFIL, PAINT, { arete = 0.09 })
	m.lisse:contour(profil(-0.66, 0.16, 0.6, 0.16, 0.72, 0.28, -0.76, 0.28), 1.5, Roues.PROFIL, C.fer, { arete = 0.05, uni = true })
	m.lisse:pave(V(2.02, 0.07, 1.6), CF(0, 0.47, 0.06), C.creme, { arete = 0.03, uni = true })
	-- Plancher en lattes, cerclé d'acier, et un tapis strié sous chaque pied
	for i = 0, 3 do
		m.bois:pave(V(1.9, 0.12, 0.35), CF(0, lift - 0.06, -0.44 + i * 0.37), if i % 2 == 0 then C.boisClair else C.bois, { axe = 1, arete = 0.03, uni = true })
	end
	for _, s in { -1, 1 } do
		m.metal:pave(V(0.09, 0.16, 1.62), CF(s * 0.98, lift - 0.06, 0.1), Roues.CHROME, { arete = 0.03, uni = true })
		m.lisse:pave(V(0.66, 0.05, 1.24), CF(s * 0.5, lift + 0.02, 0.04), C.encre, { arete = 0.02, uni = true })
		for i = -2, 2 do
			m.lisse:pave(V(0.56, 0.04, 0.09), CF(s * 0.5, lift + 0.05, 0.04 + i * 0.22), C.fer, { uni = true })
		end
		-- Moteur de la roue, bras et aile à filet crème
		m.lisse:tour({ { 0.34, 0 }, { 0.46, 0.06 }, { 0.46, 0.2 }, { 0.3, 0.3 } }, CF(s * 0.94, RADIUS * 0.88, 0) * CFrame.Angles(0, 0, math.rad(-90 * s)), C.fer, { pans = 10, uni = true })
		m.lisse:contour(profil(-0.5, 0.5, 0.5, 0.5, 0.34, 1.3, -0.34, 1.3), 0.12, CF(s * 1.02, 0, 0) * Roues.PROFIL, PAINT, { arete = 0.04, uni = true })
		Roues.aile(m.lisse, CF(s * TRACK, RADIUS, 0), RADIUS + 0.1, 0.78, -98, 98, PAINT, { pans = 9, epais = 0.07 })
		m.lisse:tour({ { RADIUS + 0.22, -0.07 }, { RADIUS + 0.27, -0.05 }, { RADIUS + 0.27, 0.05 }, { RADIUS + 0.22, 0.07 } }, CF(s * TRACK, RADIUS, 0) * Roues.COUCHE, C.creme, { de = -94, a = 94, pans = 9, boucle = true, uni = true })
		m.lisse:pave(V(0.5, 0.18, 0.32), CF(s * 1.2, RADIUS + 1.02, 0), PAINT, { arete = 0.05, uni = true })
		-- Feux et réflecteurs arrière
		Roues.feu(m, CF(s * 0.6, 0.47, 0.93), V(0.42, 0.18, 0.1))
		m.lisse:pave(V(0.44, 0.24, 0.05), CF(s * TRACK, RADIUS - 0.24, 1.19) * tourne(-10, 0, 0), C.orange, { arete = 0.02, uni = true })
	end
	Roues.epi(m.lisse, CF(0, 0.47, 0.96) * CFrame.Angles(0, math.pi, 0), 0.34)
	-- Phare dans le nez, et ses deux boulons
	Roues.phare(m, CF(0, 0.74, -1.34), 0.27, PAINT)
	for _, s in { -1, 1 } do
		m.metal:cylindre(0.08, 0.14, CF(s * 0.6, 0.72, -1.3) * Roues.DEVANT, OR, 6, { uni = true })
	end
end

-- La colonne, son soufflet, son écusson et le guidon : tout penche ensemble
local function colonne(m: any)
	local grip = Config.Vehicles.gyro.rider.grip
	local low, high = V(0, 1, -0.98), V(0, grip[2], -0.9)
	local up = CFrame.lookAt(low, high) * tourne(-90, 0, 0)
	m.lisse:tour({ { 0.34, 0 }, { 0.26, 0.07 }, { 0.32, 0.13 }, { 0.24, 0.2 }, { 0.29, 0.26 }, { 0.2, 0.33 } }, up, C.encre, { pans = 8, uni = true })
	m.lisse:tube({ low, low:Lerp(high, 0.56) }, 0.32, OR, { pans = 8 })
	m.metal:tube({ low, high }, 0.2, Roues.CHROME, { pans = 8, uni = true })
	-- Bague de réglage et son levier
	m.metal:tube({ low:Lerp(high, 0.52), low:Lerp(high, 0.6) }, 0.4, C.fer, { pans = 8, uni = true })
	m.metal:tube({ low:Lerp(high, 0.56) + V(0.16, 0, 0), low:Lerp(high, 0.56) + V(0.36, 0.05, 0.02) }, 0.1, C.acier, { pans = 4, uni = true })
	-- Écusson de bois à l'épi
	local shield = CF(low:Lerp(high, 0.74) + V(0, 0, -0.16)) * tourne(-2, 0, 0)
	m.lisse:contour(profil(-0.4, 0.36, 0, 0.42, 0.4, 0.36, 0.4, -0.08, 0.22, -0.34, 0, -0.46, -0.22, -0.34, -0.4, -0.08), 0.12, shield, C.bois, { arete = 0.04, uni = true })
	m.lisse:contour(profil(-0.31, 0.28, 0, 0.33, 0.31, 0.28, 0.31, -0.06, 0.17, -0.27, 0, -0.36, -0.17, -0.27, -0.31, -0.06), 0.14, shield, C.creme, { arete = 0.02, uni = true })
	Roues.epi(m.lisse, shield * CF(0, 0, -0.09), 0.5, C.orange)
	-- Guidon ramené vers le conducteur, poignées de cuir, sonnette dessous et petit cadran
	m.metal:tube({ V(-grip[1], grip[2], grip[3] + 0.02), V(-grip[1] + 0.3, grip[2], grip[3] - 0.06), V(-0.34, high.Y, high.Z), V(0.34, high.Y, high.Z), V(grip[1] - 0.3, grip[2], grip[3] - 0.06), V(grip[1], grip[2], grip[3] + 0.02) }, 0.16, Roues.CHROME, { pans = 6, uni = true })
	for _, s in { -1, 1 } do
		m.lisse:tube({ V(s * (grip[1] - 0.24), grip[2], grip[3] - 0.045), V(s * (grip[1] + 0.26), grip[2], grip[3] + 0.04) }, 0.26, C.cuir, { pans = 8, uni = true })
		m.lisse:tube({ V(s * (grip[1] + 0.25), grip[2], grip[3] + 0.04), V(s * (grip[1] + 0.32), grip[2], grip[3] + 0.05) }, 0.3, OR, { pans = 8, uni = true })
	end
	local dial = CF(0, high.Y - 0.02, high.Z + 0.08) * tourne(38, 0, 0)
	m.lisse:tour({ { 0.17, -0.12 }, { 0.22, -0.04 }, { 0.22, 0.05 }, { 0.17, 0.07 }, { 0, 0.07 } }, dial, C.fer, { pans = 10, uni = true })
	m.lisse:cylindre(0.03, 0.32, dial * CF(0, 0.075, 0), C.creme, 10, { uni = true })
	m.lisse:pave(V(0.03, 0.02, 0.14), dial * CF(0.03, 0.1, -0.05) * tourne(0, -35, 0), C.rouge, { uni = true })
	m.lisse:tour({ { 0.13, -0.05 }, { 0.12, 0.04 }, { 0.05, 0.09 }, { 0, 0.09 } }, CF(-0.46, high.Y - 0.12, high.Z - 0.1) * tourne(-100, 0, 0), OR, { pans = 8, uni = true })
end

function Gyropode.build(model: Model, base: CFrame)
	Roues.repere(model, base, CF(0, Config.Vehicles.gyro.lift + 0.4, 0))
	Bloc.moule(model, "gyropode", base, corps, { fondre = { "metal" } })
	Roues.guidon(model, base, "gyro", colonne)
	for _, s in { -1, 1 } do
		Roues.roue(model, if s < 0 then "RoueGauche" else "RoueDroite", "roue:gyro", base * CF(s * TRACK, RADIUS, 0), RADIUS, function(m)
			Roues.pneu(m, RADIUS, WIDTH, { crampons = { 8, 0.05, "pave" }, jante = C.creme, voile = clair(C.acier, 0.2), trous = 5, cale = 0.62, creux = 0.62 })
			m.lisse:cylindre(0.1, 0.24, CF(WIDTH * 0.56, 0, 0) * Roues.COUCHE, OR, 6, { uni = true })
			m.lisse:pave(V(0.05, 0.1, 0.24), CF(WIDTH * 0.49, 0.8, 0), sombre(C.orange, 0.05), { uni = true })
		end, nil, s < 0)
	end
end

return Gyropode
