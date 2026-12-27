-- Les icônes du jeu, dessinées forme par forme (voir Icone). Sans API Roblox.
-- Une icône = des calques, du fond vers l'avant ; les formes d'un calque partagent un même contour.
-- Une forme = { x, y, largeur, hauteur, couleur, arrondi, angle }, sur une grille de 100 × 100 :
-- x, y au centre, arrondi de 0 (coins vifs) à 0.5 (rond), angle en degrés dans le sens des aiguilles.
-- Un calque qui commence par "flat" est un détail posé sans contour (reflet, ligne).
-- Les formes libres (œuf, goutte, éclair…) sont des polygones : bandes pleines puis bords en barres.
local Dessins = {}

Dessins.colors = {
	dark = { 62, 40, 24 },
	black = { 48, 46, 54 },
	white = { 255, 255, 255 },
	cream = { 250, 236, 205 },
	tan = { 236, 200, 145 },
	burlap = { 208, 170, 108 },
	wood = { 190, 134, 80 },
	brown = { 135, 88, 52 },
	crust = { 208, 128, 48 },
	straw = { 190, 160, 60 },
	wheat = { 250, 205, 70 },
	gold = { 255, 200, 48 },
	amber = { 226, 148, 34 },
	orange = { 248, 132, 40 },
	red = { 224, 72, 62 },
	pink = { 255, 104, 150 },
	green = { 98, 178, 72 },
	leaf = { 150, 208, 78 },
	blue = { 62, 150, 232 },
	sky = { 150, 214, 252 },
	steel = { 186, 196, 212 },
	iron = { 108, 118, 138 },
	plum = { 91, 74, 112 },
}

local icons: { [string]: { any } } = {}
Dessins.icons = icons

-- Le tracé des calques faits de bandes ou de barres, pour les tailler d'un seul trait (voir Gravure) : { x1, y1, x2, y2, … }.
-- full : l'intérieur est plein ; width : épaisseur du trait qui suit les points, fermé (closed) ou non
export type Trace = { color: string, points: { number }, full: boolean, width: number, closed: boolean }
local traces: { [any]: Trace } = {}
Dessins.traces = traces

local BAND = 3.6 -- hauteur d'une bande de remplissage
local EDGE = 4.5 -- épaisseur du trait d'un bord, comme le contour des autres formes

-- Barres qui relient des points { x1, y1, x2, y2, … }, aux bouts ronds
local function bars(color: string, width: number, points: { number }, closed: boolean?): { any }
	local layer: { any } = { "flat" }
	local count = #points // 2
	for i = 1, if closed then count else count - 1 do
		local x1, y1 = points[2 * i - 1], points[2 * i]
		local j = i % count + 1
		local x2, y2 = points[2 * j - 1], points[2 * j]
		local dx, dy = x2 - x1, y2 - y1
		local length = math.sqrt(dx * dx + dy * dy)
		local angle = math.deg(math.atan2(dy, dx))
		table.insert(layer, { (x1 + x2) / 2, (y1 + y2) / 2, length + width, width, color, 0.5, angle })
	end
	traces[layer] = { color = color, points = points, full = false, width = width, closed = closed == true }
	return layer
end

-- Intérieur d'un polygone, découpé en bandes horizontales
local function fill(color: string, points: { number }): { any }
	local top, bottom = math.huge, -math.huge
	for i = 2, #points, 2 do
		top, bottom = math.min(top, points[i]), math.max(bottom, points[i])
	end
	local count = math.ceil((bottom - top) / BAND)
	local height = (bottom - top) / count
	local layer: { any } = { "flat" }
	for band = 1, count do
		local y = top + (band - 0.5) * height
		local crossings = {}
		for i = 1, #points, 2 do
			local j = if i + 2 > #points then 1 else i + 2
			local x1, y1, x2, y2 = points[i], points[i + 1], points[j], points[j + 1]
			if (y1 <= y) ~= (y2 <= y) then
				table.insert(crossings, x1 + (y - y1) / (y2 - y1) * (x2 - x1))
			end
		end
		table.sort(crossings)
		for i = 1, #crossings - 1, 2 do
			local width = crossings[i + 1] - crossings[i]
			table.insert(layer, { (crossings[i] + crossings[i + 1]) / 2, y, width, height + 0.6, color, 0 })
		end
	end
	traces[layer] = { color = color, points = points, full = true, width = 0, closed = true }
	return layer
end

-- Points d'un ovale ; taper l'élargit vers le bas (un œuf)
local function oval(cx: number, cy: number, width: number, height: number, taper: number?, steps: number?): { number }
	local points = {}
	local count = steps or 24
	for i = 0, count - 1 do
		local angle = i / count * 2 * math.pi
		local sin = math.sin(angle)
		table.insert(points, cx + math.cos(angle) * width / 2 * (1 + (taper or 0) * sin))
		table.insert(points, cy + sin * height / 2)
	end
	return points
end

-- Empile des calques dans l'ordre : un calque seul, ou une liste de calques
local function stack(...: any): { any }
	local layers = {}
	for _, item in { ... } do
		if type(item[1]) == "table" and type(item[1][1]) ~= "number" then
			for _, layer in item do
				table.insert(layers, layer)
			end
		else
			table.insert(layers, item)
		end
	end
	return layers
end

-- Polygone plein avec son contour
local function poly(color: string, points: { number }): { any }
	return { fill(color, points), bars("dark", EDGE, points, true) }
end

-- Trait épais avec son contour (anse, cadre)
local function tube(color: string, width: number, points: { number }, edge: number?): { any }
	return { bars("dark", width + 2 * (edge or EDGE), points), bars(color, width, points) }
end

-- Polygone sans contour, aux bords lissés (flamme intérieure, eau)
local function smooth(color: string, points: { number }): { any }
	local layer = fill(color, points)
	for _, shape in bars(color, 4, points, true) do
		if type(shape) == "table" then
			table.insert(layer, shape)
		end
	end
	traces[layer].width = 4
	return layer
end

-- Sac de toile noué, avec son étiquette : sert aux graines et à la farine
local function sack(body: string, label: { any }): { any }
	local layers = {
		{ { 35, 21, 20, 16, body, 0.35, -30 }, { 65, 21, 20, 16, body, 0.35, 30 }, { 50, 24, 22, 18, body, 0.25 } },
		{ { 50, 63, 66, 62, body, 0.32 }, { 50, 40, 36, 22, body, 0.3 } },
		{ { 50, 33, 42, 9, "brown", 0.5 } },
		{ { 62, 40, 6, 15, "brown", 0.5, -28 } },
		{ { 50, 66, 40, 38, "cream", 0.5 } },
	}
	for _, layer in label do
		table.insert(layers, layer)
	end
	return layers
