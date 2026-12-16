-- Village central : place, fontaine, échoppe du marchand, tableau des prix, commerces et maisons.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Palette = require(ReplicatedStorage.Shared.Palette)
local Bloc = require(script.Parent.Bloc)
local Commerces = require(script.Parent.Commerces)
local Marquage = require(script.Parent.Marquage)
local Nature = require(script.Parent.Nature)
local Personnage = require(script.Parent.Personnage)
local Routes = require(script.Parent.Routes)

local Village = {}

local C = Palette.couleurs
local WOOD = Enum.Material.Wood
local SLATE = Enum.Material.Slate

local function fountain(parent: Instance)
	local model = Bloc.model(parent, "Fontaine")
	-- Bassin à douze pans, margelle en pierres taillées une par une
	Bloc.cylinder(model, 1.2, 14.4, CFrame.new(0, 0.6, 0), Palette.sombre(C.pierre, 0.2), SLATE)
	for i = 1, 12 do
		local angle = i * math.pi / 6
		local tint = C.pierre:Lerp(C.creme, (i * 5 % 4) / 6)
		Bloc.box(model, Vector3.new(3.8, 1.5, 1.1), CFrame.Angles(0, angle, 0) * CFrame.new(0, 1.05, -6.95), tint, SLATE, { arete = 0.18 })
	end
	local water = Bloc.cylinder(model, 0.3, 13.2, CFrame.new(0, 1.4, 0), C.eau, Enum.Material.Glass)
	water.Transparency = 0.15
	water.Reflectance = 0.15
	water.CanCollide = false
	-- Colonne et vasque évasée
	Bloc.taper(model, 1, 4.4, 0.7, CFrame.new(0, 1.8, 0), C.pierre, SLATE, 8)
	Bloc.cylinder(model, 2.6, 1.9, CFrame.new(0, 3.5, 0), C.creme, SLATE)
	Bloc.taper(model, 1.1, 6.4, 1.9, CFrame.new(0, 5, 0), C.pierre, SLATE, 10)
	for i = 1, 10 do
		local angle = (i + 0.5) * math.pi / 5 -- au milieu des pans de la vasque
		Bloc.ghost(Bloc.box(model, Vector3.new(2, 0.4, 0.55), CFrame.Angles(0, angle, 0) * CFrame.new(0, 5.65, -2.95), C.creme, SLATE))
	end
	local top = Bloc.cylinder(model, 0.2, 5.4, CFrame.new(0, 5.6, 0), C.eau, Enum.Material.Glass)
	top.Transparency = 0.15
	Bloc.cylinder(model, 0.8, 1, CFrame.new(0, 6, 0), C.creme, SLATE)
	-- Gerbe d'eau en petits cubes
	local spout = Bloc.ghost(Bloc.box(model, Vector3.new(0.8, 0.8, 0.8), CFrame.new(0, 6.8, 0) * CFrame.Angles(0.6, 0.8, 0), C.eau, Enum.Material.Glass, { uni = true }))
	spout.Transparency = 0.2
	for i = 1, 4 do
		local angle = i * math.pi / 2
		local drop = Bloc.ghost(Bloc.box(model, Vector3.new(0.4, 0.4, 0.4), CFrame.Angles(0, angle, 0) * CFrame.new(0, 6.6, -1.2) * CFrame.Angles(0.5, 0.5, 0), C.eau, Enum.Material.Glass, { uni = true }))
		drop.Transparency = 0.3
	end
	local drops = Instance.new("ParticleEmitter")
	drops.Color = ColorSequence.new(Palette.clair(C.eau, 0.6))
	drops.Size = NumberSequence.new(0.35)
	drops.Lifetime = NumberRange.new(0.8)
	drops.Rate = 25
	drops.Speed = NumberRange.new(8)
	drops.SpreadAngle = Vector2.new(25, 25)
	drops.Acceleration = Vector3.new(0, -26, 0)
	drops.Parent = spout
	model.WorldPivot = CFrame.new(0, 0, 0)
	model:ScaleTo(1.6)
