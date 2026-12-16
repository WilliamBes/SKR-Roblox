-- Familiers : les œufs, puis ton équipe et ta collection avec la fusion. L'index est dans FenetreIndex.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Format = require(ReplicatedStorage.Commun.Format)
local Regles = require(ReplicatedStorage.Shared.Regles)
local UI = require(script.Parent.Composants)
local Fenetres = require(script.Parent.Fenetres)
local FenetreIndex = require(script.Parent.FenetreIndex)
local PageExpeditions = require(script.Parent.PageExpeditions)

local FenetreFamiliers = {}

local WIDTH = 600
local SOFT = Color3.fromRGB(215, 225, 255)
local LOSS = Color3.fromRGB(255, 140, 140)
local RED = Color3.fromRGB(230, 60, 75)
local REMOVE_SIZE = 38 -- croix de retrait d'une case d'équipe, assez grande pour le doigt
local EGG_WIDTH = 176 -- environ trois œufs visibles, les autres en faisant défiler
local PET_WIDTH, PET_HEIGHT = 270, 86
local FUSE_WIDTH = 80 -- assez large pour le doigt, même sur téléphone
local CONFIRM_SECONDS = 4 -- délai pour confirmer une fusion
local FUSE_READY_TINT = UI.Colors.card:Lerp(UI.Colors.gold, 0.45) -- carte dont la fusion est possible
local FUSE_CONFIRM_TINT = UI.Colors.card:Lerp(UI.Colors.orange, 0.65) -- carte dont la fusion attend sa confirmation

-- Bonus d'équipe actuel et après la fusion de key : elle peut le faire baisser
local function fusionPreview(state, key: string): (number, number)
	local golden = "Golden" .. key
	local after = table.clone(state.petsFree or state.pets)
	Regles.fuse(after, key, golden, Config.Fusion.count)
	local team = if state.petManual
		then Regles.teamAfterFusion(state.petTeam, after, golden, Config.PetSlots)
		else Config.equippedPets(after)
	return Config.teamBonus(state.petTeam), Config.teamBonus(team)
end

