-- L'ouverture des capsules, une ou plusieurs côte à côte. Les objets défilent de plus en plus lentement ; « Luck » relance
-- avec plus de chance. Chaque « Luck » reste ensuite affiché sur le côté, pour comprendre d'où vient la chance du tirage.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Carte = require(ReplicatedStorage.Shared.Carte)
local Config = require(ReplicatedStorage.Shared.Config)
local Tirages = require(ReplicatedStorage.Shared.Tirages)
local UI = require(script.Parent.Composants)
local Effets = require(script.Parent.Effets)
local Icone = require(script.Parent.Icone)

local Ouverture = {}

local ITEMS = Config.Capsules.items
local WHITE = Color3.new(1, 1, 1)
local LUCK, LUCK_TEXT = Color3.fromHex("5cf06a"), Color3.fromHex("a6ff5a")
local SHOW = 2.6 -- secondes d'affichage du gain, qu'un toucher raccourcit
local WIDTH, HEIGHT = 620, 560 -- place d'une capsule, à l'échelle 1
local CARD_WIDTH, CARD_HEIGHT = 146, 56 -- un « Luck » gardé sur le côté

local function rarityColor(rarity: number): Color3
	return UI.rgb(Config.Rarities[rarity].color :: any)
end

local function punch(scale: UIScale, from: number, seconds: number)
	scale.Scale = from
	TweenService:Create(scale, TweenInfo.new(seconds, Enum.EasingStyle.Back), { Scale = 1 }):Play()
end

