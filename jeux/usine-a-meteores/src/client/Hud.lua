-- Affichage permanent : argent en haut et colonne de boutons à gauche.
local UI = require(script.Parent.Composants)

local Hud = {}

-- Pastille de l'argent avec le multiplicateur, puis deux étiquettes (monde et tempête)
function Hud.top(gui: ScreenGui)
	local top = UI.make("Frame", {
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 10),
		Size = UDim2.fromOffset(520, 116),
		BackgroundTransparency = 1,
		Parent = gui,
	})
	local pill = UI.make("Frame", {
		Position = UDim2.fromOffset(90, 0),
		Size = UDim2.fromOffset(340, 72),
		BackgroundTransparency = 1,
		Parent = top,
	})
	local face = UI.surface(pill, UI.Colors.panel, 36, 0.82)
	UI.icon(face, "coin", UDim2.new(0, 36, 0.5, 0), 56)
	local cash = UI.text({
		Position = UDim2.fromOffset(70, 6),
		Size = UDim2.fromOffset(160, 60),
		Text = "0 $",
		TextColor3 = UI.Colors.cash,
		Parent = face,
	})
	-- Revenu passif et bonus d'amis, sous l'argent quand il y en a
	local info = UI.text({
		Position = UDim2.fromOffset(70, 46),
		Size = UDim2.fromOffset(160, 20),
		Text = "",
		Visible = false,
		Parent = face,
	})
	local badge = UI.make("Frame", {
		Position = UDim2.fromOffset(236, 14),
		Size = UDim2.fromOffset(100, 40),
		BackgroundTransparency = 1,
		ZIndex = 2,
		Parent = face,
	})
	-- Le texte laisse à droite la place du « i » : ils ne se recouvrent jamais
	local multiplier = UI.text({
		Position = UDim2.fromOffset(4, 5),
		Size = UDim2.new(1, -36, 1, -10),
		Text = "x1",
		Parent = UI.surface(badge, UI.Colors.green, 20),
	})
	-- Toucher le multiplicateur ouvre la fenêtre des bonus
	local multiplierButton = UI.make("TextButton", {
		Name = "BoutonBonus",
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		Text = "",
		ZIndex = 5,
		Parent = badge,
	})
	-- Petit « i » à droite, dans le badge : le multiplicateur se touche pour voir son détail
	local infoDot = UI.make("Frame", {
		Name = "PastilleInfo",
		Position = UDim2.new(1, -30, 0.5, -12),
		Size = UDim2.fromOffset(24, 24),
		BackgroundTransparency = 1,
		ZIndex = 6,
		Parent = badge,
	})
	UI.text({ Position = UDim2.fromOffset(0, 1), Size = UDim2.new(1, 0, 1, -2), Text = "i", ZIndex = 7, Parent = UI.surface(infoDot, UI.Colors.blue, 12) })

	local function chip(x: number, width: number): TextLabel
		local back = UI.make("Frame", {
			Position = UDim2.fromOffset(x, 84),
			Size = UDim2.fromOffset(width, 32),
			BackgroundColor3 = UI.Colors.chip,
			BackgroundTransparency = 0.25,
			Parent = top,
		}, { UI.corner(14) })
		return UI.text({ Position = UDim2.fromOffset(10, 3), Size = UDim2.new(1, -20, 1, -6), Text = "", Parent = back })
	end

	return {
		frame = top,
		pill = pill,
		cash = cash,
		multiplier = multiplier,
		multiplierButton = multiplierButton,
		world = chip(0, 322),
		storm = chip(330, 190),
		-- Le texte d'argent remonte quand la ligne de revenu s'affiche
		setInfo = function(text: string)
			info.Text = text
			info.Visible = text ~= ""
			cash.Size = UDim2.fromOffset(160, if text ~= "" then 40 else 60)
		end,
	}
end

-- Colonne de gauche : trois grands boutons, puis deux petits côte à côte
function Hud.side(gui: ScreenGui)
	local column = UI.make("Frame", {
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, 12, 0.5, 0),
		Size = UDim2.fromOffset(112, 424),
		BackgroundTransparency = 1,
		ZIndex = 0, -- les fenêtres passent par-dessus
		Parent = gui,
	})

	local function big(order: number, icon: string, label: string, color: Color3, onClick: (() -> ())?): TextButton
		local b, face = UI.bubbleButton({
			Position = UDim2.fromOffset(0, (order - 1) * 124),
			Size = UDim2.fromOffset(110, 110),
			Parent = column,
		}, color, 26, onClick)
		UI.icon(face, icon, UDim2.fromScale(0.5, 0.4), 66)
		UI.text({ Position = UDim2.new(0, 4, 1, -32), Size = UDim2.new(1, -8, 0, 28), Text = label, Parent = face })
		return b
	end

	-- Petits boutons en grille : 3 par ligne sous les grands boutons (ordinateur), ou 2 colonnes à droite
	-- des grands (téléphone). Les boutons suivent l’ordre croissant de order ; un bouton caché garde sa case.
	local smalls: { { order: number, button: TextButton } } = {}
	local touch = false
	local function layout()
		local columns = if touch then 2 else 3
		local rows = math.ceil(#smalls / columns)
		table.sort(smalls, function(a, b)
			return a.order < b.order
		end)
		for i, entry in smalls do
			local b = entry.button
			local x, y = (i - 1) % columns, (i - 1) // columns
			if touch then
				b.Position = UDim2.fromOffset(120 + x * 70, y * 124)
				b.Size = UDim2.fromOffset(64, 110)
			else
				b.Position = UDim2.fromOffset(x * 58, 376 + y * 48)
				b.Size = UDim2.fromOffset(52, 42)
			end
		end
		if touch then
			column.Size = UDim2.fromOffset(254, math.max(364, rows * 124 - 14))
		else
			column.Size = UDim2.fromOffset(172, 376 + rows * 48 - 6)
		end
	end

	local function small(order: number, label: string, color: Color3, onClick: (() -> ())?): TextButton
		local b, face = UI.bubbleButton({ Size = UDim2.fromOffset(52, 42), Parent = column }, color, 14, onClick)
		UI.text({ Position = UDim2.fromOffset(3, 8), Size = UDim2.new(1, -6, 1, -16), Text = label, Parent = face })
		table.insert(smalls, { order = order, button = b })
		layout()
		return b
	end

	-- Téléphone : assez hauts et larges pour le doigt même quand tout est réduit (écran de 360 px de haut)
	local function forTouch()
		touch = true
		layout()
	end

	return { column = column, big = big, small = small, forTouch = forTouch }
end

return Hud