end

-- Sac de graines debout, son col noué et l'étiquette d'une pousse. cf : au sol
local function seedSack(parent: Instance, cf: CFrame, size: number, tie: Color3)
	Bloc.ghost(Bloc.box(parent, Vector3.new(1.5, 1.6, 1.2) * size, cf * CFrame.new(0, 0.8 * size, 0), C.paille, nil, { arete = 0.22 * size, haut = { 0.75, 0.75 } }))
	Bloc.ghost(Bloc.box(parent, Vector3.new(0.75, 0.2, 0.65) * size, cf * CFrame.new(0, 1.66 * size, 0), tie, nil, { arete = 0.05 }))
	Bloc.ghost(Bloc.box(parent, Vector3.new(0.7, 0.45, 0.6) * size, cf * CFrame.new(0, 1.95 * size, 0), C.paille, nil, { haut = { 1.4, 1.4 } }))
	local label = Bloc.ghost(Bloc.part(parent, Vector3.new(0.8, 0.8, 0.08) * size, cf * CFrame.new(0, 0.75 * size, -0.62 * size) * CFrame.Angles(math.rad(-4), 0, 0), C.creme))
	Bloc.paint(label, "🌱", Enum.NormalId.Front)
end

-- Comptoir du marchand : cagettes de récolte et caisses à emporter
local function harvestGoods(model: Instance, at: (number, number, number) -> CFrame)
	for i, fruit in { C.rouge, C.orange, C.jaune } do
		local x = -5.7 + i * 1.3
		Bloc.ghost(Bloc.box(model, Vector3.new(1.1, 0.4, 1), at(x, 3.92, -3), C.bois, WOOD))
		Bloc.ghost(Bloc.box(model, Vector3.new(0.6, 0.5, 0.6), at(x, 4.3, -3) * CFrame.Angles(0, i * 0.6, 0), fruit, nil, { arete = 0.14 }))
	end
	for _, crate in { { at(3, 1.4, 2.4) * CFrame.Angles(0, 0.4, 0), 2 }, { at(3.2, 3.2, 2.5) * CFrame.Angles(0, 0.9, 0), 1.6 } } do
		local turned, side = crate[1] :: CFrame, crate[2] :: number
		Bloc.box(model, Vector3.new(side, side, side), turned, C.bois, WOOD, { arete = 0.12 })
		for _, y in { -0.3, 0.3 } do
			Bloc.ghost(Bloc.part(model, Vector3.new(side + 0.1, 0.24, side + 0.1), turned * CFrame.new(0, side * y, 0), C.boisClair, WOOD))
		end
	end
end

-- Comptoir de la marchande de graines : des sacs partout, petits devant et gros derrière
local function seedGoods(model: Instance, at: (number, number, number) -> CFrame)
	for i, tie in { C.sapin, C.bleu, C.jaune } do
		seedSack(model, at(-5.9 + i * 1.35, 3.72, -3) * CFrame.Angles(0, (i - 2) * 0.2, 0), 0.75, tie)
	end
	for i, spot in { { -5, 1.6 }, { -4.4, 3.2 }, { 4.2, 1.8 }, { 5.2, 3.2 } } do
		seedSack(model, at(spot[1], 0.4, spot[2]) * CFrame.Angles(0, (i - 2.5) * 0.25, 0), 1.35, C.sapin)
	end
end

