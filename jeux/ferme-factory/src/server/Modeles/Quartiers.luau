-- Les quartiers du village : ses maisons, toutes différentes, leurs jardins clos, les sentiers fleuris qui longent
-- chaque rangée et le hameau autour de son puits. Places et mesures : Config.Map et Plan ; modèles : Maisons, Jardins.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Arrivage = require(ReplicatedStorage.Shared.Arrivage)
local Config = require(ReplicatedStorage.Shared.Config)
local Palette = require(ReplicatedStorage.Shared.Palette)
local Plan = require(ReplicatedStorage.Shared.Plan)
local Decor = require(script.Parent.Decor)
local Jardins = require(script.Parent.Jardins)
local Maisons = require(script.Parent.Maisons)
local Nature = require(script.Parent.Nature)
local Place = require(script.Parent.Place)
local Voirie = require(script.Parent.Voirie)

local Quartiers = {}

local C = Palette.couleurs
local V, CF = Vector3.new, CFrame.new
local clair, sombre = Palette.clair, Palette.sombre
local MAP, SOL = Config.Map, Config.Ground

-- Chaque maison, dans l'ordre de Config.Map.houses : enduit, toit, clôture (« palissade », « haie » ou « muret »), peinture
-- de la palissade, objets du jardin de derrière (à gauche, à droite), objet de devant, arbre, cheminée allumée
type Style = { wall: Color3, roof: Color3, fence: string?, paint: Color3?, back: { string }, front: string?, tree: string?, lit: boolean? }
local STYLES: { Style } = {
	{ wall = clair(C.jaune, 0.45), roof = C.sapin, fence = "palissade", back = { "linge", "potager" }, front = "bain", tree = "fruitier" },
	{ wall = C.brique, roof = sombre(C.bleu, 0.35), fence = "muret", back = { "bassin", "table" }, front = "cypres", tree = "bouleau" },
	{ wall = C.creme, roof = C.toitClair, fence = "haie", back = { "potager", "bucher" }, front = "cypres", tree = "fruitier", lit = true },
	{ wall = C.creme, roof = C.bleu, fence = "palissade", paint = clair(C.bleuClair, 0.4), back = { "ruches", "linge" }, front = "niche", tree = "fruitier" },
	{ wall = clair(C.brique, 0.18), roof = C.toit, fence = "haie", back = { "balancoire", "potager" }, front = "bain", tree = "erable" },
	{ wall = clair(C.bleuClair, 0.55), roof = C.violet, fence = "muret", back = { "table", "bassin" }, front = "cypres", tree = "fruitier" },
	{ wall = C.creme, roof = C.toit, fence = "palissade", paint = clair(C.bois, 0.35), back = { "bucher", "balancoire" }, front = "niche", tree = "erable", lit = true },
	{ wall = clair(C.jaune, 0.55), roof = C.rouge, fence = "haie", back = { "potager", "ruches" }, front = "bain", tree = "fruitier" },
	{ wall = C.creme, roof = C.sapin, fence = "palissade", paint = clair(C.bois, 0.35), back = { "bucher", "table" }, front = "cypres", tree = "bouleau", lit = true },
	{ wall = C.creme, roof = C.bleu, fence = "haie", back = { "linge", "bassin" }, front = "bain", tree = "fruitier" },
	{ wall = clair(C.bleuClair, 0.5), roof = sombre(C.bleu, 0.1), fence = "palissade", back = { "table", "potager" }, front = "niche", tree = "erable" },
	{ wall = C.rouge, roof = C.fer, fence = "palissade", back = { "balancoire", "potager" }, front = "cypres", tree = "fruitier" },
	{ wall = clair(C.turquoise, 0.35), roof = C.boisSombre, fence = "muret", back = { "ruches", "bucher" }, front = "bain", tree = "fruitier" },
	{ wall = clair(C.orange, 0.6), roof = C.sapin, fence = "palissade", paint = clair(C.rose, 0.3), back = { "potager", "linge" }, front = "cypres", tree = "erable", lit = true },
	{ wall = clair(C.rose, 0.6), roof = C.rouge, fence = "haie", back = { "bassin", "ruches" }, front = "niche", tree = "fruitier" },
	{ wall = C.brique, roof = C.toitClair, fence = "muret", back = { "potager", "balancoire" }, front = "bain", tree = "bouleau" },
	{ wall = C.rouge, roof = sombre(C.bleu, 0.2), back = { "potager", "bucher" }, tree = "fruitier" },
	{ wall = C.creme, roof = C.feuille, back = { "linge", "ruches" }, tree = "fruitier", lit = true },
	{ wall = clair(C.rose, 0.55), roof = C.rouge, back = { "bassin", "table" }, tree = "bouleau", lit = true },
}

local function sol(at: { number }, height: number?): Vector3
	return V(at[1], height or 0, at[2])
end

-- Clôture d'un jardin entre deux points du repère de la maison
local function enclos(parent: Instance, style: Style, cf: CFrame, x0: number, z0: number, x1: number, z1: number)
	local from, to = cf * V(x0, SOL.lawn, z0), cf * V(x1, SOL.lawn, z1)
	if (to - from).Magnitude < 1 then
		return
	end
	if style.fence == "haie" then
		Jardins.haie(parent, from, to)
	elseif style.fence == "muret" then
		Jardins.muret(parent, from, to)
	else
		Jardins.palissade(parent, from, to, style.paint)
	end
end

