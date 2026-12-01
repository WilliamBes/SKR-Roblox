-- Panneau des améliorations à droite, repliable. Ne calcule rien : Interface lui donne les textes à afficher.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Config = require(ReplicatedStorage.Shared.Config)
local UI = require(script.Parent.Composants)

local PanneauAmeliorations = {}

local WIDTH = 300
local ICONS: { [string]: string } = { MeteorValue = "gem", SpawnRate = "bolt", Refinery = "factory", Magnet = "magnet" }

-- textes : title, max, names (nom affiché de chaque amélioration)
function PanneauAmeliorations.new(
	gui: ScreenGui,
	texts: { title: string, max: string, names: { [string]: string } },
	onBuy: (string, number | string) -> (),
	onRebirth: () -> ()
)
	local holder = UI.make("Frame", {
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -12, 0.5, 0),
		BackgroundTransparency = 1,
		ZIndex = 0, -- les fenêtres passent par-dessus
		Parent = gui,
	})
	-- Ce qui glisse hors de l'écran quand on replie
	local slider = UI.make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Parent = holder })

	local setOpen: (boolean) -> ()

	-- Languette créée en premier : le panneau la recouvre en partie
	local tab, tabFace = UI.bubbleButton({ Size = UDim2.fromOffset(52, 84), Parent = slider }, UI.Colors.orange, 16, function()
		setOpen(false)
	end)
	tab.Position = UDim2.new(0, -34, 0.5, -42)
	UI.text({ Position = UDim2.fromOffset(4, 14), Size = UDim2.fromOffset(28, 56), Text = "›", Parent = tabFace })

	local body = UI.make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Parent = slider })
	local face = UI.surface(body, UI.Colors.panel, 24, 1)
	local title = UI.text({
		Position = UDim2.fromOffset(12, 8),
		Size = UDim2.new(1, -24, 0, 32),
		Text = texts.title,
		Parent = face,
	})

	-- Choix de la quantité achetée à chaque clic : x1, x10 ou Max
	local amount: number | string = Config.BuyAmounts[1]
	local amountRow = UI.make("Frame", { Size = UDim2.new(1, 0, 0, 34), BackgroundTransparency = 1, Parent = face })
	local amountButtons: { [any]: TextButton } = {}
	local amountChanged: () -> () = function() end
	for order, value in Config.BuyAmounts do
		local b, bFace = UI.bubbleButton({
			Name = "Quantite_" .. value,
			Position = UDim2.fromOffset(12 + (order - 1) * 95, 0),
			Size = UDim2.fromOffset(86, 34),
			Parent = amountRow,
		}, if value == amount then UI.Colors.orange else UI.Colors.grey, 12, function()
			amount = value
			for other, button in amountButtons do
				UI.recolor(button, if other == value then UI.Colors.orange else UI.Colors.grey)
			end
			amountChanged()
		end)
		UI.text({
			Position = UDim2.fromOffset(4, 5),
			Size = UDim2.new(1, -8, 1, -10),
			Text = if value == "max" then texts.max else "x" .. value,
			Parent = bFace,
		})
		amountButtons[value] = b
	end

	local cards = {}
	for _, key in Config.UpgradeOrder do
		local card = UI.make("Frame", { Position = UDim2.fromOffset(12, 0), BackgroundTransparency = 1, Parent = face })
		local cardFace = UI.surface(card, UI.Colors.card, 18, 0.85)
		local icon = UI.icon(cardFace, ICONS[key], UDim2.new(0, 30, 0.5, 0), 48)
		local name = UI.text({
			Position = UDim2.fromOffset(58, 6),
			Size = UDim2.fromOffset(112, 28),
			Text = texts.names[key],
			TextXAlignment = Enum.TextXAlignment.Left,
			Parent = cardFace,
		})
		local level = UI.text({
			Position = UDim2.fromOffset(58, 36),
			Size = UDim2.fromOffset(112, 20),
			Text = "",
			TextColor3 = Color3.fromRGB(215, 225, 255),
			TextXAlignment = Enum.TextXAlignment.Left,
			Parent = cardFace,
		})
		local buy, buyFace = UI.bubbleButton({
			Name = "Acheter_" .. key,
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.new(1, -8, 0.5, -2),
			Size = UDim2.fromOffset(96, 44),
			ZIndex = 2,
			Parent = cardFace,
		}, UI.Colors.green, 14, function()
			onBuy(key, amount)
		end)
		local price = UI.text({ Position = UDim2.fromOffset(5, 5), Size = UDim2.new(1, -10, 1, -10), Text = "", Parent = buyFace })
		-- Téléphone : toute la carte achète (le bouton du prix seul est trop petit pour le doigt)
		local tap = UI.make("TextButton", {
			Name = "Toucher_" .. key,
			Size = UDim2.fromScale(1, 1),
			BackgroundTransparency = 1,
			Text = "",
			Visible = false,
			ZIndex = 1,
			Parent = cardFace,
		})
		tap.Activated:Connect(function()
			onBuy(key, amount)
		end)
		cards[key] = {
			tap = tap,
			frame = card,
			icon = icon,
			name = name,
			level = level,
			buy = buy,
			price = price,
			stroke = cardFace:FindFirstChildOfClass("UIStroke") :: UIStroke,
			affordable = false,
		}
	end

	local rebirth, rebirthFace = UI.bubbleButton(
		{ Name = "Rebirth", Position = UDim2.fromOffset(12, 0), Parent = face },
		UI.Colors.purple,
		20,
		onRebirth
	)
	local rebirthTitle = UI.text({ Position = UDim2.fromOffset(10, 6), Size = UDim2.new(1, -20, 0, 32), Text = "", Parent = rebirthFace })
	-- Progression de l'argent vers le prix du rebirth
	local barBack = UI.make("Frame", {
		Size = UDim2.new(1, -24, 0, 24),
		BackgroundColor3 = UI.Colors.dark,
		ZIndex = 2,
		Parent = rebirthFace,
	}, { UI.corner(12) })
	local barFill = UI.make("Frame", { Size = UDim2.fromScale(0, 1), BackgroundColor3 = UI.Colors.gold, Parent = barBack }, { UI.corner(12) })
	local barText = UI.text({ Position = UDim2.fromOffset(4, 2), Size = UDim2.new(1, -8, 1, -4), Text = "", Parent = barBack })

	-- Replié : un seul bouton rond, avec « ! » quand un achat est possible
	local mini, miniFace = UI.bubbleButton({
		Name = "Ouvrir",
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.fromScale(1, 0.5),
		Size = UDim2.fromOffset(88, 88),
		Visible = false,
		Parent = holder,
	}, UI.Colors.orange, 44, function()
		setOpen(true)
	end)
	UI.icon(miniFace, "gem", UDim2.fromScale(0.5, 0.5), 56)
	local badge = UI.make("Frame", {
		Position = UDim2.new(1, -26, 0, -6),
		Size = UDim2.fromOffset(34, 34),
		BackgroundColor3 = Color3.fromRGB(240, 45, 70),
		Visible = false,
		ZIndex = 4,
		Parent = mini,
	}, { UI.corner(17), UI.stroke(Color3.new(1, 1, 1), 3) })
	UI.text({ Position = UDim2.fromOffset(3, 3), Size = UDim2.new(1, -6, 1, -6), Text = "!", Parent = badge })

	local rebirthReady = false
	local function updateBadge()
		local any = rebirthReady
		for _, card in cards do
			any = any or card.affordable
		end
		badge.Visible = any
	end

	local openState = true
	function setOpen(open: boolean)
		openState = open
		if open then
			mini.Visible = false
			slider.Visible = true
		end
		local tween = TweenService:Create(slider, TweenInfo.new(0.25, Enum.EasingStyle.Quad), {
			Position = UDim2.fromOffset(if open then 0 else WIDTH + 60, 0),
		})
		tween.Completed:Connect(function()
			if not openState then
				slider.Visible = false
				mini.Visible = true
			end
		end)
		tween:Play()
	end

	-- compact : version téléphone, plus basse et sans titre
	local function layout(compact: boolean)
		local top = if compact then 8 else 46
		title.Visible = not compact
		amountRow.Position = UDim2.fromOffset(0, top)
		-- Sur téléphone, les boutons de quantité sont plus hauts, pour le doigt
		local amountHeight = if compact then 54 else 34
		for _, button in amountButtons do
			button.Size = UDim2.fromOffset(86, amountHeight)
		end
		local first = top + amountHeight + 12
		local height = if compact then 60 else 68
		local step = height + (if compact then 6 else 8)
		for i, key in Config.UpgradeOrder do
			local card = cards[key]
			card.tap.Visible = compact
			card.frame.Position = UDim2.fromOffset(12, first + (i - 1) * step)
			card.frame.Size = UDim2.fromOffset(WIDTH - 24, height)
			card.level.Position = UDim2.fromOffset(58, height - 28)
		end
		local rebirthTop = first + #Config.UpgradeOrder * step
		local rebirthHeight = if compact then 70 else 80
		rebirth.Position = UDim2.fromOffset(12, rebirthTop)
		rebirth.Size = UDim2.fromOffset(WIDTH - 24, rebirthHeight)
		barBack.Position = UDim2.fromOffset(12, rebirthHeight - 32)
		holder.Size = UDim2.fromOffset(WIDTH, rebirthTop + rebirthHeight + 12)
	end
	layout(false)

	return {
		frame = holder,
		layout = layout,
		amount = function(): number | string
			return amount
		end,
		onAmountChanged = function(fn: () -> ())
			amountChanged = fn
		end,
		setUpgrade = function(key: string, level: string, price: string, affordable: boolean)
			local card = cards[key]
			card.level.Text = level
			card.price.Text = price
			card.affordable = affordable
			UI.recolor(card.buy, if affordable then UI.Colors.green else UI.Colors.grey)
			updateBadge()
		end,
		setRebirth = function(text: string, ratio: number, progress: string, ready: boolean)
			rebirthTitle.Text = text
			barFill.Size = UDim2.fromScale(ratio, 1)
			barFill.Visible = ratio > 0.02
			barText.Text = progress
			rebirthReady = ready
			UI.recolor(rebirth, if ready then UI.Colors.purple else UI.Colors.greyPurple)
			updateBadge()
		end,
		-- Entoure en or l'amélioration demandée par l'objectif ; thickness anime le clignotement
		highlight = function(key: string, thickness: number?)
			local stroke = cards[key].stroke
			stroke.Color = if thickness then UI.Colors.gold else UI.Colors.dark
			stroke.Thickness = thickness or 3
		end,
	}
end

return PanneauAmeliorations
