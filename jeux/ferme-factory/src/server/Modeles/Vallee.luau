-- La vallée entre les fermes et les falaises : la prairie et ses berges, la rivière qui fait le tour, ses lacs, le canyon
-- et la gorge en eau, les cascades. Le tracé vient de shared/Relief. Quart de tour par quart de tour (voir Paysage).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Palette = require(ReplicatedStorage.Shared.Palette)
local Relief = require(ReplicatedStorage.Shared.Relief)

local Vallee = {}

local C = Palette.couleurs
local V, CF = Vector3.new, CFrame.new
local clair, sombre = Palette.clair, Palette.sombre
local EAU = Config.Relief.eau
local bruit, doux = Relief.bruit, Relief.doux

local CLAIRE = C.eau:Lerp(C.turquoise, 0.35):Lerp(C.neige, 0.34)
local MOYENNE = C.eau:Lerp(C.turquoise, 0.3)
local PROFONDE = C.eau:Lerp(C.bleu, 0.45):Lerp(C.turquoise, 0.2)
local ECUME = C.neige:Lerp(C.eau, 0.06)

local function ton(color: Color3, by: number): Color3
	return Color3.new(math.min(color.R * by, 1), math.min(color.G * by, 1), math.min(color.B * by, 1))
end

local function polaire(angle: number, r: number, y: number): Vector3
	local a = math.rad(angle)
	return V(math.cos(a) * r, y, math.sin(a) * r)
end

-- Angles d'un quart de tour, tous les 3 degrés, qui passent par les coins des fermes et du village : la prairie touche
-- leurs pelouses sans trou
local function angles(quart: number): { number }
	local map = Config.Map
	local far = map.farmDistance + map.farmDepth / 2
	local village = map.ring + map.roadWidth / 2 + map.sidewalk
	-- Une ferme au début du quart, de son côté bâtiments ; une autre à la fin, de son côté champs
	local corners = {}
	for i, half in { -map.farmSides[1], map.farmSides[2] } do
		for _, along in { far, village } do
			local corner = math.min(math.deg(math.atan2(half, along)), 45)
			table.insert(corners, if i == 1 then corner else 90 - corner)
		end
	end
	local list = {}
	for a = 0, 90, 3 do
		local at = a
		for _, corner in corners do
			if math.abs(corner - a) <= 1.5 then
				at = corner
			end
		end
		table.insert(list, quart * 90 + at)
	end
	return list
end

-- Prairie, de la clôture des fermes à la rive, puis la berge qui descend sous l'eau
local HERBE = 0.07
local PRAIRIE = { 0, 0.1, 0.24, 0.4, 0.56, 0.72, 0.87, 1 }
local function prairie(m: any, quart: number)
	local list = angles(quart)
	local woods = clair(C.herbe, 0.01)
	local sable = C.creme:Lerp(C.chemin, 0.3)
	local rows = {}
	for k, t in PRAIRIE do
		local line = {}
		for i, a in list do
			local from, to = Relief.lisiere(Config, a), Relief.rive(Config, a) - 9
			local r = from + (to - from) * t
			local color
			if k == 1 then
				color = ton(clair(C.herbe, 0.07), 0.93) -- la teinte du bord des autres pelouses (voir Voirie.pelouse)
			else
				if k < #PRAIRIE then
					r += bruit(a * 0.31, k * 3.1) * math.min(7, (to - from) * 0.05)
				end
				color = ton(woods, 0.92 + bruit(a * 0.19, r * 0.013, 7) * 0.05 + bruit(a * 1.7, r * 0.09, 3) * 0.045)
			end
			line[i] = { polaire(a, r, HERBE), color }
		end
		rows[k] = line
	end
	-- La berge : l'herbe s'arrondit, puis la terre et les galets ; du sable au bord des lacs
	for _, step in { { -3.4, -0.02, 1 }, { 0.6, -0.8, 2 }, { 4.2, -2.6, 3 }, { 11, -5, 4 } } do
		local line = {}
		for i, a in list do
			local beach = Relief.lac(Config, a)
			local d = step[1] + bruit(a * 0.45, step[3] * 2.3, 11) * 1.1 - beach * (if step[3] <= 2 then 5 else 0)
			local soil = C.chemin:Lerp(C.terre, 0.35 + bruit(a * 0.6, 4.5, 2) * 0.2):Lerp(sable, beach)
			local color = if step[3] == 1 then ton(woods, 0.84):Lerp(sable, beach * 0.35) elseif step[3] == 2 then soil elseif step[3] == 3 then soil:Lerp(C.pierre, 0.45) else sombre(C.pierre, 0.4)
			line[i] = { polaire(a, Relief.rive(Config, a) + d, step[2]), color }
		end
		table.insert(rows, line)
	end
	m.lisse:nappe(rows, CFrame.identity)
end

