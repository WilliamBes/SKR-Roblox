-- Pièces de plomberie du réservoir et de l'arrosage : tuyaux, brides, vannes, manomètres. m : les couches de Bloc.moule.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Palette = require(ReplicatedStorage.Shared.Palette)
local Annexes = require(script.Parent.Annexes)
local Roues = require(script.Parent.Roues)

local Plomberie = {}

local C = Palette.couleurs
local V, CF = Vector3.new, CFrame.new
local clair, sombre = Palette.clair, Palette.sombre
local tourne = Roues.tourne
local COUCHE, DEVANT = Roues.COUCHE, Roues.DEVANT

local BRIDE = clair(C.acier, 0.1)

Plomberie.TUYAU = C.bleuClair
Plomberie.BRIDE = BRIDE

local function P(x: number, y: number): Vector2
	return Vector2.new(x, y)
end

-- Deux brides boulonnées l'une contre l'autre. axe : couche le disque (COUCHE le long de X, DEVANT de Z, DEBOUT de Y)
function Plomberie.bride(m: any, at: Vector3, axe: CFrame, diameter: number)
	for i, s in { -1, 1 } do
		m.lisse:cylindre(0.17, diameter * 1.62, CF(at) * axe * CF(0, s * 0.11, 0), if i == 1 then BRIDE else sombre(BRIDE, 0.08), 10, { uni = true })
	end
	for i = 0, 4 do
		m.lisse:cylindre(0.56, 0.2, CF(at) * axe * tourne(0, i * 72, 0) * CF(diameter * 0.66, 0, 0), C.fer, 5, { uni = true })
	end
end

-- Tuyau qui passe par ces points, ses coudes arrondis
function Plomberie.tuyau(m: any, points: { Vector3 }, diameter: number, color: Color3?)
	m.lisse:tube(points, diameter, color or Plomberie.TUYAU, { rayon = diameter * 0.95, segments = 3, pans = 8, uni = true })
end

-- Vanne à volant rouge sur un tuyau couché le long de X
function Plomberie.vanne(m: any, at: Vector3, diameter: number, wheel: number?, color: Color3?)
	m.lisse:cylindre(diameter * 1.5, diameter * 1.42, CF(at) * COUCHE, color or C.turquoise, 9, { uni = true })
	m.lisse:tour({ { diameter * 0.62, 0 }, { diameter * 0.52, diameter * 0.95 }, { diameter * 0.7, diameter * 0.95 }, { diameter * 0.7, diameter * 1.15 }, { 0, diameter * 1.15 } }, CF(at), color or C.turquoise, { pans = 8, uni = true })
	m.lisse:cylindre(diameter * 0.9, 0.2, CF(at) * CF(0, diameter * 1.5, 0), C.acier, 5, { uni = true })
	Annexes.volant(m.lisse, CF(at) * CF(0, diameter * 1.95, 0), wheel or 0.8, C.rouge)
end

-- Manomètre rond, sur un petit col. cf : au pied du col, le cadran vers -Z
function Plomberie.manometre(m: any, cf: CFrame, size: number)
	m.lisse:cylindre(size * 0.9, size * 0.24, cf * CF(0, size * 0.4, 0), C.jaune, 6, { uni = true })
	local dial = cf * CF(0, size * 1.25, 0)
	m.lisse:cylindre(size * 0.36, size * 1.3, dial * DEVANT, C.jaune, 12, { uni = true })
	m.lisse:cylindre(size * 0.4, size * 1.06, dial * DEVANT, C.creme, 12, { uni = true })
	for i = -2, 2 do
		m.lisse:pave(V(0.06, 0.16, 0.05) * size, dial * CF(0, 0, -size * 0.21) * tourne(0, 0, i * 48) * CF(0, size * 0.4, 0), C.encre, { uni = true })
	end
	m.lisse:pave(V(0.09, 0.5, 0.06) * size, dial * CF(0, 0, -size * 0.23) * tourne(0, 0, -38) * CF(0, size * 0.16, 0), C.rouge, { uni = true })
end

-- Goutte d'eau en relief. cf : son milieu, face vers -Z ; thick : son épaisseur
function Plomberie.goutte(m: any, cf: CFrame, size: number, color: Color3?, thick: number?)
	local deep = thick or 0.14
	local points = { P(0, 1), P(-0.3, 0.46), P(-0.56, 0.02), P(-0.62, -0.36), P(-0.42, -0.74), P(0, -0.9), P(0.42, -0.74), P(0.62, -0.36), P(0.56, 0.02), P(0.3, 0.46) }
	for i, point in points do
		points[i] = point * size * 0.5
	end
	m.lisse:contour(points, deep, cf, color or C.bleu, { arete = deep * 0.36, uni = true })
	m.lisse:losange(V(size * 0.13, size * 0.3, deep * 0.86), cf * CF(size * 0.15, -size * 0.14, -deep / 2) * tourne(0, 0, -16), C.creme, { uni = true })
end

return Plomberie
