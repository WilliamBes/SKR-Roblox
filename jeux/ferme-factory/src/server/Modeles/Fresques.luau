-- Fresques au dos des grands panneaux du village : la vallée en planches découpées et peintes, à une heure du jour chacune.
-- C'est la face qu'on voit en arrivant des fermes. Une pièce par fresque.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Moule = require(ReplicatedStorage.Shared.Moule)
local Palette = require(ReplicatedStorage.Shared.Palette)
local Bloc = require(script.Parent.Bloc)

local Fresques = {}

local C = Palette.couleurs
local V, CF = Vector3.new, CFrame.new
local clair, sombre = Palette.clair, Palette.sombre
local OR = C.jaune:Lerp(C.orange, 0.22)

type Tour = { Vector2 }
-- Ciel d'en haut et de l'horizon ; air : la lumière qui teinte la vallée, sur part de sa couleur ; feu : fenêtres allumées
type Heure = { haut: Color3, horizon: Color3, air: Color3, part: number, feu: boolean }

local HEURES: { [string]: Heure } = {
	matin = { haut = C.eau, horizon = C.vitre:Lerp(C.creme, 0.65), air = C.creme, part = 0, feu = false },
	soir = { haut = C.violet:Lerp(C.rose, 0.25), horizon = C.orange:Lerp(C.jaune, 0.5), air = C.orange, part = 0.2, feu = true },
	nuit = { haut = C.bleu:Lerp(C.encre, 0.6), horizon = C.bleu:Lerp(C.violet, 0.4), air = C.bleu:Lerp(C.encre, 0.4), part = 0.46, feu = true },
}

local function P(x: number, y: number): Vector2
	return Vector2.new(x, y)
end