local function jardin(parent: Instance, i: number, house: Plan.Maison, cf: CFrame, random: Random)
	local style = STYLES[(i - 1) % #STYLES + 1]
	local lot = house.lot
	local door = MAP.doors[house.model]
	local side, ahead, behind = lot.width / 2 - 0.5, -lot.front + 1.1, lot.back - 0.7
	if style.fence then
		-- Devant, la clôture s'ouvre sur le chemin de la porte, sous une arche de rosiers une maison sur deux
		local gap = 1.75
		enclos(parent, style, cf, -side, ahead, door - gap, ahead)
		enclos(parent, style, cf, door + gap, ahead, side, ahead)
		enclos(parent, style, cf, side, behind, -side, behind)
		enclos(parent, style, cf, -side, behind, -side, ahead)
		if i % 2 == 0 then
			enclos(parent, style, cf, side, ahead, side, behind)
		else
			Jardins.arche(parent, cf * CF(door, SOL.lawn, ahead))
		end
	end
	-- Parterres sous les fenêtres et pots près de la porte
	for _, s in { -1, 1 } do
		local x = door + s * (4.2 + (if s * door < 0 then math.abs(door) * 0.4 else 0))
		Jardins.parterre(parent, cf * CF(x, SOL.lawn, -7.4), i + (if s > 0 then 1 else 0))
	end
	Jardins.pot(parent, cf * CF(door - 1.9, SOL.lawn, -6.5), i % 3 + 1)
	-- Derrière : deux occupations
	for k, name in style.back do
		local s = if k == 1 then -1 else 1
		local depth = if house.hamlet then 8.4 else 8.2
		Jardins.objet(parent, name, cf * CF(s * 6.4, SOL.lawn, depth) * CFrame.Angles(0, math.pi, 0))
	end
	-- Devant, dans un angle
	if style.front == "cypres" then
		for _, s in { -1, 1 } do
			Jardins.pot(parent, cf * CF(s * (side - 1.6), SOL.lawn, ahead + 1.8), 2)
		end
	elseif style.front then
		Jardins.objet(parent, style.front, cf * CF((if door > 0 then -1 else 1) * (side - 3), SOL.lawn, ahead + 2.6) * CFrame.Angles(0, if door > 0 then 0.5 else -0.5, 0))
	end
	if style.tree then
		local s = if i % 2 == 0 then 1 else -1
		-- Contre la clôture ; au hameau, sans clôture, un peu plus loin du mur
		local at = cf * V(s * (if house.hamlet then side - 0.2 else side - 1.7), 0, 1)
		Nature.arbre(parent, style.tree, at, random, random:NextNumber(0.56, 0.68), if style.tree == "fruitier" then (if i % 4 < 2 then "pommes" else "fleurs") else nil)
	end
	-- Un petit rien de plus
	if i % 3 == 0 then
		Decor.wheelbarrow(parent, cf * CF(0.4, SOL.lawn, 8) * CFrame.Angles(0, 0.6, 0))
	elseif i % 3 == 1 then
		Decor.barrel(parent, cf * CF(5.6, SOL.lawn, 6.1))
	end
	if not house.hamlet and i % 2 == 1 then
		Decor.mailbox(parent, cf * CF(door + 2.7, SOL.lawn, ahead - 0.7))
	end
end

-- La maison numéro i, son jardin et le chemin de sa porte
local function maison(parent: Instance, i: number)
	local house = Plan.maison(Config, i)
	local style = STYLES[(i - 1) % #STYLES + 1]
	local at = V(house.x, 0, house.z)
	local cf = CFrame.lookAt(at, at + sol(house.front))
	Maisons.maison(parent, cf, house.model, style.wall, style.roof, style.lit)
	jardin(parent, i, house, cf, Random.new(23 + i))
	Voirie.dalles(parent, sol(house.path[1]), sol(house.path[2]), MAP.lane.door)
end

-- Sentiers le long des rangées, allée et placette du hameau
local function sentiers(parent: Instance)
	local gates = {}
	for i = 1, #MAP.houses do
		table.insert(gates, sol(Plan.maison(Config, i).path[2]))
	end
	for _, piece in Plan.village(Config) do
		if piece.genre == "sentier" then
			local along = CFrame.Angles(0, math.rad(piece.angle or 0), 0) * V(0, 0, piece.d / 2)
			local at = V(piece.x, 0, piece.z)
			Place.allee(parent, at - along, at + along, piece.w, gates)
		end
	end
	local hamlet = sol(MAP.hamlet.at)
	local axis = hamlet.Unit
	Place.allee(parent, axis * (MAP.plaza / 2 - 0.1), hamlet - axis * (MAP.hamlet.radius - 0.3), MAP.alley)
	Place.placette(parent, hamlet, MAP.hamlet.radius)
	Jardins.puits(parent, CFrame.lookAt(hamlet + V(0, SOL.path, 0), V(0, SOL.path, 0)))
end

-- Une zone par maison (voir Village)
function Quartiers.zones(): { Arrivage.Zone }
	local zones: { Arrivage.Zone } = {
		{ cle = "sentiers", rang = Arrivage.DECOR, x = 0, z = 0, rayon = MAP.lane.at, batir = sentiers },
	}
	for i = 1, #MAP.houses do
		local house = Plan.maison(Config, i)
		table.insert(zones, {
			cle = "maison" .. i,
			rang = Arrivage.DECOR,
			x = house.x,
			z = house.z,
			rayon = house.lot.width / 2,
			batir = function(parent)
				maison(parent, i)
			end,
		})
	end
	return zones
end

return Quartiers
