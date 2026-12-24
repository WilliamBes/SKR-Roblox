-- Motifs des vêtements, façon dessin animé (voir direction-artistique.md) : carreaux, rayures, pois, surpiqûres. Ils sont posés dans
-- le moule du personnage, à plat sur les faces d'un pavé : ils ne coûtent ni pièce, ni cadre, ni image à mettre en ligne.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Moule = require(ReplicatedStorage.Shared.Moule)
local Palette = require(ReplicatedStorage.Shared.Palette)

local Textures = {}

local C = Palette.couleurs
local V, CF = Vector3.new, CFrame.new
local COUCHE = 0.01 -- écart entre deux motifs superposés, en studs

-- Le pavé à habiller, comme on l'a donné au moule. edge : largeur de son arête
export type Pave = { size: Vector3, cf: CFrame, edge: number, color: Color3 }
-- Une face à plat, vue de l'extérieur : x vers la droite et y vers le bas, depuis son coin haut gauche
type Toile = { couche: any, cf: CFrame, width: number, height: number, color: Color3, low: Color3, high: Color3 }

-- Tours, en degrés, pour regarder chaque face
local FACES = { avant = 0, gauche = 90, arriere = 180, droite = -90 }
local TOUTES = { "avant", "gauche", "arriere", "droite" }

local function toile(couche: any, pave: Pave, face: string): Toile
	local size, edge = pave.size, pave.edge
	local flank = face == "gauche" or face == "droite"
	return {
		couche = couche,
		cf = pave.cf * CFrame.Angles(0, math.rad(FACES[face]), 0) * CF(0, 0, -(if flank then size.X else size.Z) / 2),
		width = (if flank then size.Z else size.X) - edge * 2,
		height = size.Y - edge * 2,
		color = pave.color,
		-- La même ombre que celle du pavé, du bas vers le haut de la face
		low = Moule.ombre(edge / size.Y),
		high = Moule.ombre(1 - edge / size.Y),
	}
end

-- Rectangle depuis le coin haut gauche ; rang : 1 contre le tissu, puis 2, 3… par-dessus
local function rect(t: Toile, x: number, y: number, width: number, height: number, color: Color3, rang: number)
	local left, right = t.width / 2 - x, t.width / 2 - x - width
	local top, bottom = t.height / 2 - y, t.height / 2 - y - height
	local function shade(at: number): Color3
		local by = t.high:Lerp(t.low, at / t.height)
		return Color3.new(color.R * by.R, color.G * by.G, color.B * by.B)
	end
	local up, down = shade(y), shade(y + height)
	local z = -rang * COUCHE
	t.couche:face({ t.cf * V(left, top, z), t.cf * V(right, top, z), t.cf * V(right, bottom, z), t.cf * V(left, bottom, z) }, t.cf.LookVector, color, nil, { up, up, down, down })
end

-- Gros points de couture le long d'une ligne droite, horizontale ou verticale
local function points(t: Toile, x: number, y: number, length: number, vertical: boolean)
	local step = 0.16
	for i = 0, math.floor(length / step) - 1 do
		if vertical then
			rect(t, x, y + i * step, 0.045, step * 0.6, C.paille, 4)
		else
			rect(t, x + i * step, y, step * 0.6, 0.045, C.paille, 4)
		end
	end
end

-- Larges carreaux : bandes sombres croisées et liserés jaunes
local function carreaux(t: Toile)
	local dark = Palette.sombre(C.rouge, 0.55)
	local band, cross, thread = t.color:Lerp(dark, 0.5), t.color:Lerp(dark, 0.75), t.color:Lerp(C.jaune, 0.75)
	local columns = {}
	for x = 0.06, t.width, 0.42 do
		local wide = math.min(0.18, t.width - x)
		table.insert(columns, { x, wide })
		rect(t, x, 0, wide, t.height, band, 1)
		if x + 0.31 < t.width then
			rect(t, x + 0.27, 0, 0.04, t.height, thread, 1)
		end
	end
	for y = 0.06, t.height, 0.42 do
		local tall = math.min(0.18, t.height - y)
		rect(t, 0, y, t.width, tall, band, 2)
		for _, column in columns do
			rect(t, column[1], y, column[2], tall, cross, 3)
		end
		if y + 0.31 < t.height then
			rect(t, 0, y + 0.27, t.width, 0.04, thread, 2)
		end
	end
end

local function habiller(couche: any, pave: Pave, faces: { string }?, draw: (Toile) -> ())
	local list: { string } = faces or TOUTES
	for _, face in list do
		draw(toile(couche, pave, face))
	end
end

-- Chemise à larges carreaux
function Textures.plaid(couche: any, pave: Pave, faces: { string }?)
	habiller(couche, pave, faces, carreaux)
end

-- Tricot rayé en travers
function Textures.stripes(couche: any, pave: Pave, color: Color3, faces: { string }?)
	habiller(couche, pave, faces, function(t)
		for y = 0.12, t.height - 0.1, 0.4 do
			rect(t, 0, y, t.width, 0.2, color, 1)
		end
	end)
end

-- Tissu à pois, en quinconce
function Textures.dots(couche: any, pave: Pave, color: Color3, faces: { string }?)
	habiller(couche, pave, faces, function(t)
		local row = 0
		for y = 0.16, t.height - 0.08, 0.3 do
			row += 1
			for x = 0.16 + (row % 2) * 0.19, t.width - 0.06, 0.38 do
				t.couche:pastille(0.15, 0.15, t.cf * CF(t.width / 2 - x, t.height / 2 - y, -COUCHE), color, 7)
			end
		end
	end)
end

-- Toile de jean : grosses surpiqûres sur les côtés
function Textures.denim(couche: any, pave: Pave, faces: { string }?)
	habiller(couche, pave, faces, function(t)
		points(t, 0.04, 0.05, t.height - 0.05, true)
		points(t, t.width - 0.085, 0.05, t.height - 0.05, true)
	end)
end

-- Plastron : surpiqûre tout autour
function Textures.bib(couche: any, pave: Pave)
	habiller(couche, pave, { "avant" }, function(t)
		points(t, 0.06, 0.05, t.width - 0.1, false)
		points(t, 0.06, t.height - 0.09, t.width - 0.1, false)
		points(t, 0.04, 0.1, t.height - 0.16, true)
		points(t, t.width - 0.085, 0.1, t.height - 0.16, true)
	end)
end

-- Pièce rapportée sur un genou, à carreaux, cousue tout autour
function Textures.patch(couche: any, pave: Pave)
	habiller(couche, pave, { "avant" }, function(t)
		carreaux(t)
		points(t, 0.03, 0.02, t.width - 0.04, false)
		points(t, 0.03, t.height - 0.06, t.width - 0.04, false)
		points(t, 0.02, 0.05, t.height - 0.06, true)
		points(t, t.width - 0.06, 0.05, t.height - 0.06, true)
	end)
end

return Textures
