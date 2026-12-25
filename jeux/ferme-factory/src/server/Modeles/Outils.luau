-- Ce que le joueur tient dans la main, selon le rang en service de sa branche : houe, sac de graines ou semoir, seau (voir
-- Seaux). Un modèle par rang : il grandit, change de matière, puis gagne des pièces.
-- Positions depuis la main, bras tendu : -Z vers l'avant, +Y vers le haut.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Formes = require(ReplicatedStorage.Shared.Formes)
local Palette = require(ReplicatedStorage.Shared.Palette)
local Progression = require(ReplicatedStorage.Shared.Progression)
local Bloc = require(script.Parent.Bloc)
local Logos = require(script.Parent.Logos)
local Roues = require(script.Parent.Roues)
local Seaux = require(script.Parent.Seaux)

local Outils = {}

local C = Palette.couleurs
local V, CF = Vector3.new, CFrame.new
local clair, sombre = Palette.clair, Palette.sombre
local tourne, COUCHE, DEVANT = Roues.tourne, Roues.COUCHE, Roues.DEVANT
local ID = CFrame.identity
local P = Vector2.new

local LAME = clair(C.acier, 0.12)
local TRANCHANT = clair(C.acier, 0.55)
local CUIVRE = C.orange:Lerp(C.bois, 0.55)
local OR = C.jaune
local TOILE = C.paille
local TOILE_CLAIRE = clair(C.paille, 0.3)

-- La branche du personnage qui change chaque outil. Le seau est à part (voir Seaux).
local BRANCHES = { hoe = "tools", seed = "seeder", can = "bucket" }
-- Le modèle que tient un employé, quel que soit le rang du joueur
local EMPLOYES = { hoe = 2, seed = 1, can = 2, sickle = 1 }

-- Vraie houe : manche à poignée, virole rivetée, col coudé et lame affûtée, plus large à chaque rang. fer : le métal de la
-- lame, l'acier sans lui ; dents : celles du croc qu'elle gagne derrière ; ailes : deux socs de plus au bord de la lame
type Houe = { lame: number, fer: Color3?, virole: Color3, renfort: Color3, clous: Color3, gaine: Color3, dents: number?, ailes: Color3? }
local HOUES: { Houe } = {
	{ lame = 1.2, virole = C.fer, renfort = C.paille, clous = C.fer, gaine = C.cuir },
	{ lame = 1.45, virole = C.fer, renfort = C.rouge, clous = C.jaune, gaine = C.cuir },
	{ lame = 1.7, virole = C.fer, renfort = C.sapin, clous = C.creme, gaine = C.rouge },
	{ lame = 1.9, virole = C.jaune, renfort = C.bleu, clous = C.jaune, gaine = C.rouge },
	{ lame = 2.05, fer = CUIVRE, virole = C.jaune, renfort = C.boisSombre, clous = C.jaune, gaine = C.sapin, dents = 2 },
	{ lame = 2.2, fer = C.turquoise, virole = C.fer, renfort = C.creme, clous = C.jaune, gaine = C.orange, dents = 3 },
	{ lame = 2.35, fer = C.rouge, virole = C.jaune, renfort = C.creme, clous = C.jaune, gaine = C.bleu, dents = 3, ailes = C.creme },
	{ lame = 2.5, fer = C.violet, virole = clair(C.acier, 0.3), renfort = clair(C.acier, 0.3), clous = C.jaune, gaine = C.violet, dents = 4, ailes = clair(C.acier, 0.3) },
	{ lame = 2.65, fer = OR, virole = C.bleu, renfort = C.bleu, clous = clair(OR, 0.4), gaine = C.bleu, dents = 4, ailes = C.bleu },
}

local builders: { [string]: (any, number) -> () } = {}

-- L'eau de chaque seau tenu, telle qu'elle est quand il est plein
local pleins: { [Instance]: { size: Vector3, at: CFrame, clear: number } } = setmetatable({}, { __mode = "k" }) :: any

