-- Affichage permanent : l'argent en haut et la colonne de boutons à gauche.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Marche = require(ReplicatedStorage.Shared.Marche)
local UI = require(script.Parent.Composants)

local Hud = {}

local BUTTON = 82 -- côté d'un bouton de la colonne
local GAP = 12

function Hud.start(ctx: any)
	local top = UI.make("Frame", {
		Name = "Argent",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 6),
		Size = UDim2.fromOffset(260, 58),
		BackgroundTransparency = 1,
		Parent = ctx.gui,
	})
	local face = UI.surface(top, UI.Colors.panel, 29, 0.85)
	UI.emoji(face, "💰", UDim2.new(0, 32, 0.5, 0), 40)
	local money = UI.text({
		Name = "Montant",
		Position = UDim2.fromOffset(58, 8),
		Size = UDim2.new(1, -72, 1, -16),
		Text = "0 $",
		TextColor3 = UI.Colors.cash,
		Parent = face,
	})
	ctx.onState(function(state)
		money.Text = Marche.money(state.money)
	end)

	local column = UI.make("Frame", {
		Name = "Boutons",
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, 10, 0.45, 0),
		Size = UDim2.fromOffset(BUTTON * 2 + GAP, BUTTON * 3 + GAP * 2),
		BackgroundTransparency = 1,
		Parent = ctx.gui,
	})

	local count = 0
	-- Ajoute un bouton à la colonne (deux de large). Renvoie le bouton et sa pastille de rappel.
	function ctx.addButton(name: string, icon: string, labelKey: string, color: Color3, onClick: () -> ()): (TextButton, Frame)
		local x, y = count % 2, count // 2
		count += 1
		local b, buttonFace = UI.bubbleButton({
			Name = name,
			Position = UDim2.fromOffset(x * (BUTTON + GAP), y * (BUTTON + GAP)),
			Size = UDim2.fromOffset(BUTTON, BUTTON),
			Parent = column,
		}, color, 20, onClick)
		UI.emoji(buttonFace, icon, UDim2.fromScale(0.5, 0.38), 44)
		UI.text({ Position = UDim2.new(0, 3, 1, -28), Size = UDim2.new(1, -6, 0, 24), Text = ctx.tr(labelKey), Parent = buttonFace })
		local dot = UI.make("Frame", {
			Name = "Rappel",
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.new(1, -6, 0, 6),
			Size = UDim2.fromOffset(22, 22),
			BackgroundColor3 = UI.Colors.red,
			Visible = false,
			ZIndex = 5,
			Parent = b,
		}, { UI.corner(11), UI.stroke(Color3.new(1, 1, 1), 2) })
		return b, dot
	end
end

return Hud
