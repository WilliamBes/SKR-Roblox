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

local ICONS = { power = "power", speed = "bolt" }
local TONES = { power = "pink", speed = "orange" }
local BAR = { money = 282, height = 58, offer = 78, friends = 120, gap = 8 } -- dans la barre du haut, sur téléphone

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
	local double = Hud.offer(ctx, money, "money", UDim2.fromOffset(180, 44), UDim2.fromOffset(78, 38), "$ x2")
	local friends = UI.pill({ Name = "Amis", Position = UDim2.fromOffset(4, 90), Size = UDim2.fromOffset(120, 26), Visible = false, Parent = money }, "", "purple")
	UI.leading(friends.label, "friends", 26)
	ctx.friendsPill = friends.frame -- déplacée par Objectifs selon la taille de l'écran

	-- Sur téléphone, tout sur une ligne dans la barre du haut : montant, gain, puis l'offre et les amis à côté
	local moneyScale = UI.make("UIScale", { Parent = money })
	local function placeMoney(small: boolean)
		money.Parent = if small then ctx.bar else ctx.gui
		money.AnchorPoint = Vector2.new(0, if small then 0.5 else 0)
		money.Position = if small then UDim2.new(0, BAR.gap, 0.5, -2) else UDim2.fromOffset(14, 8)
		money.Size = if small then UDim2.fromOffset(BAR.money, BAR.height) else UDim2.fromOffset(250, 78)
		amount.Position = if small then UDim2.fromOffset(14, 9) else UDim2.fromOffset(12, 5)
		amount.Size = if small then UDim2.fromOffset(158, 40) else UDim2.fromOffset(222, 42)
		rate.AnchorPoint = Vector2.new(if small then 1 else 0, 0)
		rate.Position = if small then UDim2.new(1, -12, 0, 17) else UDim2.fromOffset(13, 47)
		rate.Size = if small then UDim2.fromOffset(94, 25) else UDim2.fromOffset(150, 23)
		rate.TextXAlignment = if small then Enum.TextXAlignment.Right else Enum.TextXAlignment.Left
		double.Position = if small then UDim2.fromOffset(BAR.money + BAR.gap, 8) else UDim2.fromOffset(180, 44)
		moneyScale.Scale = 1
		if small then
			local beside = BAR.money + BAR.gap + (if double.Visible then BAR.offer + BAR.gap else 0)
			friends.frame.Position = UDim2.fromOffset(beside, 14)
			-- Barre étroite (téléphone debout) : tout rétrécit pour tenir
			local wanted = BAR.gap + beside + (if friends.frame.Visible then BAR.friends else 0)
			moneyScale.Scale = math.clamp(ctx.bar.AbsoluteSize.X / ctx.scale.Scale / wanted, 0.4, 1)
		end
	end
	ctx.onScreen(placeMoney)
	for _, object in { double, friends.frame } do
		object:GetPropertyChangedSignal("Visible"):Connect(function()
			placeMoney(ctx.smallScreen())
		end)
	end

	local shown, target, income = 0, 0, 0
	RunService.RenderStepped:Connect(function(dt)
		target += income * dt
		shown += (target - shown) * math.min(1, dt * 9)
		amount.Text = "$" .. Format.number(math.max(0, shown))
	end)

	-- Améliorations, à droite
	local column = UI.make("Frame", { Name = "Ameliorations", AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -14, 0.5, -26), Size = UDim2.fromOffset(208, 218), BackgroundTransparency = 1, Parent = ctx.gui })
	ctx.upgradeColumn = column
	ctx.upgradeButtons = {}
	local rows = {}
	for i, key in Config.UpgradeButtons do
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

	-- Rebirth, avec sa jauge
	local rebirth, rebirthFace = UI.bubbleButton({ Name = "Rebirth", Size = UDim2.fromOffset(208, 64), Parent = column }, "purple", 16, function()
		ctx.openRebirth()
	end)
	UI.icon(rebirthFace, "rebirth", UDim2.fromOffset(32, 32), 40)
	local rebirthTitle = UI.text({ Position = UDim2.fromOffset(58, 6), Size = UDim2.new(1, -66, 0, 25), Max = 21, TextXAlignment = Enum.TextXAlignment.Left, Tone = "purple", Parent = rebirthFace })
	local gauge = UI.bar(rebirthFace, UDim2.fromOffset(58, 36), UDim2.new(1, -72, 0, 15), "sel", true)

	-- Menu, à gauche. Sur ordinateur, un peu plus bas : les missions tiennent au-dessus
	local touch = UserInputService.PreferredInput == Enum.PreferredInput.Touch
	local menu = UI.make("Frame", { Name = "Menu", AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 14, 0.5, if touch then -30 else 14), Size = UDim2.fromOffset(170, 330), BackgroundTransparency = 1, Parent = ctx.gui })
	local count = 0
	ctx.menuFrame = menu
	ctx.menuTiles = {} -- rangées autrement sur téléphone (MenuTelephone)
	function ctx.addButton(name: string, icon: string, key: string, tone: string, onClick: () -> ()): TextButton
		local x, y = count % 2, count // 2
		if touch and y >= 3 then
			x, y = 2 + x, 5 - y -- au téléphone, une quatrième ligne tomberait sous le joystick : la suite va à droite
		end
		count += 1
		local button, _, label = UI.tile({ Name = name, Position = UDim2.fromOffset(x * 86, y * 84), Size = UDim2.fromOffset(78, 74), Parent = menu }, icon, ctx.tr(key), tone, function()
			ctx.phone.close()
			onClick()
		end)
		table.insert(ctx.menuTiles, { name = name, button = button, home = button.Position, scale = UI.make("UIScale", { Parent = button }) })
		ctx.onLanguage(function()
			label.Text = ctx.tr(key)
		end)
		return button
	end

	local function players()
		if not ctx.fenetres.any() then
			StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.PlayerList, not ctx.smallScreen())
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
		ctx.sound("upgrade")
	end)

	-- Zoom léger pendant une pression, seulement devant la presse : jamais quand le joueur se promène
	local camera = workspace.CurrentCamera
	local wanted = 70
	function ctx.zoom(on: boolean)
		wanted = if on and ctx.atPress() then 61 else 70
	end
	RunService.RenderStepped:Connect(function(dt)
		camera.FieldOfView += (wanted - camera.FieldOfView) * math.min(1, dt * (if wanted < 70 then 3 else 10))
	end)
end

return Hud