function builders.hoe(m, rank)
	local o = HOUES[rank]
	local shaft = tourne(-35, 0, 0)
	local function at(x: number, y: number, z: number): CFrame
		return shaft * CF(x, y, z)
	end
	m.bois:cylindre(4.1, 0.28, at(0, 1.2, 0), C.boisClair, 8, { force = 0.3 })
	m.bois:tour({ { 0.17, -1.05 }, { 0.23, -0.98 }, { 0.23, -0.8 }, { 0.15, -0.7 } }, shaft, C.boisSombre, { pans = 8, uni = true })
	m.lisse:cylindre(1, 0.34, at(0, -0.1, 0), o.gaine, 8, { uni = true })
	for _, y in { -0.62, -0.1, 0.42 } do
		m.lisse:cylindre(0.1, 0.4, at(0, y, 0), C.paille, 8, { uni = true })
	end
	-- Virole et rivets
	m.lisse:tour({ { 0.24, 2.7 }, { 0.24, 2.79 }, { 0.2, 2.8 }, { 0.2, 3.3 }, { 0.24, 3.31 }, { 0.24, 3.4 } }, shaft, o.virole, { pans = 8, uni = true })
	for _, side in { -1, 1 } do
		m.lisse:losange(V(0.12, 0.13, 0.13), at(side * 0.2, 3.05, 0), clair(o.virole, 0.4), { uni = true })
	end
	-- Col coudé, puis la lame : renfort clouté, joues et tranchant clair
	m.lisse:tube({ (at(0, 3.3, 0)).Position, (at(0, 3.56, -0.2)).Position, (at(0, 3.52, -0.72)).Position }, 0.22, C.fer, { pans = 6, uni = true })
	local head = at(0, 3.45, -1.05) * tourne(-20, 0, 0)
	local half = o.lame / 2
	m.lisse:pave(V(o.lame, 0.14, 0.86), head, o.fer or LAME, { arete = 0.04, uni = true })
	m.lisse:pave(V(o.lame * 0.76, 0.14, 0.3), head * CF(0, 0.1, 0.24), o.renfort, { arete = 0.04, uni = true })
	m.lisse:contour({ Vector2.new(-half - 0.03, -0.04), Vector2.new(half + 0.03, -0.04), Vector2.new(half + 0.03, 0.04), Vector2.new(-half - 0.03, 0.04) }, 0.26, head * CF(0, -0.01, -0.53), if o.fer then clair(o.fer, 0.6) else TRANCHANT, { uni = true })
	for _, side in { -1, 1 } do
		m.lisse:pave(V(0.15, 0.24, 0.9), head * CF(side * half, 0.03, 0), C.fer, { arete = 0.04, uni = true })
		m.lisse:losange(V(0.14, 0.12, 0.14), head * CF(side * o.lame * 0.26, 0.18, 0.24), o.clous, { uni = true })
		if o.ailes then
			-- À plat au bord de la lame, pointe vers le tranchant
			m.lisse:contour({ P(0, 0.5), P(side * 0.34, 0.74), P(side * 0.24, -0.1), P(0, -0.42) }, 0.12, head * CF(side * (half + 0.05), 0, 0) * tourne(-90, 0, 0), o.ailes, { arete = 0.03, uni = true })
		end
	end
	-- Croc : ses dents repartent derrière le col, vers le bas
	local dents = o.dents or 0
	for i = 1, dents do
		local x = (i - (dents + 1) / 2) * 0.42
		m.lisse:tube({ (at(x * 0.4, 3.5, 0.05)).Position, (at(x, 3.62, 0.5)).Position, (at(x * 1.15, 3.2, 0.95)).Position }, 0.13, if o.fer then sombre(o.fer, 0.12) else C.fer, { rayon = 0.16, segments = 2, pans = 5, bout = 0.05, uni = true })
	end
	if dents > 0 then
		m.lisse:pave(V(0.42 * dents, 0.2, 0.2), at(0, 3.56, 0.2), o.renfort, { arete = 0.05, uni = true })
	end
