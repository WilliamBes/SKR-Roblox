-- Ce qui se déplace sans que le serveur s'en mêle : les caisses des transporteurs et leur charrette à bras, le véhicule du
-- livreur, ce qui avance sur les convoyeurs. Le serveur en fabrique un modèle de chaque ; chaque appareil les copie et les
-- déplace.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Garage = require(ReplicatedStorage.Shared.Garage)
local Palette = require(ReplicatedStorage.Shared.Palette)
local Bloc = require(script.Parent.Bloc)
local Caisse = require(script.Parent.Caisse)
local Convoyeur = require(script.Parent.Convoyeur)
local Vehicules = require(script.Parent.Vehicules)

local Portage = {}

local C = Palette.couleurs

-- Soude tout le modèle à sa pièce principale : il suffit de déplacer celle-ci
local function assemble(model: Model)
	local root = model.PrimaryPart
	if not root then
		return -- pendant l'essai du démarrage
	end
	root.Anchored = true
	for _, part in model:GetDescendants() do
		if part:IsA("BasePart") and part ~= root then
			local weld = Instance.new("Weld")
			weld.Part0 = root
			weld.Part1 = part
			weld.C0 = root.CFrame:ToObjectSpace(part.CFrame)
			weld.Parent = part
			part.Anchored = false
			part.Massless = true
		end
	end
	Bloc.mobile(model)
end

-- Origine : au sol, sous le milieu du plateau, les brancards vers +Z (du côté du porteur)
local function cart(parent: Instance)
	local model = Bloc.model(parent, "Charrette")
	local tray = Bloc.box(model, Vector3.new(2.8, 0.3, 4.4), CFrame.new(0, 1.3, 0), C.boisClair, Enum.Material.Wood)
	model.PrimaryPart = tray
	for _, side in { -1, 1 } do
		Bloc.box(model, Vector3.new(0.24, 0.3, 4.4), CFrame.new(side * 1.45, 1.55, 0), C.bois, Enum.Material.Wood)
		local wheel = CFrame.new(side * 1.85, 1, 0) * CFrame.Angles(0, 0, math.rad(90))
		Bloc.cylinder(model, 0.4, 2, wheel, C.fer, Enum.Material.Metal)
		Bloc.cylinder(model, 0.5, 1.4, wheel, C.boisClair, Enum.Material.Wood)
		Bloc.cylinder(model, 0.62, 0.5, wheel, C.jaune)
		-- Brancard et sa poignée
		local grip = Vector3.new(side * 1.1, 1.95, 3.7)
		Bloc.part(model, Vector3.new(0.22, 0.22, 1.7), CFrame.lookAt(Vector3.new(side * 1.1, 1.4, 2.1), grip) * CFrame.new(0, 0, -0.85), C.boisSombre, Enum.Material.Wood)
		Bloc.box(model, Vector3.new(0.34, 0.34, 0.5), CFrame.new(grip), C.cuir)
		-- Béquille
		Bloc.part(model, Vector3.new(0.22, 1.1, 0.22), CFrame.new(side * 1.1, 0.65, 1.8), C.boisSombre, Enum.Material.Wood)
	end
	Bloc.box(model, Vector3.new(2.6, 0.3, 0.24), CFrame.new(0, 1.55, -2.1), C.bois, Enum.Material.Wood)
	for _, part in model:GetChildren() do
		if part:IsA("BasePart") then
			Bloc.ghost(part)
		end
	end
	assemble(model)
end

-- Un véhicule que le livreur peut conduire, roues libres de tourner. Le pivot de sa pièce principale est au sol, sous le
-- conducteur. Attributs Place1, Place2… : le centre de chaque caisse, vu de là
local function delivery(parent: Instance, kind: string)
	local model = Vehicules.build(kind, parent, CFrame.identity)
	model.Name = "Livraison." .. kind
	local seat = model.PrimaryPart :: BasePart
	for i, rack in Vehicules.racks(kind, Caisse.SIZE.Y / 2) do
		model:SetAttribute("Place" .. i, rack)
	end
	Vehicules.fix(seat, model)
	for _, part in model:GetDescendants() do
		if part:IsA("BasePart") then
			Bloc.ghost(part)
			part.Anchored = part == seat
			part.Massless = part ~= seat
		end
	end
end

-- Fabrique les modèles que les appareils copient : une caisse par article et par rareté, la charrette, et pour les
-- convoyeurs une caisse simple par article (« Tapis.wheat ») et le tasseau du tapis
function Portage.templates(parent: Instance)
	local folder = Instance.new("Folder")
	folder.Name = "ObjetsPorteurs"
	for _, flow in Config.Flows do
		for rarity = 1, #Config.Rarities do
			local model = Caisse.build(folder, { item = flow.item, rarity = rarity, n = 0, cap = Config.CrateSize }, CFrame.identity)
			model.Name = flow.item .. "." .. rarity
			assemble(model)
		end
	end
	cart(folder)
	-- Sur un convoyeur, l'origine est le dessus du tapis
	local onBelt = CFrame.new(0, Caisse.SIZE.Y / 2, 0)
	for _, key in Config.BeltOrder do
		local item = Config.Belts[key].item
		local crate = Caisse.light(folder, { item = item, rarity = 1, n = 0, cap = Config.CrateSize }, onBelt)
		crate.Name = "Tapis." .. item
		Bloc.mobile(crate)
	end
	Convoyeur.tasseau(folder).Name = "Tapis.tasseau"
	folder.Parent = parent
end

-- Y ajoute ce véhicule, si le livreur peut le conduire (voir shared/Garage) et s'il n'y est pas déjà
function Portage.livraison(kind: string)
	local folder = ReplicatedStorage:FindFirstChild("ObjetsPorteurs")
	if folder and Garage.fits(Config, "courier", kind) and not folder:FindFirstChild("Livraison." .. kind) then
		delivery(folder, kind)
	end
end

return Portage