-- Un étal, façade vers la fontaine. look : nom, auvent, enseigne, chemise et marchandises
type Look = { name: string, awning: Color3, board: string, shirt: Color3, hat: string, goods: (Instance, (number, number, number) -> CFrame) -> () }
local function stall(parent: Instance, base: CFrame, look: Look): (BasePart, Part)
	local model = Bloc.model(parent, look.name)
	local function at(x: number, y: number, z: number): CFrame
		return base * CFrame.new(x, y, z)
	end
	Bloc.part(model, Vector3.new(14, 0.4, 10), at(0, 0.2, 0), C.boisSombre, WOOD)
	local counter = Bloc.part(model, Vector3.new(11, 3, 1.6), at(0, 1.9, -3), C.boisSombre, WOOD)
	counter.Name = "Comptoir"
	for i = 0, 7 do
		local tint = C.bois:Lerp(C.boisClair, (i * 5 % 4) / 4)
		Bloc.ghost(Bloc.box(model, Vector3.new(1.32, 2.8, 0.24), at(-4.81 + i * 1.375, 1.85, -3.87), tint, WOOD))
	end
	Bloc.part(model, Vector3.new(11.6, 0.35, 2.2), at(0, 3.55, -3), C.boisClair, WOOD)
	for _, x in { -6.4, 6.4 } do
		for _, z in { -4, 4 } do
			Bloc.box(model, Vector3.new(0.7, 8, 0.7), at(x, 4.4, z), C.boisSombre, WOOD, { arete = 0.12 })
		end
	end
	-- Auvent rayé et ses festons
	for i = 0, 6 do
		local color = if i % 2 == 0 then look.awning else C.creme
		Bloc.part(model, Vector3.new(2.05, 0.35, 10.6), at(-6 + i * 2, 8.8, -0.2) * CFrame.Angles(math.rad(-10), 0, 0), color)
		Bloc.ghost(Bloc.box(model, Vector3.new(1.96, 1, 0.24), at(-6 + i * 2, 7.45, -5.5), color, nil, { arete = 0.1 }))
	end
	local board = Bloc.part(model, Vector3.new(8, 2, 0.4), at(0, 10.4, -4.6), C.creme, WOOD)
	board.Name = "Enseigne"
	Bloc.paint(board, look.board, Enum.NormalId.Front)
	for _, y in { 9.35, 11.45 } do
		Bloc.ghost(Bloc.part(model, Vector3.new(8.5, 0.3, 0.55), at(0, y, -4.6), C.bois, WOOD))
	end
	look.goods(model, at)
	-- Lanternes aux poteaux de façade
	for _, x in { -6.4, 6.4 } do
		Bloc.ghost(Bloc.box(model, Vector3.new(0.6, 0.8, 0.6), at(x, 5.8, -4.65), C.lampe, Enum.Material.Neon, { uni = true }))
		Bloc.ghost(Bloc.box(model, Vector3.new(0.9, 0.3, 0.9), at(x, 6.35, -4.65), C.fer, nil, { haut = { 0.5, 0.5 } }))
	end
	local merchant = Personnage.build(model, "Vendeur", look.shirt, look.hat)
	merchant:PivotTo(at(0, 0.4, 0))

	local zone = Marquage.build(model, at(0, 0, -7.5), 11, 5)
	zone.Name = "Zone"
	return counter, zone
end

-- Deux étals côte à côte : l'un achète les caisses du joueur, l'autre lui vend des sacs de graines
local function stalls(parent: Instance, sellBase: CFrame, seedBase: CFrame)
	local counter = stall(parent, sellBase, { name = "Marchand", awning = C.rouge, board = "🌾 🥚 🍞", shirt = C.sapin, hat = "straw", goods = harvestGoods })
	Bloc.sign(counter, "sign_merchant", 11)
	local sell = Bloc.prompt(counter, "prompt_sell", "Vendre")
	sell.MaxActivationDistance = 11
	local seedCounter = stall(parent, seedBase, { name = "Grainetier", awning = C.sapin, board = "🌱 🌱 🌱", shirt = C.orange, hat = "straw", goods = seedGoods })
	Bloc.sign(seedCounter, "sign_seeds", 11)
	local buy = Bloc.prompt(seedCounter, "prompt_seeds", "Graines")
	buy.MaxActivationDistance = 11
end

