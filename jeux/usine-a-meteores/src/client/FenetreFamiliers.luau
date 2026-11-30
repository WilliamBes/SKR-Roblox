-- Familiers : les œufs et ta collection, puis l'index de tous les familiers.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Format = require(ReplicatedStorage.Commun.Format)
local Regles = require(ReplicatedStorage.Shared.Regles)
local UI = require(script.Parent.Composants)
local Fenetres = require(script.Parent.Fenetres)

local FenetreFamiliers = {}

local WIDTH = 600
local SOFT = Color3.fromRGB(215, 225, 255)

-- Chance de tirer un familier dans un œuf, en pourcentage (nil s'il n'y est pas)
local function chance(egg, petKey: string): number?
	local weight = egg.weights[petKey]
	if not weight then
		return nil
	end
	local total = 0
	for _, w in egg.weights do
		total += w
	end
	return math.floor(weight / total * 1000 + 0.5) / 10
end

local function percent(bonus: number): string
	return "+" .. math.floor(bonus * 100 + 0.5) .. "%"
end

function FenetreFamiliers.new(fenetres, tr: (string, { any }?) -> string, onHatch: (string) -> ())
	local window = fenetres.create(tr("ui_pets"), WIDTH, 440, UI.Colors.purple)
	local index = fenetres.create(tr("ui_index_title"), WIDTH, 440, UI.Colors.purple)

	local hint = UI.text({ Position = UDim2.fromOffset(20, 38), Size = UDim2.new(1, -40, 0, 22), Text = "", Parent = window.face })

	local eggButtons: { [string]: Fenetres.Action } = {}
	local eggWidth = (WIDTH - 20 - 10 * (#Config.EggOrder - 1)) / #Config.EggOrder
	for i, key in Config.EggOrder do
		local egg = Config.Eggs[key]
		local card = Fenetres.card(window.face, UDim2.fromOffset(10 + (i - 1) * (eggWidth + 10), 68), UDim2.fromOffset(eggWidth, 150))
		UI.text({ Position = UDim2.fromOffset(6, 6), Size = UDim2.new(1, -12, 0, 26), Text = "🥚 " .. tr("egg_" .. key), TextColor3 = UI.Colors.cash, Parent = card })
		-- Chances de tirage affichées au joueur
		local odds = {}
		for _, petKey in Config.PetOrder do
			local value = chance(egg, petKey)
			if value then
				table.insert(odds, string.format("%s %g%%", tr("pet_" .. petKey), value))
			end
		end
		UI.text({ Position = UDim2.fromOffset(8, 36), Size = UDim2.new(1, -16, 0, 56), Text = table.concat(odds, "\n"), TextColor3 = SOFT, Parent = card })
		eggButtons[key] = Fenetres.action(card, UDim2.new(0, 8, 1, -52), UDim2.new(1, -16, 0, 42), UI.Colors.grey, function()
			onHatch(key)
		end)
	end

	-- Ta collection : seuls les familiers possédés sont affichés, rangés dans une grille
	local owned = UI.make("Frame", {
		Position = UDim2.fromOffset(10, 230),
		Size = UDim2.fromOffset(WIDTH - 20, 196),
		BackgroundTransparency = 1,
		Parent = window.face,
	}, {
		UI.make("UIGridLayout", {
			CellSize = UDim2.fromOffset((WIDTH - 40) / 3, 90),
			CellPadding = UDim2.fromOffset(10, 10),
			SortOrder = Enum.SortOrder.LayoutOrder,
		}),
	})
	local petCells: { [string]: { holder: Frame, count: TextLabel } } = {}
	for order, key in Config.PetOrder do
		local info = Config.Pets[key]
		local holder = UI.make("Frame", { LayoutOrder = order, BackgroundTransparency = 1, Visible = false, Parent = owned })
		local face = UI.surface(holder, UI.Colors.card, 16, 1)
		Fenetres.petView(face, UDim2.fromOffset(4, 4), UDim2.fromOffset(82, 82), key)
		UI.text({ Position = UDim2.fromOffset(88, 8), Size = UDim2.new(1, -94, 0, 24), Text = tr("pet_" .. key), TextColor3 = info.color, Parent = face })
		UI.text({ Position = UDim2.fromOffset(88, 36), Size = UDim2.new(1, -94, 0, 20), Text = percent(info.bonus), Parent = face })
		local count = UI.text({ Position = UDim2.fromOffset(88, 60), Size = UDim2.new(1, -94, 0, 22), Text = "", TextColor3 = UI.Colors.cash, Parent = face })
		petCells[key] = { holder = holder, count = count }
	end
	local noPets = UI.text({ Position = UDim2.fromOffset(20, 290), Size = UDim2.new(1, -40, 0, 30), Text = tr("ui_no_pets"), Parent = window.face })

	local progress = UI.text({ Position = UDim2.fromOffset(20, 38), Size = UDim2.new(1, -40, 0, 22), Text = "", Parent = index.face })
	local indexCells: { [string]: { view: ViewportFrame, name: TextLabel } } = {}
	local cellWidth = (WIDTH - 40) / 3
	for i, key in Config.PetOrder do
		local info = Config.Pets[key]
		local column, row = (i - 1) % 3, (i - 1) // 3
		local card = Fenetres.card(index.face, UDim2.fromOffset(10 + column * (cellWidth + 10), 68 + row * 184), UDim2.fromOffset(cellWidth, 174))
		local view = Fenetres.petView(card, UDim2.new(0.5, -42, 0, 2), UDim2.fromOffset(84, 84), key)
		local name = UI.text({ Position = UDim2.fromOffset(6, 88), Size = UDim2.new(1, -12, 0, 24), Text = "???", Parent = card })
		UI.text({ Position = UDim2.fromOffset(6, 112), Size = UDim2.new(1, -12, 0, 18), Text = percent(info.bonus), TextColor3 = UI.Colors.cash, Parent = card })
		-- Œufs qui donnent ce familier, avec la chance de tirage
		local sources = {}
		for _, eggKey in Config.EggOrder do
			local value = chance(Config.Eggs[eggKey], key)
			if value then
				table.insert(sources, string.format("%s %g%%", tr("egg_" .. eggKey), value))
			end
		end
		local source = UI.text({ Position = UDim2.fromOffset(6, 134), Size = UDim2.new(1, -12, 0, 36), Text = table.concat(sources, "\n"), TextColor3 = SOFT, Parent = card })
		UI.make("UITextSizeConstraint", { MaxTextSize = 17, Parent = source })
		indexCells[key] = { view = view, name = name }
	end

	local indexButton = Fenetres.action(window.face, UDim2.fromOffset(10, -14), UDim2.fromOffset(110, 40), UI.Colors.orange, function()
		fenetres.toggle(index)
	end)
	indexButton.set(tr("ui_index"), UI.Colors.orange)
	local back = Fenetres.action(index.face, UDim2.fromOffset(10, -14), UDim2.fromOffset(110, 40), UI.Colors.orange, function()
		fenetres.toggle(window)
	end)
	back.set("‹ " .. tr("ui_pets"), UI.Colors.orange)

	return {
		window = window,
		refresh = function(state)
			local pets = state.pets or {}
			local any = false
			for key, cell in petCells do
				local count = pets[key] or 0
				cell.holder.Visible = count > 0
				cell.count.Text = "x" .. count
				any = any or count > 0
			end
			noPets.Visible = not any
			hint.Text = tr("ui_pets_hint", { Config.PetSlots, math.floor((state.petBonus or 0) * 100 + 0.5) })
			for key, b in eggButtons do
				local cost = Config.eggCost(key, state.rebirths)
				local needed = Config.Eggs[key].rebirths
				if state.rebirths < needed then
					b.set(tr("ui_egg_locked", { needed }), UI.Colors.grey)
				else
					b.set(tr("ui_hatch") .. " · " .. Format.number(cost) .. " $", if state.cash >= cost then UI.Colors.green else UI.Colors.grey)
				end
			end
			for key, cell in indexCells do
				local found = (pets[key] or 0) > 0
				cell.name.Text = if found then tr("pet_" .. key) else "???"
				cell.name.TextColor3 = if found then Config.Pets[key].color else Color3.new(1, 1, 1)
				-- Familier pas encore découvert : seulement sa silhouette
				cell.view.ImageColor3 = if found then Color3.new(1, 1, 1) else Color3.new(0, 0, 0)
			end
			progress.Text = tr("ui_index_progress", {
				Regles.discoveredPets(pets, Config.PetOrder),
				#Config.PetOrder,
				math.floor((state.indexBonus or 0) * 100 + 0.5),
			})
		end,
	}
end

return FenetreFamiliers