end

icons["🌱"] = sack("burlap", {
	{ { 50, 73, 5, 17, "green", 0.5 } },
	{ { 42, 62, 17, 10, "leaf", 0.5, 28 }, { 58, 62, 17, 10, "leaf", 0.5, -28 } },
})

icons["🥣"] = stack(
	poly("white", { 24, 46, 27, 31, 36, 27, 41, 15, 52, 9, 62, 14, 66, 25, 74, 30, 77, 46 }),
	poly("tan", { 22, 45, 78, 45, 87, 66, 87, 83, 78, 93, 22, 93, 13, 83, 13, 66 }),
	{ { 50, 44, 68, 13, "burlap", 0.5 } },
	{ "flat", { 50, 74, 5, 27, "amber", 0.5 } },
	{ "flat", { 43, 76, 8, 14, "amber", 0.5, -38 }, { 57, 76, 8, 14, "amber", 0.5, 38 }, { 43, 65, 8, 14, "amber", 0.5, -36 }, { 57, 65, 8, 14, "amber", 0.5, 36 }, { 50, 58, 8, 14, "amber", 0.5 } }
)

icons["🌾"] = {
	{ { 50, 62, 6, 68, "straw", 0.5 }, { 31, 74, 5, 42, "straw", 0.5, -34 }, { 69, 74, 5, 42, "straw", 0.5, 34 } },
	{ { 34, 56, 13, 25, "wheat", 0.5, -46 } },
	{ { 66, 56, 13, 25, "wheat", 0.5, 46 } },
	{ { 35, 39, 13, 25, "wheat", 0.5, -42 } },
	{ { 65, 39, 13, 25, "wheat", 0.5, 42 } },
	{ { 38, 22, 12, 23, "wheat", 0.5, -34 } },
	{ { 62, 22, 12, 23, "wheat", 0.5, 34 } },
	{ { 50, 16, 13, 26, "wheat", 0.5 } },
	{ { 50, 77, 22, 9, "red", 0.4 } },
}

-- Un épi de maïs dans ses feuilles
icons["🌽"] = stack(
	poly("gold", { 50, 5, 60, 12, 67, 28, 69, 50, 65, 78, 35, 78, 31, 50, 33, 28, 40, 12 }),
	{ "flat", { 50, 20, 20, 3.5, "amber", 0.5 }, { 50, 31, 28, 3.5, "amber", 0.5 }, { 50, 42, 31, 3.5, "amber", 0.5 }, { 50, 53, 32, 3.5, "amber", 0.5 }, { 43, 35, 3, 46, "amber", 0.5 }, { 57, 35, 3, 46, "amber", 0.5 } },
	poly("green", { 14, 42, 28, 50, 40, 64, 50, 82, 50, 95, 36, 92, 24, 80, 16, 62 }),
	poly("leaf", { 86, 42, 84, 62, 76, 80, 64, 92, 50, 95, 50, 82, 60, 64, 72, 50 })
)

-- Un petit épi au pied en x, penché de lean degrés
local function ear(x: number, lean: number): { any }
	local layers = {}
	local cos, sin = math.cos(math.rad(lean)), math.sin(math.rad(lean))
	local function grain(dx: number, y: number, width: number, height: number, color: string, angle: number)
		local dy = y - 92
		table.insert(layers, { { x + dx * cos - dy * sin, 92 + dx * sin + dy * cos, width, height, color, 0.5, angle + lean } })
	end
	grain(0, 66, 6, 52, "straw", 0)
	for _, y in { 56, 41, 27 } do
		grain(-9, y, 12, 21, "wheat", -36)
		grain(9, y, 12, 21, "wheat", 36)
	end
	grain(0, 17, 12, 22, "wheat", 0)
	return layers
end

-- Deux épis pour un : le rendement du champ
icons["gerbes"] = stack(ear(40, -17), ear(60, 17), { { 50, 80, 34, 10, "red", 0.4 } })

icons["🥚"] = stack(
	poly("cream", oval(50, 51, 68, 86, 0.11, 34)),
	{ "flat", { 36, 36, 10, 22, "white", 0.5, 30 }, { 30, 54, 7, 7, "white", 0.5 } }
)

-- Une miche de pain et ses trois entailles
icons["🍞"] = stack(
	{ { 50, 55, 90, 56, "crust", 0.5 }, { 50, 74, 80, 22, "crust", 0.4 } },
	{ "flat", { 28, 50, 8, 32, "tan", 0.5, 28 }, { 50, 47, 8, 34, "tan", 0.5, 28 }, { 72, 50, 8, 32, "tan", 0.5, 28 } }
)

-- Cadeau : boîte rouge, couvercle, ruban et nœud dorés
icons["🎁"] = stack(
	{ { 36, 20, 30, 18, "gold", 0.5, 28 }, { 64, 20, 30, 18, "gold", 0.5, -28 } },
	{ { 50, 66, 70, 50, "red", 0.14 } },
	{ { 50, 38, 82, 20, "red", 0.25 } },
	{ "flat", { 50, 61, 14, 58, "gold", 0 } },
	{ { 50, 25, 16, 14, "gold", 0.4 } },
	{ "flat", { 26, 60, 7, 26, "white", 0.5, 0 } }
)

-- Livre ouvert de l'index : deux pages et leur couverture bleue
icons["📖"] = stack(
	{ { 50, 56, 90, 66, "blue", 0.12 } },
	poly("cream", { 50, 28, 40, 21, 24, 18, 11, 21, 11, 78, 24, 75, 40, 78, 50, 84 }),
	poly("cream", { 50, 28, 60, 21, 76, 18, 89, 21, 89, 78, 76, 75, 60, 78, 50, 84 }),
	{ "flat", { 30, 36, 24, 5, "tan", 0.5 }, { 30, 48, 24, 5, "tan", 0.5 }, { 30, 60, 24, 5, "tan", 0.5 }, { 70, 36, 24, 5, "tan", 0.5 }, { 70, 60, 24, 5, "tan", 0.5 }, { 70, 48, 24, 5, "tan", 0.5 } }
)