-- Le tableau des prix : le client y dessine les courbes (voir client/TableauPrix)
local function priceBoard(parent: Instance, base: CFrame)
	local model = Bloc.model(parent, "TableauDesPrix")
	for _, x in { -8.9, 8.9 } do
		Bloc.box(model, Vector3.new(1, 12, 1), base * CFrame.new(x, 6, 0), C.boisSombre, WOOD, { arete = 0.14 })
		Bloc.box(model, Vector3.new(1.5, 1, 1.5), base * CFrame.new(x, 0.5, 0), C.pierre, SLATE, { arete = 0.16 })
	end
	Bloc.part(model, Vector3.new(17.6, 10.6, 0.5), base * CFrame.new(0, 7.2, 0.3), C.bois, WOOD)
	local screen = Bloc.part(model, Vector3.new(16.4, 9.4, 0.3), base * CFrame.new(0, 7.2, -0.05), Palette.sombre(C.bois, 0.4))
	screen.Name = "Ecran"
	screen:AddTag("TableauPrix")
	-- Cadre clair autour de l'écran, sans mordre sur ce que le client y dessine
	for _, side in { -1, 1 } do
		Bloc.ghost(Bloc.part(model, Vector3.new(17.6, 0.6, 0.7), base * CFrame.new(0, 7.2 + side * 5, -0.05), C.boisClair, WOOD))
		Bloc.ghost(Bloc.part(model, Vector3.new(0.6, 9.4, 0.7), base * CFrame.new(side * 8.5, 7.2, -0.05), C.boisClair, WOOD))
		-- Lanterne sur chaque poteau
		Bloc.ghost(Bloc.box(model, Vector3.new(0.7, 0.9, 0.7), base * CFrame.new(side * 8.9, 10, -0.9), C.lampe, Enum.Material.Neon, { uni = true }))
		Bloc.ghost(Bloc.box(model, Vector3.new(1, 0.3, 1), base * CFrame.new(side * 8.9, 10.6, -0.9), C.fer, nil, { haut = { 0.5, 0.5 } }))
		-- Cagette de légumes au pied
		local crate = base * CFrame.new(side * 6.8, 0, -0.9)
		Bloc.box(model, Vector3.new(2.4, 1.2, 1.6), crate * CFrame.new(0, 0.6, 0), C.boisClair, WOOD, { arete = 0.1 })
		for i = -1, 1 do
			Bloc.ghost(Bloc.box(model, Vector3.new(0.6, 0.5, 0.6), crate * CFrame.new(i * 0.7, 1.4, 0) * CFrame.Angles(0, i, 0), if side < 0 then C.orange else C.rouge, nil, { arete = 0.14 }))
		end
	end
	Bloc.roof(model, 20.2, 1.8, 3, base * CFrame.new(0, 12.5, 0.2), C.rouge)
end

-- Fenêtre à croisillons, volets et jardinière. cf : centre de la vitre, face avant vers -Z.
local function window(parent: Instance, cf: CFrame, shutter: Color3)
	local glass = Bloc.part(parent, Vector3.new(2, 2, 0.3), cf, C.vitre, Enum.Material.Glass)
	glass.Reflectance = 0.15
	Bloc.ghost(Bloc.part(parent, Vector3.new(2, 0.18, 0.4), cf, C.creme, WOOD))
	Bloc.ghost(Bloc.part(parent, Vector3.new(0.18, 2, 0.4), cf, C.creme, WOOD))
	for _, side in { -1, 1 } do
		Bloc.ghost(Bloc.part(parent, Vector3.new(2.3, 0.3, 0.5), cf * CFrame.new(0, side * 1.1, 0), C.creme, WOOD))
		Bloc.ghost(Bloc.box(parent, Vector3.new(0.75, 2.4, 0.28), cf * CFrame.new(side * 1.45, 0, -0.08), shutter, WOOD))
	end
	Bloc.ghost(Bloc.box(parent, Vector3.new(2.6, 0.5, 0.7), cf * CFrame.new(0, -1.45, -0.2), C.bois, WOOD))
	for i, petal in { C.rose, C.jaune } do
		Bloc.ghost(Bloc.box(parent, Vector3.new(0.4, 0.4, 0.4), cf * CFrame.new((i - 1.5) * 1.2, -1.02, -0.25) * CFrame.Angles(0, 0.6, 0), petal))
	end
