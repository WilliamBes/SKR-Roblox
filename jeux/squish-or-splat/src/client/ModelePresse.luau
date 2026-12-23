-- La presse d'un stand : deux colonnes, un chapeau, un plateau et une plaque qui descend. Un style par rebirth.
-- Repère : milieu du plateau à y = 0, le joueur est côté -Z.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Presses = require(ReplicatedStorage.Shared.Presses)

local ModelePresse = {}

ModelePresse.BED = 1.6 -- hauteur du dessus du plateau
ModelePresse.SIGN = Vector3.new(14, 2.9) -- largeur et hauteur du panneau du nom
ModelePresse.OPEN = 12.5 -- hauteur du dessous de la plaque, presse ouverte

local WHITE = Color3.new(1, 1, 1)
local DARK = Color3.fromRGB(38, 26, 58)
local NEON = Enum.Material.Neon

function ModelePresse.build(rebirths: number, vip: boolean, origin: CFrame): any
	local look = Presses[math.min(#Presses, rebirths + 1)]
	if vip then
		look = Presses[#Presses]
	end
	local model = Instance.new("Model")
	model.Name = "Presse"
	local moving: { { part: BasePart, offset: CFrame } } = {}
	local frame, trim, plate, bed = Color3.fromHex(look.frame), Color3.fromHex(look.trim), Color3.fromHex(look.plate), Color3.fromHex(look.bed)
	local shiny = if look.style == "gold" then Enum.Material.Foil else Enum.Material.SmoothPlastic

	local function add(shape: string, size: Vector3, offset: CFrame, color: Color3, material: Enum.Material?, moves: boolean?): BasePart
		local p = Instance.new("Part")
		if shape == "cyl" then
			p.Shape = Enum.PartType.Cylinder
			p.Size = Vector3.new(size.Y, size.X, size.X)
			offset = offset * CFrame.Angles(0, 0, math.pi / 2)
		else
			p.Size = size
			if shape == "ball" then
				local mesh = Instance.new("SpecialMesh")
				mesh.MeshType = Enum.MeshType.Sphere
				mesh.Parent = p
			end
		end
		p.CFrame = origin * offset
		p.Color = color
		p.Material = material or Enum.Material.SmoothPlastic
		p.TopSurface = Enum.SurfaceType.Smooth
		p.BottomSurface = Enum.SurfaceType.Smooth
		p.Anchored = true
		p.CanCollide = shape ~= "ball" and not moves
		p.CanTouch = false
		p.Parent = model
		if moves then
			table.insert(moving, { part = p, offset = offset })
		end
		return p
	end
	local function v(x, y, z)
		return Vector3.new(x, y, z)
	end
	local function at(x, y, z)
		return CFrame.new(x, y, z)
	end

	-- Plateau en trois marches
	add("cyl", v(13, 0.8, 0), at(0, 0.4, 0), DARK)
	add("cyl", v(11.5, 0.8, 0), at(0, 0.8, 0), bed, shiny)
	add("cyl", v(9.6, 0.5, 0), at(0, 1.35, 0), trim)
	add("cyl", v(8.4, 0.5, 0), at(0, 1.36, 0), bed:Lerp(WHITE, 0.25))
	for i = 1, 14 do
		local a = i / 14 * 2 * math.pi
		add("ball", v(0.7, 0.7, 0.7), at(math.sin(a) * 5.6, 1.1, math.cos(a) * 5.6), if i % 2 == 0 then trim else plate, NEON)
	end
	-- Colonnes
	for _, s in { -1, 1 } do
		add("cyl", v(2.4, 17, 0), at(s * 6.6, 8.6, 1.2), frame, shiny)
		add("cyl", v(3.4, 1.2, 0), at(s * 6.6, 0.8, 1.2), trim)
		add("cyl", v(3.0, 0.8, 0), at(s * 6.6, 16.2, 1.2), trim)
		for i = 0, 2 do
			add("cyl", v(2.6, 0.5, 0), at(s * 6.6, 4 + i * 4, 1.2), trim)
		end
		add("cyl", v(0.9, 17, 0), at(s * 4.9, 8.6, 2.6), Color3.fromRGB(214, 222, 238), Enum.Material.Metal)
	end
	-- Chapeau
	add("box", v(17, 4, 6), at(0, 18.6, 1.2), frame, shiny)
	add("cyl", v(4, 6, 0), at(-8.5, 18.6, 1.2) * CFrame.Angles(math.pi / 2, 0, 0), frame, shiny)
	add("cyl", v(4, 6, 0), at(8.5, 18.6, 1.2) * CFrame.Angles(math.pi / 2, 0, 0), frame, shiny)
	-- Enseigne : cadre épais, fond sombre en retrait où s'écrit le nom, ampoules tout autour
	local w, h = ModelePresse.SIGN.X, ModelePresse.SIGN.Y
	add("box", v(w + 0.4, h + 0.4, 0.5), at(0, 18.7, -2.3), DARK)
	for _, s in { -1, 1 } do
		add("box", v(w + 1, 0.8, 1), at(0, 18.7 + s * (h / 2 + 0.4), -2.4), trim, shiny)
		add("cyl", v(0.8, h + 0.8, 0), at(s * (w / 2 + 0.5), 18.7, -2.5), trim, shiny)
		for _, t in { -1, 1 } do
			add("ball", v(1.5, 1.5, 1.3), at(s * (w / 2 + 0.5), 18.7 + t * (h / 2 + 0.4), -2.5), plate, shiny)
		end
		for i = -4, 4 do
			add("ball", v(0.55, 0.55, 0.45), at(i * 1.55, 18.7 + s * (h / 2 + 0.4), -2.95), if i % 2 == 0 then WHITE else plate, NEON)
		end
	end
	-- Piston et plaque
	add("cyl", v(2.6, 12, 0), at(0, 8.4, 0), Color3.fromRGB(214, 222, 238), Enum.Material.Metal, true)
	add("cyl", v(3.6, 1.2, 0), at(0, 2.4, 0), trim, nil, true)
	add("cyl", v(9.4, 1.5, 0), at(0, 1.15, 0), plate, shiny, true)
	add("cyl", v(9.9, 0.45, 0), at(0, 0.9, 0), trim, nil, true)
	add("cyl", v(8.6, 0.4, 0), at(0, 0.2, 0), DARK, nil, true)
	-- Un visage sur la plaque : la presse est un personnage
	for _, s in { -1, 1 } do
		add("ball", v(1.5, 1.7, 0.7), at(s * 1.7, 1.7, -4.4), WHITE, nil, true)
		add("ball", v(0.8, 1.0, 0.5), at(s * 1.6, 1.6, -4.75), DARK, nil, true)
		add("ball", v(0.3, 0.35, 0.2), at(s * 1.6 - 0.15, 1.9, -4.98), WHITE, nil, true)
		add("box", v(1.7, 0.35, 0.5), at(s * 1.7, 2.65, -4.5) * CFrame.Angles(0, 0, math.rad(s * 16)), DARK, nil, true)
	end

	local style = look.style
	if style == "bolts" then
		add("cyl", v(3, 2.4, 0), at(0, 21.6, 1.2), trim)
		add("ball", v(2.6, 2.6, 2.6), at(0, 23.6, 1.2), plate, NEON)
	elseif style == "candy" then
		for _, s in { -1, 1 } do
			for i = 0, 6 do
				add("cyl", v(2.65, 0.9, 0), at(s * 6.6, 2.4 + i * 2, 1.2) * CFrame.Angles(0, 0, math.rad(14)), if i % 2 == 0 then plate else WHITE)
			end
			for k = 0, 3 do
				add("cyl", v(5.4 - k * 1.3, 1.2 + k * 0.15, 0), at(s * 6.6, 23.5, 1.2) * CFrame.Angles(math.pi / 2, 0, 0), if k % 2 == 0 then plate else WHITE)
			end
		end
		add("ball", v(4.5, 3.4, 4), at(0, 21.8, 1.2), WHITE)
		add("ball", v(1.8, 1.8, 1.8), at(0, 23.9, 1.2), plate)
	elseif style == "robo" then
		add("box", v(6, 3.6, 5), at(0, 22.4, 1.2), trim)
		for _, s in { -1, 1 } do
			add("ball", v(1.7, 1.7, 0.8), at(s * 1.5, 22.6, -1.4), plate, NEON)
			add("cyl", v(0.35, 3, 0), at(s * 3.4, 24.6, 1.2) * CFrame.Angles(0, 0, math.rad(s * -18)), WHITE)
			add("ball", v(1, 1, 1), at(s * 3.9, 26.1, 1.2), Color3.fromHex("ff3d5e"), NEON)
			add("box", v(0.5, 14, 0.4), at(s * 6.6, 9, -0.1), Color3.fromHex("38f2ff"), NEON)
		end
		add("box", v(3, 0.6, 0.6), at(0, 21.2, -1.4), Color3.fromHex("38f2ff"), NEON)
	elseif style == "monster" then
		for _, s in { -1, 1 } do
			for k = 0, 4 do
				add("ball", v(2.6 - k * 0.45, 2.2, 2.6 - k * 0.45), at(s * (6 + k * 0.75), 21 + k * 1.2, 1.2), trim)
			end
			add("ball", v(3.6, 3.8, 1.6), at(s * 3.4, 21.6, -0.8), WHITE)
			add("ball", v(1.7, 2, 1), at(s * 3.2, 21.4, -1.6), DARK)
		end
		for i = -3, 3 do
			for k = 0, 2 do
				add("cyl", v(1.5 - k * 0.5, 0.6, 0), at(i * 2, 16.2 - k * 0.6, -1.4), WHITE)
			end
		end
	elseif style == "galaxy" then
		add("ball", v(6, 6, 6), at(0, 24, 1.2), plate, NEON)
		for i = 1, 20 do
			local a = i / 20 * 2 * math.pi
			add("ball", v(1.7, 0.6, 1.7), at(math.sin(a) * 5.4, 24 + math.sin(a) * 1.4, 1.2 + math.cos(a) * 5.4), trim, NEON)
		end
		for i = 1, 12 do
			local s = if i % 2 == 0 then 1 else -1
			add("ball", v(0.6, 0.6, 0.6), at(s * (6.6 + math.sin(i * 2) * 0.9), 2 + i * 1.15, 0.1), WHITE, NEON)
		end
	elseif style == "gold" then
		for i = 0, 7 do
			local a = i / 8 * 2 * math.pi
			for k = 0, 2 do
				add("cyl", v(1.8 - k * 0.6, 1.2, 0), at(math.sin(a) * 3.2, 21.4 + k * 1.2, 1.2 + math.cos(a) * 3.2), frame, Enum.Material.Foil)
			end
			add("ball", v(1, 1, 1), at(math.sin(a) * 3.2, 24.8, 1.2 + math.cos(a) * 3.2), if i % 2 == 0 then plate else Color3.fromHex("38f2ff"), NEON)
		end
		add("cyl", v(8, 1.4, 0), at(0, 21.2, 1.2), frame, Enum.Material.Foil)
	end

	local press = { model = model, height = ModelePresse.OPEN }
	-- Dessous de la plaque à la hauteur y (au-dessus du plateau)
	function press.set(y: number)
		press.height = y
		local shift = origin * CFrame.new(0, y, 0)
		for _, m in moving do
			m.part.CFrame = shift * m.offset
		end
	end
	press.set(ModelePresse.OPEN)
	return press
end

return ModelePresse