end

-- Un tas de graines arrondi, dans un col de cette taille
local function graines(m: any, at: CFrame, width: number, depth: number)
	m.lisse:boule(V(width, 0.3, depth), at, C.ble, nil, { finesse = 1, uni = true })
	for i = 1, 9 do
		local radius, turn = 0.38 * math.sqrt(i / 9), i * 2.4
		local spot = at * CF(math.cos(turn) * radius * width, 0.15 * (1 - radius * radius * 3.4) + 0.02, math.sin(turn) * radius * depth) * CFrame.Angles(i, turn, 0)
		m.lisse:losange(V(0.15, 0.13, 0.18), spot, if i % 3 == 0 then TOILE_CLAIRE else C.jaune, { uni = true })
	end
end

-- Sac de toile à pans : col rabattu, cordon rouge noué et étiquette cousue. grow : sa taille
local function sac(m: any, grow: number, ruban: Color3)
	local function ring(half: number, y: number, deep: number): { Vector3 }
		local x, z, cut = half * grow, deep * grow, 0.22 * grow
		return { V(-x + cut, y, -z), V(x - cut, y, -z), V(x, y, -z + cut), V(x, y, z - cut), V(x - cut, y, z), V(-x + cut, y, z), V(-x, y, z - cut), V(-x, y, -z + cut) }
	end
	local low = -0.5 - 1.36 * grow
	m.lisse:peau({ ring(0.52, low, 0.46), ring(0.7, low + 0.3 * grow, 0.61), ring(0.72, low + 0.7 * grow, 0.63), ring(0.6, -0.5 - 0.22 * grow, 0.52), ring(0.42, -0.5, 0.37) }, TOILE, { boucle = true, bouts = true, force = 0.5 })
	-- Le col s'ouvre en quatre rabats
	for turn = 0, 3 do
		local flap = tourne(0, turn * 90, 0) * CF(0, -0.27, -0.42 * grow) * tourne(-24, 0, 0)
		m.lisse:pave(V(0.72 * grow, 0.42, 0.1), flap, TOILE_CLAIRE, { haut = { 1.3, 1 }, arete = 0.03, uni = true })
	end
	-- Cordon, nœud et ses deux bouts
	m.lisse:tour({ { 0.44 * grow, -0.56 }, { 0.52 * grow, -0.53 }, { 0.52 * grow, -0.45 }, { 0.44 * grow, -0.42 } }, ID, ruban, { pans = 8, ouvert = true, uni = true })
	m.lisse:pave(V(0.22, 0.2, 0.18), CF(0.2, -0.49, -0.48 * grow), sombre(ruban, 0.2), { arete = 0.05, uni = true })
	for _, side in { -1, 1 } do
		m.lisse:pave(V(0.09, 0.42, 0.07), CF(0.2 + side * 0.11, -0.7, -0.6 * grow) * tourne(16, 0, side * 22), ruban, { uni = true })
	end
	graines(m, CF(0, -0.24, 0), 0.86 * grow, 0.76 * grow)
	-- Étiquette cousue, avec l'épi
	local tag = CF(0, low + 0.62 * grow, -0.64 * grow)
	m.lisse:pave(V(0.76, 0.66, 0.06), tag, C.creme, { arete = 0.02, uni = true })
	for _, side in { -1, 1 } do
		for _, offset in { -0.24, 0, 0.24 } do
			m.lisse:pave(V(0.13, 0.04, 0.03), tag * CF(offset, side * 0.37, -0.01), C.boisSombre, { uni = true })
		end
	end
	Logos.imprime(m, "wheat", tag * CF(0, 0, -0.04), 0.54)
end

