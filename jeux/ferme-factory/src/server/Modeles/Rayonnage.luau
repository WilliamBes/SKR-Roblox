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
local V, CF = Vector3.new, CFrame.new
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

-- Étagère : montants à chapeau sur semelles de fer, plateaux en planches et leur rebord, équerres, croisillon au dos et
-- fronton où pend une ardoise. cf : au sol, le dos vers +Z
local function shelf(parent: Instance, cf: CFrame): Model
	local model = Bloc.model(parent, "Etagere")
	local size = Config.Storage.shelf
	local height = size.first + (size.levels - 1) * size.gap + 2.3
	Bloc.moule(model, "etagere", cf, function(m)
		local x, z = size.width / 2 - 0.14, size.depth / 2 - 0.16
		for _, sideX in { -1, 1 } do
			for _, sideZ in { -1, 1 } do
				local foot = CF(sideX * x, 0, sideZ * z)
				m.lisse:pave(V(0.5, 0.26, 0.5), foot * CF(0, 0.13, 0), C.fer, { arete = 0.05, uni = true })
				m.bois:pave(V(0.28, height, 0.3), foot * CF(0, height / 2, 0), C.boisSombre, { arete = 0.05, force = 0.5 })
				m.lisse:tour({ { 0.27, 0 }, { 0.27, 0.1 }, { 0, 0.32 } }, foot * CF(0, height, 0), C.jaune, { pans = 4, uni = true, ouvert = true })
			end
			-- Barreaux du côté, comme une échelle
			for i = 0, 3 do
				m.bois:pave(V(0.16, 0.2, size.depth - 0.5), CF(sideX * x, 1.7 + i * 1.75, 0), C.bois, { uni = true })
			end
		end
		for level = 1, size.levels do
			local top = size.first + (level - 1) * size.gap
			local plank = (size.depth - 0.1) / 3
			for i = -1, 1 do
				local tint = C.boisClair:Lerp(C.bois, ((i + level) * 5 % 4) / 3)
				m.bois:pave(V(size.width - 0.34, 0.2, plank - 0.05), CF(0, top - 0.11, i * plank), tint, { force = 0.4 })
			end
			-- Rebord clair, porte-étiquettes et équerres
			m.lisse:pave(V(size.width - 0.5, 0.3, 0.1), CF(0, top - 0.17, -size.depth / 2 + 0.02), C.creme, { arete = 0.03, uni = true })
			for i = 1, size.perLevel do
				local along = (i - (size.perLevel + 1) / 2) * size.gapX
				m.lisse:pave(V(0.86, 0.24, 0.06), CF(along, top - 0.17, -size.depth / 2 - 0.05), C.fer, { uni = true })
				m.lisse:pave(V(0.7, 0.14, 0.03), CF(along, top - 0.17, -size.depth / 2 - 0.09), Palette.clair(C.creme, 0.3), { uni = true })
			end
			for _, sideX in { -1, 1 } do
				m.lisse:contour({ Vector2.new(0, 0), Vector2.new(-sideX * 0.62, 0), Vector2.new(0, -0.62) }, 0.12, CF(sideX * (x - 0.13), top - 0.22, -z), C.fer, { uni = true })
			end
		end
		-- Croisillon du dos et son écusson
		local wide, tall = size.width - 0.5, height - 0.9
		local length, angle = math.sqrt(wide * wide + tall * tall), math.atan2(tall, wide)
		for i, turn in { angle, -angle } do
			m.bois:pave(V(length, 0.28, 0.08), CF(0, height / 2, size.depth / 2 - 0.02 + i * 0.05) * CFrame.Angles(0, 0, turn), C.bois, { uni = true })
		end
		m.lisse:cylindre(0.14, 0.7, CF(0, height / 2, size.depth / 2 + 0.16) * CFrame.Angles(math.rad(90), 0, 0), C.fer, 8, { uni = true })
		-- Fronton
		m.bois:pave(V(size.width - 0.3, 0.34, 0.2), CF(0, height - 0.26, -z), C.bois, { arete = 0.05 })
		m.bois:pave(V(size.width - 0.3, 0.3, 0.2), CF(0, height - 0.26, z), C.bois, { uni = true })
	end, { fondre = { "metal" } })
	Bloc.mur(model, V(size.width, height, size.depth), cf * CF(0, height / 2, 0), Enum.Material.Wood)
	return model
end

-- cf : au sol, au centre de la zone, le fond vers +Z
function Rayonnage.zone(parent: Instance, cf: CFrame, building: string, sign: string, icon: string): Rayonnage
	local pad, prompt = Marquage.zone(parent, cf, Config.Storage.zone, sign, icon, "prompt_take")
	pad:SetAttribute("SignHeight", SIGN_HEIGHT)
	prompt.MaxActivationDistance = Config.Storage.reach
	return { parent = parent, building = building, pad = pad, prompt = prompt, shelves = {}, crates = {}, shown = {} }
end

-- Fabrique les formes d'une zone et d'une étagère (au démarrage)
function Rayonnage.essai(parent: Instance)
	Marquage.build(parent, CFrame.identity, Config.Storage.zone[1], Config.Storage.zone[2])
	shelf(parent, CFrame.identity)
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
		if not shown and not Caisse.prete(crate.item) then
			continue -- ses formes arrivent : elle se montrera au prochain passage
		elseif not shown then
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
