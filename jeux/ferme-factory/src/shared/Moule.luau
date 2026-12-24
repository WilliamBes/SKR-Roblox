-- Moule : fond plusieurs volumes en une seule pièce par matière. Un objet très détaillé ne coûte alors qu'une ou deux
-- pièces au téléphone, au lieu de cinquante. Géométrie pure : les pièces sont fabriquées par Formes, posées par Bloc.moule.
--
-- m = Moule.new() ; m.bois, m.pierre, m.metal, m.lisse, m.verre, m.lumiere, m.terre, m.eau : chaque volume ajouté à l'une
-- de ces couches prend sa matière. m.mur et m.toit sont lisses aussi : des pièces à part, pour les teinter à la pose. Repère de l'objet : Y vers le haut, avant vers -Z. Un volume est plus sombre à son pied, comme
-- toutes les formes du jeu ; uni = true l'en dispense.
--
-- Moule.new(grain) : le même objet allégé, pour le montrer de loin (voir Formes.leger). Ce qui est plus petit que grain
-- n'y est pas, les arêtes y sont vives, et les rondeurs n'ont que les pans qui s'y verraient.
local Moule = {}

type Face = { points: { Vector3 }, out: Vector3, color: Color3?, colors: { Color3 }?, normals: { Vector3 }? }
type Simple = { forme: string, size: Vector3, cf: CFrame, color: Color3 }
export type Couche = {
	matiere: string,
	faces: { Face },
	simples: { Simple }, -- pièces simples qui remplacent la couche si l'appareil refuse les maillages
	centre: Vector3,
	poids: number, -- triangles, une fois remplie
	grain: number, -- 0 : tous les détails
	[string]: any,
}

local WHITE = Color3.new(1, 1, 1)
local SHADE = Color3.fromRGB(188, 158, 160)
local LEAF_LOW, LEAF_HIGH = Color3.fromRGB(150, 176, 160), Color3.fromRGB(255, 255, 206)
local ROCK_LOW = Color3.fromRGB(176, 160, 168)
-- Matières qui assombrissent la couleur : on l'éclaircit d'autant (voir Bloc)
local BOOST = { bois = 1.08, pierre = 1.1, terre = 1.7 }
Moule.MATIERES = { "lisse", "bois", "pierre", "metal", "terre", "verre", "lumiere", "eau", "mur", "toit" }

local V, CF = Vector3.new, CFrame.new
local TAU = math.pi * 2

-- Appelée souvent pendant la fonte : Formes y laisse respirer le jeu entre deux images
Moule.souffler = function() end

local function times(color: Color3, by: Color3): Color3
	return Color3.new(color.R * by.R, color.G * by.G, color.B * by.B)
end

----------------------------------------------------------------------------------------------------
-- Outils de tracé

-- Points d'un arc de cercle dans le plan (x, y), angles en degrés, n segments
function Moule.arc(x: number, y: number, radius: number, from: number, to: number, n: number): { Vector2 }
	local points = {}
	for i = 0, n do
		local angle = math.rad(from + (to - from) * i / n)
		table.insert(points, Vector2.new(x + math.cos(angle) * radius, y + math.sin(angle) * radius))
	end
	return points
end