-- Bandoulière du sac, avec une poche pleine de chaque côté
local function besace(m: any, grow: number, poche: Color3)
	local x, y = 0.56 * grow, -0.76 * grow
	m.lisse:tube({ V(-x, y, 0.1), V(-x + 0.04, -0.2, 0.1), V(0, 0.12, 0.1), V(x - 0.04, -0.2, 0.1), V(x, y, 0.1) }, 0.14, C.cuir, { rayon = 0.25, segments = 2, pans = 6, uni = true })
	for _, side in { -1, 1 } do
		local at = CF(side * 0.745 * grow, -0.5 - 0.78 * grow, 0.06)
		m.lisse:pave(V(0.24, 0.62, 0.72), at, poche, { haut = { 1.2, 1.08 }, arete = 0.06, force = 0.3 })
		m.lisse:pave(V(0.3, 0.12, 0.8), at * CF(side * 0.01, 0.32, 0), clair(poche, 0.3), { arete = 0.03, uni = true })
		m.lisse:losange(V(0.12, 0.14, 0.14), at * CF(side * 0.15, 0.12, 0), C.jaune, { uni = true })
	end
end

-- Semoir à manivelle : trémie pleine, carter à engrenage et éventail qui lance les graines, par sorties buses. ailes : une
-- petite trémie de plus de chaque côté
type Semoir = { tremie: Color3, carter: Color3, accent: Color3, sorties: number, ailes: boolean? }
local function semoir(m: any, o: Semoir)
	m.lisse:peau({
		{ V(-0.4, -1.2, -0.36), V(0.4, -1.2, -0.36), V(0.4, -1.2, 0.36), V(-0.4, -1.2, 0.36) },
		{ V(-0.78, -0.58, -0.66), V(0.78, -0.58, -0.66), V(0.78, -0.58, 0.66), V(-0.78, -0.58, 0.66) },
	}, o.tremie, { boucle = true, force = 0.4 })
	for _, side in { -1, 1 } do
		m.lisse:pave(V(1.72, 0.13, 0.13), CF(0, -0.55, side * 0.68), clair(o.tremie, 0.35), { arete = 0.03, uni = true })
		m.lisse:pave(V(0.13, 0.13, 1.24), CF(side * 0.8, -0.55, 0), clair(o.tremie, 0.35), { arete = 0.03, uni = true })
		m.lisse:tube({ V(side * 0.8, -0.55, 0), V(side * 0.62, 0, 0) }, 0.12, C.fer, { pans = 6, uni = true })
		if o.ailes then
			local at = CF(side * 1.06, -0.92, 0)
			m.lisse:pave(V(0.44, 0.6, 0.8), at, o.accent, { haut = { 1.25, 1.2 }, arete = 0.05, force = 0.3 })
			graines(m, at * CF(0, 0.3, 0), 0.46, 0.8)
			m.lisse:tube({ at * V(0, -0.28, 0), at * V(-side * 0.3, -0.62, 0) }, 0.16, C.fer, { pans = 6, uni = true })
		end
	end
	m.lisse:pave(V(1.5, 0.06, 1.26), CF(0, -0.64, 0), sombre(o.tremie, 0.3), { uni = true }) -- la trémie est pleine
	graines(m, CF(0, -0.6, 0), 1.42, 1.18)
	m.bois:cylindre(1.24, 0.27, COUCHE, C.boisClair, 8, { uni = true }) -- la poignée, dans le poing
	-- Carter, manivelle à droite
	m.lisse:pave(V(1.06, 0.62, 0.92), CF(0, -1.5, 0), o.carter, { arete = 0.08, force = 0.4 })
	m.lisse:cylindre(0.12, 0.56, CF(0.56, -1.5, 0) * COUCHE, C.fer, 10, { uni = true })
	m.lisse:tube({ V(0.6, -1.5, 0), V(0.76, -1.5, 0), V(0.76, -1.12, -0.3) }, 0.11, C.acier, { pans = 6, uni = true })
	m.lisse:cylindre(0.34, 0.2, CF(0.93, -1.12, -0.3) * COUCHE, o.accent, 8, { uni = true })
	Logos.imprime(m, "wheat", CF(0, -1.5, -0.475), 0.48)
	-- Éventail devant, et ses buses
	local wide = 0.38 + 0.2 * o.sorties
	m.lisse:contour({ P(-0.36, 0), P(0.36, 0), P(wide, 0.62), P(-wide, 0.62) }, 0.09, CF(0, -1.86, -0.4) * tourne(-90, 0, 0), C.fer, { arete = 0.02, uni = true })
	for i = 1, o.sorties do
		local x = i - (o.sorties + 1) / 2
		local out = CF(x * 0.44, -1.76, -0.74) * tourne(0, x * -64 / (o.sorties - 1), 0)
		m.lisse:tour({ { 0.13, 0 }, { 0.19, 0.3 }, { 0.19, 0.36 } }, out * DEVANT, clair(o.tremie, 0.1), { pans = 8, uni = true })
		m.lisse:cylindre(0.02, 0.27, out * CF(0, 0, -0.365) * DEVANT, C.encre, 8, { uni = true })
	end