-- Arbre : le curseur du fond sonore
icons["🌳"] = stack(
	{ { 50, 76, 16, 36, "brown", 0.2 } },
	{ { 30, 50, 38, 36, "green", 0.5 }, { 70, 50, 38, 36, "green", 0.5 }, { 50, 32, 48, 44, "green", 0.5 }, { 50, 52, 46, 30, "green", 0.5 } },
	{ "flat", { 40, 26, 17, 10, "leaf", 0.5, -24 }, { 24, 46, 11, 7, "leaf", 0.5, -24 } }
)

-- Vélo : roues en anneau, cadre rouge, selle et guidon
icons["🚲"] = stack(
	tube("iron", 4, oval(22, 67, 34, 34), 3),
	tube("iron", 4, oval(78, 67, 34, 34), 3),
	tube("red", 5, { 22, 67, 38, 43, 66, 43, 50, 67, 22, 67 }, 3),
	tube("red", 5, { 38, 43, 50, 67 }, 3),
	tube("red", 5, { 78, 67, 64, 33, 76, 29 }, 3),
	{ { 36, 35, 20, 8, "brown", 0.5 } },
	{ { 50, 67, 12, 12, "gold", 0.5 } }
)

-- Gyropode : mât et guidon, deux roues de part et d'autre de la plateforme, phare
icons["gyropode"] = stack(
	{ { 50, 46, 9, 56, "steel", 0.3 } },
	{ { 50, 17, 54, 9, "steel", 0.5 } },
	{ { 24, 17, 17, 13, "brown", 0.4 }, { 76, 17, 17, 13, "brown", 0.4 } },
	{ { 50, 40, 22, 20, "gold", 0.25 } },
	{ { 16, 72, 20, 42, "iron", 0.4 }, { 84, 72, 20, 42, "iron", 0.4 } },
	{ "flat", { 16, 72, 6, 22, "steel", 0.5 }, { 84, 72, 6, 22, "steel", 0.5 } },
	{ { 50, 76, 50, 18, "green", 0.25 } },
	{ { 50, 64, 46, 8, "wood", 0.3 } },
	{ { 50, 79, 12, 10, "cream", 0.5 } }
)

local function wheels(size: number, y: number, ...: number): { any }
	local layer, hubs = {}, { "flat" } :: { any }
	for _, x in { ... } do
		table.insert(layer, { x, y, size, size, "black", 0.5 })
		table.insert(hubs, { x, y, size * 0.4, size * 0.4, "gold", 0.5 })
	end
	return { layer, hubs }
end

