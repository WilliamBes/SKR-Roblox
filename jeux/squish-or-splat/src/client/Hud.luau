-- L'écran permanent : argent, améliorations, rebirth et menu. Chaque achat Robux est posé là où il sert.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local StarterGui = game:GetService("StarterGui")
local UserInputService = game:GetService("UserInputService")

local Format = require(ReplicatedStorage.Commun.Format)
local Config = require(ReplicatedStorage.Shared.Config)
local Economie = require(ReplicatedStorage.Shared.Economie)
local UI = require(script.Parent.Composants)

local Hud = {}

local ICONS = { power = "power", speed = "bolt", shelf = "teddy" }
local TONES = { power = "pink", speed = "orange", shelf = "info" }
local SMALL = 1000 -- largeur d'écran sous laquelle la liste des joueurs de Roblox est cachée

-- Petite pastille d'achat Robux, cachée si le joueur a déjà le pass ou ne peut pas l'acheter
function Hud.offer(ctx: any, parent: GuiObject, key: string, position: UDim2, size: UDim2, text: string, zIndex: number?, icon: string?): TextButton
	local item = Config.Passes[key] or Config.Products[key]
	local button, face = UI.bubbleButton({ Name = "Offre_" .. key, Position = position, Size = size, ZIndex = zIndex or 5, Parent = parent }, item.tone, 11, function()
		ctx.buy(key)
	end)
	local label = UI.text({ Position = UDim2.new(0, 5, 0.12, 0), Size = UDim2.new(1, -10, 0.76, 0), Max = 19, Text = text, Tone = item.tone, Parent = face })
	if icon then
		UI.leading(label, icon, size.Y.Offset * 0.8)
	end
	button.Visible = false
	ctx.onState(function()
		-- Pas de vente pendant les tout premiers gestes
		button.Visible = ctx.canBuy(key) and (ctx.state.tutorial == 0 or ctx.state.tutorial == 7 or ctx.state.tutorial == 8)
	end)
	return button
end