end

-- Trois sacs, puis trois à bandoulière, puis trois semoirs
local semoirs: { (any) -> () } = {
	function(m)
		sac(m, 1, C.rouge)
		m.lisse:pave(V(0.05, 0.44, 0.48), CF(0.71, -1.26, 0.08), C.bleu, { arete = 0.015, uni = true }) -- pièce cousue
	end,
	function(m)
		sac(m, 1.08, C.bleu)
	end,
	function(m)
		sac(m, 1.15, C.orange)
	end,
	function(m)
		sac(m, 1.18, C.sapin)
		besace(m, 1.18, C.sapin)
	end,
	function(m)
		sac(m, 1.24, C.rouge)
		besace(m, 1.24, C.bleu)
	end,
	function(m)
		sac(m, 1.3, C.turquoise)
		besace(m, 1.3, C.violet)
	end,
	function(m)
		semoir(m, { tremie = C.jaune, carter = C.turquoise, accent = C.rouge, sorties = 3 })
	end,
	function(m)
		semoir(m, { tremie = C.rouge, carter = clair(C.acier, 0.3), accent = C.jaune, sorties = 4, ailes = true })
	end,
	function(m)
		semoir(m, { tremie = OR, carter = C.bleu, accent = C.bleu, sorties = 5, ailes = true })
	end,
}

function builders.seed(m, rank)
	semoirs[rank](m)
end

-- Faucille du fermier : manche en bois, virole dorée et lame courbe à tranchant clair
function builders.sickle(m)
	m.bois:cylindre(0.9, 0.3, CF(0, -0.05, 0), C.boisClair, 8, { force = 0.3 })
	m.bois:pave(V(0.4, 0.26, 0.4), CF(0, -0.55, 0), C.boisSombre, { arete = 0.06, uni = true })
	for _, y in { -0.3, -0.05, 0.2 } do
		m.lisse:cylindre(0.08, 0.36, CF(0, y, 0), C.rouge, 8, { uni = true })
	end
	m.lisse:cylindre(0.2, 0.4, CF(0, 0.48, 0), C.jaune, 8, { uni = true })
	m.lisse:cylindre(0.3, 0.16, CF(0, 0.68, 0), C.fer, 6, { uni = true })
	-- Lame : un arc de pans qui s'affine vers la pointe, devant la main
	local radius, steps = 0.78, 8
	local center = V(0, 0.82, -radius)
	local function point(i: number): Vector3
		local angle = math.rad(-4 + 230 * i / steps)
		return center + V(0, math.sin(angle) * radius, math.cos(angle) * radius)
	end
	for i = 1, steps do
		local from, to = point(i - 1), point(i)
		local width = 0.3 * (1 - 0.75 * (i - 1) / steps)
		local cf = CFrame.lookAt((from + to) / 2, to, center - (from + to) / 2)
		m.lisse:pave(V(0.09, width, (to - from).Magnitude + 0.06), cf, LAME, { uni = true })
		m.lisse:pave(V(0.05, 0.06, (to - from).Magnitude + 0.06), cf * CF(0, width / 2, 0), TRANCHANT, { uni = true })
	end