end

local function house(parent: Instance, base: CFrame, wall: Color3, roof: Color3)
	local model = Bloc.model(parent, "Maison")
	-- Murs en planches couchées, de teintes voisines et un peu décalées
	local dark = Palette.sombre(wall, 0.14)
	for i = 0, 4 do
		local bump = (i % 2) * 0.12
		Bloc.part(model, Vector3.new(12 + bump, 1.6, 10 + bump), base * CFrame.new(0, 0.8 + i * 1.6, 0), wall:Lerp(dark, (i * 3 % 4) / 3), WOOD)
	end
	Bloc.timber(model, 12, 8, 10, base, C.boisSombre)
	Bloc.roof(model, 13.5, 5, 12, base * CFrame.new(0, 8, 0), roof)
	-- Porte en planches, son encadrement, sa poignée et une marche
	Bloc.part(model, Vector3.new(3.2, 5, 0.2), base * CFrame.new(0, 2.5, -5.1), C.creme, WOOD)
	for i = -1, 1 do
		Bloc.box(model, Vector3.new(0.86, 4.6, 0.3), base * CFrame.new(i * 0.87, 2.3, -5.2), C.bois:Lerp(C.boisClair, (i + 1) % 2 * 0.6), WOOD)
	end
	for _, y in { 1.4, 3.6 } do
		Bloc.ghost(Bloc.box(model, Vector3.new(2.6, 0.36, 0.16), base * CFrame.new(0, y, -5.4), C.boisSombre, WOOD))
	end
	Bloc.ghost(Bloc.box(model, Vector3.new(0.32, 0.32, 0.3), base * CFrame.new(0.8, 2.4, -5.5), C.jaune, Enum.Material.Metal))
	Bloc.part(model, Vector3.new(4, 0.4, 1.4), base * CFrame.new(0, 0.2, -5.7), C.pierre, SLATE)
	for _, x in { -3.7, 3.7 } do
		window(model, base * CFrame.new(x, 4.6, -5.1), roof)
	end
	-- Cheminée
	Bloc.part(model, Vector3.new(1.4, 4, 1.4), base * CFrame.new(3.8, 11.5, 1.5), C.brique, SLATE)
	Bloc.box(model, Vector3.new(1.6, 0.3, 1.6), base * CFrame.new(3.8, 12.6, 1.5), Palette.clair(C.brique, 0.25), SLATE)
	Bloc.box(model, Vector3.new(1.9, 0.45, 1.9), base * CFrame.new(3.8, 13.7, 1.5), C.pierre, SLATE, { arete = 0.12 })
end

local function bench(parent: Instance, base: CFrame)
	for i, z in { -0.4, 0.4 } do
		Bloc.part(parent, Vector3.new(5, 0.35, 0.74), base * CFrame.new(0, 1.4, z), if i == 1 then C.bois else C.boisClair, WOOD)
	end
	Bloc.part(parent, Vector3.new(5, 1.2, 0.25), base * CFrame.new(0, 2.6, 0.85), C.bois, WOOD)
	for _, x in { -2.1, 2.1 } do
		Bloc.box(parent, Vector3.new(0.4, 1.25, 1.5), base * CFrame.new(x, 0.62, 0), C.fer, nil, { arete = 0.1 })
		Bloc.part(parent, Vector3.new(0.3, 2, 0.25), base * CFrame.new(x, 2.2, 1.05), C.fer)
	end
end

-- Point au sol d'un lieu de Config.Map, façade tournée vers le centre
local function facing(spot: { number }, height: number): CFrame
	local position = Vector3.new(spot[1], height, spot[2])
	return CFrame.lookAt(position, Vector3.new(0, height, 0))
end