-- Deux piles de calques à la suite
local function over(back: { any }, front: { any }): { any }
	return table.move(front, 1, #front, #back + 1, back)
end

-- Triporteur : bac à caisses devant (à gauche), selle et roue derrière
icons["triporteur"] = over({
	{ { 72, 58, 8, 40, "green", 0.4, -24 }, { 60, 68, 44, 8, "green", 0.4, 12 } },
	{ { 60, 34, 8, 44, "steel", 0.4, -12 }, { 59, 15, 20, 9, "brown", 0.5 } },
	{ { 79, 38, 24, 9, "brown", 0.5 } },
	{ { 28, 34, 26, 22, "gold", 0.2 } },
	{ { 29, 54, 48, 28, "wood", 0.15 } },
	{ "flat", { 29, 45, 48, 6, "green", 0.2 } },
}, wheels(28, 78, 28, 80))

icons["quad"] = over({
	{ { 80, 26, 24, 22, "gold", 0.2 } },
	{ { 78, 40, 36, 7, "iron", 0.4 }, { 24, 42, 30, 7, "iron", 0.4 } },
	{ { 40, 32, 7, 30, "steel", 0.4, 18 }, { 46, 18, 20, 9, "brown", 0.5 } },
	{ { 60, 42, 30, 11, "brown", 0.5 } },
	{ { 50, 57, 76, 22, "orange", 0.4 } },
	{ { 10, 54, 10, 12, "wheat", 0.4 } },
}, wheels(36, 74, 24, 77))

icons["tracteur"] = over({
	{ { 30, 28, 8, 30, "iron", 0.3 } },
	{ { 48, 30, 6, 36, "brown", 0.2 }, { 82, 30, 6, 36, "brown", 0.2 } },
	{ { 65, 13, 48, 11, "red", 0.4 } },
	{ { 34, 52, 46, 26, "red", 0.25 }, { 66, 58, 34, 24, "red", 0.25 } },
	{ "flat", { 34, 47, 44, 5, "cream", 0.2 } },
	{ { 12, 52, 8, 13, "wheat", 0.4 } },
}, over(wheels(28, 80, 22), wheels(48, 69, 72)))

icons["pickup"] = over({
	{ { 68, 37, 20, 20, "gold", 0.2 }, { 87, 37, 20, 20, "gold", 0.2 } },
	{ { 42, 38, 34, 32, "blue", 0.3 } },
	{ "flat", { 41, 38, 22, 19, "sky", 0.25 } },
	{ { 50, 60, 92, 23, "blue", 0.28 } },
	{ "flat", { 77, 51, 40, 5, "wood", 0.2 } },
	{ { 7, 58, 8, 11, "wheat", 0.4 } },
}, wheels(27, 75, 24, 76))

icons["camion"] = over({
	{ { 54, 34, 20, 19, "gold", 0.2 }, { 73, 34, 20, 19, "gold", 0.2 }, { 91, 34, 14, 19, "gold", 0.2 } },
	{ { 54, 16, 20, 19, "amber", 0.2 }, { 73, 16, 20, 19, "amber", 0.2 }, { 91, 16, 14, 19, "amber", 0.2 } },
	{ { 70, 53, 58, 25, "wood", 0.12 } },
	{ "flat", { 70, 53, 54, 4, "brown", 0.2 } },
	{ { 23, 44, 38, 54, "gold", 0.2 } },
	{ "flat", { 20, 35, 24, 20, "sky", 0.2 } },
	{ { 50, 71, 94, 9, "iron", 0.3 } },
}, wheels(27, 80, 23, 60, 86))

icons["dirigeable"] = stack(
	{ { 88, 22, 16, 22, "blue", 0.2, 20 }, { 88, 48, 16, 22, "blue", 0.2, -20 } },
	{ { 48, 35, 88, 52, "red", 0.5 } },
	{ "flat", { 48, 35, 22, 49, "cream", 0.15 }, { 19, 35, 9, 34, "cream", 0.3 }, { 77, 35, 9, 34, "cream", 0.3 } },
	{ "flat", { 32, 68, 4, 22, "brown", 0, 8 }, { 66, 68, 4, 22, "brown", 0, -8 } },
	{ { 42, 71, 16, 14, "gold", 0.2 }, { 58, 71, 16, 14, "gold", 0.2 } },
	{ { 50, 85, 56, 18, "wood", 0.4 } }
)

-- Personnage : tête, chapeau de paille et chemise
icons["personnage"] = {
	{ { 50, 88, 62, 28, "red", 0.4 } },
	{ "flat", { 50, 90, 20, 20, "blue", 0.1 }, { 36, 86, 7, 22, "blue", 0.3 }, { 64, 86, 7, 22, "blue", 0.3 } },
	{ { 50, 56, 44, 44, "tan", 0.5 } },
	{ { 50, 24, 46, 32, "wheat", 0.42 } },
	{ { 50, 38, 84, 13, "wheat", 0.5 } },
	{ "flat", { 50, 30, 45, 7, "red", 0.2 } },
	{ "flat", { 41, 58, 7, 9, "black", 0.5 }, { 59, 58, 7, 9, "black", 0.5 }, { 50, 70, 16, 4, "brown", 0.5 } },
}

-- Vendeur de véhicules : canotier, moustache, veste rouge et nœud papillon
icons["vendeur"] = {
	{ { 50, 88, 66, 28, "red", 0.4 } },
	{ "flat", { 50, 91, 20, 22, "cream", 0.1 } },
	{ { 50, 55, 45, 46, "tan", 0.5 } },
	{ { 50, 22, 46, 24, "wheat", 0.12 } },
	{ { 50, 35, 86, 11, "wheat", 0.4 } },
	{ "flat", { 50, 27, 45, 9, "red", 0 } },
	{ "flat", { 41, 52, 7, 9, "black", 0.5 }, { 59, 52, 7, 9, "black", 0.5 }, { 43, 65, 17, 7, "brown", 0.5, -14 }, { 57, 65, 17, 7, "brown", 0.5, 14 } },
	{ { 42, 80, 15, 13, "gold", 0.25, 12 }, { 58, 80, 15, 13, "gold", 0.25, -12 } },
	{ "flat", { 50, 80, 7, 9, "amber", 0.4 } },
}

-- Botte : tige, pied, semelle et revers, avec deux traits de vitesse
icons["botte"] = stack(
	{ { 52, 40, 30, 54, "brown", 0.15 }, { 64, 68, 54, 24, "brown", 0.45 } },
	{ { 62, 83, 62, 10, "dark", 0.35 } },
	{ { 52, 17, 38, 14, "tan", 0.35 } },
	{ "flat", { 46, 42, 6, 28, "crust", 0.5 }, { 74, 64, 18, 5, "crust", 0.5, 12 } },
	{ "flat", { 16, 48, 20, 7, "sky", 0.5 }, { 12, 64, 16, 7, "sky", 0.5 } }
)

icons["💧"] = {
	{ { 50, 63, 56, 56, "blue", 0.5 }, { 50, 43, 28, 28, "blue", 0.08, 45 } },
	{ "flat", { 37, 62, 9, 20, "sky", 0.5, 22 }, { 42, 78, 7, 7, "sky", 0.5 } },
}

-- Pièce d'or : sa tranche, son rebord et un épi au milieu
icons["piece"] = {
	{ { 50, 50, 84, 84, "amber", 0.5 } },
	{ "flat", { 50, 47, 80, 78, "gold", 0.5 }, { 50, 47, 62, 60, "amber", 0.5 }, { 50, 47.5, 56, 54, "gold", 0.5 } },
	{ "flat", { 50, 50, 6, 36, "amber", 0.5 }, { 42, 40, 9, 17, "amber", 0.5, -32 }, { 58, 40, 9, 17, "amber", 0.5, 32 }, { 42, 53, 9, 17, "amber", 0.5, -32 }, { 58, 53, 9, 17, "amber", 0.5, 32 }, { 50, 30, 9, 16, "amber", 0.5 } },
	{ "flat", { 30, 31, 8, 20, "white", 0.5, 42 } },
}

-- Banc public : pieds de fonte, assise et dossier en lattes
icons["banc"] = {
	{ { 24, 60, 10, 58, "iron", 0.3, 6 }, { 76, 60, 10, 58, "iron", 0.3, -6 } },
	{ { 50, 27, 76, 14, "wood", 0.3, 0 }, { 50, 43, 76, 14, "tan", 0.3, 0 } },
	{ { 50, 63, 88, 15, "wood", 0.3, 0 } },
	{ "flat", { 50, 59.5, 74, 3.4, "tan", 0.5, 0 }, { 50, 23, 62, 3, "tan", 0.5, 0 } },
}

-- Seau : anse, corps évasé cerclé et eau au bord
icons["seau"] = {
	{
		{ 21, 40, 7, 20, "iron", 0.5, 14 },
		{ 26, 25, 7, 20, "iron", 0.5, 40 },
		{ 39, 15, 7, 20, "iron", 0.5, 68 },
		{ 61, 15, 7, 20, "iron", 0.5, -68 },
		{ 74, 25, 7, 20, "iron", 0.5, -40 },
		{ 79, 40, 7, 20, "iron", 0.5, -14 },
	},
	{ { 50, 14, 26, 11, "wood", 0.45 } },
	{ { 50, 68, 46, 50, "steel", 0.1 }, { 31, 64, 18, 45, "steel", 0.18, -9 }, { 69, 64, 18, 45, "steel", 0.18, 9 } },
	{ { 50, 57, 62, 6, "iron", 0.4 } },
	{ { 50, 83, 50, 6, "iron", 0.4 } },
	{ { 50, 43, 74, 16, "iron", 0.5 } },
	{ "flat", { 50, 42, 62, 9, "blue", 0.5 }, { 40, 41, 18, 3, "sky", 0.5 } },
	{ "flat", { 34, 69, 6, 20, "white", 0.5, -8 }, { 19, 45, 6, 6, "dark", 0.5 }, { 81, 45, 6, 6, "dark", 0.5 } },
}

icons["houe"] = stack(
	tube("wood", 8, { 11, 87, 57, 33 }),
	{ "flat", { 15, 82, 3, 15, "tan", 0.5, -50 }, { 22, 74, 3, 15, "tan", 0.5, -50 } },
	tube("iron", 7, { 57, 31, 71, 45 }),
	poly("steel", { 75, 36, 95, 43, 69, 69, 62, 49 }),
	{ "flat", { 81, 55, 28, 5, "white", 0.5, -45 } },
	{ { 57, 32, 16, 16, "iron", 0.25, -45 } },
	{ "flat", { 57, 32, 5, 5, "white", 0.5 } }
)

icons["🐔"] = {
	{ { 43, 90, 7, 16, "amber", 0.4 }, { 62, 90, 7, 16, "amber", 0.4 }, { 40, 96, 13, 6, "amber", 0.5 }, { 65, 96, 13, 6, "amber", 0.5 } },
	{ { 29, 17, 13, 18, "red", 0.5 }, { 40, 14, 13, 20, "red", 0.5 }, { 49, 19, 12, 15, "red", 0.5 } },
	{ { 82, 47, 18, 34, "white", 0.45, 34 }, { 88, 57, 16, 28, "white", 0.45, 58 } },
	{ { 55, 66, 62, 48, "white", 0.45 }, { 38, 39, 36, 40, "white", 0.5 } },
	{ { 17, 42, 15, 15, "gold", 0.15, 45 } },
	{ { 25, 55, 10, 16, "red", 0.5 } },
	{ { 60, 67, 32, 24, "cream", 0.5, -12 } },
	{ "flat", { 34, 34, 8, 8, "black", 0.5 }, { 32, 32, 3, 3, "white", 0.5 } },
}

-- Bouteille de lait à bouchon rouge
icons["🥛"] = stack(
	poly("white", { 40, 20, 60, 20, 60, 36, 74, 52, 76, 60, 76, 88, 70, 95, 30, 95, 24, 88, 24, 60, 26, 52, 40, 36 }),
	{ { 50, 15, 32, 16, "red", 0.25 } },
	{ "flat", { 50, 72, 52, 26, "sky", 0 }, { 50, 72, 20, 18, "white", 0.5 }, { 34, 50, 6, 14, "sky", 0.5, 32 } }
)

-- Gâteau à deux étages : glaçage rose qui coule, cerise au sommet
icons["🎂"] = stack(
	{ { 50, 86, 92, 14, "sky", 0.5 } },
	{ { 50, 67, 74, 32, "cream", 0.14 } },
	{ "flat", { 50, 72, 74, 6, "crust", 0 } },
	{ { 50, 54, 78, 15, "pink", 0.5 }, { 24, 62, 11, 18, "pink", 0.5 }, { 44, 61, 11, 14, "pink", 0.5 }, { 63, 64, 11, 20, "pink", 0.5 } },
	{ { 50, 38, 44, 24, "cream", 0.14 } },
	{ { 50, 28, 48, 13, "pink", 0.5 }, { 38, 34, 9, 14, "pink", 0.5 }, { 58, 35, 9, 16, "pink", 0.5 } },
	{ { 50, 14, 18, 18, "red", 0.5 } },
	{ "flat", { 46, 11, 5, 5, "white", 0.5 }, { 30, 53, 12, 3.5, "white", 0.5 } }
)

-- Tête de vache, sa tache sur l'œil et son museau rose
icons["🐄"] = {
	{ { 27, 17, 10, 24, "tan", 0.5, -18 }, { 73, 17, 10, 24, "tan", 0.5, 18 } },
	{ { 13, 38, 26, 15, "brown", 0.5, 14 }, { 87, 38, 26, 15, "brown", 0.5, -14 } },
	{ { 50, 48, 58, 62, "white", 0.3 } },
	{ "flat", { 33, 41, 22, 36, "brown", 0.4 } },
	{ { 50, 77, 66, 34, "pink", 0.45 } },
	{ "flat", { 36, 77, 9, 12, "red", 0.5 }, { 64, 77, 9, 12, "red", 0.5 } },
	{ "flat", { 35, 45, 11, 15, "black", 0.5 }, { 65, 45, 11, 15, "black", 0.5 }, { 33, 41, 4, 5, "white", 0.5 }, { 63, 41, 4, 5, "white", 0.5 } },
}

icons["📦"] = {
	{ { 50, 63, 68, 54, "wood", 0.08 } },
	{ "flat", { 50, 60, 68, 3, "brown", 0 }, { 50, 76, 68, 3, "brown", 0 }, { 23, 63, 7, 52, "brown", 0 }, { 77, 63, 7, 52, "brown", 0 } },
	{ { 50, 30, 80, 18, "tan", 0.16 } },
	{ "flat", { 50, 30, 15, 18, "cream", 0 }, { 50, 47, 15, 16, "cream", 0 } },
}

icons["🛢️"] = stack(
	poly("brown", { 8, 94, 15, 83, 30, 78, 70, 78, 85, 83, 92, 94 }),
	poly("steel", { 32, 42, 68, 42, 50, 90 }),
	{ "flat", { 49, 51, 27, 5, "iron", 0.4, -16 }, { 49, 63, 19, 5, "iron", 0.4, -18 }, { 50, 74, 11, 5, "iron", 0.4, -20 } },
	{ { 50, 36, 50, 14, "iron", 0.3 } },
	{ { 50, 21, 38, 24, "red", 0.22 } },
	{ { 50, 7, 16, 9, "gold", 0.3 } },
	{ "flat", { 42, 21, 6, 14, "white", 0.5 } },
	poly("sky", { 17, 49, 24, 61, 24, 67, 17, 72, 10, 67, 10, 61 }),
	poly("sky", { 83, 49, 90, 61, 90, 67, 83, 72, 76, 67, 76, 61 })
)

icons["🚿"] = {
	{ { 38, 30, 60, 17, "blue", 0.2 }, { 68, 46, 17, 46, "blue", 0.2 }, { 66, 32, 22, 22, "blue", 0.5 } },
	{ { 13, 30, 9, 28, "iron", 0.25 }, { 68, 70, 28, 9, "iron", 0.25 } },
	{ { 38, 16, 7, 14, "iron", 0.2 } },
	{ { 38, 10, 30, 9, "red", 0.5 } },
	{ { 61, 86, 9, 14, "sky", 0.5, 12 }, { 76, 86, 9, 14, "sky", 0.5, -12 } },
}

icons["🗺️"] = {
	{ { 29, 29, 38, 38, "green", 0.14 } },
	{ { 71, 29, 38, 38, "wheat", 0.14 } },
	{ { 29, 71, 38, 38, "brown", 0.14 } },
	{ { 71, 71, 38, 38, "leaf", 0.14 } },
	{ "flat", { 29, 22, 30, 4, "leaf", 0.5 }, { 29, 36, 30, 4, "leaf", 0.5 }, { 29, 64, 30, 4, "wood", 0.5 }, { 29, 78, 30, 4, "wood", 0.5 } },
	{ "flat", { 64, 29, 4, 30, "amber", 0.5 }, { 78, 29, 4, 30, "amber", 0.5 }, { 71, 71, 16, 16, "white", 0.2, 45 } },
}

icons["⛏️"] = stack(
	tube("wood", 8, { 17, 86, 64, 37 }),
	poly("steel", { 30, 10, 42, 9, 55, 9, 68, 14, 79, 23, 87, 36, 90, 50, 90, 70, 82, 56, 76, 46, 67, 37, 58, 29, 46, 22 }),
	{ { 67, 34, 19, 21, "iron", 0.25, 45 } },
	{ "flat", { 67, 34, 6, 6, "white", 0.5 }, { 51, 16, 18, 4, "white", 0.5, 16 } }
)

icons["⚡"] = stack(
	poly("gold", { 36, 7, 72, 7, 58, 39, 80, 39, 33, 94, 43, 56, 21, 56 }),
	{ "flat", { 41, 31, 7, 30, "white", 0.5, 24 } }
)

icons["🗜️"] = {
	{ { 20, 50, 11, 66, "steel", 0.2 }, { 80, 50, 11, 66, "steel", 0.2 } },
	{ { 50, 17, 13, 20, "steel", 0.2 } },
	{ { 50, 7, 46, 9, "red", 0.5 } },
	{ { 50, 27, 76, 13, "iron", 0.2 } },
	{ { 50, 67, 44, 28, "wood", 0.08 } },
	{ "flat", { 50, 67, 44, 3, "brown", 0 }, { 50, 67, 4, 28, "brown", 0 } },
	{ { 50, 49, 54, 11, "gold", 0.25 } },
	{ { 50, 87, 82, 14, "iron", 0.2 } },
}

icons["👷"] = {
	{ { 50, 87, 64, 28, "blue", 0.35 } },
	{ "flat", { 50, 88, 22, 22, "orange", 0.15 }, { 36, 82, 7, 18, "iron", 0.3 }, { 64, 82, 7, 18, "iron", 0.3 } },
	{ { 50, 55, 46, 46, "tan", 0.5 } },
	{ { 50, 27, 52, 34, "gold", 0.48 } },
	{ { 50, 40, 74, 12, "gold", 0.5 } },
	{ "flat", { 50, 23, 9, 24, "amber", 0.4 } },
	{ "flat", { 40, 58, 7, 9, "black", 0.5 }, { 60, 58, 7, 9, "black", 0.5 }, { 50, 70, 18, 4, "brown", 0.5 } },
}

icons["⚙️"] = {
	{
		{ 50, 50, 19, 86, "steel", 0.2 },
		{ 50, 50, 19, 86, "steel", 0.2, 45 },
		{ 50, 50, 19, 86, "steel", 0.2, 90 },
		{ 50, 50, 19, 86, "steel", 0.2, 135 },
		{ 50, 50, 62, 62, "steel", 0.5 },
	},
	{ { 50, 50, 30, 30, "iron", 0.5 } },
	{ "flat", { 50, 50, 12, 12, "dark", 0.5 } },
}

icons["🔥"] = stack(
	poly("orange", { 50, 6, 62, 21, 68, 33, 75, 26, 83, 46, 85, 62, 80, 77, 68, 89, 50, 94, 32, 89, 20, 77, 15, 62, 18, 47, 27, 31, 33, 45, 43, 31 }),
	{ smooth("gold", { 51, 41, 62, 55, 68, 70, 65, 82, 50, 90, 36, 84, 32, 72, 36, 60, 42, 66, 47, 53 }) },
	{ "flat", { 50, 79, 19, 21, "cream", 0.5 } }
)

icons["🛒"] = {
	{ { 17, 25, 24, 9, "red", 0.5, 18 }, { 27, 40, 9, 34, "iron", 0.4, -18 } },
	{ { 55, 46, 62, 36, "red", 0.14 } },
	{ "flat", { 55, 39, 62, 4, "cream", 0 }, { 40, 48, 4, 32, "cream", 0 }, { 55, 48, 4, 32, "cream", 0 }, { 70, 48, 4, 32, "cream", 0 } },
	{ { 53, 68, 54, 8, "iron", 0.5 } },
	{ { 36, 83, 21, 21, "black", 0.5 } },
	{ { 72, 83, 21, 21, "black", 0.5 } },
	{ "flat", { 36, 83, 7, 7, "steel", 0.5 }, { 72, 83, 7, 7, "steel", 0.5 } },
}

icons["💰"] = {
	{ { 36, 17, 20, 18, "burlap", 0.35, -30 }, { 60, 17, 20, 18, "burlap", 0.35, 30 }, { 48, 22, 22, 18, "burlap", 0.25 } },
	{ { 46, 63, 70, 64, "burlap", 0.45 }, { 48, 40, 34, 22, "burlap", 0.3 } },
	{ { 48, 32, 42, 9, "red", 0.5 } },
	{ { 46, 65, 34, 34, "gold", 0.5 } },
	{ "flat", { 46, 65, 20, 20, "amber", 0.5 }, { 46, 65, 6, 14, "gold", 0.4 } },
	{ { 80, 90, 32, 12, "gold", 0.5 } },
	{ { 82, 79, 32, 12, "gold", 0.5 } },
}

icons["🏠"] = {
	{ { 71, 24, 13, 28, "brown", 0.15 } },
	{ { 50, 44, 54, 54, "red", 0.08, 45 } },
	{ { 50, 70, 64, 46, "cream", 0.08 } },
	{ { 50, 79, 19, 28, "brown", 0.3 } },
	{ { 28, 66, 13, 13, "sky", 0.15 }, { 72, 66, 13, 13, "sky", 0.15 } },
	{ "flat", { 55, 80, 4, 4, "gold", 0.5 }, { 50, 36, 14, 14, "cream", 0.5 } },
}

-- Étal de la ferme : poteaux, comptoir garni, auvent rayé
icons["etal"] = {
	{ { 17, 62, 8, 60, "brown", 0.2 }, { 83, 62, 8, 60, "brown", 0.2 } },
	{ { 32, 59, 17, 18, "cream", 0.5 }, { 50, 57, 17, 22, "wheat", 0.45 }, { 68, 59, 19, 18, "crust", 0.5 } },
	{ { 50, 81, 76, 28, "wood", 0.1 } },
	{ { 50, 68, 88, 11, "tan", 0.25 } },
	{ "flat", { 50, 83, 76, 3, "brown", 0 }, { 50, 86, 15, 15, "gold", 0.5 } },
	{ { 50, 22, 84, 24, "red", 0.12 }, { 14, 35, 18, 18, "red", 0.5 }, { 32, 35, 18, 18, "cream", 0.5 }, { 50, 35, 18, 18, "red", 0.5 }, { 68, 35, 18, 18, "cream", 0.5 }, { 86, 35, 18, 18, "red", 0.5 } },
	{ "flat", { 32, 24, 17, 26, "cream", 0 }, { 68, 24, 17, 26, "cream", 0 } },
}

-- Deux amis côte à côte et un « plus » : le bouton pour inviter
icons["amis"] = {
	{ { 30, 80, 44, 36, "blue", 0.45 } },
	{ { 30, 45, 32, 32, "tan", 0.5 } },
	{ { 64, 84, 48, 32, "orange", 0.45 } },
	{ { 64, 51, 34, 34, "tan", 0.5 } },
	{ "flat", { 24, 45, 4, 6, "black", 0.5 }, { 35, 45, 4, 6, "black", 0.5 }, { 58, 51, 4, 6, "black", 0.5 }, { 70, 51, 4, 6, "black", 0.5 } },
	{ { 80, 20, 34, 34, "green", 0.5 } },
	{ "flat", { 80, 20, 20, 6, "white", 0.4 }, { 80, 20, 6, 20, "white", 0.4 } },
}

icons["✋"] = {
	{
		{ 53, 66, 46, 44, "tan", 0.3 },
		{ 36, 42, 12, 40, "tan", 0.5 },
		{ 48, 35, 12, 46, "tan", 0.5 },
		{ 60, 37, 12, 44, "tan", 0.5 },
		{ 72, 46, 11, 34, "tan", 0.5 },
		{ 24, 62, 13, 34, "tan", 0.5, -44 },
	},
	{ "flat", { 42, 45, 2, 24, "wood", 0.5 }, { 54, 43, 2, 26, "wood", 0.5 }, { 66, 49, 2, 20, "wood", 0.5 } },
	{ { 53, 90, 48, 12, "blue", 0.3 } },
}

-- Trois traits : le bouton qui déplie le menu
icons["menu"] = {
	{ "flat", { 50, 25, 70, 14, "plum", 0.5 }, { 50, 50, 70, 14, "plum", 0.5 }, { 50, 75, 70, 14, "plum", 0.5 } },
}

-- Deux chemins qui se croisent : les livraisons
icons["🔀"] = stack(
	tube("gold", 10, { 10, 70, 32, 70, 64, 30, 78, 30 }),
	tube("gold", 10, { 10, 30, 32, 30, 64, 70, 78, 70 }),
	poly("gold", { 76, 14, 96, 30, 76, 46 }),
	poly("gold", { 76, 54, 96, 70, 76, 86 })
)

icons["🔔"] = {
	{ { 50, 84, 24, 18, "amber", 0.5 } },
	{ { 50, 14, 14, 14, "gold", 0.5 }, { 50, 42, 52, 54, "gold", 0.5 }, { 50, 56, 52, 34, "gold", 0.1 }, { 50, 73, 76, 14, "gold", 0.5 } },
	{ "flat", { 36, 46, 7, 28, "cream", 0.5 } },
}

icons["🔊"] = stack(
	{ { 22, 50, 26, 32, "steel", 0.2 } },
	poly("steel", { 26, 40, 54, 16, 54, 84, 26, 60 }),
	tube("sky", 6, { 66, 36, 72, 50, 66, 64 }),
	tube("sky", 6, { 79, 24, 88, 50, 79, 76 })
)

icons["🎵"] = stack(
	tube("blue", 8, { 36, 72, 36, 24, 79, 14, 79, 62 }),
	{ { 26, 74, 28, 21, "blue", 0.5 } },
	{ { 69, 65, 28, 21, "blue", 0.5 } }
)

-- Boosts de serveur, packs et titres
icons["🎉"] = stack(
	poly("orange", { 9, 91, 27, 36, 64, 73 }),
	{ "flat", { 31, 63, 7, 40, "gold", 0.5, 45 }, { 20, 77, 6, 20, "gold", 0.5, 45 } },
	{ { 45.5, 54.5, 57, 15, "amber", 0.5, 45 } },
	tube("blue", 6, { 54, 40, 52, 26, 60, 20, 57, 8 }, 3.5),
	tube("green", 6, { 62, 48, 76, 50, 81, 41, 93, 44 }, 3.5),
	{ { 74, 26, 13, 13, "red", 0.2, 20 }, { 36, 18, 11, 11, "gold", 0.5 }, { 87, 66, 11, 11, "gold", 0.5 }, { 88, 13, 12, 12, "sky", 0.2, 40 }, { 74, 74, 10, 10, "red", 0.2, 15 } }
)

icons["👑"] = stack(
	poly("gold", { 11, 32, 32, 52, 50, 20, 68, 52, 89, 32, 81, 82, 19, 82 }),
	{ { 11, 30, 13, 13, "gold", 0.5 }, { 50, 17, 15, 15, "gold", 0.5 }, { 89, 30, 13, 13, "gold", 0.5 } },
	{ { 50, 82, 66, 13, "amber", 0.4 } },
	{ "flat", { 27, 56, 6, 22, "cream", 0.5, -10 } },
	{ { 50, 60, 15, 15, "red", 0.5 }, { 69, 64, 11, 11, "blue", 0.5 }, { 33, 64, 11, 11, "blue", 0.5 } }
)

-- Cœur bien rond, avec un reflet
local function heart(): { number }
	local points = {}
	for i = 0, 27 do
		local t = i / 28 * 2 * math.pi
		table.insert(points, 50 + 42 * math.sin(t) ^ 3)
		table.insert(points, 45 - 2.7 * (13 * math.cos(t) - 5 * math.cos(2 * t) - 2 * math.cos(3 * t) - math.cos(4 * t)))
	end
	return points
end
icons["❤️"] = stack(
	{ "flat", { 30, 35, 38, 38, "pink", 0.5 }, { 70, 35, 38, 38, "pink", 0.5 }, { 50, 50, 44, 44, "pink", 0.1, 45 } }, -- sous les bandes, pour qu'aucun jour ne se voie
	poly("pink", heart()),
	{ "flat", { 23, 31, 9, 20, "white", 0.5, 28 }, { 19, 46, 7, 7, "white", 0.5 } }
)

-- Coup de vent : trois souffles enroulés au bout
icons["💨"] = stack(
	tube("sky", 9, { 10, 36, 58, 36, 68, 31, 71, 22, 65, 14, 55, 14, 50, 21 }),
	tube("white", 9, { 10, 72, 50, 72, 59, 77, 61, 85, 54, 91, 46, 88 }),
	tube("sky", 9, { 18, 54, 76, 54, 87, 59, 91, 69, 85, 78, 75, 77, 71, 70 })
)

icons["🌧️"] = stack(
	{ { 26, 50, 32, 30, "steel", 0.5 }, { 73, 48, 36, 34, "steel", 0.5 }, { 48, 34, 44, 42, "steel", 0.5 }, { 50, 53, 70, 24, "steel", 0.5 } },
	{ "flat", { 42, 22, 20, 7, "white", 0.5, -22 }, { 20, 44, 11, 6, "white", 0.5, -28 } },
	{ { 27, 79, 9, 20, "blue", 0.5, 14 }, { 50, 85, 9, 20, "blue", 0.5, 14 }, { 73, 79, 9, 20, "blue", 0.5, 14 } }
)

-- Grand soleil : huit rayons autour d'un disque
icons["soleil"] = {
	{ { 87, 50, 20, 11, "amber", 0.5, 0 }, { 76.2, 76.2, 20, 11, "amber", 0.5, 45 }, { 50, 87, 20, 11, "amber", 0.5, 90 }, { 23.8, 76.2, 20, 11, "amber", 0.5, 135 }, { 13, 50, 20, 11, "amber", 0.5, 180 }, { 23.8, 23.8, 20, 11, "amber", 0.5, 225 }, { 50, 13, 20, 11, "amber", 0.5, 270 }, { 76.2, 23.8, 20, 11, "amber", 0.5, 315 } },
	{ { 50, 50, 54, 54, "gold", 0.5 } },
	{ "flat", { 40, 40, 13, 9, "white", 0.5, -40 } },
}

icons["🏅"] = stack(
	poly("blue", { 22, 6, 44, 6, 60, 42, 40, 48 }),
	poly("red", { 78, 6, 56, 6, 40, 42, 60, 48 }),
	{ { 50, 66, 56, 56, "gold", 0.5 } },
	{ "flat", { 50, 66, 42, 42, "amber", 0.5 }, { 50, 66, 37, 37, "gold", 0.5 } },
	poly("cream", { 50, 49, 55, 60, 67, 61.5, 58, 70, 60.5, 82, 50, 76, 39.5, 82, 42, 70, 33, 61.5, 45, 60 })
)

icons["🌍"] = stack(
	{ { 50, 50, 80, 80, "blue", 0.5 } },
	smooth("green", { 24, 34, 40, 20, 52, 28, 46, 42, 34, 50, 22, 46 }),
	smooth("green", { 54, 50, 74, 44, 80, 58, 66, 76, 54, 70 }),
	{ "flat", { 34, 24, 14, 6, "sky", 0.5, -30 } }
)

icons["⭐"] = poly("gold", { 50, 8, 62, 36, 93, 39, 70, 59, 76, 89, 50, 74, 24, 89, 30, 59, 7, 39, 38, 36 })

icons["🔨"] = stack(
	tube("wood", 12, { 22, 84, 56, 46 }),
	{ { 62, 36, 58, 28, "steel", 0.15, 42 } },
	{ "flat", { 60, 30, 36, 6, "white", 0.5, 42 } }
)

-- Faucille : manche court et lame en croissant
icons["faucille"] = stack(
	tube("wood", 9, { 12, 90, 28, 66 }),
	{ "flat", { 15, 85, 3, 12, "tan", 0.5, 35 } },
	poly("steel", { 23, 65, 20, 51, 22, 37, 30, 25, 42, 17, 56, 14, 70, 17, 82, 25, 90, 37, 92, 51, 89, 65, 87, 63, 88, 52, 84, 41, 76, 33, 66, 29, 54, 29, 44, 33, 36, 41, 32, 52, 33, 63 }),
	{ "flat", { 46, 18, 22, 4, "white", 0.5, -14 }, { 27, 41, 4, 16, "white", 0.5, 12 } },
	{ { 28, 65, 13, 13, "iron", 0.25, 45 } },
	{ "flat", { 28, 65, 4, 4, "white", 0.5 } }
)

-- Semoir : trémie pleine de graines sur sa roue, poussé par son manche ; les graines tombent derrière
icons["semoir"] = stack(
	{ { 50, 93, 86, 6, "brown", 0.5 } },
	tube("wood", 7, { 12, 16, 46, 50 }),
	{ { 13, 15, 16, 10, "red", 0.5, 45 } },
	{ { 63, 66, 9, 18, "iron", 0.2 } },
	poly("red", { 38, 30, 88, 30, 78, 60, 48, 60 }),
	{ "flat", { 63, 31, 46, 5, "brown", 0.3 }, { 52, 30, 9, 7, "tan", 0.5 }, { 63, 29, 9, 7, "tan", 0.5 }, { 74, 30, 9, 7, "tan", 0.5 } },
	{ "flat", { 50, 44, 4, 22, "white", 0.5, 18 } },
	{ { 63, 77, 30, 30, "iron", 0.5 } },
	{ { 63, 77, 10, 10, "steel", 0.5 } },
	{ "flat", { 38, 76, 6, 9, "tan", 0.5, 20 }, { 30, 86, 6, 9, "tan", 0.5, 20 } }
)

-- Lune : la nuit, quand le joueur n'est pas là
icons["🌙"] = stack(
	poly("gold", { 65, 17, 53, 13, 39, 13, 27, 17, 17, 26, 10, 37, 8, 50, 10, 63, 17, 74, 27, 83, 39, 87, 53, 87, 65, 83, 70, 71, 59, 72, 48, 69, 40, 62, 34, 53, 32, 42, 34, 31, 40, 22, 48, 15, 59, 12, 70, 13 }),
	{ "flat", { 17, 50, 5, 26, "white", 0.5 } },
	poly("gold", { 82, 30, 85, 38, 93, 41, 85, 44, 82, 52, 79, 44, 71, 41, 79, 38 })
)

-- Panneau « attention »
icons["attention"] = stack(poly("gold", { 50, 11, 93, 87, 7, 87 }), {
	{ "flat", { 50, 48, 10, 27, "dark", 0.5 }, { 50, 73, 11, 11, "dark", 0.5 } },
})

-- Les icônes d'un texte, si tous ses mots en sont : « 🌾 🥚 🍞 » en donne trois
function Dessins.split(text: string): { string }?
	local keys = {}
	for word in string.gmatch(text, "%S+") do
		if not icons[word] then
			return nil
		end
		table.insert(keys, word)
	end
	return if #keys > 0 then keys else nil
end

return Dessins
