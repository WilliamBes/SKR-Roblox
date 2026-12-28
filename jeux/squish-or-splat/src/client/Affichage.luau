-- En haut à droite : un bouton qui masque les boutons de l'écran, et sur téléphone la liste des joueurs
-- (celle de Roblox n'y a pas la place).
local Players = game:GetService("Players")

local UI = require(script.Parent.Composants)
local Fenetres = require(script.Parent.Fenetres)

local Affichage = {}

local SIDE = 66 -- assez grand pour le doigt, même réduit sur téléphone
local ROW = 48
local ROBLOX_LIST = 340 -- largeur prise par la liste des joueurs de Roblox sur grand écran
local COLUMNS = { { stat = "Rebirths", icon = "rebirth", x = 282 }, { stat = "Toys", icon = "teddy", x = 392 } }

-- Pendant que le guide parle, tout reste affiché : il montre des boutons
local function guided(state: any): boolean
	local step = state and state.tutorial
	return step ~= nil and step >= 1 and step ~= 6 and step ~= 10
end

function Affichage.start(ctx: any)
	local menu = ctx.gui:WaitForChild("Menu") :: Frame
	local upgrades = ctx.gui:WaitForChild("Ameliorations") :: Frame
	local hidden = false

	local toggle, face = UI.bubbleButton({ Name = "Masquer", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -14, 0, 8), Size = UDim2.fromOffset(SIDE, SIDE), Parent = ctx.gui }, "info", 16, function()
		hidden = not hidden
	end)
	local minus = UI.glyph(face, "minus", UDim2.fromScale(0.5, 0.5), 26, Color3.new(1, 1, 1))
	local plus = UI.glyph(face, "plus", UDim2.fromScale(0.5, 0.5), 26, Color3.new(1, 1, 1))
	local dot = UI.dot(toggle)

	-- Liste des joueurs
	local window = ctx.fenetres.create("Joueurs", ctx.tr("ui_players"), "friends", 480, 410, "purple")
	for _, column in COLUMNS do
		UI.icon(window.face, column.icon, UDim2.fromOffset(column.x + 30, 22), 34)
	end
	local list = Fenetres.scroll(window.face, UDim2.fromOffset(14, 44), UDim2.new(1, -28, 1, -56))

	local function fill()
		list:ClearAllChildren()
		local everyone = Players:GetPlayers()
		local function value(player: Player, stat: string): number
			local folder = player:FindFirstChild("leaderstats")
			local found = folder and folder:FindFirstChild(stat) :: IntValue?
			return if found then found.Value else 0
		end
		table.sort(everyone, function(a, b)
			local left, right = value(a, "Rebirths"), value(b, "Rebirths")
			if left ~= right then
				return left > right
			end
			return value(a, "Toys") > value(b, "Toys")
		end)
		for i, player in everyone do
			local card = Fenetres.card(list, UDim2.fromOffset(2, (i - 1) * ROW + 2), UDim2.new(1, -14, 0, ROW - 6))
			local mine = player == ctx.player
			UI.text({ Position = UDim2.fromOffset(12, 8), Size = UDim2.fromOffset(250, ROW - 22), Max = 20, Text = player.DisplayName, TextColor3 = if mine then UI.Tones.purple[3] else UI.Colors.ink, TextXAlignment = Enum.TextXAlignment.Left, Parent = card })
			for _, column in COLUMNS do
				UI.text({ Position = UDim2.fromOffset(column.x - 2, 8), Size = UDim2.fromOffset(60, ROW - 22), Max = 22, Text = tostring(value(player, column.stat)), TextColor3 = UI.Colors.ink, Parent = card })
			end
		end
		list.CanvasSize = UDim2.fromOffset(0, #everyone * ROW + 4)
	end

	local players, playersFace = UI.bubbleButton({ Name = "ListeJoueurs", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -24 - SIDE, 0, 8), Size = UDim2.fromOffset(SIDE, SIDE), Parent = ctx.gui }, "purple", 16, function()
		ctx.fenetres.toggle(window)
		fill()
	end)
	UI.icon(playersFace, "friends", UDim2.fromScale(0.5, 0.5), 40)

	-- Quelque chose attend derrière les boutons masqués : un rappel sur le bouton qui les ramène
	local function waiting(): boolean
		for _, object in menu:GetDescendants() do
			if (object.Name == "Rappel" or object.Name == "Tirages") and (object :: GuiObject).Visible then
				return true
			end
		end
		local missions = ctx.state and ctx.state.missions
		for _, mission in if missions then missions.list else {} do
			if mission.n >= mission.goal then
				return true
			end
		end
		return false
	end

	task.spawn(function()
		local last = 0
		while true do
			local forced = guided(ctx.state)
			ctx.hidden = hidden and not forced
			menu.Visible = not ctx.hidden
			upgrades.Visible = not ctx.hidden
			toggle.Visible = not forced
			minus.Visible = not ctx.hidden
			plus.Visible = ctx.hidden
			dot.Visible = ctx.hidden and waiting()
			players.Visible = ctx.smallScreen()
			-- Sur grand écran, à gauche de la liste de Roblox, qui passe devant tout
			local scale = ctx.gui:FindFirstChildOfClass("UIScale")
			local margin = if ctx.smallScreen() then 14 else math.ceil(ROBLOX_LIST / (if scale then scale.Scale else 1))
			toggle.Position = UDim2.new(1, -margin, 0, 8)
			if window.frame.Visible and os.clock() - last > 1 then
				last = os.clock()
				fill()
			end
			task.wait(0.1)
		end
	end)
end

return Affichage
