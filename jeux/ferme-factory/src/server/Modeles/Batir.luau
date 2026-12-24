-- Batir : morceaux de bâtiment à ajouter à un moule (voir shared/Moule) : soubassements, murs, pans de bois, toits, fenêtres,
-- portes, cheminées, lanternes, auvents. Un mur ou une ouverture se donne par cf : au pied du mur, au milieu, face vers -Z.
-- Couches : m.mur (enduit) et m.toit (couverture, volets, porte) peuvent être moulées en blanc et teintées à la pose.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Moule = require(ReplicatedStorage.Shared.Moule)
local Palette = require(ReplicatedStorage.Shared.Palette)

local Batir = {}

local C = Palette.couleurs
local V, CF = Vector3.new, CFrame.new
local clair, sombre = Palette.clair, Palette.sombre

-- Pierres d'un soubassement ou d'une margelle : quatre teintes voisines
local PIERRES = { C.pierre, clair(C.pierre, 0.14), sombre(C.pierre, 0.09), C.pierre:Lerp(C.creme, 0.35) }
local FLEURS = { C.rose, C.jaune, C.creme, C.violet, C.rouge }
-- Nuances des tuiles, à multiplier par la couleur du toit
local TUILES = { 1, 0.93, 1.06, 0.87, 0.98 }

Batir.BLANC = Color3.new(1, 1, 1) -- pour ce qui sera teinté