function Village.build(parent: Instance)
	local village = Bloc.model(parent, "Village")
	local radius = Config.Map.plaza / 2
	-- Place en terre battue, avec un dallage de pierre autour de la fontaine
	local plaza = Bloc.cylinder(village, 1, Config.Map.plaza, CFrame.new(0, 0, 0), C.chemin)
	plaza.Name = "Place"
	Bloc.ghost(Bloc.cylinder(village, 0.1, 34, CFrame.new(0, 0.51, 0), Palette.sombre(C.pierre, 0.12), SLATE))
	Bloc.ghost(Bloc.cylinder(village, 0.1, 30, CFrame.new(0, 0.54, 0), C.pierre, SLATE))
	fountain(village)

	stalls(village, facing(Config.Map.merchant, 0.5), facing(Config.Map.seedMerchant, 0.5))
	priceBoard(village, facing(Config.Map.board, 0.5))
	Commerces.market(village, facing(Config.Map.market, 0))
	Commerces.vehicleShop(village, facing(Config.Map.vehicleShop, 0))
	Commerces.rankings(village, facing(Config.Map.rankings, 0))

	local walls = { C.creme, Palette.clair(C.orange, 0.5), Palette.clair(C.bleuClair, 0.5), Palette.clair(C.jaune, 0.4) }
	local roofs = { C.rouge, C.bleu, C.toitClair, C.sapin }
	local random = Random.new(7)
	local houses = 0
	local function addHouse(x: number, z: number, look: Vector3)
		houses += 1
		local position = Vector3.new(x, 0, z)
		house(village, CFrame.lookAt(position, position + look), walls[houses % #walls + 1], roofs[houses % #roofs + 1])
	end
	-- Maisons le long de la boucle, façade vers l'intérieur du village
	for _, side in { -1, 1 } do
		for _, along in { -52, -28, 28, 52 } do
			addHouse(along, side * 120, Vector3.new(0, 0, -side))
			addHouse(side * 120, along, Vector3.new(-side, 0, 0))
		end
	end
	-- Un coin libre de commerce reçoit deux maisons de plus : celui du tableau des prix
	addHouse(-90, -64, Vector3.new(1, 0, 0))
	addHouse(-64, -90, Vector3.new(0, 0, 1))
	addHouse(-96, -96, Vector3.new(1, 0, 1))

	-- Décor autour de la place, dans les quatre coins entre les rues
	local petals = { C.rose, C.jaune, C.creme, C.violet, C.orange }
	for i = 1, 4 do
		local angle = math.rad(45 + 90 * (i - 1))
		local direction = Vector3.new(math.cos(angle), 0, math.sin(angle))
		local side = Vector3.new(-direction.Z, 0, direction.X)
		Routes.lamp(village, direction * (radius - 4) + Vector3.new(0, 0.5, 0))
		for _, offset in { -13, 13 } do
			bench(village, CFrame.lookAt(direction * (radius - 12) + side * offset + Vector3.new(0, 0.5, 0), Vector3.new(0, 0.5, 0)))
			Nature.tree(village, direction * (radius + 9) + side * (offset * 2.1), random)
		end
		for j = -5, 5 do
			Nature.flower(village, direction * (radius + 3) + side * (j * 1.7), petals[random:NextInteger(1, #petals)])
		end
	end
	-- Arbres et buissons dans les jardins, aux quatre angles
	for _, x in { -1, 1 } do
		for _, z in { -1, 1 } do
			for _, spot in { { 122, 122 }, { 122, 82 }, { 82, 122 }, { 40, 92 }, { 92, 40 } } do
				local position = Vector3.new(x * spot[1], 0, z * spot[2])
				local clear = true
				for _, place in { Config.Map.vehicleShop, Config.Map.market, Config.Map.rankings } do
					if (position - Vector3.new(place[1], 0, place[2])).Magnitude < 38 then
						clear = false
					end
				end
				if clear then
					Nature.tree(village, position, random)
					Nature.bush(village, position + Vector3.new(5, 0, 3), random)
				end
			end
		end
	end
end

return Village