-- La rivière et les lacs, plus clairs sur les bords, et les filets clairs du courant
local function riviere(m: any, quart: number)
	local list = angles(quart)
	local rows = {}
	for k, t in { 0, 0.1, 0.24, 0.5, 0.76, 0.9, 1 } do
		local line = {}
		for i, a in list do
			local from, to = Relief.rive(Config, a) + 2.4, Relief.base(Config, a) + 6
			local deep = math.min(t, 1 - t) * (to - from)
			local color = if deep < 5 then CLAIRE:Lerp(MOYENNE, doux(deep / 5)) else MOYENNE:Lerp(PROFONDE, doux((deep - 5) / 16))
			line[i] = { polaire(a, from + (to - from) * t, EAU), ton(color, 1 + bruit(a * 0.8, k * 1.9, 21) * 0.06) }
		end
		rows[k] = line
	end
	m.eau:nappe(rows, CFrame.identity)

	local tirage = Relief.hasard(quart + 90)
	for i = 0, 74 do
		local a = quart * 90 + 1 + i * 1.18
		local from, to = Relief.rive(Config, a) + 7, Relief.base(Config, a) - 12
		if to - from < 6 then
			continue
		end
		local r = from + (to - from) * tirage()
		local long, wide = 4 + tirage() * 9, 0.35 + tirage() * 0.5
		local half = math.deg(long / r / 2)
		m.lisse:face({
			polaire(a - half, r, EAU + 0.05),
			polaire(a - half * 0.2, r + wide / 2, EAU + 0.05),
			polaire(a + half, r + (tirage() - 0.5) * 2, EAU + 0.05),
			polaire(a + half * 0.3, r - wide / 2, EAU + 0.05),
		}, Vector3.yAxis, MOYENNE:Lerp(ECUME, 0.25 + tirage() * 0.4))
	end
end