-- Une capsule : son halo, l'objet au centre, les textes, et les « Luck » déjà tombés à gauche
local function buildLane(ctx: any, stage: GuiObject)
	local center = UI.make("Frame", { Name = "Capsule", AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(WIDTH, HEIGHT), BackgroundTransparency = 1, Visible = false, ZIndex = 51, Parent = stage })
	local size = UI.make("UIScale", { Parent = center })
	local rays = UI.make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(310, 220), Size = UDim2.fromOffset(10, 10), BackgroundTransparency = 1, ZIndex = 50, Parent = center })
	local beams = {}
	for i = 1, 12 do
		beams[i] = UI.make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(34, 900), Rotation = i * 15, BorderSizePixel = 0, BackgroundTransparency = 0.82, ZIndex = 50, Parent = rays })
	end
	local halo = UI.make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(310, 220), Size = UDim2.fromOffset(300, 300), BackgroundColor3 = WHITE, ZIndex = 51, Parent = center }, { UI.corner(150), UI.stroke(WHITE, 8) })
	local haloScale = UI.make("UIScale", { Parent = halo })
	local content = UI.make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(310, 220), Size = UDim2.fromOffset(250, 250), BackgroundTransparency = 1, ZIndex = 53, Parent = center })
	local contentScale = UI.make("UIScale", { Parent = content })
	local luckText = UI.text({ Position = UDim2.fromOffset(110, 6), Size = UDim2.fromOffset(400, 46), Max = 42, TextColor3 = LUCK_TEXT, ZIndex = 54, Parent = center })
	local title = UI.text({ Position = UDim2.fromOffset(20, 392), Size = UDim2.fromOffset(580, 62), Max = 56, ZIndex = 54, Parent = center })
	local under = UI.text({ Position = UDim2.fromOffset(20, 456), Size = UDim2.fromOffset(580, 34), Max = 30, ZIndex = 54, Parent = center })
	local extra = UI.text({ Position = UDim2.fromOffset(20, 494), Size = UDim2.fromOffset(580, 34), Max = 28, TextColor3 = UI.Colors.cash, ZIndex = 54, Parent = center })
	local trail = UI.make("Frame", { Name = "Chances", Position = UDim2.fromOffset(0, 60), Size = UDim2.fromOffset(CARD_WIDTH, 330), BackgroundTransparency = 1, ZIndex = 55, Parent = center })

	local views: { [string]: Frame } = {}
	local shown: Frame? = nil
	local function display(name: string, color: Color3)
		if shown then
			shown.Visible = false
		end
		if not views[name] then
			views[name] = UI.make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Visible = false, ZIndex = 53, Parent = content })
			Icone.fill(views[name], if name == "clover" then name else "item:" .. name)
		end
		shown = views[name];
		(shown :: Frame).Visible = true
		halo.BackgroundColor3 = color:Lerp(WHITE, 0.35);
		(halo:FindFirstChildOfClass("UIStroke") :: UIStroke).Color = color
		for _, beam in beams do
			beam.BackgroundColor3 = color
		end
	end

	-- Range un « Luck » à gauche : il part du centre et y reste jusqu'à la fin
	local kept = 0
	local function keep(luck: number)
		local card = UI.pill({ Name = "Luck" .. luck, Position = UDim2.fromOffset(240, 130), Size = UDim2.fromOffset(CARD_WIDTH, CARD_HEIGHT), ZIndex = 55, Max = 26, Parent = trail }, ctx.tr("caps_luck", { luck }), "go")
		UI.leading(card.label, "clover", 44)
		TweenService:Create(card.frame, TweenInfo.new(0.4, Enum.EasingStyle.Quad), { Position = UDim2.fromOffset(0, kept * (CARD_HEIGHT + 8)) }):Play()
		punch(UI.make("UIScale", { Parent = card.frame }), 1.8, 0.4)
		kept += 1
	end

	-- Défilement qui ralentit
	local function spin(luck: number)
		local started, last = os.clock(), 0
		title.Text, under.Text, extra.Text = "", "", ""
		luckText.Text = if luck > 1 then ctx.tr("caps_luck", { luck }) else ""
		while true do
			local t = (os.clock() - started) / (Config.Capsules.spin - 0.35)
			if t >= 1 then
				break
			end
			local index = math.random(1, #ITEMS)
			index = if index == last then index % #ITEMS + 1 else index -- jamais deux fois de suite le même
			last = index
			display(ITEMS[index].key, rarityColor(ITEMS[index].rarity))
			title.Text = "?"
			punch(contentScale, 0.86, 0.08)
			ctx.sound("click", 0.9 + t * 0.7)
			task.wait(0.045 + t * t * 0.2)
		end
	end

	-- Raconte un tirage, jusqu'à son objet
	local function run(info: any)
		kept = 0
		trail:ClearAllChildren()
		UI.paint(title, WHITE)
		local luck = info.start
		if luck > 1 then
			keep(luck) -- la potion compte aussi
		end
		for step = 1, info.steps do
			spin(luck)
			luck *= Config.Capsules.againLuck
			display("clover", LUCK)
			title.Text = ctx.tr("caps_again")
			UI.paint(title, LUCK_TEXT)
			under.Text = ctx.tr("caps_luck", { luck })
			UI.paint(under, WHITE)
			luckText.Text = ""
			punch(contentScale, 0.2, 0.3)
			punch(haloScale, 0.6, 0.35)
			ctx.flash(LUCK)
			ctx.sound("level", 0.9 + step * 0.18)
			task.wait(Config.Capsules.luckShow)
			UI.paint(title, WHITE)
			keep(luck)
		end
		spin(luck)
		local item = Tirages.item(Config, info.key) :: Tirages.Item
		local color = rarityColor(item.rarity)
		display(item.key, color)
		luckText.Text = if info.new then ctx.tr("caps_new") else ctx.tr("caps_level", { info.level })
		title.Text = item.name
		under.Text = ctx.tr("rarity_" .. Config.Rarities[item.rarity].key)
		UI.paint(under, color:Lerp(WHITE, 0.3))
		extra.Text = if info.cash > 0 then "+" .. ctx.money(info.cash) else ctx.tr("caps_gain", { math.floor(Tirages.itemBonus(Config, item.key, info.level) * 100 + 0.5) })
		punch(contentScale, 0.2, 0.4)
		punch(haloScale, 0.4, 0.45)
		ctx.flash(color)
		ctx.sound("keep")
		if item.rarity >= 3 then
			ctx.sound("good", 1 + item.rarity * 0.04)
			Effets.confetti(Carte.capsules().Position + Vector3.new(0, 14, 0), item.rarity * 0.5)
		end
		if item.rarity >= 5 then
			Effets.shake(0.8)
		end
	end

	return { frame = center, size = size, rays = rays, run = run }
end

function Ouverture.new(ctx: any)
	local stage = UI.make("TextButton", { Name = "Ouverture", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(3, 3), BackgroundColor3 = Color3.fromHex("1d0d3a"), BackgroundTransparency = 0.25, AutoButtonColor = false, Text = "", Visible = false, ZIndex = 50, Parent = ctx.gui })
	local lanes: { any } = {}
	local skip = false
	stage.Activated:Connect(function()
		skip = true
	end)
	RunService.RenderStepped:Connect(function()
		if stage.Visible then
			for _, lane in lanes do
				lane.rays.Rotation = os.clock() * 22 % 360
			end
		end
	end)

	-- Une seule au milieu ; plusieurs en ligne, ou en colonne sur un téléphone tenu debout
	local function layout(count: number)
		local screen = ctx.gui.AbsoluteSize / ctx.scale.Scale
		local across = screen.X >= screen.Y
		local columns, rows = if across then count else 1, if across then 1 else count
		local scale = math.min(1, screen.X / (WIDTH * columns), screen.Y / (HEIGHT * rows))
		for i, lane in lanes do
			local shift = (i - (count + 1) / 2) * scale
			lane.frame.Visible = i <= count
			lane.size.Scale = scale
			lane.frame.Position = if across then UDim2.new(0.5, shift * WIDTH, 0.5, 0) else UDim2.new(0.5, 0, 0.5, shift * HEIGHT)
		end
	end

	return {
		-- Montre tous les tirages en même temps, et rend la main une fois l'écran refermé
		play = function(list: { any })
			for i = #lanes + 1, #list do
				lanes[i] = buildLane(ctx, stage)
			end
			layout(#list)
			stage.Visible = true
			local left = #list
			for i, info in list do
				task.spawn(function()
					lanes[i].run(info)
					left -= 1
				end)
			end
			while left > 0 do
				RunService.RenderStepped:Wait()
			end
			skip = false
			local ends = os.clock() + SHOW
			while os.clock() < ends and not skip do
				RunService.RenderStepped:Wait()
			end
			stage.Visible = false
		end,
	}
end

return Ouverture