-- send(action, clé) : « hatch », « equipPet », « unequipPet », « bestPets » ou « fusePet », vérifiés par le serveur
function FenetreFamiliers.new(fenetres, tr: (string, { any }?) -> string, send: (string, any?, any?) -> (), onReady: () -> ())
	local window = fenetres.create(tr("ui_pets"), WIDTH, 450, UI.Colors.purple, true)
	local index = FenetreIndex.new(fenetres, tr, window)

	local eggPage = Fenetres.page(window.face)
	local teamPage = Fenetres.page(window.face)

	-- Les œufs, côte à côte dans une liste qui défile en largeur
	local eggList = Fenetres.scroll(eggPage, UDim2.fromOffset(10, 0), UDim2.new(1, -20, 1, 0), Enum.ScrollingDirection.X)
	eggList.CanvasSize = UDim2.fromOffset(#Config.EggOrder * (EGG_WIDTH + 10), 0)
	-- Deux boutons par œuf : un seul œuf, ou plusieurs d’un coup (Config.HatchCounts)
	local eggButtons: { [string]: { Fenetres.Action } } = {}
	for i, key in Config.EggOrder do
		local egg = Config.Eggs[key]
		local card = Fenetres.card(eggList, UDim2.fromOffset(4 + (i - 1) * (EGG_WIDTH + 10), 4), UDim2.fromOffset(EGG_WIDTH, 346))
		Fenetres.eggIcon(card, key, UDim2.new(0.5, 0, 0, 68), 112)
		UI.text({ Position = UDim2.fromOffset(6, 134), Size = UDim2.new(1, -12, 0, 30), Text = tr("egg_" .. key), TextColor3 = UI.Colors.cash, Parent = card })
		-- Chances de tirage affichées au joueur
		local odds = {}
		for _, petKey in Config.PetOrder do
			local value = Fenetres.chance(egg, petKey)
			if value then
				table.insert(odds, string.format("%s %g%%", Fenetres.petName(tr, petKey), value))
			end
		end
		UI.text({ Position = UDim2.fromOffset(8, 170), Size = UDim2.new(1, -16, 0, 80), Text = table.concat(odds, "\n"), TextColor3 = SOFT, Parent = card })
		local buttons = {}
		for n, count in Config.HatchCounts do
			-- Le premier bouton (un œuf) est le plus grand, les autres se rangent dessous
			local y = if n == 1 then 254 else 254 + 44 + (n - 2) * 44
			local height = if n == 1 then 40 else 38
			local button = Fenetres.action(card, UDim2.fromOffset(8, y), UDim2.new(1, -16, 0, height), UI.Colors.grey, function()
				send("hatch", key, count)
			end)
			button.button.Name = "Ouvrir" .. count .. key
			buttons[n] = button
		end
		eggButtons[key] = buttons
	end

	-- Ton équipe : une case par place, avec une croix en haut à droite pour retirer le familier (toucher la case marche aussi)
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
		local remove, removeFace = UI.bubbleButton({
			Name = "Retirer",
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.new(1, -3, 0, 3),
			Size = UDim2.fromOffset(REMOVE_SIZE, REMOVE_SIZE),
			Visible = false,
			ZIndex = 5,
			Parent = button,
		}, RED, 12, function()
			if team[i] then
				send("unequipPet", team[i])
			end
		end)
		UI.text({ Position = UDim2.fromOffset(4, 4), Size = UDim2.new(1, -8, 1, -8), Text = "X", ZIndex = 6, Parent = removeFace })
		slots[i] = { button = button, face = face, label = label, remove = remove, key = nil :: string?, view = nil :: ViewportFrame? }
	end
	local best = Fenetres.action(teamPage, UDim2.fromOffset(WIDTH - 182, 52), UDim2.fromOffset(172, 60), UI.Colors.green, function()
		send("bestPets", nil)
	end)
	best.button.Name = "Meilleurs"
	best.set(tr("ui_select_best"), UI.Colors.green)

	-- Ta collection : on touche un familier pour l'ajouter à l'équipe
	local owned = Fenetres.scroll(teamPage, UDim2.fromOffset(10, 142), UDim2.fromOffset(WIDTH - 20, 168), Enum.ScrollingDirection.Y)
	UI.make("UIPadding", { PaddingLeft = UDim.new(0, 8), PaddingTop = UDim.new(0, 8), Parent = owned })
	UI.make("UIGridLayout", {
		CellSize = UDim2.fromOffset(PET_WIDTH, PET_HEIGHT),
		CellPadding = UDim2.fromOffset(10, 12),
		FillDirectionMaxCells = 2,
		SortOrder = Enum.SortOrder.LayoutOrder,
		Parent = owned,
	})
	local petCells = {}
	local noPets = UI.text({ Position = UDim2.fromOffset(20, 200), Size = UDim2.new(1, -40, 0, 30), Text = tr("ui_no_pets"), Parent = teamPage })
	-- Ligne d'aide, remplacée par l'aperçu pendant la confirmation d'une fusion
	-- Deux lignes pour que l’aide laisse place à la question de fusion (qui nomme le familier) et à l’aperçu du bonus
	local tip = UI.text({ Position = UDim2.new(0, 16, 1, -48), Size = UDim2.new(1, -32, 0, 44), Text = tr("ui_pets_tip"), TextColor3 = SOFT, TextWrapped = true, Parent = teamPage })

	-- Fusion en deux appuis
	local lastState: any = nil
	local confirmKey: string? = nil
	local confirmRun = 0 -- change à chaque demande, pour ignorer les anciens délais

	local function showFusion()
		for key, cell in petCells do
			if cell.fuse then
				-- La carte prend une teinte dorée (fusion possible) puis orange (confirmation) : on voit à qui appartient la fusion
				local confirming = key == confirmKey
				UI.recolor(cell.button, if confirming then FUSE_CONFIRM_TINT elseif cell.ready then FUSE_READY_TINT else cell.baseColor)
				if confirming then
					cell.fuse.set(tr("ui_fuse_confirm"), UI.Colors.orange)
				else
					cell.fuse.set(tr("ui_fuse"), UI.Colors.gold)
				end
			end
		end
		if confirmKey then
			local now, after = fusionPreview(lastState, confirmKey)
			-- Première ligne : quel familier, en quoi ; seconde : ce que ça change pour l'équipe
			local question = tr("ui_fuse_ask", { Config.Fusion.count, Fenetres.petName(tr, confirmKey), Fenetres.petName(tr, "Golden" .. confirmKey) })
			tip.Text = question .. "\n" .. tr("ui_fuse_preview", { math.floor(now * 100 + 0.5), math.floor(after * 100 + 0.5) })
			tip.TextColor3 = if after < now then LOSS else UI.Colors.cash
		else
			tip.Text = tr("ui_pets_tip")
			tip.TextColor3 = SOFT
		end
	end

	local function cancelFusion()
		if confirmKey then
			confirmKey = nil
			confirmRun += 1
			showFusion()
		end
	end

	local function pressFuse(key: string)
		if confirmKey == key then
			cancelFusion()
			send("fusePet", key)
			return
		end
		confirmKey = key
		confirmRun += 1
		local current = confirmRun
		showFusion()
		task.delay(CONFIRM_SECONDS, function()
			if confirmRun == current then
				cancelFusion()
			end
		end)
	end

	for order, key in Config.AllPetOrder do
		local info = Config.Pets[key]
		local cell = UI.make("Frame", { Name = key, LayoutOrder = order, BackgroundTransparency = 1, Visible = false, Parent = owned })
		local button, face = UI.bubbleButton({ Name = "Equiper", Size = UDim2.fromScale(1, 1), Parent = cell }, UI.Colors.card, 16, function()
			send("equipPet", key)
		end)
		Fenetres.petView(face, UDim2.fromOffset(4, 2), UDim2.fromOffset(82, 82), key)
		UI.text({ Position = UDim2.fromOffset(88, 8), Size = UDim2.new(1, -94, 0, 24), Text = Fenetres.petName(tr, key), TextColor3 = info.color, Parent = face })
		UI.text({ Position = UDim2.fromOffset(88, 36), Size = UDim2.new(1, -94, 0, 20), Text = Fenetres.percent(info.bonus), Parent = face })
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
		-- Bouton de fusion à côté de la case, pour les familiers non dorés
		local fuse: Fenetres.Action? = nil
		if not info.golden then
			local action = Fenetres.action(cell, UDim2.new(1, -FUSE_WIDTH, 0, 0), UDim2.new(0, FUSE_WIDTH, 1, 0), UI.Colors.gold, function()
				pressFuse(key)
			end)
			action.button.Name = "Fusionner"
			action.button.Visible = false
			fuse = action
		end
		petCells[key] = { cell = cell, button = button, count = count, mark = mark, markText = markText, fuse = fuse, ready = false, baseColor = UI.Colors.card }
	end

	local expeditions = PageExpeditions.new(window.face, tr, send, onReady)
	Fenetres.tabs(window.face, { tr("ui_tab_eggs"), tr("ui_tab_mypets"), tr("ui_tab_expeditions") }, { eggPage, teamPage, expeditions.page }, cancelFusion)
	window.frame:GetPropertyChangedSignal("Visible"):Connect(cancelFusion)

	local indexButton = Fenetres.action(window.face, UDim2.fromOffset(10, -14), UDim2.fromOffset(110, 40), UI.Colors.orange, function()
		fenetres.toggle(index.window)
	end)
	indexButton.set(tr("ui_index"), UI.Colors.orange)

	return {
		window = window,
		index = index,
		refresh = function(state)
			lastState = state
			local pets = state.pets or {}
			local free = state.petsFree or pets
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
				slot.remove.Visible = key ~= nil
				slot.label.Text = if key then Fenetres.petName(tr, key) else tr("ui_slot_empty")
				slot.label.TextColor3 = if key then Config.Pets[key].color else SOFT
			end
			teamBonus.Text = tr("ui_pets_active", { math.floor((state.petBonus or 0) * 100 + 0.5) })

			local shown = 0
			for key, cell in petCells do
				local count = pets[key] or 0
				local freeCount = free[key] or 0
				local away = count - freeCount
				local used = 0
				for _, member in team do
					if member == key then
						used += 1
					end
				end
				cell.cell.Visible = count > 0
				cell.count.Text = "x" .. count .. (if away > 0 then " · " .. tr("exp_away", { away }) else "")
				cell.mark.Visible = used > 0
				cell.markText.Text = tostring(used)
				-- Grisé quand on ne peut plus l'ajouter (équipe pleine ou plus d'exemplaire libre)
				cell.baseColor = if #team < Config.PetSlots and used < freeCount then UI.Colors.card else UI.Colors.greyPurple
				UI.recolor(cell.button, cell.baseColor)
				if cell.fuse then
					local ready = freeCount >= Config.Fusion.count
					cell.ready = ready
					cell.fuse.button.Visible = ready
					cell.button.Size = if ready then UDim2.new(1, -FUSE_WIDTH - 8, 1, 0) else UDim2.fromScale(1, 1)
				end
				if count > 0 then
					shown += 1
				end
			end
			owned.CanvasSize = UDim2.fromOffset(0, 8 + math.ceil(shown / 2) * (PET_HEIGHT + 12))
			noPets.Visible = shown == 0
			tip.Visible = shown > 0
			if confirmKey and (free[confirmKey] or 0) < Config.Fusion.count then
				confirmKey = nil
			end
			showFusion()

			for key, buttons in eggButtons do
				local needed = Config.Eggs[key].rebirths
				for n, count in Config.HatchCounts do
					local cost = Config.eggCost(key, state.rebirths) * count
					local b = buttons[n]
					if state.rebirths < needed then
						-- Œuf pas encore débloqué : un seul bouton, le second est caché
						b.button.Visible = n == 1
						b.set(tr("ui_egg_locked", { needed }), UI.Colors.grey)
					else
						b.button.Visible = true
						local color = if state.cash >= cost then UI.Colors.green else UI.Colors.grey
						if count == 1 then
							b.set(tr("ui_hatch") .. " · " .. Format.number(cost) .. " $", color)
						else
							b.set(tr("ui_hatch_many", { count, Format.number(cost) }), color)
						end
					end
				end
			end

			index.refresh(state)
			expeditions.refresh(state)
		end,
	}
end

return FenetreFamiliers