-- L'eau au fond d'une gorge, d'une paroi à l'autre. Un peu plus haute : elle coule vers la rivière
local function fond(m: any, g: any)
	local rows = {}
	local first, last = g.axe[1], g.axe[#g.axe]
	local axe = table.clone(g.axe)
	-- Elle avance un peu sur la rivière, dont le bord s'arrondit
	table.insert(axe, 1, { x = first.x - first.tx * 13, z = first.z - first.tz * 13, tx = first.tx, tz = first.tz, w = first.w * 0.94, u = first.u - 13 })
	table.insert(axe, { x = last.x + last.tx * last.w, z = last.z + last.tz * last.w, tx = last.tx, tz = last.tz, w = last.w * 0.8, u = last.u + last.w })
	for i, p in axe do
		local line = {}
		for j, s in { -1, -0.62, 0, 0.62, 1 } do
			local color = if j == 3 then PROFONDE elseif j % 2 == 0 then MOYENNE else CLAIRE
			line[j] = { V(p.x - s * p.tz * (p.w - 1), EAU + 0.05, p.z + s * p.tx * (p.w - 1)), ton(color:Lerp(MOYENNE, 1 - doux(p.u / 30)), 1 + bruit(i * 0.7, j * 1.3, 5) * 0.07) }
		end
		rows[i] = line
	end
	m.eau:nappe(rows, CFrame.identity)
end

-- L'écume le long des grèves, à la ligne de l'eau, dans la rivière comme dans les gorges
local function ecume(m: any, quart: number)
	local dessin = Relief.dessiner(Config)
	local list, roches = dessin.pied, dessin.roches
	-- Où l'eau touche la grève, puis de large plus loin
	local function at(i: number, wide: number): Vector3
		local p, a, b = list[i], roches[i][1], roches[i][2]
		local t = (EAU - a[2]) / (b[2] - a[2])
		return V(a[1] + (b[1] - a[1]) * t - p.nx * wide, EAU + 0.1, a[3] + (b[3] - a[3]) * t - p.nz * wide)
	end
	local function large(i: number): number
		return 1.5 + (bruit(list[i].long * 0.06, 13.7) + 1) * 1.1
	end
	for i, p in list do
		local j = i % #list + 1
		if math.floor(p.angle / 90) == quart and not p.bonds and not list[j].bonds then
			m.lisse:face({ at(i, -0.6), at(j, -0.6), at(j, large(j)), at(i, large(i)) }, Vector3.yAxis, ton(ECUME, 0.97 + (i % 3) * 0.015))
		end
	end
end

-- De l'eau blanche en brins, du haut vers le bas : lignes[b] suit le bord du b-ième brin ; out : d'où on la voit. Elle reste
-- claire même quand la falaise est à l'ombre
local BRINS = { C.neige, C.neige:Lerp(C.eau, 0.34), C.neige:Lerp(C.eau, 0.08), C.neige:Lerp(C.eau, 0.5), C.neige:Lerp(C.eau, 0.2) }
local JOUR = V(-0.35, 1, 0.1).Unit
local function ruban(m: any, lignes: { { Vector3 } }, out: Vector3, graine: number)
	local tirage = Relief.hasard(graine)
	for b = 1, #lignes - 1 do
		local left, right = lignes[b], lignes[b + 1]
		local color = BRINS[(b * 2 - 2 + graine) % #BRINS + 1]
		for i = 1, #left - 1 do
			m.lisse:face({ left[i], left[i + 1], right[i + 1], right[i] }, out + Vector3.yAxis * 0.4, ton(color, 0.95 + tirage() * 0.07), JOUR)
		end
	end
end

-- Les bords des brins d'une chute large de wide au milieu, qui s'évase en tombant ; ils ondulent, sauf aux deux bouts
local function chevelure(points: { Vector3 }, side: Vector3, wide: number, brins: number, graine: number): { { Vector3 } }
	local tirage = Relief.hasard(graine + 60)
	local lignes = {}
	for b = 0, brins do
		local line = {}
		for i, p in points do
			local wander = if b == 0 or b == brins then 0 else (tirage() - 0.5) * 0.9 / brins
			line[i] = p + side * ((b / brins - 0.5 + wander) * wide * (0.8 + 0.32 * (i - 1) / (#points - 1)))
		end
		lignes[b + 1] = line
	end
	return lignes
end

local function cascades(m: any, quart: number)
	for n, chute in Relief.dessiner(Config).chutes do
		local foot = chute.points[#chute.points]
		if math.floor(math.deg(math.atan2(foot[3], foot[1])) % 360 / 90) ~= quart then
			continue
		end
		local out, side = V(-chute.nx, 0, -chute.nz), V(-chute.nz, 0, chute.nx)
		local wide = chute.large
		local points = {}
		for _, p in chute.points do
			-- Un long bond se fait en plusieurs fois : ses brins ondulent
			local before, at = points[#points], V(p[1], p[2], p[3])
			local parts = if before then math.max(1, math.round((at - before).Magnitude / 15)) else 1
			for k = 1, parts do
				table.insert(points, if before then before:Lerp(at, k / parts) else at)
			end
		end
		ruban(m, chevelure(points, side, wide, math.clamp(math.round(wide / 1.3), 5, 20), n), out, n)
		-- Le torrent qui l'alimente, posé dans son lit
		local lit: { { Vector3 } } = { {}, {}, {} }
		for i, row in chute.torrent do
			for b, p in row do
				lit[b][i] = V(p[1], p[2], p[3])
			end
		end
		ruban(m, lit, Vector3.yAxis, n + 20)
		-- Le bassin où elle tombe, du creux de la falaise à la rivière
		local at = V(foot[1], EAU, foot[3])
		local bassin = {}
		local reglage = Config.Relief.chutes[n]
		local bord = if reglage.gorge then 9 else math.max(9, V(foot[1], 0, foot[3]).Magnitude - Relief.base(Config, reglage.angle) - 1)
		for k, d in { bord, 3.5, -7 } do
			local line = {}
			for j, s in { -1, -0.5, 0, 0.5, 1 } do
				line[j] = { at + out * d + side * s * (wide * 0.6 + 14) + V(0, 0.03, 0), if k == 1 then CLAIRE:Lerp(MOYENNE, 0.6) else CLAIRE:Lerp(ECUME, 0.7 - math.abs(s) * 0.6) }
			end
			bassin[k] = line
		end
		m.eau:nappe(bassin, CFrame.identity)
		-- Bouillons au pied, gerbes sur chaque gradin
		local tirage = Relief.hasard(n + 40)
		local function bouillon(center: Vector3, size: number)
			m.lisse:boule(V(size * 1.35, size * 0.85, size), CF(center) * CFrame.Angles(0, tirage() * 6, 0), ton(ECUME, 0.95 + tirage() * 0.07), "boule", { finesse = 0, uni = true })
		end
		local pas = math.ceil(wide / 2) + 2
		for i = 0, pas do
			local along = (i / pas - 0.5) * (wide * 1.35 + 3)
			local size = 2 + tirage() * 2.2 + wide * 0.06
			bouillon(at + side * along + out * (0.8 + (1 - math.abs(along) / (wide * 0.7 + 2)) * 3 * tirage()), size)
			if i % 2 == 0 then
				bouillon(at + side * along * 1.15 + out * (3 + tirage() * 4), size * 0.5)
			end
		end
		for k = 3, #points - 2 do
			-- Un gradin, où l'eau avance de plus de trois studs : elle y gicle, tout blanc
			local step = points[k + 1] - points[k]
			if V(step.X, 0, step.Z).Magnitude > 3 then
				local gerbes = math.ceil(wide / 1.7)
				for i = 1, gerbes do
					local pied = points[k] + out * (0.4 + tirage() * 1.4) + side * ((i - 0.5) / gerbes - 0.5) * wide * 1.06
					local half = side * (wide / gerbes * (0.6 + tirage() * 0.5))
					m.lisse:face({ pied - half, pied + half, pied + side * (tirage() - 0.5) + out + V(0, 1.6 + tirage() * 2.4, 0) }, out, ton(ECUME, 0.96 + tirage() * 0.06), JOUR)
				end
			end
		end
	end
end

-- Un quart de la vallée, dans le moule du paysage
function Vallee.quart(m: any, quart: number)
	prairie(m, quart)
	riviere(m, quart)
	ecume(m, quart)
	cascades(m, quart)
	for _, g in Relief.dessiner(Config).gorges do
		if math.floor(g.reglage.angle / 90) == quart then
			fond(m, g)
		end
	end
end

return Vallee
