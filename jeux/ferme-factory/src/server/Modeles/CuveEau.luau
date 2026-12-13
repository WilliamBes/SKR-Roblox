-- Cuve à eau : tonneau bleu à pans cerclé d'acier, dans un bâti de bois posé sur une palette,
-- avec sa plaque et son robinet à volant rouge. Les cuves s'empilent sur les traverses du haut.
-- cf : au sol, au centre ; le robinet regarde vers -Z.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Palette = require(ReplicatedStorage.Shared.Palette)
local Bloc = require(script.Parent.Bloc)

local CuveEau = {}

local C = Palette.couleurs
local WOOD = Enum.Material.Wood
local METAL = Enum.Material.Metal

CuveEau.WIDTH = 6
CuveEau.DEPTH = 5.4
CuveEau.HEIGHT = 6.3 -- palette comprise, bouchon non compris

local FOOT = 0.75 -- hauteur de la palette
local TANK = 4.8 -- diamètre du tonneau
local BODY = 4.7 -- hauteur du tonneau

function CuveEau.build(parent: Instance, cf: CFrame)
	local model = Bloc.model(parent, "CuveEau")
	local width, depth = CuveEau.WIDTH, CuveEau.DEPTH

	local function solid(size: Vector3, at: CFrame, color: Color3, material: Enum.Material?): Part
		return Bloc.part(model, size, cf * at, color, material)
	end
	local function detail(size: Vector3, at: CFrame, color: Color3, material: Enum.Material?): Part
		return Bloc.ghost(Bloc.part(model, size, cf * at, color, material))
	end
	local function round(height: number, diameter: number, at: CFrame, color: Color3, material: Enum.Material?): BasePart
		return Bloc.ghost(Bloc.cylinder(model, height, diameter, cf * at, color, material))
	end
	local function metal(part: BasePart)
		part.Reflectance = 0.08
	end

	-- Palette : trois semelles et cinq planches
	for _, x in { -1, 0, 1 } do
		solid(Vector3.new(1.05, 0.5, depth), CFrame.new(x * (width / 2 - 0.55), 0.25, 0), C.boisSombre, WOOD)
	end
	for i = -2, 2 do
		solid(Vector3.new(1.16, 0.25, depth), CFrame.new(i * 1.21, 0.62, 0), C.bois:Lerp(C.boisClair, (i * 3 % 5) / 4), WOOD)
	end

	-- Bâti : quatre poteaux, quatre traverses et une écharpe de chaque côté
	local post = CuveEau.HEIGHT - FOOT
	local halfWidth, halfDepth = width / 2 - 0.25, depth / 2 - 0.25
	for _, x in { -halfWidth, halfWidth } do
		for _, z in { -halfDepth, halfDepth } do
			Bloc.box(model, Vector3.new(0.4, post, 0.4), cf * CFrame.new(x, FOOT + post / 2, z), C.bois, WOOD)
		end
		detail(Vector3.new(0.3, 0.3, depth - 0.5), CFrame.new(x, CuveEau.HEIGHT - 0.15, 0), C.boisClair, WOOD)
		detail(Vector3.new(0.14, 6.6, 0.28), CFrame.new(x, FOOT + post / 2, 0) * CFrame.Angles(math.atan2(2 * halfDepth, post), 0, 0), C.boisClair, WOOD)
	end
	for _, z in { -halfDepth, halfDepth } do
		solid(Vector3.new(width - 0.1, 0.3, 0.3), CFrame.new(0, CuveEau.HEIGHT - 0.15, z), C.boisClair, WOOD)
	end

	-- Tonneau et ses cerclages
	local body = Bloc.cylinder(model, BODY, TANK, cf * CFrame.new(0, FOOT + BODY / 2, 0), C.bleu)
	body.Name = "Cuve"
	for i = 0, 2 do
		metal(round(0.28, TANK + 0.22, CFrame.new(0, FOOT + 0.45 + i * 1.9, 0), C.acier, METAL))
	end

	-- Couvercle en pente, col et bouchon jaune
	local top = FOOT + BODY
	Bloc.ghost(Bloc.taper(model, 0.7, TANK + 0.3, 0.35, cf * CFrame.new(0, top + 0.35, 0), C.bleuClair, nil, 12))
	round(0.16, 1.4, CFrame.new(0, top + 0.76, 0), C.acier, METAL)
	round(0.3, 0.9, CFrame.new(0, CuveEau.HEIGHT + 0.08, 0), C.jaune)

	-- Plaque à la goutte d'eau
	local face = -TANK / 2 * math.cos(math.pi / 12)
	detail(Vector3.new(1.5, 1.5, 0.08), CFrame.new(0, 4.05, face - 0.02), C.boisSombre, WOOD)
	Bloc.paint(detail(Vector3.new(1.24, 1.24, 0.08), CFrame.new(0, 4.05, face - 0.08), C.creme), "💧", Enum.NormalId.Front)

	-- Robinet : tuyau à pans, bride, bec et volant rouge
	local lay = CFrame.Angles(math.rad(90), 0, 0)
	metal(round(0.7, 0.5, CFrame.new(0, 1.8, face - 0.3) * lay, C.acier, METAL))
	round(0.16, 0.9, CFrame.new(0, 1.8, face - 0.05) * lay, C.fer, METAL)
	round(0.5, 0.36, CFrame.new(0, 1.5, face - 0.55), C.acier, METAL)
	detail(Vector3.new(0.14, 0.3, 0.14), CFrame.new(0, 2.15, face - 0.45), C.fer, METAL)
	for _, turn in { 0, math.pi / 2 } do
		Bloc.ghost(Bloc.box(model, Vector3.new(0.8, 0.14, 0.18), cf * CFrame.new(0, 2.34, face - 0.45) * CFrame.Angles(0, turn + 0.4, 0), C.rouge))
	end
end

return CuveEau