local function choix<T>(list: { T }, i: number): T
	return list[i % #list + 1]
end

-- Même couleur, plus ou moins lumineuse
local function nuance(color: Color3, by: number): Color3
	return Color3.new(math.min(1, color.R * by), math.min(1, color.G * by), math.min(1, color.B * by))
end
Batir.nuance = nuance

-- Les quatre faces d'un bâtiment posé sur cf : { repère au pied de la face, sa largeur }. Ordre : devant, droite, derrière, gauche
function Batir.faces(width: number, depth: number, cf: CFrame): { { any } }
	return {
		{ cf * CF(0, 0, -depth / 2), width },
		{ cf * CF(width / 2, 0, 0) * CFrame.Angles(0, -math.pi / 2, 0), depth },
		{ cf * CF(0, 0, depth / 2) * CFrame.Angles(0, math.pi, 0), width },
		{ cf * CF(-width / 2, 0, 0) * CFrame.Angles(0, math.pi / 2, 0), depth },
	}
end

----------------------------------------------------------------------------------------------------
-- Murs

-- Soubassement en grosses pierres : pierres d'angle entières, les autres vues de face. Il dépasse du mur de o.saillie
function Batir.soubassement(m: any, width: number, depth: number, height: number, cf: CFrame, o: any?)
	local options = o or {}
	local out = options.saillie or 0.2
	local w, d = width + out * 2, depth + out * 2
	m.pierre:pave(V(w - 0.3, height, d - 0.3), cf * CF(0, height / 2, 0), sombre(C.pierre, 0.25), { uni = true })
	for f, face in Batir.faces(w, d, cf) do
		local base, long = face[1] :: CFrame, face[2] :: number
		local n = math.max(1, math.round((long - 1.6) / (options.pas or 2)))
		local from = -long / 2 + 0.8
		for i = 0, n - 1 do
			-- Joints un peu décalés d'une pierre à l'autre
			local a = from + (long - 1.6) * (i + (if i > 0 then ((i * 7 + f * 3) % 5 - 2) * 0.05 else 0)) / n
			local b = from + (long - 1.6) * (i + 1 + (if i < n - 1 then (((i + 1) * 7 + f * 3) % 5 - 2) * 0.05 else 0)) / n
			local tall = height - ((i * 5 + f) % 3) * 0.04
			m.pierre:carreau(V(b - a - 0.05, tall, 0.4), base * CF((a + b) / 2, tall / 2, 0.2 - ((i * 3 + f) % 3) * 0.04), choix(PIERRES, i * 3 + f), { arete = 0.12, force = 0.7 })
		end
		-- Pierre d'angle, à droite de chaque face
		m.pierre:pave(V(1, height + 0.06, 1), base * CF(long / 2 - 0.45, height / 2, 0.45), choix(PIERRES, f), { arete = 0.13, axe = 2, force = 0.7 })
	end
	-- Dessus du soubassement
	m.pierre:face({ cf * V(-w / 2 + 0.1, height, -d / 2 + 0.1), cf * V(w / 2 - 0.1, height, -d / 2 + 0.1), cf * V(w / 2 - 0.1, height, d / 2 - 0.1), cf * V(-w / 2 + 0.1, height, d / 2 - 0.1) }, cf.UpVector, clair(C.pierre, 0.1))
end

-- Mur en planches debout. haut(x) : hauteur du mur à x du milieu, pour suivre un toit (sinon height) ; o.fond : pour une
-- cloison qu'on voit des deux côtés, bouche les joints
function Batir.planches(couche: any, width: number, height: number, cf: CFrame, color: Color3, o: any?)
	local options = o or {}
	local n = math.max(2, math.round(width / (options.large or 1.25)))
	local wide = width / n
	local dark = options.sombre or sombre(color, 0.13)
	local top: ((number) -> number)? = options.haut
	if options.fond then
		couche:pave(V(width - 0.1, height - 0.1, 0.12), cf * CF(0, height / 2 + (options.y or 0), 0.24), dark, { uni = true })
	end
	for i = 0, n - 1 do
		local x0, x1 = -width / 2 + i * wide, -width / 2 + (i + 1) * wide
		local tint = color:Lerp(dark, (i * 5 % 4) / 3)
		local bump = (i * 7 % 3) * 0.05
		if top then
			local a, b = top(x0 + 0.03), top(x1 - 0.03)
			if math.max(a, b) > 0.05 then
				local points = { Vector2.new(x0 + 0.03, 0), Vector2.new(x1 - 0.03, 0), Vector2.new(x1 - 0.03, math.max(b, 0.01)), Vector2.new(x0 + 0.03, math.max(a, 0.01)) }
				-- Faîtage au milieu de la planche : un point de plus
				local middle = top((x0 + x1) / 2)
				if middle > math.max(a, b) + 0.02 then
					table.insert(points, 4, Vector2.new((x0 + x1) / 2, middle))
				end
				couche:contour(points, 0.3, cf * CF(0, options.y or 0, 0.12 - bump), tint, { force = options.force or 0.4 })
			end
		else
			couche:carreau(V(wide - 0.05, height, 0.3), cf * CF((x0 + x1) / 2, height / 2 + (options.y or 0), 0.12 - bump), tint, { arete = 0.06, force = options.force or 0.6 })
		end
	end
end

-- Mur en planches couchées qui se recouvrent, comme un bardage. o.y : hauteur du bas
function Batir.bardage(couche: any, width: number, height: number, cf: CFrame, color: Color3, o: any?)
	local options = o or {}
	local n = math.max(2, math.round(height / (options.large or 0.95)))
	local tall = height / n
	local dark = options.sombre or sombre(color, 0.12)
	for i = 0, n - 1 do
		local y = (options.y or 0) + (i + 0.5) * tall
		-- Un raccord par rangée, jamais deux fois au même endroit
		local cut = ((i * 5 + (options.graine or 0)) % 7 / 7 - 0.5) * width * 0.7
		for k = 0, 1 do
			local a, b = if k == 0 then -width / 2 else cut + 0.02, if k == 0 then cut - 0.02 else width / 2
			couche:carreau(V(b - a, tall + 0.06, 0.24), cf * CF((a + b) / 2, y, 0.06) * CFrame.Angles(math.rad(4.5), 0, 0), color:Lerp(dark, ((i * 3 + k * 2) % 4) / 3), { arete = 0.06, force = 0.35 })
		end
	end
end

-- Intérieur sombre d'un bâtiment en planches : on ne voit pas le jour entre deux planches. y0, y1 : bas et haut des murs ;
-- profil : celui du toit, comme pour Batir.comble
function Batir.noyau(m: any, width: number, depth: number, y0: number, y1: number, profil: { { number } }, cf: CFrame, color: Color3)
	local w, d = width - 0.3, depth - 0.3
	m.lisse:pave(V(w, y1 - y0 - 0.1, d), cf * CF(0, (y0 + y1 - 0.1) / 2, 0), color, { uni = true })
	Batir.tympans(m, width, depth, y1, profil, cf, color)
end

-- Doublure sombre des deux pignons seulement, quand on voit l'intérieur du bâtiment. top : haut des murs
function Batir.tympans(m: any, width: number, depth: number, top: number, profil: { { number } }, cf: CFrame, color: Color3)
	local w, d = width - 0.3, depth - 0.3
	local under = Batir.sousToit(profil)
	local gable = { Vector2.new(-d / 2 + 0.4, 0), Vector2.new(d / 2 - 0.4, 0) }
	for i = #profil - 1, 1, -1 do
		table.insert(gable, Vector2.new(profil[i][1], under(profil[i][1]) - under(depth / 2) - 0.3))
	end
	for i = 2, #profil - 1 do
		table.insert(gable, Vector2.new(-profil[i][1], under(profil[i][1]) - under(depth / 2) - 0.3))
	end
	for _, s in { -1, 1 } do
		m.lisse:contour(gable, 0.1, cf * CF(s * (w / 2 - 0.05), top - 0.1, 0) * CFrame.Angles(0, math.pi / 2, 0), color, { uni = true })
	end
end

-- Quelques briques ou pierres apparentes, éparpillées sur un mur : { x, y } depuis le pied du mur
function Batir.briques(couche: any, spots: { { number } }, cf: CFrame, color: Color3, size: Vector2?)
	local brick = size or Vector2.new(0.95, 0.42)
	for i, spot in spots do
		couche:carreau(V(brick.X, brick.Y, 0.14), cf * CF(spot[1], spot[2], -0.02), nuance(color, 0.9 + (i * 7 % 5) * 0.06), { arete = 0.06, uni = true })
	end
end

-- Poutre d'un point à un autre sur le plan du mur, { x, y } : ses quatre longues arêtes sont cassées
function Batir.poutre(m: any, from: { number }, to: { number }, thick: number, cf: CFrame, color: Color3, depth: number?)
	local a, b = Vector2.new(from[1], from[2]), Vector2.new(to[1], to[2])
	local along = b - a
	local middle = (a + b) / 2
	m.bois:pave(V(along.Magnitude, thick, depth or 0.34), cf * CF(middle.X, middle.Y, -0.02) * CFrame.Angles(0, 0, math.atan2(along.Y, along.X)), color, { axe = 1, arete = 0.07, uni = true })
end

-- Poteaux d'angle d'un bâtiment, du sol à height
function Batir.angles(m: any, width: number, depth: number, height: number, cf: CFrame, color: Color3, thick: number?, y: number?)
	local t = thick or 0.7
	for _, x in { -width / 2, width / 2 } do
		for _, z in { -depth / 2, depth / 2 } do
			m.bois:pave(V(t, height, t), cf * CF(x, height / 2 + (y or 0), z), color, { axe = 2, arete = 0.1, force = 0.5 })
		end
	end
end

----------------------------------------------------------------------------------------------------
-- Toits

-- Un pan de toit, en rangées de tuiles qui se recouvrent. pane : repère au milieu du pan, X le long du faîte, -Z vers le bas,
-- Y vers le ciel. length : du faîte à l'égout. bounds(z) : les deux bouts du pan à cette hauteur (nombre : demi-largeur).
-- o.rangs, o.large : taille des tuiles ; o.epais : épaisseur ; o.irregulier : bords bas inégaux (chaume)
function Batir.pan(couche: any, pane: CFrame, length: number, bounds: number | (number) -> (number, number), color: Color3, o: any?)
	local options = o or {}
	local rows = options.rangs or math.max(2, math.round(length / 1.45))
	local wide = options.large or 1.5
	local thick = options.epais or 0.22
	local seed = options.graine or 0
	local function span(z: number): (number, number)
		if type(bounds) == "number" then
			return -bounds, bounds
		end
		return (bounds :: (number) -> (number, number))(z)
	end
	local up = pane.UpVector
	for r = 0, rows - 1 do
		local low, high = -length / 2 + r * length / rows, -length / 2 + (r + 1) * length / rows + 0.12
		local a0, b0 = span(low)
		local a1, b1 = span(math.min(high, length / 2))
		local from, to = math.min(a0, a1), math.max(b0, b1)
		local n = math.max(1, math.round((to - from) / wide))
		local step = (to - from) / n
		local shift = if r % 2 == 1 then 0.5 else 0
		for c = 0, if r % 2 == 1 then n else n - 1 do
			local x0, x1 = from + math.max(0, c - shift) * step, from + math.min(n, c + 1 - shift) * step
			local l0, l1 = math.clamp(x0, a0, b0), math.clamp(x1, a0, b0)
			local h0, h1 = math.clamp(x0, a1, b1), math.clamp(x1, a1, b1)
			if l1 - l0 < 0.05 and h1 - h0 < 0.05 then
				continue
			end
			local seedling = c * 7 + r * 5 + seed + (c * r) % 3
			local drop = if options.irregulier then ((seedling * 3) % 4) * options.irregulier / 3 else 0
			local lift = thick + ((seedling * 5) % 3) * 0.02
			local tint = nuance(color, TUILES[seedling % #TUILES + 1])
			local gap = 0.025
			local p = { pane * V(l0 + gap, lift, low - drop), pane * V(l1 - gap, lift, low - drop), pane * V(h1 - gap, 0.05, high), pane * V(h0 + gap, 0.05, high) }
			couche:face(p, up, tint)
			-- Tranche du bas, un peu plus sombre
			couche:face({ p[1], p[2], pane * V(l1 - gap, lift - thick, low - drop + 0.04), pane * V(l0 + gap, lift - thick, low - drop + 0.04) }, pane.LookVector, nuance(tint, 0.78))
		end
	end
	-- Volige : le dessous du toit, et ce qu'on voit entre deux tuiles ; juste sous elles, elle cache le haut des murs
	local a0, b0 = span(-length / 2)
	local a1, b1 = span(length / 2)
	for _, layer in { { -0.06, -1 }, { 0.03, 1 } } do
		local y = layer[1]
		couche:face({ pane * V(a0, y, -length / 2), pane * V(b0, y, -length / 2), pane * V(b1, y, length / 2), pane * V(a1, y, length / 2) }, up * layer[2], nuance(color, 0.5))
	end
end

-- Pan de chaume, dans le même repère que Batir.pan : quatre épaisseurs de paille, au bord en écailles, sans joint
function Batir.chaume(couche: any, pane: CFrame, length: number, half: number, color: Color3, o: any?)
	local options = o or {}
	local rows = options.rangs or 4
	local thick = options.epais or 0.6
	local n = math.round(half * 2 / 1.15)
	local step = half * 2 / n
	local up, down = pane.UpVector, pane.LookVector
	local pitch = length / rows
	for r = 0, rows - 1 do
		local low, high = -length / 2 + r * pitch, -length / 2 + (r + 1) * pitch + 0.1
		for c = 0, n - 1 do
			local x0, x1 = -half + c * step, -half + (c + 1) * step
			local middle = (x0 + x1) / 2
			local seed = c * 5 + r * 3
			local tint = nuance(color, ({ 1, 0.95, 1.05, 0.98 })[seed % 4 + 1])
			local tip = 0.2 + (seed % 3) * 0.07
			local a, b, d = pane * V(x0, thick, low), pane * V(middle, thick + 0.05, low - tip), pane * V(x1, thick, low)
			couche:face({ a, b, d, pane * V(x1, 0.1, high), pane * V(x0, 0.1, high) }, up, tint)
			-- Tranche du bord, dans l'ombre
			local foot = pane * V(middle, 0.02, low + 0.04)
			couche:face({ a, b, foot, pane * V(x0, 0.02, low + 0.14) }, down, nuance(tint, 0.72))
			couche:face({ b, d, pane * V(x1, 0.02, low + 0.14), foot }, down, nuance(tint, 0.76))
			-- Un brin plus sombre
			local x = x0 + step * (0.25 + (seed % 3) * 0.25)
			local from, to = low + pitch * 0.12, low + pitch * (0.62 + (seed % 2) * 0.25)
			local function on(z: number): number
				return thick + 0.03 + (0.1 - thick) * (z - low) / (high - low)
			end
			couche:face({ pane * V(x - 0.04, on(from), from), pane * V(x + 0.04, on(from), from), pane * V(x + 0.04, on(to), to), pane * V(x - 0.04, on(to), to) }, up, nuance(tint, 0.82))
		end
	end
	couche:face({ pane * V(-half, -0.06, -length / 2), pane * V(half, -0.06, -length / 2), pane * V(half, -0.06, length / 2), pane * V(-half, -0.06, length / 2) }, -up, nuance(color, 0.5))
end

-- Repère du pan de toit qui descend de a à b, points { z, y } de la coupe (b plus bas et plus loin du faîte), et sa longueur.
-- side : 1 pour le pan qui descend vers -Z, -1 pour l'autre
local function slope(cf: CFrame, a: { number }, b: { number }, side: number): (CFrame, number)
	local drop, run = a[2] - b[2], b[1] - a[1]
	local turned = if side > 0 then cf else cf * CFrame.Angles(0, math.pi, 0)
	return turned * CF(0, (a[2] + b[2]) / 2, -(a[1] + b[1]) / 2) * CFrame.Angles(-math.atan2(drop, run), 0, 0), math.sqrt(drop * drop + run * run)
end

-- Toit à deux côtés, faîte le long de X, posé sur cf (au centre, à la hauteur de l'égout). profil : coupe d'un côté, du faîte
-- à l'égout, points { distance au faîte, hauteur }. Un seul segment : toit simple ; deux : toit de grange.
-- o.rives : couleur des planches de rive (false : aucune) ; o.faite : couleur du faîtage ; o.couche : à la place de m.toit ;
-- o.noue : { demi-largeur, hauteur } de l'échancrure en triangle laissée au milieu du pan avant, là où un autre toit le
-- traverse (hauteur : part de la longueur du pan où ses deux bords se rejoignent) ; et les options de Batir.pan
function Batir.toit(m: any, width: number, profil: { { number } }, cf: CFrame, color: Color3, o: any?)
	local options = o or {}
	local couche = options.couche or m.toit
	local rake = options.rives
	if rake == nil then
		rake = C.creme
	end
	for _, side in { 1, -1 } do
		for i = 1, #profil - 1 do
			local pane, length = slope(cf, profil[i], profil[i + 1], side)
			local settings = table.clone(options)
			settings.graine = (options.graine or 0) + i * 3 + side
			local noue: { number }? = if side == 1 then options.noue else nil
			if options.chaume then
				Batir.chaume(couche, pane, length + (if i < #profil - 1 then 0.1 else 0), width / 2, color, settings)
			elseif noue then
				for _, s in { -1, 1 } do
					Batir.pan(couche, pane, length, function(z: number): (number, number)
						local gap = math.max(0, noue[1] * (1 - math.clamp(z / length + 0.5, 0, 1) / noue[2]))
						return if s < 0 then -width / 2 else gap, if s < 0 then -gap else width / 2
					end, color, settings)
				end
			else
				Batir.pan(couche, pane, length + (if i < #profil - 1 then 0.1 else 0), width / 2, color, settings)
			end
			if rake then
				for _, s in { -1, 1 } do
					m.bois:pave(V(0.32, options.rive or 0.62, length + 0.25), pane * CF(s * (width / 2 + 0.1), 0.06, 0), rake, { uni = true })
				end
			end
		end
	end
	local top = profil[1][2]
	if options.chaume then
		-- Gros boudin de paille, lié par des baguettes croisées
		couche:pave(V(width + 0.5, 1, 2.3), cf * CF(0, top + 0.42, 0), nuance(options.faite or color, 0.9), { axe = 1, arete = 0.42, uni = true })
		local ties = math.round(width / 1.9)
		for i = 0, ties - 1 do
			local x = (i + 0.5 - ties / 2) * width / ties
			for _, s in { -1, 1 } do
				m.bois:tube({ cf * V(x - 0.45 * s, top + 0.5, -1.18), cf * V(x - 0.25 * s, top + 0.96, -0.6), cf * V(x + 0.25 * s, top + 0.96, 0.6), cf * V(x + 0.45 * s, top + 0.5, 1.18) }, 0.13, C.boisSombre, { pans = 3, uni = true })
			end
		end
		return
	end
	-- Faîtage en tuiles rondes
	local n = math.max(2, math.round((width + 0.4) / 1.9))
	for i = 0, n - 1 do
		local piece = (width + 0.5) / n
		couche:pave(V(piece - 0.04, 0.42, 0.95), cf * CF(-(width + 0.5) / 2 + (i + 0.5) * piece, top + 0.2 + (i % 2) * 0.03, 0), nuance(options.faite or color, 0.82 + (i % 2) * 0.08), { axe = 1, arete = 0.16, uni = true, bouts = i == 0 or i == n - 1 })
	end
end

-- Hauteur du dessous du toit à x du milieu, pour monter un pignon : même profil, x compté depuis le faîte
function Batir.sousToit(profil: { { number } }, base: number?): (number) -> number
	return function(x: number): number
		local d = math.abs(x)
		for i = 1, #profil - 1 do
			local a, b = profil[i], profil[i + 1]
			if d <= b[1] then
				return a[2] + (b[2] - a[2]) * (d - a[1]) / (b[1] - a[1]) + (base or 0)
			end
		end
		return base or 0
	end
end

-- Comble complet : le toit et ses deux pignons, sur des murs hauts de top. width, depth : des murs, faîte le long de X.
-- profil : coupe d'un côté, débord compris ; le toit passe par le haut du mur. o.debord : dépassement des pignons ;
-- o.pignon : { couche, couleur } des pignons, en planches ; et les options de Batir.toit. Renvoie la hauteur du faîte
function Batir.comble(m: any, width: number, depth: number, top: number, profil: { { number } }, cf: CFrame, color: Color3, o: any?): number
	local options = o or {}
	local under = Batir.sousToit(profil)
	local base = top - under(depth / 2)
	Batir.toit(m, width + (options.debord or 0.8) * 2, profil, cf * CF(0, base, 0), color, options)
	local gable = options.pignon or { m.bois, C.boisClair }
	for _, i in { 2, 4 } do
		local face = Batir.faces(width, depth, cf)[i]
		Batir.planches(gable[1], depth, 0, face[1], gable[2], { haut = function(x: number): number
			return under(x) - under(depth / 2) + 0.02
		end, y = top, large = options.planche, force = 0.15 })
	end
	return base + profil[1][2]
end

-- Lucarne : petite maison sur un toit. cf : au pied de sa façade ; depth : jusqu'où elle rentre dans le toit
function Batir.lucarne(m: any, cf: CFrame, width: number, height: number, depth: number, wall: Color3, roof: Color3, o: any?)
	m.mur:pave(V(width, height, depth), cf * CF(0, height / 2, depth / 2), wall, { force = 0.3 })
	local turned = cf * CF(0, 0, depth / 2) * CFrame.Angles(0, math.pi / 2, 0)
	Batir.comble(m, depth, width, height, { { 0, width * 0.52 }, { width / 2 + 0.45, 0 } }, turned, roof, { debord = 0.45, rangs = 2, large = 1.2, rive = 0.4, pignon = { m.mur, wall } })
	for _, s in { -1, 1 } do
		m.bois:pave(V(0.3, height, 0.3), cf * CF(s * (width / 2 - 0.05), height / 2, 0.02), (o and o.poteaux) or C.creme, { uni = true })
	end
	Batir.fenetre(m, cf * CF(0, height * 0.52, 0), width * 0.5, height * 0.6, { appui = false })
end

-- Toit à quatre pans : faîte de ridge studs le long de X. height : hauteur ; width, depth : à l'égout
function Batir.croupe(m: any, width: number, depth: number, height: number, ridge: number, cf: CFrame, color: Color3, o: any?)
	local options = o or {}
	for _, side in { 1, -1 } do
		local pane, length = slope(cf, { 0, height }, { depth / 2, 0 }, side)
		Batir.pan(m.toit, pane, length, function(z: number): (number, number)
			local t = math.clamp(z / length + 0.5, 0, 1)
			local half = width / 2 + (ridge / 2 - width / 2) * t
			return -half, half
		end, color, options)
		-- Croupe du bout
		local tail = cf * CFrame.Angles(0, side * math.pi / 2, 0) * CF(0, 0, -ridge / 2)
		local hip, along = slope(tail, { 0, height }, { (width - ridge) / 2, 0 }, 1)
		Batir.pan(m.toit, hip, along, function(z: number): (number, number)
			local half = depth / 2 * (1 - math.clamp(z / along + 0.5, 0, 1))
			return -half, half
		end, color, options)
	end
	-- Arêtiers et faîtage
	local function cap(from: Vector3, to: Vector3)
		m.toit:tube({ cf * from, cf * to }, 0.55, nuance(color, 0.82), { pans = 5, uni = true })
	end
	for _, x in { -1, 1 } do
		for _, z in { -1, 1 } do
			cap(V(x * width / 2, 0.12, z * depth / 2), V(x * ridge / 2, height + 0.12, 0))
		end
	end
	if ridge > 0.2 then
		cap(V(-ridge / 2 - 0.2, height + 0.14, 0), V(ridge / 2 + 0.2, height + 0.14, 0))
	end
end

-- Toit pointu à pans d'une tourelle, posé sur cf. radius : à l'égout
function Batir.fleche(m: any, radius: number, height: number, sides: number, cf: CFrame, color: Color3)
	local rows = math.max(3, math.round(height / 1.3))
	local profil = {}
	for r = 0, rows - 1 do
		local t = r / rows
		local low = radius * (1 - t) ^ 1.12
		table.insert(profil, { low + 0.12, t * height, nuance(color, choix(TUILES, r)) })
		table.insert(profil, { radius * (1 - (r + 1) / rows) ^ 1.12, (r + 1) / rows * height - 0.05, nuance(color, 0.75) })
	end
	m.toit:tour(profil, cf, color, { pans = sides, uni = true, ouvert = true })
	-- Dessous, tourné vers le sol : on le voit d'en bas
	m.toit:tour({ { 0, 0.02 }, { radius + 0.12, 0 } }, cf, nuance(color, 0.5), { pans = sides, uni = true, ouvert = true })
	m.metal:tour({ { 0.16, height - 0.15 }, { 0.12, height + 0.5 }, { 0.26, height + 0.7 }, { 0.26, height + 0.9 }, { 0.08, height + 1.1 }, { 0, height + 1.9 } }, cf, C.jaune, { pans = 6, uni = true })
end

----------------------------------------------------------------------------------------------------
-- Ouvertures

-- Bac de fleurs. cf : au centre de son arrière, contre le mur. seed : couleurs
function Batir.jardiniere(m: any, cf: CFrame, width: number, seed: number, wood: Color3?)
	m.bois:carreau(V(width, 0.5, 0.6), cf * CF(0, 0, -0.3), wood or C.bois, { arete = 0.07, cotes = true, uni = true })
	m.terre:face({ cf * V(-width / 2 + 0.06, 0.21, -0.55), cf * V(width / 2 - 0.06, 0.21, -0.55), cf * V(width / 2 - 0.06, 0.21, 0), cf * V(-width / 2 + 0.06, 0.21, 0) }, cf.UpVector, C.terre)
	local n = math.max(2, math.round(width / 0.62))
	for i = 0, 1 do
		m.lisse:losange(V(width * 0.62, 0.62, 0.62), cf * CF((i - 0.5) * width * 0.46, 0.34, -0.3), nuance(C.feuille, 0.88 + i * 0.1), { uni = true })
	end
	for i = 0, n - 1 do
		local x = -width / 2 + (i + 0.5) * width / n
		m.lisse:losange(V(0.46, 0.36, 0.42), cf * CF(x, 0.56 + (i % 2) * 0.1, -0.42 - (i % 2) * 0.1) * CFrame.Angles(0, i, 0.3), choix(FLEURS, i * 2 + seed), { uni = true })
	end
end

-- Fenêtre à croisillons. cf : au centre de la vitre, sur le mur, face vers -Z.
-- o.cadre : couleur ; o.carreaux : { colonnes, rangées } ; o.cintre : haut arrondi ; o.volets, o.fleurs (graine) ; o.appui
function Batir.fenetre(m: any, cf: CFrame, width: number, height: number, o: any?)
	local options = o or {}
	local frame = options.cadre or C.creme
	local half, tall = width / 2, height / 2
	local z = -0.17 -- la vitre passe devant les planches les plus saillantes d'un mur
	if options.cintre then
		-- Haut en demi-cercle à cinq pans, de rayon la moitié de la largeur
		local points = { Vector2.new(-half, -tall), Vector2.new(half, -tall) }
		for _, p in Moule.arc(0, tall - half, half, 0, 180, 6) do
			table.insert(points, p)
		end
		local pane = {}
		for i, p in points do
			pane[i] = cf * V(p.X, p.Y, z)
		end
		m.verre:face(pane, cf.LookVector, C.vitre)
		local outer = Moule.arc(0, tall - half, half + 0.12, 0, 180, 6)
		for i = 1, #outer - 1 do
			local a, b = outer[i], outer[i + 1]
			Batir.poutre(m, { a.X, a.Y }, { b.X, b.Y }, 0.3, cf * CF(0, 0, z), frame, 0.36)
		end
	else
		m.verre:face({ cf * V(-half, -tall, z), cf * V(half, -tall, z), cf * V(half, tall, z), cf * V(-half, tall, z) }, cf.LookVector, C.vitre)
		m.bois:carreau(V(width + 0.55, 0.3, 0.36), cf * CF(0, tall + 0.12, z), frame, { arete = 0.07, uni = true })
	end
	local straight = if options.cintre then height - half else height
	for _, s in { -1, 1 } do
		m.bois:carreau(V(0.28, straight + 0.1, 0.34), cf * CF(s * (half + 0.12), -tall + straight / 2, z), frame, { arete = 0.06, uni = true })
	end
	-- Petits bois : de simples bandes, juste devant la vitre
	local grid = options.carreaux or { 2, 2 }
	local function strip(x0: number, x1: number, y0: number, y1: number)
		m.bois:face({ cf * V(x0, y0, z - 0.06), cf * V(x1, y0, z - 0.06), cf * V(x1, y1, z - 0.06), cf * V(x0, y1, z - 0.06) }, cf.LookVector, frame)
	end
	for i = 1, grid[1] - 1 do
		local x = -half + i * width / grid[1]
		strip(x - 0.07, x + 0.07, -tall, if options.cintre then tall - 0.05 else tall)
	end
	for j = 1, grid[2] - 1 do
		local y = -tall + j * straight / grid[2]
		strip(-half, half, y - 0.07, y + 0.07)
	end
	if options.appui ~= false then
		m.bois:carreau(V(width + 0.8, 0.26, 0.62), cf * CF(0, -tall - 0.12, z - 0.12), frame, { arete = 0.08, cotes = true, uni = true })
	end
	if options.volets then
		local color = if type(options.volets) == "boolean" then Batir.BLANC else options.volets
		local wide = width * 0.42
		for _, s in { -1, 1 } do
			local at = cf * CF(s * (half + 0.3 + wide / 2), 0, -0.1)
			m.toit:carreau(V(wide, height + 0.2, 0.2), at, nuance(color, 0.95), { arete = 0.05, force = 0.25 })
			for _, y in { -tall * 0.62, tall * 0.62 } do
				local bar = {}
				for i, p in { { -1, -1 }, { 1, -1 }, { 1, 1 }, { -1, 1 } } do
					bar[i] = at * V(p[1] * (wide / 2 - 0.07), y + p[2] * 0.1, -0.12)
				end
				m.toit:face(bar, cf.LookVector, nuance(color, 0.72))
			end
		end
	end
	if options.fleurs then
		Batir.jardiniere(m, cf * CF(0, -tall - 0.5, -0.12), width + 0.4, options.fleurs, options.bac)
	end
end

-- Porte en planches et son encadrement, en avant du soubassement. cf : au pied du seuil, sur le mur. o.cintre ; o.couleur (m.toit) ou bois ;
-- o.vitre : petite fenêtre ; o.marche : marche de pierre devant ; o.double : deux battants
function Batir.porte(m: any, foot: CFrame, width: number, height: number, o: any?)
	local options = o or {}
	local cf = foot * CF(0, 0, -(options.saillie or 0.24))
	local frame = options.cadre or C.creme
	local half = width / 2
	local couche = if options.bois then m.bois else m.toit
	local color = options.bois or options.couleur or Batir.BLANC
	local n = math.max(3, math.round(width / 0.8))
	local straight = if options.cintre then height - half * 0.55 else height
	local function top(x: number): number
		if not options.cintre then
			return height
		end
		local t = math.clamp(math.abs(x) / half, 0, 1)
		return straight + half * 0.55 * math.sqrt(math.max(0, 1 - t * t))
	end
	Batir.planches(couche, width, height, cf * CF(0, 0, -0.14), color, { large = width / n, haut = if options.cintre then top else nil, sombre = nuance(color, 0.84), force = 0.35 })
	-- Encadrement
	for _, s in { -1, 1 } do
		m.bois:pave(V(0.42, straight, 0.46), cf * CF(s * (half + 0.18), straight / 2, -0.12), frame, { axe = 2, arete = 0.08, uni = true })
	end
	if options.cintre then
		local arc = {}
		for i = 0, 6 do
			local x = -half - 0.18 + i * (width + 0.36) / 6
			arc[i + 1] = { x, top(x / (half + 0.18) * half) + 0.14 }
		end
		for i = 1, 6 do
			Batir.poutre(m, arc[i], arc[i + 1], 0.42, cf * CF(0, 0, -0.12), frame, 0.46)
		end
	else
		m.bois:pave(V(width + 1.1, 0.44, 0.52), cf * CF(0, height + 0.2, -0.13), frame, { axe = 1, arete = 0.09, uni = true })
	end
	-- Pentures et poignée
	local leaves = if options.double then 2 else 1
	for leaf = 1, leaves do
		local s = if options.double then (if leaf == 1 then -1 else 1) else 1
		for _, y in { height * 0.24, height * 0.7 } do
			local long = (if options.double then half else width) * 0.72
			m.metal:carreau(V(long, 0.22, 0.12), cf * CF(s * (half - long / 2), y, -0.36), C.fer, { arete = 0.04, uni = true })
		end
		m.metal:losange(V(0.3, 0.3, 0.3), cf * CF(if options.double then s * 0.3 else -half + 0.42, height * 0.46, -0.37), C.jaune, { uni = true })
	end
	if options.double then
		m.bois:carreau(V(0.14, straight, 0.12), cf * CF(0, straight / 2, -0.36), frame, { arete = 0.03, uni = true })
	end
	if options.vitre then
		local at = cf * CF(0, height * 0.72, -0.34)
		m.lumiere:face({ at * V(-0.42, -0.42, 0), at * V(0.42, -0.42, 0), at * V(0.42, 0.42, 0), at * V(-0.42, 0.42, 0) }, cf.LookVector, C.lampe)
		m.bois:carreau(V(1.04, 0.16, 0.1), at * CF(0, 0.46, 0), frame, { arete = 0.03, uni = true })
		m.bois:carreau(V(1.04, 0.16, 0.1), at * CF(0, -0.46, 0), frame, { arete = 0.03, uni = true })
		for _, x in { -0.46, 0, 0.46 } do
			m.bois:carreau(V(0.14, 0.9, 0.1), at * CF(x, 0, 0), frame, { arete = 0.03, uni = true })
		end
	end
	if options.marche then
		m.pierre:pave(V(width + 1.4, 0.36, 1.5), cf * CF(0, 0.18 - (options.seuil or 0), -0.85), clair(C.pierre, 0.12), { arete = 0.1 })
	end
end

----------------------------------------------------------------------------------------------------
-- Accessoires

-- Cheminée en briques : fût, briques apparentes, couronne et mitres. cf : au pied, au centre
function Batir.cheminee(m: any, cf: CFrame, size: Vector3, color: Color3, pots: number?)
	local x, y, z = size.X, size.Y, size.Z
	m.pierre:pave(V(x, y, z), cf * CF(0, y / 2, 0), color, { force = 0.4 })
	for f, face in Batir.faces(x, z, cf) do
		local spots = {}
		for i = 0, math.floor(y / 1.1) do
			local wide = (face[2] :: number) / 2 - 0.34
			table.insert(spots, { (if (i + f) % 2 == 0 then -wide else wide) * 0.9, 0.35 + i * 1.02 })
		end
		Batir.briques(m.pierre, spots, face[1], color, Vector2.new(0.6, 0.34))
	end
	m.pierre:pave(V(x + 0.34, 0.32, z + 0.34), cf * CF(0, y - 0.75, 0), clair(color, 0.2), { arete = 0.08 })
	m.pierre:pave(V(x + 0.6, 0.42, z + 0.6), cf * CF(0, y + 0.1, 0), C.pierre, { arete = 0.1 })
	local n = pots or 1
	for i = 1, n do
		m.lisse:tour({ { 0.34, 0 }, { 0.28, 0.55 }, { 0.38, 0.62 }, { 0.36, 0.8 } }, cf * CF((i - (n + 1) / 2) * 0.85, y + 0.3, 0), sombre(C.brique, 0.1), { pans = 6, force = 0.3 })
	end
end

-- Lanterne accrochée à un mur ou à un poteau. cf : point d'accroche, face vers -Z
function Batir.lanterne(m: any, cf: CFrame, scale: number?)
	local s = scale or 1
	m.metal:carreau(V(0.34, 0.8, 0.12) * s, cf * CF(0, 0, -0.06 * s), C.fer, { uni = true, cotes = true })
	m.metal:tube({ cf * (V(0, 0.2, -0.1) * s), cf * (V(0, 0.62, -0.45) * s), cf * (V(0, 0.5, -0.8) * s) }, 0.13 * s, C.fer, { pans = 4, uni = true })
	local lamp = cf * CF(V(0, 0, -0.8) * s)
	m.metal:tour({ { 0.44 * s, 0.24 * s }, { 0.44 * s, 0.32 * s }, { 0.16 * s, 0.56 * s }, { 0, 0.62 * s } }, lamp, C.fer, { pans = 6, uni = true })
	m.lumiere:tour({ { 0.22 * s, -0.36 * s }, { 0.32 * s, 0.24 * s } }, lamp, C.lampe, { pans = 6, uni = true })
	m.metal:tour({ { 0, -0.52 * s }, { 0.28 * s, -0.42 * s }, { 0.28 * s, -0.34 * s } }, lamp, C.fer, { pans = 6, uni = true })
end

-- Auvent de toile rayée à festons, accroché au mur en cf (au milieu de son bord haut), qui descend vers -Z.
-- drop : de combien il descend ; reach : de combien il avance
function Batir.auvent(m: any, cf: CFrame, width: number, reach: number, drop: number, color: Color3, o: any?)
	local options = o or {}
	local n = options.bandes or math.max(3, math.round(width / 1.7))
	if n % 2 == 0 then
		n += 1
	end
	local wide = width / n
	for i = 0, n - 1 do
		local tint = if i % 2 == 0 then color else C.creme
		local x0, x1 = -width / 2 + i * wide, -width / 2 + (i + 1) * wide
		-- La toile fait un léger ventre
		local ends = { { 0, 0 }, { -reach * 0.55, -drop * 0.62 }, { -reach, -drop } }
		for k = 1, 2 do
			local a, b = ends[k], ends[k + 1]
			local quad = { cf * V(x0, a[2], a[1]), cf * V(x1, a[2], a[1]), cf * V(x1, b[2], b[1]), cf * V(x0, b[2], b[1]) }
			local up = V(0, reach, -drop)
			m.lisse:face(quad, cf:VectorToWorldSpace(up), nuance(tint, if k == 1 then 0.96 else 1))
			local under = {}
			for j, point in quad do
				under[j] = point - cf.UpVector * 0.1
			end
			m.lisse:face(under, -cf:VectorToWorldSpace(up), nuance(tint, 0.72))
		end
		-- Feston arrondi
		local lip = { Vector2.new(x0, 0), Vector2.new(x0, -0.5), Vector2.new(x0 + wide * 0.22, -0.82), Vector2.new(x1 - wide * 0.22, -0.82), Vector2.new(x1, -0.5), Vector2.new(x1, 0) }
		m.lisse:contour(lip, 0.12, cf * CF(0, -drop + 0.02, -reach), nuance(tint, 0.94), { uni = true })
	end
	m.bois:pave(V(width + 0.2, 0.2, 0.2), cf * CF(0, -drop - 0.02, -reach + 0.12), C.boisSombre, { uni = true })
end

-- Poteau d'auvent ou de porche, avec ses deux jambes de force vers les côtés. cf : au sol
function Batir.poteau(m: any, cf: CFrame, height: number, thick: number, color: Color3, o: any?)
	local options = o or {}
	m.bois:pave(V(thick, height, thick), cf * CF(0, height / 2, 0), color, { axe = 2, arete = thick * 0.17, force = 0.6 })
	if options.socle ~= false then
		m.pierre:pave(V(thick + 0.5, 0.5, thick + 0.5), cf * CF(0, 0.25, 0), C.pierre, { arete = 0.1 })
	end
	for _, turn in options.jambes or {} do
		local reach = options.jambe or 1.3
		m.bois:tube({ cf * CFrame.Angles(0, math.rad(turn), 0) * V(0, height - reach - 0.1, 0), cf * CFrame.Angles(0, math.rad(turn), 0) * V(0, height - 0.12, -reach) }, thick * 0.62, color, { pans = 4, uni = true, ouvert = true })
	end
end

-- Garde-corps entre deux points : montants, lisse haute et barreaux
function Batir.gardeCorps(m: any, from: Vector3, to: Vector3, height: number, color: Color3)
	local along = to - from
	local cf = CFrame.lookAt((from + to) / 2, to) * CFrame.Angles(0, math.pi / 2, 0)
	local length = along.Magnitude
	m.bois:pave(V(length, 0.24, 0.34), cf * CF(0, height, 0), color, { axe = 1, arete = 0.07, uni = true })
	m.bois:pave(V(length, 0.18, 0.2), cf * CF(0, 0.3, 0), color, { uni = true })
	local n = math.max(2, math.round(length / 0.75))
	for i = 1, n - 1 do
		m.bois:pave(V(0.18, height - 0.4, 0.14), cf * CF(-length / 2 + i * length / n, height / 2 + 0.1, 0), nuance(color, 0.94 + (i % 2) * 0.08), { uni = true })
	end
end

-- Lierre ou rosier qui grimpe : touffes { x, y, taille } sur le plan d'un mur, de bas en haut, et leurs tiges. cf : au pied
-- du mur. petals : couleur des fleurs ; potted : il sort d'un bac, pas de terre à son pied
function Batir.lierre(m: any, spots: { { number } }, cf: CFrame, petals: Color3?, potted: boolean?)
	if #spots > 1 then
		local x, y = spots[1][1], spots[1][2]
		m.lisse:tube({ cf * V(x - 0.1, 0, -0.36), cf * V(x + 0.1, y * 0.6, -0.34), cf * V(x, y, -0.2) }, 0.2, C.tronc, { pans = 4, uni = true, ouvert = true })
		if not potted then
			m.lisse:boule(V(1.2, 0.36, 0.8), cf * CF(x - 0.1, 0.05, -0.42), C.terre, "caillou", { graine = 2, finesse = 0 })
		end
	end
	for i, spot in spots do
		local size = spot[3]
		m.lisse:boule(V(size, size * 0.9, 0.7), cf * CF(spot[1], spot[2], -0.15), nuance(C.feuille, 0.86 + (i % 3) * 0.08), "feuillage", { graine = i, finesse = 0 })
		if petals then
			for k = 0, 1 do
				m.lisse:losange(V(0.36, 0.36, 0.3), cf * CF(spot[1] + (k - 0.5) * size * 0.5, spot[2] + ((i + k) % 2 - 0.4) * size * 0.4, -0.5), petals, { uni = true })
			end
		end
		if i > 1 then
			-- Sa tige part de la touffe déjà posée la plus proche
			local at = Vector2.new(spot[1], spot[2])
			local from = Vector2.new(spots[1][1], spots[1][2])
			for k = 2, i - 1 do
				local other = Vector2.new(spots[k][1], spots[k][2])
				if (other - at).Magnitude < (from - at).Magnitude then
					from = other
				end
			end
			m.lisse:tube({ cf * V(from.X, from.Y, -0.2), cf * V(at.X, at.Y, -0.2) }, 0.16, C.tronc, { pans = 4, uni = true, ouvert = true })
		end
	end
end

-- Guirlande de fanions entre deux points hauts. sag : de combien elle pend
function Batir.fanions(m: any, from: Vector3, to: Vector3, sag: number, colors: { Color3 }, count: number)
	local points = {}
	for i = 0, count do
		local t = i / count
		points[i + 1] = from:Lerp(to, t) - V(0, sag * 4 * t * (1 - t), 0)
	end
	for i = 1, count do
		local a, b = points[i], points[i + 1]
		m.lisse:tube({ a, b }, 0.07, C.fer, { pans = 3, uni = true, ouvert = true })
		local side = (b - a).Unit:Cross(Vector3.yAxis)
		local p, q = a:Lerp(b, 0.14), a:Lerp(b, 0.86)
		local tip = a:Lerp(b, 0.5) - V(0, (q - p).Magnitude * 0.95, 0)
		local color = choix(colors, i)
		m.lisse:face({ p, q, tip }, side, color)
		m.lisse:face({ p, q, tip }, -side, nuance(color, 0.85))
	end
end

return Batir
