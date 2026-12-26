-- Affichage permanent : l'argent en haut à gauche et, au bord gauche, les boutons toujours utiles et le
-- bouton Menu, qui déplie les autres.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TextChatService = game:GetService("TextChatService")

local Config = require(ReplicatedStorage.Shared.Config)
local Marche = require(ReplicatedStorage.Shared.Marche)
local UI = require(script.Parent.Composants)

local Hud = {}

local MARGIN = 16
local BUTTON = 80 -- côté d'un bouton
local GAP = 12
local STEP = BUTTON + GAP + 2 -- d'un bouton toujours à l'écran au suivant
local PAD = 14 -- marge du menu déplié
local MENU = "OuvrirMenu"

-- Compteur d'argent, de la couleur d'une pièce d'or : ses chiffres défilent quand il change
function Hud.money(ctx: any, position: UDim2, anchor: Vector2, parent: GuiObject?): Frame
	local holder = UI.make("Frame", { Name = "Argent", AnchorPoint = anchor, Position = position, Size = UDim2.fromOffset(186, 46), BackgroundTransparency = 1, ZIndex = 5, Parent = parent or ctx.gui })
	local face = UI.surface(holder, "coin", 23)
	UI.emoji(face, "💰", UDim2.new(0, 28, 0.5, 0), 36)
	local label = UI.text({ Name = "Montant", Position = UDim2.fromOffset(52, 7), Size = UDim2.new(1, -68, 1, -14), Max = 27, Text = "0 $", Outline = UI.Tones.coin[4], Parent = face })
	-- Le montant défile jusqu'au nouveau, dès que les pièces arrivent s'il y en a (voir Pieces)
	local shown: number? = nil
	local goal, speed = 0, 0
	local rolling: RBXScriptConnection? = nil
	ctx.onState(function(state)
		if state.money == goal and shown then
			return
		end
		goal = state.money
		if not shown then
			shown = goal
			label.Text = Marche.money(goal)
			return
		end
		speed = math.abs(goal - shown) / Config.Coins.roll
		rolling = rolling or RunService.Heartbeat:Connect(function(dt)
			if os.clock() < (ctx.coinsLand or 0) then
				return
			end
			local now = shown :: number
			now = if now < goal then math.min(goal, now + speed * dt) else math.max(goal, now - speed * dt)
			shown = now
			label.Text = Marche.money(now)
			if now == goal and rolling then
				rolling:Disconnect()
				rolling = nil
			end
		end)
	end)
	return holder
end

function Hud.start(ctx: any)
	ctx.counter = Hud.money(ctx, UDim2.fromOffset(MARGIN, 12), Vector2.zero)
	-- La discussion de Roblox, en haut à gauche par défaut, cacherait l'argent : elle passe en bas
	local chat = TextChatService:FindFirstChildOfClass("ChatWindowConfiguration")
	if chat then
		chat.VerticalAlignment = Enum.VerticalAlignment.Bottom
		chat.HeightScale = 0.5
	end

	local column = UI.make("Frame", {
		Name = "Boutons",
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, MARGIN, 0.46, 0),
		Size = UDim2.fromOffset(BUTTON, BUTTON),
		BackgroundTransparency = 1,
		Parent = ctx.gui,
	})
	local count = 0
	local function place(props: any): any
		props.Position = UDim2.fromOffset(0, count * STEP)
		props.Size = UDim2.fromOffset(BUTTON, BUTTON)
		props.Parent = column
		column.Size = UDim2.fromOffset(BUTTON, count * STEP + BUTTON)
		count += 1
		return props
	end

	local fold: (boolean) -> ()

	-- Bouton toujours à l'écran ; l'appuyer replie le menu. Renvoie le bouton et de quoi changer son dessin et son nom
	function ctx.addMain(name: string, icon: string, labelKey: string, tone: string, onClick: () -> ()): (TextButton, (string, string) -> ())
		local button, face, label = UI.tile(place({ Name = name }), icon, ctx.tr(labelKey), tone, function()
			if name ~= MENU then
				fold(false)
			end
			onClick()
		end)
		return button, function(newIcon: string, newKey: string)
			UI.setEmoji(face:FindFirstChild("Icone") :: Frame, newIcon)
			label.Text = ctx.tr(newKey)
		end
	end

	----------------------------------------------------------------------------------------------------
	-- Le menu déplié, à droite du bouton Menu

	local menu: TextButton
	local dot: Frame
	local reminders: { [string]: boolean } = {}
	local panel = UI.make("Frame", {
		Name = "Menu",
		AnchorPoint = Vector2.new(0, 0.5),
		Size = UDim2.fromOffset(0, BUTTON + PAD * 2 + 4),
		BackgroundTransparency = 1,
		Visible = false,
		ZIndex = 4,
		Parent = ctx.gui,
	})
	local lip = UI.Tones.card[3]
	UI.make("Frame", { Position = UDim2.fromOffset(0, 4), Size = UDim2.fromScale(1, 1), BackgroundColor3 = lip, Parent = panel }, { UI.corner(22), UI.stroke(lip, 2) })
	local body = UI.make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = UI.Colors.cream, ZIndex = 2, Parent = panel }, { UI.corner(22), UI.stroke(lip, 2) })
	local buttons: { TextButton } = {}

	function fold(open: boolean)
		panel.Visible = open
		UI.recolor(menu, if open then "orange" else "sel")
	end
	-- Une fenêtre qui s'ouvre toute seule replie aussi le menu (voir Fenetres)
	function ctx.foldMenu()
		fold(false)
	end
	-- Les boutons cachés ne laissent pas de trou
	local function arrange()
		local shown = 0
		for _, button in buttons do
			if button.Visible then
				button.Position = UDim2.fromOffset(PAD + shown * (BUTTON + GAP), PAD)
				shown += 1
			end
		end
		panel.Size = UDim2.fromOffset(PAD * 2 - GAP + shown * (BUTTON + GAP), panel.Size.Y.Offset)
	end

	-- Ajoute un bouton au menu ; l'appuyer replie le menu
	function ctx.addButton(name: string, icon: string, labelKey: string, tone: string, onClick: () -> ()): TextButton
		local button = UI.tile({ Name = name, Size = UDim2.fromOffset(BUTTON, BUTTON), ZIndex = 3, Parent = body }, icon, ctx.tr(labelKey), tone, function()
			fold(false)
			onClick()
		end)
		table.insert(buttons, button)
		button:GetPropertyChangedSignal("Visible"):Connect(arrange)
		arrange()
		return button
	end

	-- Allume le point rouge du bouton Menu tant qu'un de ses boutons a quelque chose à prendre
	function ctx.remind(name: string, on: boolean)
		if on then
			reminders[name] = true
		else
			reminders[name] = nil
		end
		dot.Visible = next(reminders) ~= nil
	end

	-- À appeler après les boutons toujours à l'écran : Menu vient sous eux
	function ctx.addMenu()
		menu = ctx.addMain(MENU, "menu", "ui_menu", "sel", function()
			fold(not panel.Visible)
		end)
		dot = UI.dot(menu)
		-- Déplié à la hauteur de son bouton, le dernier de la colonne
		panel.Position = UDim2.new(0, MARGIN + BUTTON + 18, column.Position.Y.Scale, (count - 1) * STEP / 2 + 2)
	end
end

return Hud
