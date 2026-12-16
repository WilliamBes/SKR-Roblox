-- Index : les familiers découverts et les météores ramassés, dans une fenêtre à deux onglets.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Regles = require(ReplicatedStorage.Shared.Regles)
local UI = require(script.Parent.Composants)
local Fenetres = require(script.Parent.Fenetres)

local FenetreIndex = {}

local WIDTH = 600
local SOFT = Color3.fromRGB(215, 225, 255)
local PET_COLUMNS = 3
local PET_WIDTH, PET_HEIGHT = 180, 174

local function stormActive(): boolean
	return (ReplicatedStorage:GetAttribute("StormEndsAt") or 0) > workspace:GetServerTimeNow()
end

-- petsWindow : fenêtre rouverte par le bouton de retour
function FenetreIndex.new(fenetres, tr: (string, { any }?) -> string, petsWindow: Fenetres.Window)
	local window = fenetres.create(tr("ui_index"), WIDTH, 450, UI.Colors.purple, true)
	local petPage = Fenetres.page(window.face)
	local meteorPage = Fenetres.page(window.face)
	local specialPage = Fenetres.page(window.face)
	Fenetres.tabs(window.face, { tr("ui_pets"), tr("ui_tab_meteors"), tr("ui_tab_special") }, { petPage, meteorPage, specialPage })

	local back = Fenetres.action(window.face, UDim2.fromOffset(10, -14), UDim2.fromOffset(110, 40), UI.Colors.orange, function()
		fenetres.toggle(petsWindow)
	end)
	back.set("‹ " .. tr("ui_pets"), UI.Colors.orange)

	-- Familiers : seulement les originaux, découverts ou non
	local petProgress = UI.text({ Position = UDim2.fromOffset(20, 0), Size = UDim2.new(1, -40, 0, 22), Text = "", Parent = petPage })
	local petList = Fenetres.scroll(petPage, UDim2.fromOffset(10, 28), UDim2.new(1, -20, 1, -28), Enum.ScrollingDirection.Y)
	petList.CanvasSize = UDim2.fromOffset(0, math.ceil(#Config.PetOrder / PET_COLUMNS) * (PET_HEIGHT + 14))
	local petCells: { [string]: { view: ViewportFrame, name: TextLabel } } = {}
	for i, key in Config.PetOrder do
		local info = Config.Pets[key]
		local column, row = (i - 1) % PET_COLUMNS, (i - 1) // PET_COLUMNS
		local card = Fenetres.card(petList, UDim2.fromOffset(4 + column * (PET_WIDTH + 10), 4 + row * (PET_HEIGHT + 14)), UDim2.fromOffset(PET_WIDTH, PET_HEIGHT))
		local view = Fenetres.petView(card, UDim2.new(0.5, -42, 0, 2), UDim2.fromOffset(84, 84), key)
		local name = UI.text({ Position = UDim2.fromOffset(6, 88), Size = UDim2.new(1, -12, 0, 24), Text = "???", Parent = card })
		UI.text({ Position = UDim2.fromOffset(6, 112), Size = UDim2.new(1, -12, 0, 18), Text = Fenetres.percent(info.bonus), TextColor3 = UI.Colors.cash, Parent = card })
		-- Œufs qui donnent ce familier, avec la chance de tirage
		local sources = {}
		for _, eggKey in Config.EggOrder do
			local value = Fenetres.chance(Config.Eggs[eggKey], key)
			if value then
				table.insert(sources, string.format("%s %g%%", tr("egg_" .. eggKey), value))
			end
		end
		local source = UI.text({ Position = UDim2.fromOffset(6, 134), Size = UDim2.new(1, -12, 0, 36), Text = table.concat(sources, "\n"), TextColor3 = SOFT, Parent = card })
		UI.make("UITextSizeConstraint", { MaxTextSize = 17, Parent = source })
		petCells[key] = { view = view, name = name }
	end

	-- Météores : une carte par rareté, toutes visibles en largeur
	local meteorProgress = UI.text({ Position = UDim2.fromOffset(20, 0), Size = UDim2.new(1, -40, 0, 22), Text = "", Parent = meteorPage })
	local meteorCells = {}
	local width = (WIDTH - 20 - 8 * (#Config.Rarities - 1)) / #Config.Rarities
	for i, rarity in Config.Rarities do
		local card = Fenetres.card(meteorPage, UDim2.fromOffset(10 + (i - 1) * (width + 8), 40), UDim2.fromOffset(width, 270))
		local tint = Fenetres.meteorView(card, UDim2.new(0.5, -48, 0, 10), UDim2.fromOffset(96, 96), rarity)
		local name = UI.text({ Position = UDim2.fromOffset(6, 114), Size = UDim2.new(1, -12, 0, 26), Text = "???", Parent = card })
		UI.text({ Position = UDim2.fromOffset(6, 142), Size = UDim2.new(1, -12, 0, 24), Text = tr("ui_meteor_value", { rarity.multiplier }), TextColor3 = UI.Colors.cash, Parent = card })
		-- Chance de tomber sur l'usine du joueur, selon ses rebirths, la tempête et le pass Météores chanceux
		local chance = UI.text({ Position = UDim2.fromOffset(6, 168), Size = UDim2.new(1, -12, 0, 24), Text = "", TextColor3 = SOFT, Parent = card })
		-- Nombre ramassé, ou condition de rebirth tant que la rareté ne peut pas tomber
		local detail = UI.text({ Position = UDim2.fromOffset(6, 198), Size = UDim2.new(1, -12, 0, 56), Text = "", TextColor3 = SOFT, TextWrapped = true, Parent = card })
		UI.make("UITextSizeConstraint", { MaxTextSize = 22, Parent = detail })
		meteorCells[i] = { tint = tint, name = name, chance = chance, detail = detail }
	end

	-- Météores spéciaux : une carte par type, à part des raretés (ils tombent selon Config.Special, pas selon la chance)
	local specialProgress = UI.text({ Position = UDim2.fromOffset(20, 0), Size = UDim2.new(1, -40, 0, 22), Text = "", Parent = specialPage })
	local specialCells = {}
	local specialWidth = (WIDTH - 20 - 8 * (#Config.Special.order - 1)) / #Config.Special.order
	for i, key in Config.Special.order do
		local settings = Config.Special.types[key]
		local card = Fenetres.card(specialPage, UDim2.fromOffset(10 + (i - 1) * (specialWidth + 8), 40), UDim2.fromOffset(specialWidth, 270))
		local tint = Fenetres.meteorView(card, UDim2.new(0.5, -48, 0, 10), UDim2.fromOffset(96, 96), { key = key, color = settings.color }, "ModelesSpeciaux")
		local name = UI.text({ Position = UDim2.fromOffset(6, 114), Size = UDim2.new(1, -12, 0, 26), Text = "???", Parent = card })
		UI.text({ Position = UDim2.fromOffset(6, 142), Size = UDim2.new(1, -12, 0, 24), Text = tr("ui_meteor_value", { settings.valueFactor }), TextColor3 = UI.Colors.cash, Parent = card })
		local how = if key == "Cristal" then tr("special_Cristal_desc", { settings.hits })
			elseif key == "Instable" then tr("special_Instable_desc", { settings.seconds })
			else tr("special_" .. key .. "_desc")
		local desc = UI.text({ Position = UDim2.fromOffset(8, 170), Size = UDim2.new(1, -16, 0, 48), Text = how, TextColor3 = SOFT, TextWrapped = true, Parent = card })
		UI.make("UITextSizeConstraint", { MaxTextSize = 20, Parent = desc })
		local count = UI.text({ Position = UDim2.fromOffset(6, 226), Size = UDim2.new(1, -12, 0, 30), Text = "", TextColor3 = SOFT, Parent = card })
		specialCells[key] = { tint = tint, name = name, count = count }
	end

	return {
		window = window,
		refresh = function(state)
			local pets = state.pets or {}
			for key, cell in petCells do
				local found = Regles.hasPet(pets, key)
				cell.name.Text = if found then Fenetres.petName(tr, key) else "???"
				cell.name.TextColor3 = if found then Config.Pets[key].color else Color3.new(1, 1, 1)
				-- Familier pas encore découvert : seulement sa silhouette
				cell.view.ImageColor3 = if found then Color3.new(1, 1, 1) else Color3.new(0, 0, 0)
			end
			petProgress.Text = tr("ui_index_progress", {
				Regles.discoveredPets(pets, Config.PetOrder),
				#Config.PetOrder,
				math.floor((state.indexBonus or 0) * 100 + 0.5),
			})

			-- Chances réelles en ce moment : pass chanceux (si possédé, activé et pas restreint) et tempête comptés, comme dans la boutique
			local lucky = state.passes ~= nil and state.passes.LuckyMeteors == true and state.passesOff.LuckyMeteors ~= true and state.randomRestricted == false
			local luck = Regles.meteorLuck(lucky, stormActive(), Config.LuckyMultiplier, Config.Storm.luck)
			local odds = Regles.rarityOdds(Config.Rarities, luck, state.rebirths or 0)

			local meteors = state.meteorsFound or {}
			local discovered = 0
			for i, rarity in Config.Rarities do
				local cell = meteorCells[i]
				local count = meteors[rarity.key] or 0
				local found = count > 0
				if found then
					discovered += 1
				end
				cell.tint(found)
				local unlocked = (state.rebirths or 0) >= rarity.rebirths
				cell.chance.Text = if unlocked then tr("ui_meteor_chance", { Regles.percent(odds[i]) }) else ""
				cell.name.Text = if found then tr("rarity_" .. rarity.text) else "???"
				cell.name.TextColor3 = if found then rarity.color else Color3.new(1, 1, 1)
				cell.detail.Text = if not found and rarity.rebirths > (state.rebirths or 0)
					then tr("ui_egg_locked", { rarity.rebirths })
					else tr("ui_meteor_count", { count })
			end
			meteorProgress.Text = tr("ui_index_found", { discovered, #Config.Rarities })

			-- Météores spéciaux : comptés à part, sous « Special_<type> »
			local specialFound = 0
			for key, cell in specialCells do
				local caught = meteors["Special_" .. key] or 0
				local found = caught > 0
				if found then
					specialFound += 1
				end
				cell.tint(found)
				cell.name.Text = if found then tr("special_" .. key) else "???"
				cell.name.TextColor3 = if found then Config.Special.types[key].color else Color3.new(1, 1, 1)
				cell.count.Text = tr("ui_meteor_count", { caught })
			end
			specialProgress.Text = tr("ui_index_found", { specialFound, #Config.Special.order })
		end,
	}
end

return FenetreIndex
