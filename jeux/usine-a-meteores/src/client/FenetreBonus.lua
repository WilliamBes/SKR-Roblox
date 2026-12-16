-- Fenêtre « Bonus » : d'où vient le multiplicateur de gains affiché en haut. Elle ne calcule que l'affichage
-- à partir de l'état envoyé par le serveur (le vrai calcul est dans EconomyService.multiplier).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local UI = require(script.Parent.Composants)
local Fenetres = require(script.Parent.Fenetres)

local FenetreBonus = {}

local WIDTH = 520
local TOP = 42
local ROW, GAP = 44, 6
local TOTAL_HEIGHT = 56
local INACTIVE = Color3.fromRGB(185, 175, 205) -- ligne de bonus qui ne joue pas

-- Une ligne par source de bonus, dans l'ordre d'affichage : clé de texte (bonus_<clé>)
local SOURCES = { "rebirth", "pass", "boost", "pets", "pet_index", "friends" }

-- Toutes les lignes sont toujours affichées : la fenêtre a donc une hauteur fixe
local HEIGHT = TOP + #SOURCES * (ROW + GAP) + 6 + TOTAL_HEIGHT + 22

-- Texte « ×2.5 » d'un multiplicateur
local function times(value: number): string
	return "×" .. string.format("%g", math.floor(value * 100 + 0.5) / 100)
end

-- Valeur de chaque source dans l'état : nil quand elle ne joue pas (la ligne reste affichée, grisée, avec « — »)
local function values(state): { [string]: string? }
	local passes = state.passes or {}
	return {
		rebirth = times(Config.rebirthMultiplier(state.rebirths)),
		pass = if passes.DoubleCash and not (state.passesOff or {}).DoubleCash then times(2) else nil,
		boost = if (state.boostRemaining or 0) > 0 then times(Config.Boost.multiplier) else nil,
		pets = if (state.petBonus or 0) > 0 then Fenetres.percent(state.petBonus) else nil,
		pet_index = if (state.indexBonus or 0) > 0 then Fenetres.percent(state.indexBonus) else nil,
		friends = if (state.friendBonus or 0) > 0 then Fenetres.percent(state.friendBonus) else nil,
	}
end

function FenetreBonus.new(fenetres, tr: (string, { any }?) -> string)
	local window = fenetres.create(tr("ui_bonus_title"), WIDTH, HEIGHT, UI.Colors.green)

	local rows: { [string]: { name: TextLabel, value: TextLabel } } = {}
	for i, key in SOURCES do
		local face = Fenetres.card(window.face, UDim2.fromOffset(10, TOP + (i - 1) * (ROW + GAP)), UDim2.new(1, -20, 0, ROW))
		face.Parent.Name = "Bonus_" .. key
		local name = UI.text({ Position = UDim2.fromOffset(14, 6), Size = UDim2.new(0.6, -14, 1, -12), Text = tr("bonus_" .. key), Parent = face })
		name.TextXAlignment = Enum.TextXAlignment.Left
		local value = UI.text({
			Position = UDim2.new(0.6, 0, 0, 6),
			Size = UDim2.new(0.4, -14, 1, -12),
			Text = "",
			TextColor3 = UI.Colors.cash,
			Parent = face,
		})
		value.TextXAlignment = Enum.TextXAlignment.Right
		rows[key] = { name = name, value = value }
	end

	-- Total en bas, sur fond vert
	local totalHolder = UI.make("Frame", {
		Name = "Bonus_total",
		Position = UDim2.fromOffset(10, TOP + #SOURCES * (ROW + GAP) + 6),
		Size = UDim2.new(1, -20, 0, TOTAL_HEIGHT),
		BackgroundTransparency = 1,
		Parent = window.face,
	})
	local totalFace = UI.surface(totalHolder, UI.Colors.green, 18)
	local totalName = UI.text({ Position = UDim2.fromOffset(16, 8), Size = UDim2.new(0.5, -16, 1, -16), Text = tr("bonus_total"), Parent = totalFace })
	totalName.TextXAlignment = Enum.TextXAlignment.Left
	local totalValue = UI.text({ Position = UDim2.new(0.5, 0, 0, 6), Size = UDim2.new(0.5, -16, 1, -12), Text = "", Parent = totalFace })
	totalValue.TextXAlignment = Enum.TextXAlignment.Right

	return {
		window = window,
		refresh = function(state)
			local shown = values(state)
			for _, key in SOURCES do
				local row = rows[key]
				local text = shown[key]
				-- Toutes les lignes restent visibles : celles qui ne jouent pas sont grisées
				row.value.Text = text or "—"
				row.value.TextColor3 = if text then UI.Colors.cash else INACTIVE
				row.name.TextColor3 = if text then Color3.new(1, 1, 1) else INACTIVE
			end
			totalValue.Text = times(state.multiplier)
		end,
	}
end

return FenetreBonus
