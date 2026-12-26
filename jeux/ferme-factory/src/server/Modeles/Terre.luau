-- Terre battue : les chemins, leurs croisements évasés, leurs virages et leurs bouts arrondis, et les cours devant les
-- bâtiments. Les morceaux que donne Plan.chemins se touchent bord à bord : même profil, mêmes couleurs à chaque jonction.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Palette = require(ReplicatedStorage.Shared.Palette)
local Plan = require(ReplicatedStorage.Shared.Plan)
local Prairie = require(ReplicatedStorage.Shared.Prairie)
local Bloc = require(script.Parent.Bloc)
local Voirie = require(script.Parent.Voirie)

local Terre = {}

local C = Palette.couleurs
local SOL = Config.Ground
local V, CF = Vector3.new, CFrame.new
local clair, sombre = Palette.clair, Palette.sombre
local touffe = Voirie.touffe
local UP = Vector3.yAxis
local RIVE = Plan.RIVE
local GROUND = Enum.Material.Ground
local ORNIERE = sombre(C.chemin, 0.16)
local LISIERE = RIVE + 0.55 -- du chemin au pied des touffes qui le bordent : aucun brin ne se couche sur la terre

-- part : sa place d'un bord à l'autre, de -1 à 1
type Colonne = { part: number, haut: number, couleur: Color3, rive: boolean, orniere: boolean }
type Rang = { { any } } -- { point, couleur }, d'un bord à l'autre
type Touffe = { at: Vector3, size: number, seed: number }

