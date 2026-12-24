-- Ce que les villageois ont en main : panier, arrosoir, canne, parapluie. Une seule pièce chacun, toujours d'aplomb : son origine
-- est la main qui le tient.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Palette = require(ReplicatedStorage.Shared.Palette)
local Figurine = require(script.Parent.Figurine)

local Accessoires = {}

local C = Palette.couleurs
local clair, sombre = Palette.clair, Palette.sombre
local V, CF = Vector3.new, CFrame.new
local rad = math.rad

Accessoires.CANNE = 1.9 -- de la main au bout ferré, en studs
Accessoires.POMME = CF(0, -0.3, -1.35) * CFrame.Angles(rad(42), 0, 0) -- la pomme de l'arrosoir : l'eau en part vers -Z

-- La toile du parapluie, du bord à la pointe : rayon, hauteur
local PANS = 8
local TOILE = { { 2.75, 3.12 }, { 1.7, 3.86 }, { 0, 4.2 } }

local dessins: { [string]: (l: any, color: Color3) -> () } = {
	-- Panier d'osier plein de légumes, tenu par son anse
	basket = function(l)
		l:tube({ V(0, -0.8, -0.7), V(0, -0.24, -0.54), V(0, 0, 0), V(0, -0.24, 0.54), V(0, -0.8, 0.7) }, 0.13, C.boisClair, { rayon = 0.3, segments = 3, pans = 5, uni = true })
		l:pave(V(1.06, 0.62, 1.46), CF(0, -1.02, 0) * CFrame.Angles(math.pi, 0, 0), C.boisClair, { arete = 0.1, haut = { 0.82, 0.86 } })
		l:pave(V(1.16, 0.16, 1.56), CF(0, -0.74, 0), C.bois, { arete = 0.05 })
		for i, food in { { -0.22, -0.38, C.rouge }, { 0.22, -0.32, C.orange }, { -0.1, 0.08, C.feuille }, { 0.26, 0.24, C.rouge }, { -0.22, 0.46, C.orange } } do
			l:pave(V(0.42, 0.38, 0.42), CF(food[1], -0.6 + (i % 2) * 0.05, food[2]) * CFrame.Angles(0.3, i, 0.2), food[3], { arete = 0.13 })
		end
	end,
	-- Arrosoir turquoise, à pomme jaune
	can = function(l)
		local dark = sombre(C.turquoise, 0.25)
		l:tronc(0.92, 1.02, 0.86, CF(0, -0.92, 0.1), C.turquoise, 10)
		l:cylindre(0.12, 1.08, CF(0, -1.28, 0.1), dark, 10, { uni = true })
		l:cylindre(0.12, 0.96, CF(0, -0.52, 0.1), clair(C.turquoise, 0.25), 10, { uni = true })
		l:tube({ V(0, -0.5, 0.5), V(0, -0.06, 0.4), V(0, 0, 0), V(0, -0.14, -0.28), V(0, -0.5, -0.32) }, 0.14, dark, { rayon = 0.18, segments = 3, pans = 5, uni = true })
		l:tube({ V(0, -1.12, -0.32), V(0, -0.82, -0.86), V(0, -0.42, -1.22) }, 0.2, C.turquoise, { pans = 6, uni = true })
		l:tronc(0.18, 0.24, 1.9, CF(0, -0.37, -1.27) * CFrame.Angles(rad(-48), 0, 0), C.jaune, 8, { uni = true })
	end,
	-- Canne à crosse, bout ferré
	cane = function(l)
		l:tube({ V(0, -0.12, 0.42), V(0, 0.08, 0.36), V(0, 0.14, 0.14), V(0, 0.02, -0.04), V(0, -0.4, -0.04), V(0, -Accessoires.CANNE + 0.1, 0) }, 0.18, C.bois, { rayon = 0.14, segments = 3, pans = 6 })
		l:cylindre(0.2, 0.24, CF(0, -Accessoires.CANNE + 0.1, 0), C.fer, 6, { uni = true })
	end,
	-- Parapluie de deux couleurs, manche à crosse
	umbrella = function(l, color)
		l:tube({ V(0.24, -0.62, 0), V(0.12, -0.78, 0), V(0, -0.62, 0), V(0, 4.2, 0) }, 0.13, C.boisSombre, { rayon = 0.1, segments = 2, pans = 5 })
		l:pave(V(0.18, 0.3, 0.18), CF(0, 4.3, 0), C.jaune, { arete = 0.05 })
		local function point(ring: number, i: number): Vector3
			local angle = (i + 0.5) / PANS * math.pi * 2
			return V(math.cos(angle) * TOILE[ring][1], TOILE[ring][2], math.sin(angle) * TOILE[ring][1])
		end
		for i = 0, PANS - 1 do
			local tone = if i % 2 == 0 then color else clair(C.creme, 0.3)
			local out = point(1, i) + point(1, i + 1)
			out = V(out.X, 6, out.Z)
			for ring = 1, #TOILE - 1 do
				local outside = { point(ring, i), point(ring, i + 1), point(ring + 1, i + 1) }
				if TOILE[ring + 1][1] > 0 then
					table.insert(outside, point(ring + 1, i))
				end
				l:face(outside, out, clair(tone, (ring - 1) * 0.12))
				-- Le dessous, à l'ombre
				local inside = {}
				for k, spot in outside do
					inside[k] = spot - V(0, 0.05, 0)
				end
				l:face(inside, -out, sombre(tone, 0.3))
			end
		end
	end,
}

-- name : l'un de ces quatre objets, ou rien si c'en est un autre ; color : celle du parapluie
function Accessoires.build(parent: Instance?, name: string?, color: Color3?, scale: number): (Model?, { Figurine.Piece })
	local draw = dessins[name or ""]
	if not draw then
		return nil, {}
	end
	local tone = color or C.rouge
	local model = Instance.new("Model")
	model.Name = "Accessoire"
	local pieces: { Figurine.Piece } = {}
	Figurine.mouler(pieces, model, "main", `objet:{name}:{if name == "umbrella" then tone:ToHex() else ""}`, function(l)
		draw(l, tone)
	end, CF(), scale, true)
	model.Parent = parent
	return model, pieces
end

-- De quoi ouvrir un parapluie et le refermer : sa toile s'écarte du manche, de 0, roulée, à 1
function Accessoires.toile(pieces: { Figurine.Piece }): (number) -> ()
	local full: { { size: Vector3, offset: CFrame } } = {}
	for i, piece in pieces do
		full[i] = { size = piece.part.Size, offset = piece.offset }
	end
	return function(amount)
		local wide = 0.12 + 0.88 * amount
		local spread = V(wide, 1, wide)
		for i, piece in pieces do
			piece.part.Size = full[i].size * spread
			piece.offset = CF(full[i].offset.Position * spread) * full[i].offset.Rotation
		end
	end
end

return Accessoires