-- Ligne brisée dont les angles sont remplacés par des arcs de rayon radius, en n segments
function Moule.arrondir(points: { Vector3 }, radius: number, n: number): { Vector3 }
	local result = { points[1] }
	for i = 2, #points - 1 do
		local before, at, after = points[i - 1], points[i], points[i + 1]
		local a, b = before - at, after - at
		local room = math.min(a.Magnitude, b.Magnitude) * 0.48
		local bend = math.acos(math.clamp(a.Unit:Dot(b.Unit), -1, 1))
		if bend > math.pi - 0.05 or bend < 0.05 then
			table.insert(result, at)
			continue
		end
		local cut = math.min(room, radius / math.tan(bend / 2))
		local from, to = at + a.Unit * cut, at + b.Unit * cut
		-- Courbe de Bézier : assez proche d'un arc pour l'œil
		for k = 0, n do
			local t = k / n
			table.insert(result, from:Lerp(at, t):Lerp(at:Lerp(to, t), t))
		end
	end
	table.insert(result, points[#points])
	return result
end

local function cross2(a: Vector2, b: Vector2, c: Vector2): number
	return (b.X - a.X) * (c.Y - a.Y) - (b.Y - a.Y) * (c.X - a.X)
end

local function area(points: { Vector2 }): number
	local sum = 0
	for i, a in points do
		local b = points[i % #points + 1]
		sum += a.X * b.Y - b.X * a.Y
	end
	return sum / 2
end

-- Découpe un contour, même creux, en triangles : { i, j, k }. Le contour tourne dans le sens direct.
local function triangles(points: { Vector2 }): { { number } }
	local left, result = {}, {}
	for i = 1, #points do
		left[i] = i
	end
	local guard = #points * #points + 10
	while #left > 3 and guard > 0 do
		local cut = false
		for i = 1, #left do
			guard -= 1
			local ia, ib, ic = left[(i - 2) % #left + 1], left[i], left[i % #left + 1]
			local a, b, c = points[ia], points[ib], points[ic]
			if cross2(a, b, c) > 1e-9 then
				local empty = true
				for _, k in left do
					if k ~= ia and k ~= ib and k ~= ic then
						local p = points[k]
						if cross2(a, b, p) >= -1e-9 and cross2(b, c, p) >= -1e-9 and cross2(c, a, p) >= -1e-9 then
							empty = false
							break
						end
					end
				end
				if empty then
					table.insert(result, { ia, ib, ic })
					table.remove(left, i)
					cut = true
					break
				end
			elseif math.abs(cross2(a, b, c)) <= 1e-9 then
				table.remove(left, i) -- point aligné : rien à couper
				cut = true
				break
			end
		end
		if not cut then
			break
		end
	end
	if #left >= 3 then
		for i = 2, #left - 1 do
			table.insert(result, { left[1], left[i], left[i + 1] })
		end
	end
	return result
end
Moule.triangles = triangles

-- Rangs des points qui suffisent à un tracé : aucun des autres ne s'en écarte de plus de ecart. fermee : il revient à son début
local function reduire(points: { any }, ecart: number, fermee: boolean?): { number }
	local count = #points
	local garde = { true }
	local function creuser(from: number, to: number)
		local a = points[from]
		local along = points[(to - 1) % count + 1] - a
		local square = along:Dot(along)
		local worst, far = ecart, nil
		for i = from + 1, to - 1 do
			local gap = points[i] - a
			if square > 1e-9 then
				gap -= along * math.clamp(gap:Dot(along) / square, 0, 1)
			end
			if gap.Magnitude > worst then
				worst, far = gap.Magnitude, i
			end
		end
		if far then
			garde[far] = true
			creuser(from, far)
			creuser(far, to)
		end
	end
	if fermee then
		local far, reach = 1, 0
		for i = 2, count do
			local distance = (points[i] - points[1]).Magnitude
			if distance > reach then
				far, reach = i, distance
			end
		end
		garde[far] = true
		creuser(1, far)
		creuser(far, count + 1)
	else
		garde[count] = true
		creuser(1, count)
	end
	local list = {}
	for i = 1, count do
		if garde[i] then
			table.insert(list, i)
		end
	end
	return list
end

----------------------------------------------------------------------------------------------------
-- Une couche : tous les volumes d'une même matière

-- Ce que l'ombre peinte retire de clarté à une hauteur donnée d'un volume : t = 0 à son pied, 1 en haut. force : voir pour
function Moule.ombre(t: number, force: number?): Color3
	local up = math.clamp(t * 1.5, 0, 1)
	return WHITE:Lerp(SHADE, (force or 1) * (1 - up * up * (3 - 2 * up)))
end

local Couche = {}
Couche.__index = Couche

-- Ajoute les faces d'un volume, avec son ombre peinte. force : 0 (aucune ombre) à 1
local function pour(self: any, faces: { Face }, force: number)
	Moule.souffler()
	local low, high = math.huge, -math.huge
	for _, face in faces do
		for _, point in face.points do
			low = math.min(low, point.Y)
			high = math.max(high, point.Y)
		end
	end
	local span = high - low
	local flat = force <= 0 or span < 0.04
	local boost = BOOST[self.matiere] or 1
	-- Une couleur, à chaque hauteur : la même nuance sert à toutes les facettes du volume
	local nuances: { [Color3]: { [number]: Color3 } } = {}
	local function nuance(color: Color3, step: number): Color3
		if flat and boost == 1 then
			return color
		end
		local known = nuances[color]
		if not known then
			known = {}
			nuances[color] = known
		end
		local tone = known[step]
		if not tone then
			tone = if boost == 1
				then color
				else Color3.new(math.min(1, color.R * boost), math.min(1, color.G * boost), math.min(1, color.B * boost))
			if not flat then
				tone = times(tone, Moule.ombre(step / 24, force))
			end
			known[step] = tone
		end
		return tone
	end
	for _, face in faces do
		local colors = table.create(#face.points)
		for i, point in face.points do
			local color = (if face.colors then face.colors[i] else face.color) :: Color3
			colors[i] = nuance(color, if flat then 0 else math.round((point.Y - low) / span * 24))
		end
		table.insert(self.faces, { points = face.points, out = face.out, colors = colors, normals = face.normals })
	end
end

local function simple(self: any, forme: string, size: Vector3, cf: CFrame, color: Color3)
	table.insert(self.simples, { forme = forme, size = size, cf = cf, color = color })
end

-- Trop petit pour la version légère : elle s'en passe
local function negligeable(self: any, size: Vector3): boolean
	return math.max(size.X, size.Y, size.Z) < self.grain
end

-- Pans qui suffisent à une rondeur de ce rayon
local function pans(self: any, sides: number, radius: number): number
	local ecart = self.grain / 4
	if ecart <= 0 then
		return sides
	end
	return math.clamp(math.ceil(math.pi / math.acos(1 - math.min(ecart / radius, 0.5))), math.min(3, sides), sides)
end

-- Pavé de la version légère : arêtes vives, et sans les faces trop étroites pour se voir (chant d'une planche, bout d'une
-- barre). face(axis, s) : sa couleur, ou nil si le modèle ne la montre pas
local function sobre(self: any, size: Vector3, cf: CFrame, top: { number }, force: number, face: (number, number) -> Color3?)
	local limit = self.grain / 2
	local spans = { { size.Y, size.Z }, { size.X, size.Z }, { size.X, size.Y } }
	local widest, shown = 0, {}
	for axis, span in spans do
		shown[axis] = math.min(span[1], span[2])
		widest = math.max(widest, shown[axis])
	end
	local faces: { Face } = {}
	for axis = 1, 3 do
		-- Une barre mince garde ses quatre longs côtés
		if shown[axis] < limit and (widest >= limit or math.max(spans[axis][1], spans[axis][2]) < limit) then
			continue
		end
		for _, s in { -1, 1 } do
			local color = face(axis, s)
			if color then
				local points = {}
				for i, c in { { -1, -1 }, { 1, -1 }, { 1, 1 }, { -1, 1 } } do
					local sx = if axis == 1 then s else c[1]
					local sy = if axis == 1 then c[1] elseif axis == 2 then s else c[2]
					local sz = if axis == 3 then s else c[2]
					local wide, deep = if sy > 0 then top[1] else 1, if sy > 0 then top[2] else 1
					points[i] = cf * V(sx * size.X / 2 * wide, sy * size.Y / 2, sz * size.Z / 2 * deep)
				end
				local out = V(if axis == 1 then s else 0, if axis == 2 then s else 0, if axis == 3 then s else 0)
				table.insert(faces, { points = points, out = cf:VectorToWorldSpace(out), color = color })
			end
		end
	end
	pour(self, faces, force)
end

-- Poutre ou poteau : seules les quatre arêtes le long de o.axe (1 : X, 2 : Y, 3 : Z) sont cassées. Trois fois moins de
-- facettes qu'un pavé. o.bouts : false pour laisser les deux bouts ouverts, quand on ne les voit pas
local function poutre(self: any, size: Vector3, cf: CFrame, color: Color3, options: any)
	local axis = options.axe
	local long = if axis == 1 then size.X elseif axis == 2 then size.Y else size.Z
	-- u, v : les deux autres directions
	local wide = if axis == 1 then size.Y else size.X
	local deep = if axis == 3 then size.Y else size.Z
	local edge = math.min(options.arete or 0.08, wide * 0.4, deep * 0.4)
	local function at(u: number, v: number, s: number): Vector3
		if axis == 1 then
			return V(s, u, v)
		elseif axis == 2 then
			return V(u, s, v)
		end
		return V(u, v, s)
	end
	if edge < self.grain then
		sobre(self, size, cf, { 1, 1 }, if options.uni then 0 else options.force or 1, function(side: number): Color3?
			return if side ~= axis then color elseif options.bouts ~= false then options.bout or color else nil
		end)
		return
	end
	local a, b = wide / 2, deep / 2
	local ring = { { a - edge, -b }, { a, -b + edge }, { a, b - edge }, { a - edge, b }, { -a + edge, b }, { -a, b - edge }, { -a, -b + edge }, { -a + edge, -b } }
	local faces: { Face } = {}
	for i, p in ring do
		local q = ring[i % 8 + 1]
		local points = { cf * at(p[1], p[2], -long / 2), cf * at(q[1], q[2], -long / 2), cf * at(q[1], q[2], long / 2), cf * at(p[1], p[2], long / 2) }
		table.insert(faces, { points = points, out = cf:VectorToWorldSpace(at(p[1] + q[1], p[2] + q[2], 0)), color = color })
	end
	if options.bouts ~= false then
		for _, s in { -1, 1 } do
			local cap = {}
			for i, p in ring do
				cap[i] = cf * at(p[1], p[2], s * long / 2)
			end
			table.insert(faces, { points = cap, out = cf:VectorToWorldSpace(at(0, 0, s)), color = options.bout or color })
		end
	end
	pour(self, faces, if options.uni then 0 else options.force or 1)
	simple(self, "Block", size, cf, color)
end

-- Pavé. o.arete : largeur de l'arête cassée (0 : vive) ; o.haut : largeurs { x, z } du haut par rapport au bas ;
-- o.uni ; o.dessus : couleur de la face du haut ; o.axe : poutre ou poteau (voir poutre), o.bout : couleur de ses bouts
function Couche.pave(self: any, size: Vector3, cf: CFrame, color: Color3, o: any?)
	local options = o or {}
	if negligeable(self, size) then
		return
	end
	if options.axe then
		poutre(self, size, cf, color, options)
		return
	end
	local top = options.haut or { 1, 1 }
	local edge = math.min(options.arete or 0, size.X * 0.4, size.Y * 0.4, size.Z * 0.4)
	if edge < self.grain then
		sobre(self, size, cf, top, if options.uni then 0 else options.force or 1, function(axis: number, s: number): Color3?
			return if axis == 2 and s > 0 then options.dessus or color else color
		end)
		return
	end
	local faces: { Face } = {}
	local x, y, z = size.X, size.Y, size.Z
	-- Chaque coin cassé donne trois points, un par axe, et chacun sert à quatre facettes
	local corners: { Vector3 } = table.create(24)
	local function corner(sx: number, sy: number, sz: number, axis: number): Vector3
		local rank = axis * 8 - 7 + (sx + 1) * 2 + (sy + 1) + (sz + 1) / 2
		local point = corners[rank]
		if not point then
			local px = sx * (x / 2 - (if axis == 1 then 0 else edge))
			local py = sy * (y / 2 - (if axis == 2 then 0 else edge))
			local pz = sz * (z / 2 - (if axis == 3 then 0 else edge))
			local t = py / y + 0.5
			point = cf * V(px * (1 + (top[1] - 1) * t), py, pz * (1 + (top[2] - 1) * t))
			corners[rank] = point
		end
		return point
	end
	local center = cf.Position
	local function add(tint: Color3, ...: Vector3)
		local points = { ... }
		local middle = Vector3.zero
		for _, point in points do
			middle += point / #points
		end
		table.insert(faces, { points = points, out = middle - center, color = tint })
	end
	for _, s in { -1, 1 } do
		add(color, corner(s, -1, -1, 1), corner(s, 1, -1, 1), corner(s, 1, 1, 1), corner(s, -1, 1, 1))
		add(if s > 0 then options.dessus or color else color, corner(-1, s, -1, 2), corner(1, s, -1, 2), corner(1, s, 1, 2), corner(-1, s, 1, 2))
		add(color, corner(-1, -1, s, 3), corner(1, -1, s, 3), corner(1, 1, s, 3), corner(-1, 1, s, 3))
		if edge > 0 then
			for _, t in { -1, 1 } do
				add(color, corner(s, t, -1, 1), corner(s, t, 1, 1), corner(s, t, 1, 2), corner(s, t, -1, 2))
				add(color, corner(s, -1, t, 1), corner(s, 1, t, 1), corner(s, 1, t, 3), corner(s, -1, t, 3))
				add(color, corner(-1, s, t, 2), corner(1, s, t, 2), corner(1, s, t, 3), corner(-1, s, t, 3))
				for _, u in { -1, 1 } do
					add(color, corner(s, t, u, 1), corner(s, t, u, 2), corner(s, t, u, 3))
				end
			end
		end
	end
	pour(self, faces, if options.uni then 0 else options.force or 1)
	simple(self, "Block", size, cf, color)
end

-- Profil de la version légère : sans les points qui s'écartent à peine du trait. Une bande d'une autre couleur reste, si elle
-- est assez large pour se voir
local function profilLeger(self: any, profil: { { any } }, color: Color3, boucle: boolean?): { { any } }
	local ecart = self.grain / 4
	local points = {}
	for i, p in profil do
		points[i] = Vector2.new(p[1], p[2])
	end
	local list = {}
	local count = #profil
	local start = 1
	for i = 1, count do
		-- Un tronçon : jusqu'au prochain changement de couleur
		local last = i == count
		local own, before = profil[i][3] or color, if i > 1 then profil[i - 1][3] or color else nil
		if last or (i > start and own ~= before and (points[i] - points[start]).Magnitude >= self.grain / 2) then
			local segment = table.move(points, start, i, 1, {})
			for _, k in reduire(segment, ecart, boucle and start == 1 and last) do
				if last or start + k - 1 < i then
					table.insert(list, profil[start + k - 1])
				end
			end
			start = i
		end
	end
	return if #list >= (if boucle then 3 else 2) then list else profil
end

-- Profil tourné autour de l'axe Y de cf. trace : points { rayon, hauteur, couleur? } de bas en haut par l'extérieur ; la
-- couleur vaut pour la bande qui part du point. o.pans : nombre de côtés ; o.de, o.a : angles en degrés pour ne faire
-- qu'une part (pans compte alors les côtés de cette part) ; o.tranches : false pour ne pas fermer les deux côtés d'une part ;
-- o.boucle : le profil se referme sur lui-même (pneu, anneau) ; o.lisse : surface lisse au lieu de facettes ;
-- o.ouvert : sans disques aux deux bouts ; o.force : ombre au pied ; o.flancs : longueur droite entre les deux moitiés, le
-- long de X (cuve ou seau allongé)
function Couche.tour(self: any, trace: { { any } }, cf: CFrame, color: Color3, o: any?)
	local options = o or {}
	local sides = options.pans or 12
	local from, to = math.rad(options.de or 0), math.rad(options.a or 360)
	local whole = math.abs(to - from) > TAU - 1e-3
	local radius, low, high = 0, math.huge, -math.huge
	for _, p in trace do
		radius = math.max(radius, p[1])
		low, high = math.min(low, p[2]), math.max(high, p[2])
	end
	if negligeable(self, V(radius * 2 + (options.flancs or 0), high - low, 0)) then
		return
	end
	local profil = trace
	if self.grain > 0 then
		-- Une part de tour garde ses proportions : on compte les pans du cercle entier
		local part = math.abs(to - from) / TAU
		sides = math.max(math.round(pans(self, math.ceil(sides / part), radius) * part), 1)
		profil = profilLeger(self, trace, color, options.boucle)
	end
	-- Un cercle entier est tourné d'un demi-pan, comme les prismes du jeu : un pan à plat devant
	local shift = if whole then math.pi / sides else 0
	local droit = (options.flancs or 0) / 2
	local faces: { Face } = {}
	local count = #profil
	local function at(i: number, j: number): Vector3
		local p = profil[(i - 1) % count + 1]
		local angle = from + shift + (to - from) * j / sides
		local x = math.cos(angle)
		return cf * V(x * p[1] + (if x > 0 then droit else -droit), p[2], -math.sin(angle) * p[1])
	end
	-- Direction de la surface d'une bande, puis en un point du profil
	local function slope(i: number): Vector2
		local a, b = profil[(i - 1) % count + 1], profil[i % count + 1]
		local n = Vector2.new(b[2] - a[2], a[1] - b[1])
		return if n.Magnitude > 1e-6 then n.Unit else Vector2.new(1, 0)
	end
	local function normal(n: Vector2, j: number): Vector3
		local angle = from + shift + (to - from) * j / sides
		return cf:VectorToWorldSpace(V(math.cos(angle) * n.X, n.Y, -math.sin(angle) * n.X))
	end
	local last = if options.boucle then count else count - 1
	for i = 1, last do
		local a, b = profil[i], profil[i % count + 1]
		-- Couleur du point de départ ; une bande qui se ferme sur l'axe peut prendre celle de sa pointe
		local tint = (if b[1] < 1e-4 then b[3] else nil) or a[3] or color
		local n = slope(i)
		for j = 0, sides - 1 do
			local points = { at(i, j), at(i + 1, j), at(i + 1, j + 1), at(i, j + 1) }
			local normals = nil
			if options.lisse then
				local before = if i > 1 or options.boucle then (n + slope((i - 2) % count + 1)).Unit else n
				local after = if i < last or options.boucle then (n + slope(i % count + 1)).Unit else n
				normals = { normal(before, j), normal(after, j), normal(after, j + 1), normal(before, j + 1) }
			end
			-- Sur l'axe, deux coins se confondent (sauf entre les deux moitiés d'une cuve allongée)
			if a[1] < 1e-4 and (points[1] - points[4]).Magnitude < 1e-4 then
				points = { points[1], points[2], points[3] }
				normals = normals and { normals[1], normals[2], normals[3] }
			elseif b[1] < 1e-4 and (points[2] - points[3]).Magnitude < 1e-4 then
				points = { points[1], points[2], points[4] }
				normals = normals and { normals[1], normals[2], normals[4] }
			end
			table.insert(faces, { points = points, out = normal(n, j + 0.5), color = tint, normals = normals })
		end
	end
	if not options.boucle and not options.ouvert then
		for _, bout in { 1, count } do
			if profil[bout][1] > 1e-4 then
				local ring = {}
				for j = 0, if whole then sides - 1 else sides do
					table.insert(ring, at(bout, j))
				end
				if not whole then
					table.insert(ring, cf * V(0, profil[bout][2], 0))
				end
				local tint = if bout == 1 then profil[1][3] or color else profil[count][3] or profil[count - 1][3] or color
				table.insert(faces, { points = ring, out = cf:VectorToWorldSpace(V(0, if bout == 1 then -1 else 1, 0)), color = tint })
			end
		end
	end
	-- Une part de tour : on ferme ses deux tranches
	if not whole and options.tranches ~= false then
		local flat = {}
		for _, p in profil do
			table.insert(flat, Vector2.new(p[1], p[2]))
		end
		if not options.boucle then
			if profil[count][1] > 1e-4 then
				table.insert(flat, Vector2.new(0, profil[count][2]))
			end
			if profil[1][1] > 1e-4 then
				table.insert(flat, Vector2.new(0, profil[1][2]))
			end
		end
		if area(flat) < 0 then
			local back = {}
			for i = #flat, 1, -1 do
				table.insert(back, flat[i])
			end
			flat = back
		end
		for _, side in { { from, 1 }, { to, -1 } } do
			local angle, sign = side[1], side[2]
			local out = cf:VectorToWorldSpace(V(math.sin(angle), 0, math.cos(angle)) * sign)
			for _, t in triangles(flat) do
				local points = {}
				for _, k in t do
					table.insert(points, cf * V(math.cos(angle) * flat[k].X, flat[k].Y, -math.sin(angle) * flat[k].X))
				end
				table.insert(faces, { points = points, out = out, color = color })
			end
		end
	end
	pour(self, faces, if options.uni then 0 else options.force or 0.7)
	simple(self, "Cylinder", V(math.max(high - low, 0.05), radius * 2, radius * 2), cf * CF(0, (low + high) / 2, 0) * CFrame.Angles(0, 0, math.pi / 2), color)
end

-- Tronc de cône debout, cf au centre. diameter : en bas ; top : diamètre du haut divisé par celui du bas
function Couche.tronc(self: any, height: number, diameter: number, top: number, cf: CFrame, color: Color3, sides: number?, o: any?)
	local options = table.clone(o or {})
	options.pans = sides or 8
	Couche.tour(self, { { diameter / 2, -height / 2 }, { diameter / 2 * top, height / 2 } }, cf, color, options)
end

function Couche.cylindre(self: any, height: number, diameter: number, cf: CFrame, color: Color3, sides: number?, o: any?)
	Couche.tronc(self, height, diameter, 1, cf, color, sides, o)
end

-- Anneau couché dans le plan XZ de cf : radius jusqu'au milieu du boudin, d'épaisseur thick
function Couche.anneau(self: any, radius: number, thick: number, cf: CFrame, color: Color3, sides: number?, round: number?, o: any?)
	local options = table.clone(o or {})
	options.pans, options.boucle = sides or 16, true
	local profil, n = {}, round or 6
	for i = 0, n - 1 do
		local angle = (i + 0.5) / n * TAU
		table.insert(profil, { radius + math.cos(angle) * thick / 2, math.sin(angle) * thick / 2 })
	end
	Couche.tour(self, profil, cf, color, options)
end

-- Tuyau, câble ou barre qui suit des points. o.rayon : angles arrondis ; o.pans : côtés (6) ; o.bout : diamètre à la fin
-- (il change tout du long) ; o.ouvert : sans disques aux deux bouts
function Couche.tube(self: any, points: { Vector3 }, diameter: number, color: Color3, o: any?)
	local options = o or {}
	local sides = pans(self, options.pans or 6, diameter / 2)
	local line = if options.rayon then Moule.arrondir(points, options.rayon, options.segments or 4) else points
	if self.grain > 0 then
		local low, high, bends = line[1], line[1], {}
		for i, k in reduire(line, self.grain / 4) do
			bends[i] = line[k]
			low, high = low:Min(line[k]), high:Max(line[k])
		end
		if negligeable(self, high - low) then
			return
		end
		line = bends
	end
	local clean = { line[1] }
	for i = 2, #line do
		if (line[i] - clean[#clean]).Magnitude > 1e-3 then
			table.insert(clean, line[i])
		end
	end
	line = clean
	if #line < 2 then
		return
	end
	local along = (line[2] - line[1]).Unit
	local u = (if math.abs(along.Y) > 0.9 then Vector3.xAxis else Vector3.yAxis):Cross(along).Unit
	local v = along:Cross(u)
	local rings = {}
	for i, point in line do
		local radius = diameter / 2
		if options.bout then
			radius += (options.bout - diameter) / 2 * (i - 1) / (#line - 1)
		end
		local after = if i < #line then (line[i + 1] - point).Unit else along
		local plane = along + after
		plane = if plane.Magnitude > 1e-3 then plane.Unit else along
		local ring = {}
		for j = 1, sides do
			local angle = (j - 0.5) / sides * TAU
			local offset = (u * math.cos(angle) + v * math.sin(angle)) * radius
			-- Onglet : le cercle est couché dans le plan qui partage l'angle en deux
			local drop = along:Dot(plane)
			table.insert(ring, point + offset - along * (offset:Dot(plane) / math.max(drop, 0.2)))
		end
		table.insert(rings, ring)
		-- Le repère tourne avec le tuyau
		local axis = along:Cross(after)
		if axis.Magnitude > 1e-5 then
			local turn = CFrame.fromAxisAngle(axis.Unit, math.asin(math.clamp(axis.Magnitude, -1, 1)))
			if along:Dot(after) < 0 then
				turn = CFrame.fromAxisAngle(axis.Unit, math.pi - math.asin(math.clamp(axis.Magnitude, -1, 1)))
			end
			u, v = turn:VectorToWorldSpace(u), turn:VectorToWorldSpace(v)
		end
		along = after
	end
	local faces: { Face } = {}
	for i = 1, #line - 1 do
		local a, b = rings[i], rings[i + 1]
		local middle = (line[i] + line[i + 1]) / 2
		for j = 1, sides do
			local k = j % sides + 1
			local quad = { a[j], b[j], b[k], a[k] }
			table.insert(faces, { points = quad, out = (a[j] + b[j] + b[k] + a[k]) / 4 - middle, color = color })
		end
		local span = line[i + 1] - line[i]
		simple(self, "Block", V(diameter * 0.9, diameter * 0.9, span.Magnitude), CFrame.lookAt(middle, middle + span, if math.abs(span.Unit.Y) > 0.95 then Vector3.xAxis else Vector3.yAxis), color)
	end
	if not options.ouvert and diameter > self.grain then
		table.insert(faces, { points = rings[1], out = line[1] - line[2], color = color })
		table.insert(faces, { points = rings[#rings], out = line[#line] - line[#line - 1], color = color })
	end
	pour(self, faces, if options.uni then 0 else options.force or 0.55)
end

-- Contour plein du plan (x, y) de cf, épais de depth le long de Z. contour : points Vector2, creux permis.
-- o.arete : arête cassée des deux faces ; o.tranche : couleur du chant ; o.uni ; o.force
function Couche.contour(self: any, contour: { Vector2 }, depth: number, cf: CFrame, color: Color3, o: any?)
	local options = o or {}
	local points = table.clone(contour)
	if area(points) < 0 then
		local back = {}
		for i = #points, 1, -1 do
			table.insert(back, points[i])
		end
		points = back
	end
	local edge = math.min(options.arete or 0, depth * 0.45)
	if self.grain > 0 then
		local low, high = points[1], points[1]
		for _, p in points do
			low, high = low:Min(p), high:Max(p)
		end
		if negligeable(self, V(high.X - low.X, high.Y - low.Y, depth)) then
			return
		end
		edge = if edge < self.grain then 0 else edge
		local kept = reduire(points, self.grain / 4, true)
		if #kept >= 3 then
			local outline = {}
			for i, k in kept do
				outline[i] = points[k]
			end
			points = outline
		end
	end
	local count = #points
	-- Contour rentré de edge, pour les faces quand l'arête est cassée
	local inner = points
	if edge > 0 then
		inner = {}
		for i, at in points do
			local before, after = points[(i - 2) % count + 1], points[i % count + 1]
			local a, b = (at - before).Unit, (after - at).Unit
			local na, nb = Vector2.new(-a.Y, a.X), Vector2.new(-b.Y, b.X)
			local bisector = na + nb
			bisector = if bisector.Magnitude > 1e-3 then bisector.Unit else na
			inner[i] = at + bisector * math.min(edge / math.max(bisector:Dot(na), 0.4), edge * 2)
		end
	end
	local faces: { Face } = {}
	local half = depth / 2
	local cut = triangles(inner)
	for _, side in { -1, 1 } do
		local out = cf:VectorToWorldSpace(V(0, 0, side))
		for _, t in cut do
			local face = {}
			for _, k in t do
				table.insert(face, cf * V(inner[k].X, inner[k].Y, side * half))
			end
			table.insert(faces, { points = face, out = out, color = color })
		end
	end
	local rim = options.tranche or color
	for i, a in points do
		local j = i % count + 1
		local b = points[j]
		local along = b - a
		if along.Magnitude < 1e-5 or depth < self.grain / 2 then
			continue
		end
		local out = cf:VectorToWorldSpace(V(along.Y, -along.X, 0))
		local z = half - edge
		table.insert(faces, { points = { cf * V(a.X, a.Y, -z), cf * V(b.X, b.Y, -z), cf * V(b.X, b.Y, z), cf * V(a.X, a.Y, z) }, out = out, color = rim })
		if edge > 0 then
			for _, side in { -1, 1 } do
				local quad = { cf * V(a.X, a.Y, side * z), cf * V(b.X, b.Y, side * z), cf * V(inner[j].X, inner[j].Y, side * half), cf * V(inner[i].X, inner[i].Y, side * half) }
				table.insert(faces, { points = quad, out = out + cf:VectorToWorldSpace(V(0, 0, side)) * along.Magnitude, color = rim })
			end
		end
	end
	pour(self, faces, if options.uni then 0 else options.force or 1)
	local low, high = points[1], points[1]
	for _, p in points do
		low, high = Vector2.new(math.min(low.X, p.X), math.min(low.Y, p.Y)), Vector2.new(math.max(high.X, p.X), math.max(high.Y, p.Y))
	end
	simple(self, "Block", V(high.X - low.X, high.Y - low.Y, depth), cf * CF((low.X + high.X) / 2, (low.Y + high.Y) / 2, 0), color)
end

-- Icosaèdre de départ des formes rondes
local G = (1 + math.sqrt(5)) / 2
local CORNERS = {
	V(-1, G, 0), V(1, G, 0), V(-1, -G, 0), V(1, -G, 0), V(0, -1, G), V(0, 1, G),
	V(0, -1, -G), V(0, 1, -G), V(G, 0, -1), V(G, 0, 1), V(-G, 0, -1), V(-G, 0, 1),
}
local TRIANGLES = {
	{ 1, 12, 6 }, { 1, 6, 2 }, { 1, 2, 8 }, { 1, 8, 11 }, { 1, 11, 12 }, { 2, 6, 10 }, { 6, 12, 5 }, { 12, 11, 3 }, { 11, 8, 7 }, { 8, 2, 9 },
	{ 4, 10, 5 }, { 4, 5, 3 }, { 4, 3, 7 }, { 4, 7, 9 }, { 4, 9, 10 }, { 5, 10, 6 }, { 3, 5, 12 }, { 7, 3, 11 }, { 9, 7, 8 }, { 10, 9, 2 },
}

-- Forme ronde à facettes. kind : "boule", "feuillage" (nuances de feuilles, plus claires vers le ciel) ou "rocher" ;
-- o.graine : variante ; o.finesse : 0 (20 faces) ou 1 (80 faces, celle de départ) ; o.bosse : irrégularité
function Couche.boule(self: any, size: Vector3, cf: CFrame, color: Color3, kind: string?, o: any?)
	local options = o or {}
	if negligeable(self, size) then
		return
	end
	local genre = kind or "boule"
	local level = options.finesse or 1
	-- Vingt faces s'écartent de la boule de 15 % de son rayon
	if level > 0 and math.max(size.X, size.Y, size.Z) / 2 * 0.15 < self.grain / 4 then
		level = 0
	end
	local jitter = options.bosse or (if genre == "boule" then 0 else 0.14)
	local random = Random.new((options.graine or 0) * 17 + 3)
	local shades = Random.new((options.graine or 0) + 5)
	local moved: { [string]: Vector3 } = {}
	local function at(direction: Vector3): Vector3
		local d = direction.Unit
		local key = string.format("%d,%d,%d", math.round(d.X * 500), math.round(d.Y * 500), math.round(d.Z * 500))
		if not moved[key] then
			moved[key] = d * 0.5 * (if jitter > 0 then random:NextNumber(1 - jitter, 1) else 1)
		end
		return moved[key]
	end
	local faces: { Face } = {}
	local boost = if BOOST[self.matiere] then 1 / BOOST[self.matiere] else 1
	local function split(a: Vector3, b: Vector3, c: Vector3, depth: number)
		if depth > 0 then
			local ab, bc, ca = (a + b).Unit, (b + c).Unit, (c + a).Unit
			split(a, ab, ca, depth - 1)
			split(ab, b, bc, depth - 1)
			split(ca, bc, c, depth - 1)
			split(ab, bc, ca, depth - 1)
			return
		end
		local pa, pb, pc = at(a), at(b), at(c)
		local center = (pa + pb + pc) / 3
		local tint = color
		if genre ~= "boule" then
			local up = (cf:VectorToWorldSpace(center)).Y
			local nuance = shades:NextNumber(-0.1, 0.12)
			local shade = if genre == "feuillage"
				then LEAF_LOW:Lerp(LEAF_HIGH, math.clamp(0.4 + up * 1.02 + nuance, 0, 1))
				else ROCK_LOW:Lerp(WHITE, math.clamp(0.55 + up * 0.9 + nuance, 0, 1))
			tint = times(color, shade)
			tint = Color3.new(math.min(1, tint.R * boost), math.min(1, tint.G * boost), math.min(1, tint.B * boost))
		end
		local points = { cf * (pa * size), cf * (pb * size), cf * (pc * size) }
		table.insert(faces, { points = points, out = cf:VectorToWorldSpace(center / size), color = tint })
	end
	for _, t in TRIANGLES do
		split(CORNERS[t[1]].Unit, CORNERS[t[2]].Unit, CORNERS[t[3]].Unit, level)
	end
	pour(self, faces, if options.uni or genre ~= "boule" then 0 else options.force or 0.8)
	simple(self, "Ball", size, cf, color)
end

-- Planche, brique, pierre ou tuile dont on ne voit que le devant, tourné vers -Z de cf : sa face et ses quatre bords cassés.
-- cf : au centre du volume size. o.arete : largeur du bord ; o.cotes : ajoute les côtés ; o.uni ; o.force
function Couche.carreau(self: any, size: Vector3, cf: CFrame, color: Color3, o: any?)
	local options = o or {}
	if negligeable(self, size) then
		return
	end
	local x, y, z = size.X / 2, size.Y / 2, size.Z / 2
	local e = math.min(options.arete or 0.07, x * 0.4, y * 0.4, size.Z)
	if e < self.grain then
		sobre(self, size, cf, { 1, 1 }, if options.uni then 0 else options.force or 0.6, function(axis: number, s: number): Color3?
			return if (axis == 3 and s < 0) or (axis ~= 3 and options.cotes) then color else nil
		end)
		return
	end
	local faces: { Face } = {}
	local function add(out: Vector3, ...: Vector3)
		local points = { ... }
		for i, point in points do
			points[i] = cf * point
		end
		table.insert(faces, { points = points, out = cf:VectorToWorldSpace(out), color = color })
	end
	local f, b = -z, -z + e
	add(V(0, 0, -1), V(-x + e, -y + e, f), V(x - e, -y + e, f), V(x - e, y - e, f), V(-x + e, y - e, f))
	add(V(0, 1, -1), V(-x + e, y - e, f), V(x - e, y - e, f), V(x, y, b), V(-x, y, b))
	add(V(0, -1, -1), V(-x + e, -y + e, f), V(x - e, -y + e, f), V(x, -y, b), V(-x, -y, b))
	for _, s in { -1, 1 } do
		add(V(s, 0, -1), V(s * (x - e), -y + e, f), V(s * (x - e), y - e, f), V(s * x, y, b), V(s * x, -y, b))
	end
	if options.cotes then
		add(V(0, 1, 0), V(-x, y, b), V(x, y, b), V(x, y, z), V(-x, y, z))
		add(V(0, -1, 0), V(-x, -y, b), V(x, -y, b), V(x, -y, z), V(-x, -y, z))
		for _, s in { -1, 1 } do
			add(V(s, 0, 0), V(s * x, -y, b), V(s * x, y, b), V(s * x, y, z), V(s * x, -y, z))
		end
	end
	pour(self, faces, if options.uni then 0 else options.force or 0.6)
	simple(self, "Block", size, cf, color)
end

-- Petite forme à huit faces : baie, bouton de fleur, cabochon
function Couche.losange(self: any, size: Vector3, cf: CFrame, color: Color3, o: any?)
	local options = o or {}
	if negligeable(self, size) then
		return
	end
	local half = size / 2
	local faces: { Face } = {}
	for _, sx in { -1, 1 } do
		for _, sy in { -1, 1 } do
			for _, sz in { -1, 1 } do
				local points = { cf * V(sx * half.X, 0, 0), cf * V(0, sy * half.Y, 0), cf * V(0, 0, sz * half.Z) }
				table.insert(faces, { points = points, out = cf:VectorToWorldSpace(V(sx, sy, sz)), color = color })
			end
		end
	end
	pour(self, faces, if options.uni then 0 else options.force or 0.8)
	simple(self, "Ball", size, cf, color)
end

-- Surface de sol faite d'une grille : rows[i][j] = { point, couleur }. La lumière la voit plate, seules les couleurs varient.
function Couche.nappe(self: any, rows: { { { any } } }, cf: CFrame)
	local up = cf:VectorToWorldSpace(Vector3.yAxis)
	local low, high = V(math.huge, math.huge, math.huge), V(-math.huge, -math.huge, -math.huge)
	local faces: { Face } = {}
	for i = 1, #rows - 1 do
		for j = 1, #rows[i] - 1 do
			local quad = { rows[i][j], rows[i][j + 1], rows[i + 1][j + 1], rows[i + 1][j] }
			for _, t in { { 1, 2, 3 }, { 1, 3, 4 } } do
				local points, colors = {}, {}
				for k, n in t do
					points[k], colors[k] = cf * quad[n][1], quad[n][2]
					low, high = low:Min(quad[n][1]), high:Max(quad[n][1])
				end
				if (points[2] - points[1]):Cross(points[3] - points[1]).Magnitude > 1e-5 then
					table.insert(faces, { points = points, out = up, colors = colors, normals = { up, up, up } })
				end
			end
		end
	end
	pour(self, faces, 0)
	local size = high - low
	simple(self, "Block", V(size.X, math.max(size.Y, 0.05), size.Z), cf * CF((low + high) / 2), rows[1][math.ceil(#rows[1] / 2)][2])
end

-- Peau tendue sur des sections qui ont toutes le même nombre de points : capot, selle, coque de bateau. Chaque face regarde
-- à l'opposé du cœur des sections. o.boucle : chaque section se referme sur elle-même ; o.bouts : ferme la première et la
-- dernière section, planes et convexes ; o.teintes : couleur de certaines bandes, par rang du point d'où elles partent
function Couche.peau(self: any, sections: { { Vector3 } }, color: Color3, o: any?)
	local options = o or {}
	local tints: { [number]: Color3 } = options.teintes or {}
	local count = #sections[1]
	local hearts = {}
	for i, points in sections do
		local sum = Vector3.zero
		for _, point in points do
			sum += point / count
		end
		hearts[i] = sum
	end
	-- Toutes les facettes tournent dans le même sens : side dit si c'est celui du dehors
	local quads, side = {}, 0
	for i = 1, #sections - 1 do
		local a, b = sections[i], sections[i + 1]
		local heart = (hearts[i] + hearts[i + 1]) / 2
		for j = 1, if options.boucle then count else count - 1 do
			local k = j % count + 1
			local normal = (b[k] - a[j]):Cross(a[k] - b[j])
			side += normal:Dot((a[j] + b[j] + b[k] + a[k]) / 4 - heart)
			table.insert(quads, { a[j], b[j], b[k], a[k], normal, tints[j] or color })
		end
	end
	local sign = if side < 0 then -1 else 1
	local faces: { Face } = {}
	for _, q in quads :: { any } do
		-- Deux triangles : les quatre coins sont rarement dans le même plan. Le pli est du côté bombé
		local out = q[5] * sign
		local fold = out:Dot(q[1] + q[3] - q[2] - q[4]) >= 0
		local halves: { { Vector3 } } = { { q[1], q[2], if fold then q[3] else q[4] }, { if fold then q[1] else q[2], q[3], q[4] } }
		for _, t in halves do
			local normal = (t[2] - t[1]):Cross(t[3] - t[1])
			if normal.Magnitude > 1e-5 then
				table.insert(faces, { points = t, out = normal * sign, color = q[6] })
			end
		end
	end
	if options.bouts then
		local last = #sections
		table.insert(faces, { points = table.clone(sections[1]), out = hearts[1] - hearts[2], color = color })
		table.insert(faces, { points = table.clone(sections[last]), out = hearts[last] - hearts[last - 1], color = color })
	end
	pour(self, faces, if options.uni then 0 else options.force or 0.8)
	local low, high = V(math.huge, math.huge, math.huge), V(-math.huge, -math.huge, -math.huge)
	for _, points in sections do
		for _, point in points do
			low, high = low:Min(point), high:Max(point)
		end
	end
	simple(self, "Block", (high - low):Max(V(0.05, 0.05, 0.05)), CF((low + high) / 2), color)
end

-- Feuille longue et pointue, vue des deux côtés : elle part de cf vers le haut et s'incline vers X. lean : angle au départ,
-- en radians. o.courbe : de combien elle se penche encore à mi-longueur ; o.simple : un seul triangle, sans pli ni courbe
-- (de loin) ; o.force
function Couche.feuille(self: any, length: number, width: number, lean: number, cf: CFrame, color: Color3, o: any?)
	local options = o or {}
	if negligeable(self, V(length, width, 0)) then
		return
	end
	local faces: { Face } = {}
	local function add(out: Vector3, ...: Vector3)
		for _, s in { -1, 1 } do
			table.insert(faces, { points = { ... }, out = cf:VectorToWorldSpace(out) * s, color = color })
		end
	end
	-- Bord (side : -1 ou 1) ou nervure (side : 0, un peu en dessous) à la distance along, dans la direction angle
	local function at(from: Vector2, angle: number, wide: number, side: number): Vector3
		local below = if side == 0 then wide * 0.2 else 0
		return cf * V(from.X + math.cos(angle) * below, from.Y - math.sin(angle) * below, side * wide / 2)
	end
	local bend = if options.simple then 0 else options.courbe or 0.5
	local half = length / 2
	local middle = Vector2.new(math.sin(lean), math.cos(lean)) * half
	local tip = middle + Vector2.new(math.sin(lean + bend), math.cos(lean + bend)) * half
	local top = cf * V(tip.X, tip.Y, 0)
	local out = V(math.cos(lean), -math.sin(lean), 0)
	if options.simple then
		add(out, at(Vector2.zero, lean, width, -1), top, at(Vector2.zero, lean, width, 1))
	else
		for _, s in { -1, 1 } do
			local side = out + V(0, 0, s * 0.4)
			local low, high = width * 0.55, width
			add(side, at(Vector2.zero, lean, low, s), at(middle, lean + bend / 2, high, s), at(middle, lean + bend / 2, high, 0), at(Vector2.zero, lean, low, 0))
			add(side, at(middle, lean + bend / 2, high, s), top, at(middle, lean + bend / 2, high, 0))
		end
	end
	pour(self, faces, options.force or 1)
	simple(self, "Block", V(0.05, length, width * 0.6), cf * CFrame.Angles(0, 0, -lean) * CF(0, half, 0), color)
end

-- Face libre, plate et convexe : elle regarde vers out. jour : éclairée comme si elle regardait par là (une chute d'eau
-- reste claire même à l'ombre) ; teintes : la couleur de chaque point, au lieu d'une seule
function Couche.face(self: any, points: { Vector3 }, out: Vector3, color: Color3, jour: Vector3?, teintes: { Color3 }?)
	if self.grain > 0 then
		local sum, longest = Vector3.zero, 0
		for i, point in points do
			sum += (point - points[1]):Cross(points[i % #points + 1] - points[1])
			longest = math.max(longest, (point - points[1]).Magnitude, (point - points[i % #points + 1]).Magnitude)
		end
		-- Trop petite, ou trop étroite : le bord d'une tuile
		if longest < self.grain or sum.Magnitude / 2 < longest * self.grain / 4 then
			return
		end
	end
	-- Une copie : la même liste sert souvent aux deux côtés d'une face, et chaque point est ensuite ramené au centre
	local normals = if jour then table.create(#points, jour) else nil
	pour(self, { { points = table.clone(points), out = out, color = color, colors = teintes, normals = normals } }, 0)
end

-- Rond ou ovale plat posé sur une surface, qui regarde vers l'avant de cf : yeux, joues, boutons
function Couche.pastille(self: any, width: number, height: number, cf: CFrame, color: Color3, sides: number?)
	if negligeable(self, V(width, height, 0)) then
		return
	end
	local points, n = {}, pans(self, sides or 12, math.max(width, height) / 2)
	for i = 1, n do
		local angle = (i - 0.5) / n * TAU
		points[i] = cf * V(math.cos(angle) * width / 2, math.sin(angle) * height / 2, 0)
	end
	pour(self, { { points = points, out = cf.LookVector, color = color } }, 0)
	simple(self, "Block", V(width, height, 0.02), cf, color)
end

----------------------------------------------------------------------------------------------------

export type Moule = { [string]: any }

-- Moule vide : une couche par matière, créée au premier volume. grain : voir en tête
function Moule.new(grain: number?): Moule
	return setmetatable({}, {
		__index = function(self: any, matiere: string): any
			if not table.find(Moule.MATIERES, matiere) then
				error("matière inconnue : " .. tostring(matiere))
			end
			local couche = setmetatable({ matiere = matiere, faces = {}, simples = {}, centre = Vector3.zero, poids = 0, grain = grain or 0 }, Couche)
			rawset(self, matiere, couche)
			return couche
		end,
	}) :: any
end

-- Range des matières dans « lisse » : une forme et une pièce de moins par matière, là où leur grain ne se verrait pas.
-- À appeler avant d'y ajouter quoi que ce soit.
function Moule.confondre(m: any, matieres: { string })
	for _, matiere in matieres do
		rawset(m, matiere, m.lisse)
	end
end

-- Couches remplies, dans un ordre fixe, chacune ramenée autour de son centre (gardé dans centre)
function Moule.couches(m: Moule): { Couche }
	local list = {}
	for _, matiere in Moule.MATIERES do
		local couche = rawget(m :: any, matiere)
		if couche and couche.matiere == matiere and #couche.faces > 0 then
			local low, high = V(math.huge, math.huge, math.huge), V(-math.huge, -math.huge, -math.huge)
			for f, face in couche.faces do
				if f % 200 == 0 then
					Moule.souffler()
				end
				couche.poids += #face.points - 2
				for _, point in face.points do
					low, high = low:Min(point), high:Max(point)
				end
			end
			local centre = (low + high) / 2
			couche.centre = centre
			for f, face in couche.faces do
				if f % 200 == 0 then
					Moule.souffler()
				end
				for i, point in face.points do
					face.points[i] = point - centre
				end
			end
			table.insert(list, couche)
		end
	end
	return list
end

return Moule