-- Le tour, coupé au ras du cadre de demi-taille half
local function cadrer(points: Tour, half: Vector2): Tour
	for _, side in { P(1, 0), P(-1, 0), P(0, 1), P(0, -1) } do
		local limit = math.abs(side.X) * half.X + math.abs(side.Y) * half.Y
		local kept: Tour = {}
		for i, a in points do
			local b = points[i % #points + 1]
			local da, db = a:Dot(side) - limit, b:Dot(side) - limit
			if da <= 0 then
				table.insert(kept, a)
			end
			if da * db < 0 then
				table.insert(kept, a:Lerp(b, da / (da - db)))
			end
		end
		points = kept
	end
	return points
end

-- Les points d'un petit dessin, posé en at et agrandi de size
local function poser(points: { { number } }, at: Vector2, size: number): Tour
	local placed: Tour = {}
	for _, p in points do
		table.insert(placed, at + P(p[1], p[2]) * size)
	end
	return placed
end

----------------------------------------------------------------------------------------------------
-- Petits dessins, le pied en (0, 0)

local GRANGE = { { -1.5, 0 }, { 1.5, 0 }, { 1.5, 1.5 }, { 1.02, 2.2 }, { 0, 2.66 }, { -1.02, 2.2 }, { -1.5, 1.5 } }
local TOITURE = { { -1.82, 1.24 }, { -1.52, 1.24 }, { 1.52, 1.24 }, { 1.82, 1.24 }, { 1.2, 2.4 }, { 0, 2.95 }, { -1.2, 2.4 } }
local SILO = { { -0.46, 0 }, { 0.46, 0 }, { 0.46, 2.3 }, { 0.3, 2.66 }, { 0, 2.8 }, { -0.3, 2.66 }, { -0.46, 2.3 } }
local MOULIN = { { -0.86, 0 }, { 0.86, 0 }, { 0.52, 2.5 }, { -0.52, 2.5 } }
local CHAPEAU = { { -0.74, 2.42 }, { 0.74, 2.42 }, { 0.2, 3.25 }, { -0.2, 3.25 } }
local SAPIN = { { -0.12, 0 }, { 0.12, 0 }, { 0.12, 0.3 }, { 0.62, 0.3 }, { 0.3, 0.95 }, { 0.5, 0.95 }, { 0, 1.9 }, { -0.5, 0.95 }, { -0.3, 0.95 }, { -0.62, 0.3 }, { -0.12, 0.3 } }
local POULE = {
	{ -1.2, 1.4 }, { -1.05, 0.62 }, { -0.7, 0.22 }, { -0.25, 0.04 }, { 0.35, 0.06 }, { 0.8, 0.36 }, { 0.96, 0.78 }, { 0.86, 1.14 }, { 0.96, 1.42 },
	{ 0.76, 1.74 }, { 0.42, 1.74 }, { 0.2, 1.42 }, { -0.08, 1.02 }, { -0.45, 0.92 }, { -0.78, 1.16 },
}
local AILE = { { -0.6, 0.74 }, { 0.34, 0.8 }, { 0.22, 0.44 }, { -0.1, 0.26 }, { -0.42, 0.36 } }
local NUAGE = { { -1.7, 0 }, { 1.7, 0 }, { 1.86, 0.3 }, { 1.56, 0.62 }, { 1.1, 0.62 }, { 0.86, 1.02 }, { 0.3, 1.2 }, { -0.24, 1.02 }, { -0.5, 0.66 }, { -1.06, 0.76 }, { -1.6, 0.56 }, { -1.88, 0.26 } }

----------------------------------------------------------------------------------------------------

-- size : largeur et hauteur du dessin, sans son cadre. Repère : au milieu, face vers -Z ; x va vers la droite de qui regarde
local function peindre(m: any, size: Vector2, heure: Heure, sun: string)
	local half = size / 2
	local s = math.min(size.X / 14, size.Y / 8) -- échelle des petits dessins
	local lisse = m.lisse

	local function ton(color: Color3): Color3
		return color:Lerp(heure.air, heure.part)
	end
	-- Planche découpée, à relief du fond
	local function planche(points: Tour, relief: number, color: Color3, thick: number?)
		local inside = cadrer(points, half)
		if #inside < 3 then
			return
		end
		for i, p in inside do
			inside[i] = P(-p.X, p.Y)
		end
		lisse:contour(inside, thick or 0.14, CF(0, 0, -relief), color, { force = 0.35 })
	end
	local function rond(at: Vector2, radius: number, relief: number, color: Color3, sides: number)
		planche(Moule.arc(at.X, at.Y, radius, 0, 360 - 360 / sides, sides - 1), relief, color)
	end
	local function barre(a: Vector2, b: Vector2, wide: number, relief: number, color: Color3)
		local side = (b - a).Unit
		side = P(-side.Y, side.X) * wide / 2
		planche({ a - side, b - side, b + side, a + side }, relief, color, 0.08)
	end
	-- Crête d'une colline à l'abscisse x
	local function crete(base: number, swell: number, turn: number, x: number): number
		return (base + swell * math.sin(x / half.X * 2.6 + turn)) * half.Y
	end
	local function colline(base: number, swell: number, turn: number, relief: number, color: Color3)
		local points = { P(-half.X, -half.Y), P(half.X, -half.Y) }
		for i = 0, 10 do
			local x = half.X * (1 - i / 5)
			table.insert(points, P(x, crete(base, swell, turn, x)))
		end
		planche(points, relief, color)
	end

	-- Ciel, en cinq planches
	for i = 0, 4 do
		lisse:pave(V(size.X, size.Y / 5, 0.12), CF(0, (i - 2) * size.Y / 5, -0.06), heure.horizon:Lerp(heure.haut, i / 4), { arete = 0.04, uni = true })
	end
	if sun == "lune" then
		local at = P(0.5 * half.X, 0.56 * half.Y)
		rond(at, 1.25 * s, 0.16, heure.haut:Lerp(C.creme, 0.22), 14)
		rond(at, 0.95 * s, 0.24, C.creme, 14)
		for _, spot in { { -0.3, 0.3, 0.2 }, { 0.32, -0.12, 0.26 }, { -0.16, -0.42, 0.15 } } do
			rond(at + P(spot[1], spot[2]) * s, spot[3] * s, 0.29, C.paille:Lerp(C.creme, 0.35), 8)
		end
		for i = 1, 19 do
			-- Suite à deux dimensions bien répartie : pas de hasard à rejouer
			local x, y = (i * 0.7548777) % 1 * 1.86 - 0.93, 0.1 + (i * 0.5698403) % 1 * 0.82
			local star = (if i % 4 == 0 then 0.42 else 0.24) * s
			if (P(x * half.X, y * half.Y) - at).Magnitude > 1.7 * s then
				lisse:losange(V(star, star * 1.25, 0.12), CF(-x * half.X, y * half.Y, -0.16), if i % 3 == 0 then C.jaune else C.creme, { uni = true })
			end
		end
	else
		local low = sun == "couchant"
		local at = if low then P(-0.02 * half.X, 0.2 * half.Y) else P(0.1 * half.X, 0.55 * half.Y)
		local r = (if low then 1.5 else 0.95) * s
		for i = 0, 11 do
			local a, wide = i * math.pi / 6 + 0.2, 0.16
			local far = r * (if i % 2 == 0 then 1.95 else 1.6)
			planche({ at + P(math.cos(a - wide), math.sin(a - wide)) * r * 1.16, at + P(math.cos(a), math.sin(a)) * far, at + P(math.cos(a + wide), math.sin(a + wide)) * r * 1.16 }, 0.16, if low then C.jaune else OR)
		end
		rond(at, r, 0.17, if low then C.orange else C.jaune, 14)
		rond(at, r * 0.72, 0.22, if low then C.orange:Lerp(C.jaune, 0.5) else clair(C.jaune, 0.45), 14)
		for _, cloud in { { -0.62, 0.7, 0.8 }, { if low then 0.16 else 0.78, 0.76, 0.55 } } do
			local place = P(cloud[1] * half.X, cloud[2] * half.Y)
			planche(poser(NUAGE, place, cloud[3] * s), 0.26, if low then C.rose:Lerp(C.creme, 0.35) else C.creme)
			planche(poser({ { -1.7, 0 }, { 1.7, 0 }, { 1.84, 0.24 }, { -1.86, 0.22 } }, place, cloud[3] * s), 0.3, if low then C.rose else C.vitre:Lerp(C.creme, 0.5))
		end
		-- Trois oiseaux
		local flock = if low then P(0, 0) else P(-0.52, 0.22)
		for _, bird in { { 0.3, 0.42, 0.36 }, { 0.42, 0.5, 0.28 }, { 0.2, 0.53, 0.24 } } do
			local place = P((bird[1] + flock.X) * half.X, (bird[2] + flock.Y) * half.Y)
			for _, side in { -1, 1 } do
				barre(place, place + P(side * 1.1, 0.42) * bird[3] * s, 0.13 * s, 0.24, ton(C.encre))
			end
		end
	end

	-- Montagnes enneigées, un versant à l'ombre
	for i, peak in { { -0.98, 0.3, 0.42 }, { 0.92, 0.36, 0.46 }, { -0.14, 0.24, 0.4 }, { -0.6, 0.5, 0.46 }, { 0.42, 0.44, 0.44 } } do
		local x, top, wide = peak[1] * half.X, peak[2] * half.Y, peak[3] * half.X
		local base = -0.3 * half.Y
		local h, relief = top - base, 0.28 + i * 0.035
		local rock = ton(C.roche:Lerp(C.jeanClair, 0.3))
		planche({ P(x - wide, base), P(x + wide, base), P(x, top) }, relief, rock)
		planche({ P(x - 0.08 * wide, base), P(x + wide, base), P(x, top), P(x + 0.12 * wide, top - 0.45 * h) }, relief + 0.02, sombre(rock, 0.2))
		planche({
			P(x, top), P(x - 0.36 * wide, top - 0.36 * h), P(x - 0.17 * wide, top - 0.27 * h), P(x - 0.02 * wide, top - 0.42 * h),
			P(x + 0.14 * wide, top - 0.27 * h), P(x + 0.32 * wide, top - 0.32 * h),
		}, relief + 0.035, ton(C.neige))
	end

	-- Colline du fond et ses sapins
	colline(-0.2, 0.07, 0.6, 0.58, ton(C.sapin:Lerp(C.herbe, 0.25)))
	for i, x in { -0.9, -0.76, -0.12, 0.02, 0.14, 0.8, 0.93 } do
		local height = (0.62 + (i * 3 % 4) * 0.09) * s
		planche(poser(SAPIN, P(x * half.X, crete(-0.2, 0.07, 0.6, x * half.X) - 0.1), height), 0.66, ton(sombre(C.sapin, 0.12 + i % 2 * 0.1)))
	end
	-- Colline du milieu : la grange, son silo et le moulin
	colline(-0.36, 0.06, 2.4, 0.76, ton(C.feuille))
	local window = if heure.feu then C.lampe else ton(C.vitre)
	local barn = P(-0.46 * half.X, crete(-0.36, 0.06, 2.4, -0.46 * half.X) - 0.25)
	planche(poser(SILO, barn + P(2.15 * s, 0), s), 0.84, ton(C.acier))
	planche(poser({ { -0.5, 2.26 }, { 0.5, 2.26 }, { 0.32, 2.72 }, { 0, 2.88 }, { -0.32, 2.72 } }, barn + P(2.15 * s, 0), s), 0.88, ton(C.bleu))
	for _, y in { 0.7, 1.35, 1.95 } do
		barre(barn + P(1.7, y) * s, barn + P(2.6, y) * s, 0.1 * s, 0.93, ton(C.fer))
	end
	planche(poser(TOITURE, barn, s), 0.84, ton(C.toit))
	planche(poser(GRANGE, barn, s), 0.9, ton(C.rouge))
	planche(poser({ { -0.68, 0 }, { 0.68, 0 }, { 0.68, 1.3 }, { -0.68, 1.3 } }, barn, s), 0.96, ton(C.creme))
	planche(poser({ { -0.54, 0 }, { 0.54, 0 }, { 0.54, 1.16 }, { -0.54, 1.16 } }, barn, s), 1.01, ton(C.rougeSombre))
	for _, side in { -1, 1 } do
		barre(barn + P(side * -0.5, 0.04) * s, barn + P(side * 0.5, 1.12) * s, 0.13 * s, 1.06, ton(C.creme))
	end
	planche(poser({ { -0.34, 1.62 }, { 0.34, 1.62 }, { 0.34, 2.14 }, { -0.34, 2.14 } }, barn, s), 0.96, ton(C.creme))
	planche(poser({ { -0.22, 1.7 }, { 0.22, 1.7 }, { 0.22, 2.06 }, { -0.22, 2.06 } }, barn, s), 1.01, window)
	local mill = P(0.5 * half.X, crete(-0.36, 0.06, 2.4, 0.5 * half.X) - 0.25)
	planche(poser(MOULIN, mill, s), 0.86, ton(C.creme))
	planche(poser({ { -0.9, 0 }, { 0.9, 0 }, { 0.84, 0.42 }, { -0.84, 0.42 } }, mill, s), 0.91, ton(C.pierre))
	planche(poser(CHAPEAU, mill, s), 0.92, ton(C.rouge))
	planche(poser({ { -0.24, 0 }, { 0.24, 0 }, { 0.24, 0.8 }, { -0.24, 0.8 } }, mill, s), 0.96, ton(C.boisSombre))
	planche(poser({ { -0.18, 1.2 }, { 0.18, 1.2 }, { 0.18, 1.6 }, { -0.18, 1.6 } }, mill, s), 0.94, window)
	local hub = mill + P(0, 2.55) * s
	for k = 0, 3 do
		local a = math.rad(24 + k * 90)
		local along, across = P(math.cos(a), math.sin(a)) * s, P(-math.sin(a), math.cos(a)) * s
		planche({ hub + along * 0.42 - across * 0.06, hub + along * 1.75 - across * 0.06, hub + along * 1.75 + across * 0.42, hub + along * 0.42 + across * 0.42 }, 1.02, ton(clair(C.paille, 0.3)))
		barre(hub, hub + along * 1.85, 0.13 * s, 1.1, ton(C.boisSombre))
	end
	rond(hub, 0.24 * s, 1.15, ton(OR), 8)

	-- Colline de devant : le chemin de la grange, les rangs de blé
	local function devant(x: number): number
		return crete(-0.62, 0.05, 4.4, x)
	end
	local gate = barn.X + 0.6 * s
	planche({ barn + P(-0.6, 0) * s, barn + P(0.6, 0) * s, P(gate + 1.6 * s, -half.Y), P(gate - 0.2 * s, -half.Y) }, 0.81, ton(C.chemin))
	colline(-0.62, 0.05, 4.4, 1, ton(C.herbe))
	planche({ P(gate + 0.1 * s, devant(gate)), P(gate + 1.4 * s, devant(gate + 1.4 * s)), P(gate + 3.4 * s, -half.Y), P(gate + 0.8 * s, -half.Y) }, 1.05, ton(C.chemin))
	local from, to = 0.16 * half.X, half.X * 1.02
	for i = 0, 7 do
		local a, b = from + (to - from) * i / 8, from + (to - from) * (i + 1) / 8
		local spread = 1.9 * s
		planche({ P(a, devant(a)), P(b, devant(b)), P(b + (b - from) * 0.5 + spread * 0.2, -half.Y), P(a + (a - from) * 0.5 + spread * 0.2, -half.Y) }, 1.06, ton(if i % 2 == 0 then C.ble else C.paille:Lerp(C.orange, 0.3)))
	end

	-- Au premier plan : la poule et ses œufs, trois épis
	local hen = P(-0.66 * half.X, -half.Y + 0.42 * s)
	for _, x in { -0.05, 0.3 } do
		barre(hen + P(x, 0.2) * s, hen + P(x + 0.05, -0.3) * s, 0.1 * s, 1.14, ton(C.orange))
	end
	planche(poser(POULE, hen, s), 1.2, ton(C.creme))
	planche(poser(AILE, hen, s), 1.28, ton(C.paille:Lerp(C.creme, 0.35)))
	planche(poser({ { 0.9, 1.5 }, { 1.28, 1.32 }, { 0.9, 1.2 } }, hen, s), 1.2, ton(C.orange))
	planche(poser({ { 0.34, 1.68 }, { 0.84, 1.68 }, { 0.92, 1.98 }, { 0.72, 1.86 }, { 0.6, 2.08 }, { 0.48, 1.86 }, { 0.3, 1.96 } }, hen, s), 1.19, ton(C.rouge))
	planche(poser({ { 0.78, 1.18 }, { 0.96, 1.18 }, { 0.87, 0.88 } }, hen, s), 1.27, ton(C.rouge))
	rond(hen + P(0.66, 1.46) * s, 0.09 * s, 1.27, C.encre, 6)
	for i, x in { 1.75, 2.35 } do
		local egg = {}
		for k = 0, 9 do
			local a = k * math.pi / 5
			table.insert(egg, hen + P(x + math.cos(a) * 0.27, 0.02 + math.sin(a) * (if math.sin(a) > 0 then 0.42 else 0.3)) * s)
		end
		planche(egg, 1.18 + i * 0.03, ton(if i == 1 then C.creme else C.rose:Lerp(C.creme, 0.5)))
	end
	for i, ear in { { 0.7, 2.3, 0.06 }, { 0.82, 2.75, -0.03 }, { 0.93, 2.15, 0.08 } } do
		local foot = P(ear[1] * half.X, -half.Y)
		local lean = P(ear[3], 1).Unit
		local side = P(lean.Y, -lean.X)
		local tip = foot + lean * ear[2] * s
		barre(foot, tip, 0.1 * s, 1.16, ton(C.feuille))
		for k = 0, 4 do
			local at = tip + lean * (k * 0.24 - 0.5) * s
			for _, t in { -1, 1 } do
				local grain = at + side * t * 0.16 * s
				lisse:losange(V(0.24, 0.46, 0.2) * s, CF(-grain.X, grain.Y, -1.24 - i * 0.02) * CFrame.Angles(0, 0, -t * 0.5 + ear[3]), ton(if k % 2 == 0 then C.ble else OR), { uni = true })
			end
		end
		lisse:losange(V(0.22, 0.56, 0.2) * s, CF(-(tip.X + lean.X * 0.8 * s), tip.Y + 0.8 * s, -1.24), ton(C.ble), { uni = true })
	end

	-- Cadre de bois clair, coins ferrés
	for _, t in { -1, 1 } do
		lisse:pave(V(size.X + 1, 0.5, 1.5), CF(0, t * (half.Y + 0.24), -0.7), C.boisClair, { arete = 0.12, force = 0.5 })
		lisse:pave(V(0.5, size.Y + 0.1, 1.5), CF(t * (half.X + 0.24), 0, -0.7), C.boisClair, { arete = 0.12, force = 0.5 })
		for _, u in { -1, 1 } do
			lisse:pave(V(0.86, 0.86, 1.64), CF(t * (half.X + 0.24), u * (half.Y + 0.24), -0.74), C.boisSombre, { arete = 0.14, uni = true })
			lisse:losange(V(0.46, 0.46, 0.24), CF(t * (half.X + 0.24), u * (half.Y + 0.24), -1.58), OR, { uni = true })
		end
	end
end

-- cf : au milieu du dos du panneau, face vers -Z ; width, height : cadre compris. heure : "matin", "soir" ou "nuit"
function Fresques.poser(parent: Instance, cf: CFrame, width: number, height: number, heure: string)
	Bloc.moule(parent, `fresque:{heure}:{width}`, cf, function(m)
		peindre(m, P(width - 1, height - 1), HEURES[heure], if heure == "nuit" then "lune" elseif heure == "soir" then "couchant" else "haut")
	end, { ombre = false })
end

return Fresques