function Hud.start(ctx: any)
	-- Argent
	local money = UI.make("Frame", { Name = "Argent", Position = UDim2.fromOffset(14, 8), Size = UDim2.fromOffset(250, 78), BackgroundTransparency = 1, Parent = ctx.gui })
	local face = UI.surface(money, "dark", 20)
	local amount = UI.text({ Name = "Montant", Position = UDim2.fromOffset(12, 5), Size = UDim2.fromOffset(222, 42), Max = 40, TextColor3 = UI.Colors.cash, TextXAlignment = Enum.TextXAlignment.Left, Parent = face })
	local rate = UI.text({ Position = UDim2.fromOffset(13, 47), Size = UDim2.fromOffset(150, 23), Max = 20, TextColor3 = Color3.fromHex("a9ff8a"), TextXAlignment = Enum.TextXAlignment.Left, Parent = face })
	Hud.offer(ctx, money, "money", UDim2.fromOffset(180, 44), UDim2.fromOffset(78, 38), "$ x2")
	local friends = UI.pill({ Name = "Amis", Position = UDim2.fromOffset(4, 90), Size = UDim2.fromOffset(120, 26), Visible = false, Parent = money }, "", "purple")
	UI.leading(friends.label, "friends", 26)
	ctx.friendsPill = friends.frame -- déplacée par Objectifs selon la taille de l'écran

	local shown, target, income = 0, 0, 0
	RunService.RenderStepped:Connect(function(dt)
		target += income * dt
		shown += (target - shown) * math.min(1, dt * 9)
		amount.Text = "$" .. Format.number(math.max(0, shown))
	end)

	-- Améliorations, à droite
	local column = UI.make("Frame", { Name = "Ameliorations", AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -14, 0.5, -26), Size = UDim2.fromOffset(208, 292), BackgroundTransparency = 1, Parent = ctx.gui })
	ctx.upgradeButtons = {}
	local rows = {}
	for i, key in Config.UpgradeOrder do
		local button, front = UI.bubbleButton({ Name = key, Position = UDim2.fromOffset(0, 74 * i), Size = UDim2.fromOffset(208, 64), Parent = column }, TONES[key], 16, function()
			if ctx.state and Economie.lock(Config, ctx.state, key) then
				ctx.openRebirth() -- niveau suivant fermé : le rebirth l'ouvre
				return
			end
			ctx.send("upgrade", key)
		end)
		UI.icon(front, ICONS[key], UDim2.fromOffset(32, 32), 42)
		local title = UI.text({ Position = UDim2.fromOffset(58, 5), Size = UDim2.new(1, -66, 0, 25), Max = 21, TextXAlignment = Enum.TextXAlignment.Left, Tone = TONES[key], Parent = front })
		local price = UI.text({ Position = UDim2.fromOffset(58, 31), Size = UDim2.new(1, -66, 0, 27), Max = 24, TextXAlignment = Enum.TextXAlignment.Left, Parent = front })
		local lock = UI.icon(front, "lock", UDim2.fromOffset(46, 46), 28, 6)
		lock.Visible = false
		rows[key] = { button = button, title = title, price = price, lock = lock }
		ctx.upgradeButtons[key] = button
	end
	Hud.offer(ctx, rows.speed.button, "fast", UDim2.fromOffset(-66, 13), UDim2.fromOffset(62, 38), "x2")
	Hud.offer(ctx, rows.shelf.button, "shelf", UDim2.fromOffset(-66, 13), UDim2.fromOffset(62, 38), "+10")

	-- Rebirth, avec sa jauge
	local rebirth, rebirthFace = UI.bubbleButton({ Name = "Rebirth", Size = UDim2.fromOffset(208, 64), Parent = column }, "purple", 16, function()
		ctx.openRebirth()
	end)
	UI.icon(rebirthFace, "rebirth", UDim2.fromOffset(32, 32), 40)
	local rebirthTitle = UI.text({ Position = UDim2.fromOffset(58, 6), Size = UDim2.new(1, -66, 0, 25), Max = 21, TextXAlignment = Enum.TextXAlignment.Left, Tone = "purple", Parent = rebirthFace })
	local gauge = UI.bar(rebirthFace, UDim2.fromOffset(58, 36), UDim2.new(1, -72, 0, 15), "sel", true)

	-- Menu, à gauche
	local menu = UI.make("Frame", { Name = "Menu", AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 14, 0.5, -30), Size = UDim2.fromOffset(170, 330), BackgroundTransparency = 1, Parent = ctx.gui })
	local count = 0
	local touch = UserInputService.PreferredInput == Enum.PreferredInput.Touch
	function ctx.addButton(name: string, icon: string, key: string, tone: string, onClick: () -> ()): TextButton
		local x, y = count % 2, count // 2
		if touch and y == 3 then
			x, y = 2 + x, 2 -- au téléphone, la quatrième ligne tomberait sous le joystick
		end
		count += 1
		local button, _, label = UI.tile({ Name = name, Position = UDim2.fromOffset(x * 86, y * 84), Size = UDim2.fromOffset(78, 74), Parent = menu }, icon, ctx.tr(key), tone, onClick)
		ctx.onLanguage(function()
			label.Text = ctx.tr(key)
		end)
		return button
	end

	local function players()
		if not ctx.fenetres.any() then
			StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.PlayerList, workspace.CurrentCamera.ViewportSize.X >= SMALL)
		end
	end
	workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(players)
	players()

	ctx.onState(function(state)
		if math.abs(state.money - target) > target * 0.002 + 1 or state.money < target then
			target = state.money
		end
		if state.money < shown then
			shown = state.money
		end
		income = state.income
		rate.Text = "+$" .. Format.number(state.income) .. "/s"
		friends.frame.Visible = state.friends > 0
		friends.set("+" .. math.floor(state.friends * Config.Friends.bonus * 100 + 0.5) .. "%")
		for key, row in rows do
			local cost = Economie.cost(Config, state, key)
			row.title.Text = ctx.tr("up_" .. key) .. " " .. (state.upgrades[key] + 1)
			local lock = Economie.lock(Config, state, key)
			row.price.Text = if cost then "$" .. Format.number(cost) elseif lock then ctx.tr("lock_rebirth", { lock }) else ctx.tr("ui_max")
			row.lock.Visible = lock ~= nil
			local rich = cost ~= nil and state.money >= cost
			UI.recolor(row.button, if rich then TONES[key] else "future")
			UI.paint(row.price, if rich then UI.Colors.cash else Color3.fromHex("ffc4cc"))
		end
		local cost = Economie.rebirthCost(Config, state.rebirths)
		rebirthTitle.Text = ctx.tr("ui_rebirth") .. " " .. (state.rebirths + 1)
		gauge.set(Economie.rebirthProgress(cost, state.money), if state.money >= cost then "go" else "sel")
		UI.recolor(rebirth, if state.money >= cost then "red" else "purple")
	end)
	ctx.onEvent("bought", function()
		ctx.sound("level", 1.5)
	end)

	-- Zoom léger pendant une pression
	local camera = workspace.CurrentCamera
	local wanted = 70
	function ctx.zoom(on: boolean)
		wanted = if on then 61 else 70
	end
	RunService.RenderStepped:Connect(function(dt)
		camera.FieldOfView += (wanted - camera.FieldOfView) * math.min(1, dt * (if wanted < 70 then 3 else 10))
	end)
end

return Hud