local function choix<T>(list: { T }, i: number): T
	return list[i % #list + 1]
end

local function nuance(color: Color3, random: Random): Color3
	local shade = random:NextNumber(-0.06, 0.06)
	return if shade > 0 then clair(color, shade) else sombre(color, -shade)
end

-- Coupe d'un chemin large de width : deux ornières, quatre s'il est large, de l'herbe au milieu et des bords qu'elle mange
local function profil(width: number): { Colonne }
	local earth, border = C.chemin, C.chemin:Lerp(sombre(C.herbe, 0.25), 0.38)
	local middle = C.chemin:Lerp(C.herbe, 0.3)
	local right: { { any } }
	if width > 12 then
		right = { { 0, 0.15, middle }, { 0.1, 0.14, earth }, { 0.27, 0.09, ORNIERE }, { 0.5, 0.13, earth }, { 0.68, 0.09, ORNIERE }, { 0.86, 0.12, earth }, { 1, 0.02, border } }
	elseif width > 5 then
		right = { { 0, 0.16, middle }, { 0.3, 0.13, earth }, { 0.52, 0.09, ORNIERE }, { 0.78, 0.13, earth }, { 1, 0.02, border } }
	else
		right = { { 0, 0.09, ORNIERE }, { 0.6, 0.11, earth }, { 1, 0.02, border } }
	end
	local columns: { Colonne } = {}
	for i = -#right, #right do
		local column = right[math.abs(i)]
		if column and i ~= -1 then
			table.insert(columns, { part = math.sign(i) * column[1], haut = column[2], couleur = column[3], rive = column[1] == 1, orniere = width > 5 and column[3] == ORNIERE })
		end
	end
	return columns
end

-- Où tombe cette colonne, depuis l'axe, là où deux morceaux se touchent
local function place(column: Colonne, half: number): number
	return column.part * (if column.rive then half + RIVE else half)
end

-- Pierre plate prise dans la terre, à fleur de sol. at : au milieu du dessus
local function galet(couche: any, at: Vector3, size: number, seed: number)
	local color = choix(Voirie.PAVE, seed)
	local top, foot = {}, {}
	for k = 0, 5 do
		local angle = k / 6 * math.pi * 2 + seed
		local r = size * (0.86 + ((k * 7 + seed * 3) % 5) * 0.06)
		local way = V(math.cos(angle) * r, 0, math.sin(angle) * r * 0.78)
		top[k + 1], foot[k + 1] = at + way * 0.86, at + way * 1.06 - V(0, 0.1, 0)
	end
	couche:face(top, UP, color)
	for k = 1, 6 do
		local j = k % 6 + 1
		couche:face({ foot[k], foot[j], top[j], top[k] }, top[k] + top[j] - at * 2 + V(0, 0.2, 0), sombre(color, 0.22))
	end
end

local function caillou(couche: any, at: Vector3, size: number, seed: number)
	couche:boule(V(size, size * 0.6, size * 0.8), CF(at.X, 0.1, at.Z) * CFrame.Angles(0, seed, 0), choix(Voirie.PAVE, seed), "rocher", { graine = seed, finesse = 0 })
end

-- L'herbe avance sur un bord en petites langues pointues. rows : les rangs qu'il longe, à partir du numéro first ; rim, inner : les
-- rangs de sa colonne et de la suivante, vers le milieu du chemin
local function langues(couche: any, rows: { Rang }, rim: number, inner: number, random: Random, first: number?)
	for r = first or 1, #rows - 1 do
		local a: Vector3, b: Vector3 = rows[r][rim][1], rows[r + 1][rim][1]
		local along = b - a
		local inside = (rows[r][inner][1] + rows[r + 1][inner][1] - a - b) * V(1, 0, 1)
		if along.Magnitude < 0.05 or inside.Magnitude < 0.05 then
			continue
		end
		inside = inside.Unit
		local n = math.max(1, math.round(along.Magnitude / 0.63))
		for i = 0, n - 1 do
			local from, to = a:Lerp(b, i / n), a:Lerp(b, (i + 1) / n)
			local tip = (from + to) / 2 + inside * random:NextNumber(0.3, 0.75) + along.Unit * random:NextNumber(-0.15, 0.15) + V(0, 0.06, 0)
			local back = V(0, 0.015, 0) - inside * 0.12
			couche:face({ from + back, to + back, tip }, UP, choix(Voirie.HERBES, r + i))
		end
	end
end

-- Traces de pneus au fond d'une ornière, par endroits
local function traces(couche: any, rows: { Rang }, column: number, random: Random)
	local tread = sombre(C.chemin, 0.27)
	for r = 1, #rows - 1 do
		local a: Vector3, b: Vector3 = rows[r][column][1], rows[r + 1][column][1]
		local along = (b - a) * V(1, 0, 1)
		if along.Magnitude < 0.6 then
			continue
		end
		local n = math.max(1, math.round(along.Magnitude / 0.95))
		along = along.Unit
		local side = V(-along.Z, 0, along.X)
		for i = 1, n do
			if random:NextNumber() < 0.8 then
				local at = a:Lerp(b, (i - 0.5) / n) + V(0, 0.035, 0)
				for _, s in { -1, 1 } do
					local out = side * (s * 0.42) + V(0, 0.012, 0)
					couche:face({ at - along * 0.1, at + along * 0.1, at + out + along * 0.36, at + out + along * 0.17 }, UP, tread)
				end
			end
		end
	end
end

-- Pose les rangs d'un chemin : sa terre, ses traces de roues, et l'herbe de ses bords à partir du rang first
local function etaler(couche: any, rows: { Rang }, columns: { Colonne }, random: Random, first: number?)
	local middle = 1
	for c, column in columns do
		if column.part == 0 then
			middle = c
		elseif column.orniere then
			traces(couche, rows, c, random)
		elseif column.rive then
			langues(couche, rows, c, if c == 1 then 2 else c - 1, random, first)
		end
	end
	-- Les facettes de chaque moitié partent de son bord : elles se répondent de part et d'autre
	for _, side in { 1, #columns } do
		if side ~= middle then
			local half: { Rang } = {}
			for r, row in rows do
				half[r] = {}
				for c = side, middle, math.sign(middle - side) do
					table.insert(half[r], row[c])
				end
			end
			couche:nappe(half, CFrame.identity)
		end
	end
end

----------------------------------------------------------------------------------------------------
-- Morceaux. Repère de chacun : au sol, le chemin vers -Z. herbes : les touffes qui le bordent, le pied dans la pelouse

local function planter(m: any, herbes: { Touffe })
	for _, one in herbes do
		touffe(m.lisse, one.at, one.size, one.seed)
	end
end

local function bordent(width: number, length: number, variant: number): { Touffe }
	local random = Random.new(variant * 17 + math.floor(width))
	local list: { Touffe } = {}
	local n = math.round(length / 3)
	for i = 1, n do
		if i % 3 ~= 1 then
			local at = V((if i % 2 == 0 then 1 else -1) * (width / 2 + LISIERE + random:NextNumber(0, 0.55)), 0.05, length * ((i - 0.5) / n - 0.5) + random:NextNumber(-0.6, 0.6))
			table.insert(list, { at = at, size = random:NextNumber(0.8, 1.35), seed = variant * 3 + i })
		end
	end
	return list
end

-- Tout droit, sur length. nu : trop court pour ses cailloux
local function droit(width: number, length: number, variant: number, nu: boolean, herbes: { Touffe }): (any) -> ()
	return function(m)
		local random = Random.new(variant * 31 + math.floor(width))
		local half, columns = width / 2, profil(width)
		local rows: { Rang } = {}
		local count = if nu then 1 else math.max(3, math.round(length / 1.9))
		for r = 0, count do
			local ends = r == 0 or r == count
			local drift = if ends then 0 else random:NextNumber(-0.22, 0.22)
			local line: Rang = {}
			for c, column in columns do
				local x = place(column, half) + (if ends then 0 elseif column.rive then column.part * random:NextNumber(-0.45, 0.45) else drift)
				line[c] = { V(x, column.haut, length * (r / count - 0.5)), if ends then column.couleur else nuance(column.couleur, random) }
			end
			rows[r + 1] = line
		end
		etaler(m.lisse, rows, columns, random)
		if nu then
			return
		end
		for i = 1, if width > 5 then 5 else 3 do
			galet(m.lisse, V((random:NextNumber() - 0.5) * width * 0.78, 0.155, random:NextNumber(-length / 2 + 0.8, length / 2 - 0.8)), random:NextNumber(0.2, 0.46), i + variant)
		end
		-- Cailloux le long des bords
		local n = math.round(length / 3)
		for i = 1, n, 3 do
			local at = V((if i % 2 == 0 then 1 else -1) * (half + random:NextNumber(0, 0.55)), 0.05, length * ((i - 0.5) / n - 0.5) + random:NextNumber(-0.6, 0.6))
			caillou(m.lisse, at, random:NextNumber(0.35, 0.8), variant * 5 + i)
		end
		planter(m, herbes)
	end
end

local function bordentVirage(width: number): { Touffe }
	local radius = Plan.courbe(Config, width)
	local list: { Touffe } = {}
	for i = 2, 4, 2 do
		local angle = math.rad(i * 18)
		table.insert(list, { at = V(radius, 0.05, -radius) + V(-math.cos(angle), 0, math.sin(angle)) * (radius + width / 2 + LISIERE + 0.2), size = 1.2, seed = i })
	end
	return list
end

-- Quart de tour : du côté -Z au côté +X. Repère : à l'angle des deux axes
local function virage(width: number, herbes: { Touffe }): (any) -> ()
	return function(m)
		local random = Random.new(5)
		local half, columns, radius = width / 2, profil(width), Plan.courbe(Config, width)
		local heart = V(radius, 0, -radius)
		local rows: { Rang } = {}
		for r = 0, 8 do
			local ends = r == 0 or r == 8
			local angle = math.rad(r * 11.25)
			local out = V(-math.cos(angle), 0, math.sin(angle))
			local drift = if ends then 0 else random:NextNumber(-0.15, 0.15)
			local line: Rang = {}
			for c, column in columns do
				local reach = radius + place(column, half) + (if ends then 0 elseif column.rive then column.part * random:NextNumber(-0.35, 0.4) else drift)
				line[c] = { heart + out * reach + V(0, column.haut, 0), if ends then column.couleur else nuance(column.couleur, random) }
			end
			rows[r + 1] = line
		end
		etaler(m.lisse, rows, columns, random)
		for i = 1, 3, 2 do
			local angle = math.rad(i * 18)
			caillou(m.lisse, heart + V(-math.cos(angle), 0, math.sin(angle)) * (radius + half + 0.35), 0.6, i)
		end
		planter(m, herbes)
	end
end

local function bordentBout(width: number): { Touffe }
	local list: { Touffe } = {}
	for i = 1, 5, 2 do
		local angle = math.rad(i * 30 + 4)
		table.insert(list, { at = V(math.cos(angle), 0, -math.sin(angle)) * (width / 2 + LISIERE + 0.2) + V(0, 0.05, 0), size = 1.1, seed = i })
	end
	return list
end

-- Fin arrondie : les ornières y font demi-tour. Repère : à la fin de la partie droite
local function bout(width: number, herbes: { Touffe }): (any) -> ()
	return function(m)
		local random = Random.new(9)
		local half = width / 2
		local columns: { Colonne } = {}
		for _, column in profil(width) do
			if column.part >= 0 then
				table.insert(columns, column)
			end
		end
		local rows: { Rang } = {}
		for r = 0, 8 do
			local ends = r == 0 or r == 8
			local angle = math.rad(r * 22.5)
			local out = V(math.cos(angle), 0, -math.sin(angle))
			local line: Rang = {}
			for c, column in columns do
				local reach = place(column, half) + (if ends or not column.rive then 0 else random:NextNumber(-0.35, 0.3))
				line[c] = { out * reach + V(0, column.haut, 0), if ends or c == 1 then column.couleur else nuance(column.couleur, random) }
			end
			rows[r + 1] = line
		end
		etaler(m.lisse, rows, columns, random)
		for i = 2, 4, 2 do
			local angle = math.rad(i * 30 + 4)
			caillou(m.lisse, V(math.cos(angle), 0, -math.sin(angle)) * (half + 0.4), 0.55, i)
		end
		planter(m, herbes)
	end
end

-- Un chemin large de width, le temps d'un croisement : ouvert du côté gauche ou droit, où part un chemin large de branch. Repère : au
-- milieu du croisement
local function croisee(width: number, branch: number, gauche: boolean, droite: boolean): (any) -> ()
	return function(m)
		local random = Random.new(math.floor(width * 3 + branch))
		local half, spread = width / 2, Plan.embouchure(Config, branch) / (branch / 2 + RIVE)
		local columns = profil(width)
		if gauche then
			table.remove(columns, 1)
		end
		if droite then
			table.remove(columns)
		end
		-- Ses rangs tombent en face des colonnes de l'embranchement
		local rows: { Rang } = {}
		local across = profil(branch)
		for r, face in across do
			local ends = r == 1 or r == #across
			local line: Rang = {}
			for c, column in columns do
				local open = c == 1 and gauche or c == #columns and droite
				local x = place(column, half) + (if column.rive and not ends then column.part * random:NextNumber(-0.4, 0.4) else 0)
				line[c] = { V(x, column.haut, place(face, branch / 2) * spread), if ends or open then column.couleur else nuance(column.couleur, random) }
			end
			rows[r] = line
		end
		etaler(m.lisse, rows, columns, random)
		for i = 1, 3 do
			galet(m.lisse, V((random:NextNumber() - 0.5) * width * 0.7, 0.155, (random:NextNumber() - 0.5) * branch), random:NextNumber(0.2, 0.42), i)
		end
	end
end

-- Une touffe dans chaque angle, en retrait de l'arrondi
local function bordentDepart(width: number, branch: number): { Touffe }
	local flare = Plan.evase(Config, branch)
	local side, reach = branch / 2 + RIVE + flare, width / 2 + RIVE + flare
	local away = math.max(0, flare - LISIERE + RIVE - 0.2) * math.sqrt(0.5)
	local list: { Touffe } = {}
	for _, s in { -1, 1 } do
		table.insert(list, { at = V(s * (side - away), 0.05, -(reach - away)), size = 1.25, seed = 3 + s })
	end
	return list
end

-- Départ d'un chemin large de branch sur le côté d'un autre, large de width : il s'y évase en deux arrondis. Repère : au milieu du
-- croisement, l'embranchement vers -Z
local function depart(width: number, branch: number, herbes: { Touffe }): (any) -> ()
	return function(m)
		local random = Random.new(math.floor(width + branch * 5))
		local host, columns = profil(width), profil(branch)
		local inner = host[#host - 1] -- où s'arrête la terre de l'autre chemin
		local flare = Plan.evase(Config, branch)
		local half = branch / 2 + RIVE
		local side, reach = half + flare, width / 2 + RIVE + flare
		local rows: { Rang } = {}
		-- relief : de 0, terre plate, à 1, le profil du chemin
		local function rang(distance: number, wide: number, relief: number, rive: boolean)
			local line: Rang = {}
			for c, column in columns do
				local bord = column.rive and rive
				local high = if bord then column.haut elseif column.rive then inner.haut else inner.haut + (column.haut - inner.haut) * relief
				local color = if bord then column.couleur elseif column.rive then inner.couleur else inner.couleur:Lerp(column.couleur, relief)
				line[c] = { V(place(column, branch / 2) * wide / half, high, -distance), color }
			end
			table.insert(rows, line)
		end
		rang(inner.part * width / 2, side, 0, false)
		for i = 0, 6 do
			local angle = math.rad(i * 15)
			rang(reach - flare * math.cos(angle), side - flare * math.sin(angle), i / 6, true)
		end
		etaler(m.lisse, rows, columns, random, 2)
		-- Des cailloux dans chaque angle
		for _, s in { -1, 1 } do
			local corner = V(s * (side - flare * 0.62), 0, -(reach - flare * 0.62))
			caillou(m.lisse, corner + V(s * 0.75, 0, 0.5), 0.6, 4 + s)
			caillou(m.lisse, corner + V(-s * 0.3, 0, -0.95), 0.42, 7 + s)
		end
		planter(m, herbes)
	end
end

-- La fin d'un chemin large de width, d'où un petit chemin large de branch se détache sur le côté (sens : -1 à gauche, 1 à droite) et
-- continue tout droit, à aside de l'axe. Repère : au bout, le chemin arrive de +Z
local function fourche(width: number, branch: number, aside: number, length: number, sens: number): (any) -> ()
	return function(m)
		local random = Random.new(23)
		local half, host, columns = width / 2, profil(width), profil(branch)
		table.remove(host, if sens > 0 then #host else 1)
		local inner = host[if sens > 0 then #host else 1]
		local start = math.abs(inner.part) * half
		local main: { Rang }, side: { Rang } = {}, {}
		for r = 0, 6 do
			local ends = r == 0 or r == 6
			local z = length * (1 - r / 6)
			local t = r / 6
			t = t * t * (3 - 2 * t)
			local line: Rang = {}
			for c, column in host do
				local x = place(column, half) + (if column.rive and not ends then column.part * random:NextNumber(-0.4, 0.4) else 0)
				line[c] = { V(x, column.haut, z), if ends or column == inner then column.couleur else nuance(column.couleur, random) }
			end
			main[r + 1] = line
			-- Du bord de l'herbe vers l'intérieur : au départ, tout tient dans le bord du grand chemin
			local beside: Rang = {}
			for c = #columns, 1, -1 do
				local column = columns[c]
				local rim = c == #columns
				local from, to = if rim then half + RIVE else start, aside + place(column, branch / 2)
				local high = if rim then column.haut else inner.haut + (column.haut - inner.haut) * t
				table.insert(beside, { V(sens * (from + (to - from) * t), high, z), if rim then column.couleur else inner.couleur:Lerp(column.couleur, t) })
			end
			table.insert(beside, { V(sens * start, inner.haut, z), inner.couleur })
			side[r + 1] = beside
		end
		etaler(m.lisse, main, host, random)
		m.lisse:nappe(side, CFrame.identity)
		langues(m.lisse, side, 1, 2, random)
		for i = 1, 3 do
			galet(m.lisse, V((random:NextNumber() - 0.5) * width * 0.7, 0.155, length * (i - 0.5) / 3), random:NextNumber(0.2, 0.42), i)
		end
	end
end

----------------------------------------------------------------------------------------------------
-- Pose

local PAS, COURT = 14, 6 -- longueurs des morceaux droits, avant étirement

local function sol(parent: Instance, cf: CFrame, width: number, length: number)
	Bloc.mur(parent, V(width, 1, length), cf * CF(0, SOL.path - 0.5, 0), GROUND)
end

local function moule(parent: Instance, key: string, cf: CFrame, make: (any) -> (), stretch: Vector3?)
	Bloc.moule(parent, key, cf, make, { etire = stretch, ombre = false })
end

-- L'herbe peut-elle pousser à ces endroits, vus de at ? cf : centre de la ferme ; enTerre : son allée n'est pas goudronnée. Un morceau
-- dont une touffe toucherait une cour, un trottoir ou un tapis roulant n'en a aucune
local function pousse(cf: CFrame, enTerre: boolean, at: CFrame, herbes: { Touffe }): boolean
	for _, one in herbes do
		local spot = cf:PointToObjectSpace(at * one.at)
		if not Prairie.free(Config, spot.X, spot.Z, 0.3, enTerre) then
			return false
		end
	end
	return true
end

-- Pose un morceau, avec ses touffes si elles ont la place
local function border(parent: Instance, key: string, at: CFrame, cf: CFrame, enTerre: boolean, herbes: { Touffe }, make: ({ Touffe }) -> (any) -> (), stretch: Vector3?)
	if pousse(cf, enTerre, at, herbes) then
		moule(parent, key, at, make(herbes), stretch)
	else
		moule(parent, key .. ":ras", at, make({}), stretch)
	end
end

-- Chemin de terre tout droit entre deux points. cf, enTerre : voir pousse
function Terre.chemin(parent: Instance, from: Vector3, to: Vector3, width: number, ferme: CFrame, enTerre: boolean)
	local cf, length = Voirie.entre(from, to)
	if length < 0.05 then
		return
	end
	sol(parent, cf, width, length)
	if length < 3 then
		moule(parent, string.format("chemin:%g:nu:%.2f", width, length), cf, droit(width, length, 1, true, {}))
		return
	end
	-- Deux dessins s'y suivent en alternance
	local unit = if length < 10 then COURT else PAS
	Voirie.repeter(from, to, unit, function(at, stretch, i)
		local variant = i % 2 + 1
		border(parent, `chemin:{width}:{unit}:{variant}`, at, ferme, enTerre, bordent(width, unit, variant), function(herbes)
			return droit(width, unit, variant, false, herbes)
		end, stretch)
	end)
end

-- Tous ces morceaux (voir Plan.chemins). cf : centre de la ferme, au sol ; enTerre : voir pousse
function Terre.poser(parent: Instance, cf: CFrame, morceaux: { Plan.Morceau }, enTerre: boolean)
	-- Repère au sol en (x, z), tourné vers { dx, dz }
	local function at(spot: { number }, way: { number }): CFrame
		return cf * CFrame.lookAlong(V(spot[1], 0, spot[2]), V(way[1], 0, way[2]))
	end
	for _, piece in morceaux :: { any } do
		local width = piece.width
		local half = width / 2
		if piece.genre == "droit" then
			Terre.chemin(parent, cf * V(piece.from[1], 0, piece.from[2]), cf * V(piece.to[1], 0, piece.to[2]), width, cf, enTerre)
		elseif piece.genre == "bout" then
			local here = at(piece.at, piece.way)
			sol(parent, here * CF(0, 0, -half / 2), width, half)
			border(parent, `chemin:{width}:bout`, here, cf, enTerre, bordentBout(width), function(herbes)
				return bout(width, herbes)
			end)
		elseif piece.genre == "virage" then
			local here, radius = at(piece.at, piece.way), Plan.courbe(Config, width)
			sol(parent, here * CF(0, 0, (half - radius) / 2), width, radius + half)
			sol(parent, here * CF((half + radius) / 2, 0, 0), radius - half, width)
			border(parent, `chemin:{width}:virage`, here, cf, enTerre, bordentVirage(width), function(herbes)
				return virage(width, herbes)
			end)
		elseif piece.genre == "fourche" then
			local here = at(piece.at, piece.way)
			local sens = if piece.aside > 0 then 1 else -1
			sol(parent, here * CF(0, 0, piece.length / 2), width, piece.length)
			moule(parent, `chemin:{width}:fourche:{piece.branch}`, here, fourche(width, piece.branch, math.abs(piece.aside), piece.length, sens))
		else
			local here, branch = at(piece.at, piece.way), piece.branch
			local length = Plan.embouchure(Config, branch) * 2
			local reach = half + RIVE + Plan.evase(Config, branch)
			local sides = { [-1] = false, [1] = false }
			sol(parent, here, width, length)
			for _, way in piece.departs do
				local out = at(piece.at, way)
				sides[if here.RightVector:Dot(out.LookVector) > 0 then 1 else -1] = true
				sol(parent, out * CF(0, 0, -(half + reach) / 2), branch, reach - half)
				border(parent, `chemin:{width}:depart:{branch}`, out, cf, enTerre, bordentDepart(width, branch), function(herbes)
					return depart(width, branch, herbes)
				end)
			end
			moule(parent, `chemin:{width}:croisee:{branch}:{sides[-1]}:{sides[1]}`, here, croisee(width, branch, sides[-1], sides[1]))
		end
	end
end

-- Cour en terre battue, aux bords irréguliers. cf : au sol, au milieu
local COUR = { 44, 25 }
function Terre.cour(parent: Instance, cf: CFrame, width: number, depth: number): Part
	local ground = Bloc.mur(parent, V(width - 2, 1, depth - 2), cf * CF(0, SOL.yard - 0.5, 0), GROUND)
	Bloc.moule(parent, "cour", cf, function(m)
		local random = Random.new(77)
		local columns, rows = 14, 8
		local rebord = C.chemin:Lerp(sombre(C.herbe, 0.2), 0.42)
		local grid = {}
		for r = 0, rows do
			local line = {}
			for c = 0, columns do
				local x, z = (c / columns - 0.5) * COUR[1], (r / rows - 0.5) * COUR[2]
				local rim = c == 0 or r == 0 or c == columns or r == rows
				-- Coins rognés, bords ondulés
				if rim then
					local corner = (c == 0 or c == columns) and (r == 0 or r == rows)
					local pull = if corner then 0.88 else random:NextNumber(0.95, 1.02)
					x, z = x * pull, z * pull
				else
					x += random:NextNumber(-0.7, 0.7)
					z += random:NextNumber(-0.6, 0.6)
				end
				local shade = random:NextNumber(-0.09, 0.07)
				local color = if rim then rebord elseif shade > 0 then clair(C.chemin, shade) else sombre(C.chemin, -shade)
				line[c + 1] = { V(x, if rim then 0.02 else SOL.yard, z), color }
			end
			grid[r + 1] = line
		end
		m.lisse:nappe(grid, CFrame.identity)
		-- Pierres plates et brins de paille
		for i = 1, 11 do
			galet(m.lisse, V((random:NextNumber() - 0.5) * COUR[1] * 0.86, SOL.yard + 0.02, (random:NextNumber() - 0.5) * COUR[2] * 0.84), random:NextNumber(0.28, 0.62), i)
		end
		for i = 1, 26 do
			local at = V((random:NextNumber() - 0.5) * COUR[1] * 0.9, SOL.yard + 0.03, (random:NextNumber() - 0.5) * COUR[2] * 0.88)
			local along = CFrame.Angles(0, i * 1.3, 0) * V(0.42, 0, 0)
			local across = CFrame.Angles(0, i * 1.3, 0) * V(0, 0, 0.05)
			m.lisse:face({ at - along - across, at - along + across, at + along + across, at + along - across }, Vector3.yAxis, choix({ C.paille, clair(C.paille, 0.15), sombre(C.paille, 0.12) }, i))
		end
		for i = 3, 12, 3 do
			local angle = i / 14 * math.pi * 2
			m.lisse:boule(V(0.7, 0.45, 0.6), CF(math.cos(angle) * COUR[1] * 0.49, 0.1, math.sin(angle) * COUR[2] * 0.49) * CFrame.Angles(0, i, 0), choix(Voirie.PAVE, i), "rocher", { graine = i, finesse = 0 })
		end
	end, { etire = V(width / COUR[1], 1, depth / COUR[2]), ombre = false })
	return ground
end

return Terre
