-- Chances de tirage montrées avant un achat (règle Roblox sur les tirages aléatoires payants).
-- Se pose dans la fenêtre de la boutique. Les pourcentages suivent les rebirths du joueur et la tempête.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Regles = require(ReplicatedStorage.Shared.Regles)
local UI = require(script.Parent.Composants)
local Fenetres = require(script.Parent.Fenetres)

local FenetreChances = {}

local ROW = 24
local WHITE = Color3.new(1, 1, 1)

local function stormActive(): boolean
	return (ReplicatedStorage:GetAttribute("StormEndsAt") or 0) > workspace:GetServerTimeNow()
end

function FenetreChances.new(parent: GuiObject, tr: (string, { any }?) -> string, getState: () -> any, onClose: () -> ())
	local sheet = UI.make("Frame", {
		Name = "Chances",
		Position = UDim2.fromOffset(0, 40),
		Size = UDim2.new(1, 0, 1, -40),
		BackgroundTransparency = 1,
		Visible = false,
		Parent = parent,
	})

	local function text(position: UDim2, size: UDim2): TextLabel
		local label = UI.text({ Position = position, Size = size, Text = "", TextWrapped = true, Parent = sheet })
		UI.make("UITextSizeConstraint", { MaxTextSize = 22, Parent = label })
		return label
	end
	-- Trois colonnes : rareté, sans le pass, avec le pass. La ligne 0 porte les titres.
	local function cell(column: number, row: number): TextLabel
		return text(UDim2.new((column - 1) / 3, 8, 0, 32 + row * ROW), UDim2.new(1 / 3, -16, 0, ROW - 2))
	end

	local title = text(UDim2.fromOffset(16, 0), UDim2.new(1, -32, 0, 28))
	title.TextColor3 = UI.Colors.cash
	local headers = { cell(2, 0), cell(3, 0) }
	local headerNames = { tr("ui_odds_normal"), tr("pass_LuckyMeteors") }
	local rows: { { TextLabel } } = {}
	for i, rarity in Config.Rarities do
		local name = cell(1, i)
		name.Text = tr("rarity_" .. rarity.text)
		name.TextColor3 = rarity.color
		rows[i] = { cell(2, i), cell(3, i) }
	end
	local notesTop = 36 + (#Config.Rarities + 1) * ROW
	local notes = text(UDim2.fromOffset(16, notesTop), UDim2.new(1, -32, 1, -notesTop - 64))

	local current: string? = nil

	local function render()
		local state = getState()
		local storm = stormActive()
		local hasPass = state.passes.LuckyMeteors == true and state.passesOff.LuckyMeteors ~= true and state.randomRestricted == false
		for column, lucky in { false, true } do
			local luck = Regles.meteorLuck(lucky, storm, Config.LuckyMultiplier, Config.Storm.luck)
			local odds = Regles.rarityOdds(Config.Rarities, luck, state.rebirths)
			-- La colonne qui vaut pour le joueur en ce moment est cochée et en doré
			local mine = lucky == hasPass
			headers[column].Text = (if mine then "✓ " else "") .. headerNames[column]
			headers[column].TextColor3 = if mine then UI.Colors.cash else WHITE
			for i, row in rows do
				row[column].Text = Regles.percent(odds[i])
				row[column].TextColor3 = if mine then UI.Colors.cash else WHITE
			end
		end

		local lines = {}
		if current == "MeteorShower" then
			table.insert(lines, tr("ui_odds_shower", { Config.MeteorShower.count, Config.MeteorShower.legendaries }))
		end
		if storm then
			table.insert(lines, tr("ui_odds_storm"))
		end
		for _, rarity in Config.Rarities do
			if state.rebirths < rarity.rebirths then
				table.insert(lines, tr("ui_odds_locked", { tr("rarity_" .. rarity.text), rarity.rebirths }))
			end
		end
		notes.Text = table.concat(lines, "\n")
	end

	local function refresh()
		if current then
			render()
		end
	end

	local function close()
		current = nil
		sheet.Visible = false
	end

	local back = Fenetres.action(sheet, UDim2.new(0.5, -90, 1, -58), UDim2.fromOffset(180, 46), UI.Colors.green, function()
		close()
		onClose()
	end)
	back.button.Name = "Retour"
	back.set(tr("ui_back"), UI.Colors.green)

	-- Le début et la fin d'une tempête changent les chances
	ReplicatedStorage:GetAttributeChangedSignal("StormEndsAt"):Connect(refresh)

	return {
		open = function(key: string, name: string)
			current = key
			title.Text = name
			render()
			sheet.Visible = true
		end,
		refresh = refresh,
		close = close,
	}
end

return FenetreChances
