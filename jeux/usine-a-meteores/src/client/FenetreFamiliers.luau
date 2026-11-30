-- Familiers : ton équipe et ta collection, les œufs, puis l'index de tous les familiers.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Format = require(ReplicatedStorage.Commun.Format)
local Regles = require(ReplicatedStorage.Shared.Regles)
local UI = require(script.Parent.Composants)
local Fenetres = require(script.Parent.Fenetres)

local FenetreFamiliers = {}

local WIDTH = 600
local SOFT = Color3.fromRGB(215, 225, 255)
local EGG_ICONS: { [string]: string } = { Basic = "eggBasic", Cosmic = "eggCosmic", Galaxy = "eggGalaxy" }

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

local function page(parent: GuiObject): Frame
	return UI.make("Frame", {
		Position = UDim2.fromOffset(0, 90),
		Size = UDim2.new(1, 0, 1, -90),
		BackgroundTransparency = 1,
		Parent = parent,
	})
end

-- send(action, clé) : « hatch », « equipPet », « unequipPet » ou « bestPets », vérifiés par le serveur
function FenetreFamiliers.new(fenetres, tr: (string, { any }?) -> string, send: (string, string?) -> ())
	local window = fenetres.create(tr("ui_pets"), WIDTH, 450, UI.Colors.purple, true)
	local index = fenetres.create(tr("ui_index_title"), WIDTH, 450, UI.Colors.purple, true)

	local eggPage = page(window.face)
	local teamPage = page(window.face)
	local tabs: { Fenetres.Action } = {}
	local tabNames = { tr("ui_tab_eggs"), tr("ui_tab_mypets") }
	local function show(number: number)
		eggPage.Visible = number == 1
		teamPage.Visible = number == 2
		for i, tab in tabs do
			tab.set(tabNames[i], if i == number then UI.Colors.orange else UI.Colors.grey)
		end
	end
	for i = 1, 2 do
		tabs[i] = Fenetres.action(window.face, UDim2.fromOffset(WIDTH / 2 - 195 + (i - 1) * 200, 40), UDim2.fromOffset(190, 40), UI.Colors.grey, function()
			show(i)
		end)
		tabs[i].button.Name = "Onglet" .. i
	end
	show(1)

	-- Les œufs
	local eggButtons: { [string]: Fenetres.Action } = {}
	local eggWidth = (WIDTH - 20 - 10 * (#Config.EggOrder - 1)) / #Config.EggOrder
	for i, key in Config.EggOrder do
		local egg = Config.Eggs[key]
		local card = Fenetres.card(eggPage, UDim2.fromOffset(10 + (i - 1) * (eggWidth + 10), 6), UDim2.fromOffset(eggWidth, 340))
		UI.icon(card, EGG_ICONS[key] or "eggBasic", UDim2.new(0.5, 0, 0, 68), 112)
		UI.text({ Position = UDim2.fromOffset(6, 134), Size = UDim2.new(1, -12, 0, 30), Text = tr("egg_" .. key), TextColor3 = UI.Colors.cash, Parent = card })
		-- Chances de tirage affichées au joueur
		local odds = {}
		for _, petKey in Config.PetOrder do
			local value = chance(egg, petKey)
			if value then
				table.insert(odds, string.format("%s %g%%", tr("pet_" .. petKey), value))
			end
		end
		UI.text({ Position = UDim2.fromOffset(8, 176), Size = UDim2.new(1, -16, 0, 84), Text = table.concat(odds, "\n"), TextColor3 = SOFT, Parent = card })
		eggButtons[key] = Fenetres.action(card, UDim2.new(0, 8, 1, -64), UDim2.new(1, -16, 0, 52), UI.Colors.grey, function()
			send("hatch", key)
		end)
	end

	-- Ton équipe : une case par place, qu'on touche pour retirer le familier
	local teamBonus = UI.text({ Position = UDim2.fromOffset(16, 0), Size = UDim2.new(1, -32, 0, 24), Text = "", Parent = teamPage })
	local slots = {}
	local team: { string } = {}
	local slotWidth = (WIDTH - 20 - 180 - 8 * Config.PetSlots) / Config.PetSlots
	for i = 1, Config.PetSlots do
		local button, face = UI.bubbleButton({
			Name = "Place" .. i,
			Position = UDim2.fromOffset(10 + (i - 1) * (slotWidth + 8), 30),
			Size = UDim2.fromOffset(slotWidth, 104),
			Parent = teamPage,
		}, UI.Colors.card, 16, function()
			if team[i] then
				send("unequipPet", team[i])
			end
		end)
		local label = UI.text({ Position = UDim2.new(0, 4, 1, -28), Size = UDim2.new(1, -8, 0, 24), Text = "", Parent = face })
		slots[i] = { button = button, face = face, label = label, key = nil :: string?, view = nil :: ViewportFrame? }
	end
	local best = Fenetres.action(teamPage, UDim2.fromOffset(WIDTH - 182, 52), UDim2.fromOffset(172, 60), UI.Colors.green, function()
		send("bestPets", nil)
	end)
	best.button.Name = "Meilleurs"
	best.set(tr("ui_select_best"), UI.Colors.green)

	-- Ta collection : on touche un familier pour l'ajouter à l'équipe
	local owned = UI.make("Frame", {
		Position = UDim2.fromOffset(10, 148),
		Size = UDim2.fromOffset(WIDTH - 20, 196),
		BackgroundTransparency = 1,
		Parent = teamPage,
	}, {
		UI.make("UIGridLayout", {
			CellSize = UDim2.fromOffset((WIDTH - 40) / 3, 86),
			CellPadding = UDim2.fromOffset(10, 8),
			SortOrder = Enum.SortOrder.LayoutOrder,
		}),
	})
	local petCells = {}
	for order, key in Config.PetOrder do
		local info = Config.Pets[key]
		local button, face = UI.bubbleButton({ Name = key, LayoutOrder = order, Visible = false, Parent = owned }, UI.Colors.card, 16, function()
			send("equipPet", key)
		end)
		Fenetres.petView(face, UDim2.fromOffset(4, 2), UDim2.fromOffset(82, 82), key)
		UI.text({ Position = UDim2.fromOffset(88, 8), Size = UDim2.new(1, -94, 0, 24), Text = tr("pet_" .. key), TextColor3 = info.color, Parent = face })
		UI.text({ Position = UDim2.fromOffset(88, 36), Size = UDim2.new(1, -94, 0, 20), Text = percent(info.bonus), Parent = face })
		local count = UI.text({ Position = UDim2.fromOffset(88, 60), Size = UDim2.new(1, -94, 0, 22), Text = "", TextColor3 = UI.Colors.cash, Parent = face })
		-- Nombre d'exemplaires déjà dans l'équipe
		local mark = UI.make("Frame", {
			Position = UDim2.fromOffset(-6, -6),
			Size = UDim2.fromOffset(30, 30),
			BackgroundColor3 = UI.Colors.green,
			Visible = false,
			ZIndex = 4,
			Parent = face,
		}, { UI.corner(15), UI.stroke(Color3.new(1, 1, 1), 3) })
		local markText = UI.text({ Position = UDim2.fromOffset(3, 3), Size = UDim2.new(1, -6, 1, -6), Text = "", Parent = mark })
		petCells[key] = { button = button, count = count, mark = mark, markText = markText }
	end
	local noPets = UI.text({ Position = UDim2.fromOffset(20, 200), Size = UDim2.new(1, -40, 0, 30), Text = tr("ui_no_pets"), Parent = teamPage })
	local tip = UI.text({ Position = UDim2.new(0, 16, 1, -24), Size = UDim2.new(1, -32, 0, 18), Text = tr("ui_pets_tip"), TextColor3 = SOFT, Parent = teamPage })

	-- Index : tous les familiers, découverts ou non
	local progress = UI.text({ Position = UDim2.fromOffset(20, 42), Size = UDim2.new(1, -40, 0, 22), Text = "", Parent = index.face })
	local indexCells: { [string]: { view: ViewportFrame, name: TextLabel } } = {}
	local cellWidth = (WIDTH - 40) / 3
	for i, key in Config.PetOrder do
		local info = Config.Pets[key]
		local column, row = (i - 1) % 3, (i - 1) // 3
		local card = Fenetres.card(index.face, UDim2.fromOffset(10 + column * (cellWidth + 10), 76 + row * 188), UDim2.fromOffset(cellWidth, 174))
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
			team = state.petTeam or {}

			for i, slot in slots do
				local key = team[i]
				if key ~= slot.key then
					slot.key = key
					if slot.view then
						slot.view:Destroy()
						slot.view = nil
					end
					if key then
						slot.view = Fenetres.petView(slot.face, UDim2.new(0.5, -38, 0, 2), UDim2.fromOffset(76, 76), key)
					end
				end
				slot.label.Text = if key then tr("pet_" .. key) else tr("ui_slot_empty")
				slot.label.TextColor3 = if key then Config.Pets[key].color else SOFT
			end
			teamBonus.Text = tr("ui_pets_active", { math.floor((state.petBonus or 0) * 100 + 0.5) })

			local any = false
			for key, cell in petCells do
				local count = pets[key] or 0
				local used = 0
				for _, member in team do
					if member == key then
						used += 1
					end
				end
				cell.button.Visible = count > 0
				cell.count.Text = "x" .. count
				cell.mark.Visible = used > 0
				cell.markText.Text = tostring(used)
				-- Grisé quand on ne peut plus l'ajouter (équipe pleine ou plus d'exemplaire libre)
				UI.recolor(cell.button, if #team < Config.PetSlots and used < count then UI.Colors.card else UI.Colors.greyPurple)
				any = any or count > 0
			end
			noPets.Visible = not any
			tip.Visible = any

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
