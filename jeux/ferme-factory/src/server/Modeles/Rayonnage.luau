-- La zone où un bâtiment pose ses caisses : l'estrade, les étagères en bois que les améliorations ajoutent
-- au fond, et les caisses, chacune à sa place (voir shared/Rangement).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Palette = require(ReplicatedStorage.Shared.Palette)
local Progression = require(ReplicatedStorage.Shared.Progression)
local Rangement = require(ReplicatedStorage.Shared.Rangement)
local Bloc = require(script.Parent.Bloc)
local Caisse = require(script.Parent.Caisse)
local Marquage = require(script.Parent.Marquage)

local Rayonnage = {}

local C = Palette.couleurs
local WOOD = Enum.Material.Wood
local SIGN_HEIGHT = 11 -- le panneau flotte au-dessus des étagères

type Shown = { key: string, model: Model, n: number }
export type Rayonnage = {
	parent: Instance,
	building: string,
	pad: Part,
	prompt: ProximityPrompt,
	shelves: { Model },
	crates: { [number]: any }, -- caisse posée à chaque place
	shown: { [number]: Shown }, -- et son modèle
}

-- Étagère : montants, plateaux en planches de teintes voisines, traverses et croisillon au dos
local function shelf(parent: Instance, cf: CFrame): Model
	local model = Bloc.model(parent, "Etagere")
	local size = Config.Storage.shelf
	local height = size.first + (size.levels - 1) * size.gap + 2.3
	local x, z = size.width / 2 - 0.08, size.depth / 2 - 0.12
	local function piece(dimensions: Vector3, at: CFrame, color: Color3): BasePart
		return Bloc.part(model, dimensions, cf * at, color, WOOD)
	end
	for _, sideX in { -1, 1 } do
		for _, sideZ in { -1, 1 } do
			piece(Vector3.new(0.22, height, 0.24), CFrame.new(sideX * x, height / 2, sideZ * z), C.boisSombre)
		end
		-- Traverse du haut et pied
		Bloc.ghost(piece(Vector3.new(0.2, 0.24, size.depth - 0.3), CFrame.new(sideX * x, height - 0.25, 0), C.bois))
		Bloc.ghost(piece(Vector3.new(0.3, 0.2, size.depth + 0.1), CFrame.new(sideX * x, 0.1, 0), C.bois))
	end
	for level = 1, size.levels do
		local top = size.first + (level - 1) * size.gap
		local plank = (size.depth - 0.1) / 3
		for i = -1, 1 do
			local tint = C.boisClair:Lerp(C.bois, ((i + level) * 5 % 4) / 3)
			piece(Vector3.new(size.width - 0.3, 0.2, plank - 0.06), CFrame.new(0, top - 0.11, i * plank), tint)
		end
		Bloc.ghost(piece(Vector3.new(size.width - 0.35, 0.22, 0.12), CFrame.new(0, top - 0.32, -z), C.bois))
	end
	-- Croisillon du dos
	local wide, tall = size.width - 0.5, height - 0.9
	local length, angle = math.sqrt(wide * wide + tall * tall), math.atan2(tall, wide)
	for i, turn in { angle, -angle } do
		Bloc.ghost(piece(Vector3.new(length, 0.26, 0.08), CFrame.new(0, height / 2, size.depth / 2 + i * 0.04) * CFrame.Angles(0, 0, turn), C.bois))
	end
	return model
end

-- cf : au sol, au centre de la zone, le fond vers +Z
function Rayonnage.zone(parent: Instance, cf: CFrame, building: string, sign: string, icon: string): Rayonnage
	local pad, prompt = Marquage.zone(parent, cf, Config.Storage.zone, sign, icon, "prompt_take")
	pad:SetAttribute("SignHeight", SIGN_HEIGHT)
	prompt.MaxActivationDistance = Config.Storage.reach
	return { parent = parent, building = building, pad = pad, prompt = prompt, shelves = {}, crates = {}, shown = {} }
end

-- Nombre d'étagères qu'il faut pour les caisses que le bâtiment peut garder
local function shelfCount(self: Rayonnage, data: any): number
	if not data then
		return 0
	end
	return Rangement.shelfCount(Config.Storage, Progression.value(Config, data, self.building, Config.Storage.shelves[self.building]))
end

-- Nombre de caisses que la zone peut montrer
function Rayonnage.room(self: Rayonnage, data: any): number
	return #Rangement.places(Config.Storage, shelfCount(self, data))
end

local function placed(self: Rayonnage, place: Rangement.Place, up: number): CFrame
	return self.pad.CFrame * CFrame.new(place.x, place.y + up, place.z) * CFrame.Angles(0, math.rad(place.turn), 0)
end

-- Tient à jour les étagères et les caisses. list : ce qui attend, dans l'ordre (le surplus n'est pas montré)
function Rayonnage.show(self: Rayonnage, data: any, list: { any })
	local count = shelfCount(self, data)
	if #self.shelves ~= count then
		for _, model in self.shelves do
			model:Destroy()
		end
		table.clear(self.shelves)
		for i, place in Rangement.shelves(Config.Storage, count) do
			self.shelves[i] = shelf(self.parent, placed(self, place, 0))
		end
	end
	local places = Rangement.places(Config.Storage, count)
	self.crates = Rangement.assign(self.crates, list, #places)
	for slot, shown in self.shown do
		local crate = self.crates[slot]
		if not crate or Caisse.key(crate) ~= shown.key then
			shown.model:Destroy()
			self.shown[slot] = nil
		end
	end
	for slot, crate in self.crates do
		local shown = self.shown[slot]
		if not shown then
			local cf = placed(self, places[slot], Caisse.SIZE.Y / 2)
			self.shown[slot] = { key = Caisse.key(crate), model = Caisse.build(self.parent, crate, cf), n = crate.n }
		elseif shown.n ~= crate.n then
			shown.n = crate.n
			Caisse.update(shown.model, crate)
		end
	end
end

-- Le compteur du panneau : caisses rangées sur le maximum que la zone peut contenir (en rouge quand elle est
-- pleine), après items, les objets à compter avant
function Rayonnage.count(self: Rayonnage, items: { any }, crates: number, max: number)
	table.insert(items, { icon = "📦", n = max - crates, text = math.min(crates, max) .. " / " .. max })
	Bloc.signItems(self.pad, items)
end

-- La caisse posée la plus proche du joueur, et sa place
function Rayonnage.nearest(self: Rayonnage, player: Player): (any, number?)
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if not root or not root:IsA("BasePart") then
		return nil, nil
	end
	local best, bestDistance = nil, math.huge
	for slot, shown in self.shown do
		local distance = (shown.model:GetPivot().Position - root.Position).Magnitude
		if distance < bestDistance then
			best, bestDistance = slot, distance
		end
	end
	return best and self.crates[best], best
end

-- Libère la place d'une caisse qu'on vient de prendre : les autres ne bougeront pas
function Rayonnage.free(self: Rayonnage, slot: number?)
	if slot then
		self.crates[slot] = nil
	end
end

return Rayonnage