end

-- Ses pièces, l'origine dans le poing : kind, un des outils de Travail.TOOLS ou "sickle" ; rank, son rang
function Outils.modele(parent: Instance, kind: string, rank: number): { [string]: BasePart }
	if kind == "can" then
		return Seaux.build(parent, ID, rank)
	end
	return Bloc.moule(parent, `outil:{kind}:{rank}`, ID, function(m)
		builders[kind](m, rank)
	end, { ombre = false })
end

-- Combien de rangs a cet outil
local function rangs(kind: string): number
	return #(Progression.branch(Config, "player", BRANCHES[kind]) :: any).values
end

-- Le rang de l'outil du joueur, celui qu'il a mis en service
function Outils.rang(kind: string, data: any): number
	return math.min(Progression.active(data, "player", BRANCHES[kind]) + 1, rangs(kind))
end

-- L'outil qu'un employé a dans la main
function Outils.employe(parent: Instance, kind: string)
	Outils.modele(parent, kind, EMPLOYES[kind])
end

-- Construit à blanc les outils de ce joueur (data), ou tous sans lui
function Outils.essai(parent: Instance, data: any?)
	for kind in BRANCHES do
		local mine = data and Outils.rang(kind, data)
		for rank = mine or 1, mine or rangs(kind) do
			Outils.modele(parent, kind, rank)
		end
	end
end

-- Cet outil a-t-il toutes ses formes ? Sinon, elles se fabriquent avant les autres (voir Formes.prete)
function Outils.prete(kind: string, rank: number): boolean
	return Formes.prete(`outil.{kind}.{rank}`, function(bin)
		Outils.modele(bin, kind, rank)
	end, true)
end

-- L'outil prêt à mettre dans la main du joueur. Le seau se porte bras le long du corps (client/Portage) : Grip met sa poignée
-- dans le poing, d'avant en arrière, et le seau à la verticale.
function Outils.build(kind: string, rank: number): Tool
	local tool = Instance.new("Tool")
	tool.Name = "Outil"
	tool.CanBeDropped = false
	tool.ManualActivationOnly = true
	tool:SetAttribute("Kind", kind)
	tool:SetAttribute("Rank", rank)
	if kind == "can" then
		tool.Grip = tourne(0, -90, 0) * CF(0, -0.06, 0) * tourne(-90, 0, 0)
	end
	local handle = Bloc.ghost(Bloc.part(tool, V(0.2, 0.2, 0.2), ID, C.bois))
	handle.Name = "Handle"
	handle.Transparency = 1
	handle.Massless = true
	handle.Anchored = false
	for _, part in Outils.modele(tool, kind, rank) do
		local weld = Instance.new("Weld")
		weld.Part0 = handle
		weld.Part1 = part
		weld.C0 = part.CFrame -- la poignée est à l'origine
		weld.Parent = part
		part.Massless = true
		part.Anchored = false
	end
	return tool
end

-- L'eau du seau tenu, plein puis de moins en moins. share : la part qui reste
function Outils.eau(tool: Instance, share: number)
	local water = tool:FindFirstChild("eau")
	local weld = water and water:FindFirstChildOfClass("Weld")
	if not water or not weld or not water:IsA("BasePart") then
		return
	end
	local full = pleins[water]
	if not full then
		full = { size = water.Size, at = weld.C0, clear = water.Transparency }
		pleins[water] = full
	end
	local drop, scale = Seaux.niveau(tool:GetAttribute("Rank") :: number, share)
	water.Transparency = if share > 0 then full.clear else 1
	water.Size = full.size * scale
	weld.C0 = CF(0, drop, 0) * full.at
end

return Outils
