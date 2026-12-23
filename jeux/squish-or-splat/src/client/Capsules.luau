-- La machine à capsules : panneau de tirage devant elle, chances, inventaire des familiers et des auras, et l'ouverture
-- animée. Le serveur tire (CapsuleService) ; ici on raconte le résultat, relance après relance.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Carte = require(ReplicatedStorage.Shared.Carte)
local Config = require(ReplicatedStorage.Shared.Config)
local Tirages = require(ReplicatedStorage.Shared.Tirages)
local UI = require(script.Parent.Composants)
local Effets = require(script.Parent.Effets)
local Fenetres = require(script.Parent.Fenetres)
local Icone = require(script.Parent.Icone)

local Capsules = {}

local ITEMS = Config.Capsules.items
local WHITE = Color3.new(1, 1, 1)
local PANEL_REACH = Config.Capsules.reach - 4
local SHOW = 2.6 -- secondes d'affichage du gain, qu'un toucher raccourcit

local function rarityColor(rarity: number): Color3
	return UI.rgb(Config.Rarities[rarity].color :: any)
end

-- Une chance sans zéro trompeur : assez de décimales pour les objets les plus rares
local function percent(chance: number): string
	local value = chance * 100
	local text = string.format(if value >= 10 then "%.1f" elseif value >= 1 then "%.2f" else "%.3f", value)
	return text .. "%"
end

local function plus(bonus: number): string
	return "+" .. math.floor(bonus * 100 + 0.5) .. "%"
end

function Capsules.start(ctx: any)
	local function rolls(state: any): number
		return state.capsules.tickets + (if state.restricted then 0 else state.capsules.paid)
	end
	local function boosted(state: any): boolean
		return state.capsules.boost > 0 and not state.restricted
	end

	------------------------------------------------------------------------------------------------
	-- Chances : un tirage complet (relances comprises), sans et avec la potion
	local odds = ctx.fenetres.create("ChancesCapsules", ctx.tr("caps_odds"), "capsule", 760, 590, "mint")
	local oddsBody = UI.make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Parent = odds.face })
	local function buyButton(parent: GuiObject, key: string, x: number, y: number, width: number)
		if not ctx.canBuy(key) then
			return
		end
		local item = Config.Passes[key] or Config.Products[key]
		local buy = Fenetres.action(parent, UDim2.fromOffset(x, y), UDim2.fromOffset(width, 52), item.tone, function()
			ctx.buy(key)
		end, 21)
		buy.set(ctx.tr("shop_" .. key) .. "  " .. ctx.price(key), item.tone)
		buy.button.Name = "Acheter_" .. key
		UI.leading(buy.label, item.icon, 40)
	end
	local function drawOdds()
		oddsBody:ClearAllChildren()
		local settings = Config.Capsules
		UI.note({ Position = UDim2.fromOffset(20, 6), Size = UDim2.fromOffset(720, 48), Max = 16, TextWrapped = true, Text = ctx.tr("caps_luck_note", { percent(settings.again), settings.againLuck, settings.maxSteps }), Parent = oddsBody })
		local normal, lucky = Tirages.final(Config, 1), Tirages.final(Config, settings.boostLuck)
		for column = 0, 1 do
			local x = 20 + column * 364
			UI.text({ Position = UDim2.fromOffset(x + 190, 56), Size = UDim2.fromOffset(78, 20), Max = 15, TextColor3 = UI.Colors.soft, Text = ctx.tr("odds_normal"), Parent = oddsBody })
			UI.text({ Position = UDim2.fromOffset(x + 272, 56), Size = UDim2.fromOffset(78, 20), Max = 15, TextColor3 = UI.Colors.soft, Text = ctx.tr("caps_boosted", { settings.boostLuck }), Parent = oddsBody })
		end
		for i, item in ITEMS do
			local x, y = 20 + (i - 1) // 10 * 364, 78 + (i - 1) % 10 * 37
			local row = UI.make("Frame", { Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(356, 33), BackgroundColor3 = rarityColor(item.rarity):Lerp(WHITE, 0.65), ZIndex = 2, Parent = oddsBody }, { UI.corner(10) })
			UI.icon(row, if item.kind == "pet" then "pet" else "aura", UDim2.fromOffset(20, 16), 27)
			UI.text({ Position = UDim2.fromOffset(40, 5), Size = UDim2.fromOffset(150, 23), Max = 18, TextColor3 = UI.Colors.ink, TextXAlignment = Enum.TextXAlignment.Left, Text = item.name, Parent = row })
			UI.text({ Position = UDim2.fromOffset(190, 5), Size = UDim2.fromOffset(76, 23), Max = 17, TextColor3 = UI.Colors.ink, TextXAlignment = Enum.TextXAlignment.Right, Text = percent(normal[item.key]), Parent = row })
			UI.text({ Position = UDim2.fromOffset(270, 5), Size = UDim2.fromOffset(78, 23), Max = 17, TextColor3 = UI.Colors.gain, TextXAlignment = Enum.TextXAlignment.Right, Text = percent(lucky[item.key]), Parent = row })
		end
		buyButton(oddsBody, "rolls3", 20, 460, 232)
		buyButton(oddsBody, "rolls10", 264, 460, 232)
		buyButton(oddsBody, "boost", 508, 460, 232)
	end
	function ctx.openCapsuleOdds()
		ctx.fenetres.open(odds)
		drawOdds()
	end

	------------------------------------------------------------------------------------------------
	-- Inventaire : toucher un objet le porte ou le range
	local bag = ctx.fenetres.create("Familiers", ctx.tr("caps_bag"), "pet", 820, 560, "purple")
	local total = UI.text({ Position = UDim2.fromOffset(20, 12), Size = UDim2.fromOffset(500, 30), Max = 23, TextColor3 = UI.Colors.ink, TextXAlignment = Enum.TextXAlignment.Left, Parent = bag.face })
	local morePets = Fenetres.action(bag.face, UDim2.fromOffset(540, 6), UDim2.fromOffset(262, 44), "purple", function()
		ctx.buy("pets")
	end, 20)
	local scroll = Fenetres.scroll(bag.face, UDim2.fromOffset(14, 58), UDim2.fromOffset(794, 352))
	local CELL_W, CELL_H = 154, 168
	scroll.CanvasSize = UDim2.fromOffset(0, math.ceil(#ITEMS / 5) * CELL_H + 8)
	local cells = {}
	for i, item in ITEMS do
		local color = rarityColor(item.rarity)
		local button, face = UI.bubbleButton({ Name = item.key, Position = UDim2.fromOffset((i - 1) % 5 * CELL_W + 5, (i - 1) // 5 * CELL_H + 5), Size = UDim2.fromOffset(CELL_W - 10, CELL_H - 12), ZIndex = 3, Parent = scroll }, "card", 16, function()
			if ctx.state and ctx.state.capsules.owned[item.key] then
				ctx.sound("select")
				ctx.send("wear", item.key)
			end
		end)
		UI.make("Frame", { Position = UDim2.fromOffset(7, 7), Size = UDim2.new(1, -14, 0, 92), BackgroundColor3 = color:Lerp(WHITE, 0.45), Parent = face }, { UI.corner(12) })
		local view = UI.make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset((CELL_W - 10) / 2, 53), Size = UDim2.fromOffset(82, 82), BackgroundTransparency = 1, ZIndex = 4, Parent = face })
		local name = UI.text({ Position = UDim2.fromOffset(5, 101), Size = UDim2.new(1, -10, 0, 22), Max = 17, TextColor3 = UI.Colors.ink, Parent = face })
		local note = UI.pill({ Position = UDim2.fromOffset(10, 125), Size = UDim2.new(1, -20, 0, 22), Parent = face }, "", "off")
		cells[i] = { item = item, button = button, view = view, name = name, note = note, found = nil :: boolean? }
	end
	local function drawBag()
		local state = ctx.state
		if not state or not bag.frame.Visible then
			return
		end
		local capsules = state.capsules
		local slots = Tirages.slots(Config, state.passes)
		total.Text = ctx.tr("caps_total", { #capsules.worn, slots, math.floor(Tirages.bonus(Config, state) * 100 + 0.5) })
		morePets.button.Visible = ctx.canBuy("pets")
		morePets.set(ctx.tr("shop_pets") .. "  " .. ctx.price("pets"), "purple")
		for _, cell in cells do
			local key = cell.item.key
			local level = capsules.owned[key]
			local found = level ~= nil
			if cell.found ~= found then
				cell.found = found
				cell.view:ClearAllChildren()
				Icone.fill(cell.view, "item:" .. key, not found)
			end
			local worn = capsules.aura == key or table.find(capsules.worn, key) ~= nil
			cell.name.Text = if found then cell.item.name else "???"
			cell.note.set(if found then ctx.tr("caps_level", { level }) .. "  " .. plus(Tirages.itemBonus(Config, key, level)) else ctx.tr("rarity_" .. Config.Rarities[cell.item.rarity].key))
			UI.recolor(cell.button, if worn then "go" else "card")
			UI.paint(cell.name, if worn then WHITE else UI.Colors.ink)
		end
	end
	function ctx.openBag()
		ctx.fenetres.toggle(bag)
		drawBag()
	end
	local menu = ctx.addButton("Familiers", "pet", "ui_pets", "purple", ctx.openBag)
	ctx.petsButton = menu
	local dot = UI.dot(menu)
	-- Les tirages en attente, toujours visibles sur le bouton du menu
	local waiting = UI.pill({ Name = "Tirages", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 8, 0, -8), Size = UDim2.fromOffset(38, 28), ZIndex = 8, Visible = false, Parent = menu }, "", "red")
	local waitingScale = UI.make("UIScale", { Parent = waiting.frame })
	TweenService:Create(waitingScale, TweenInfo.new(0.5, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { Scale = 1.14 }):Play()

	------------------------------------------------------------------------------------------------
	-- Panneau devant la machine
	local panel = UI.make("Frame", { Name = "PanneauCapsules", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -16), Size = UDim2.fromOffset(560, 172), BackgroundTransparency = 1, Visible = false, Parent = ctx.gui })
	local left = UI.pill({ Name = "Reste", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0), Size = UDim2.fromOffset(330, 32), Parent = panel }, "", "dark")
	local OFFER_X, OFFER_WIDTH = { 0, 171, 349 }, { 164, 171, 211 }
	local offers = {}
	for i, key in { "rolls3", "rolls10", "boost" } do
		local item = Config.Products[key]
		local offer = Fenetres.action(panel, UDim2.fromOffset(OFFER_X[i], 38), UDim2.fromOffset(OFFER_WIDTH[i], 44), item.tone, function()
			ctx.offer(key)
		end, 18)
		offer.button.Name = "Offre_" .. key
		UI.leading(offer.label, item.icon, 36)
		offers[key] = offer
	end
	local playing = false
	local reopen = false -- tirage lancé depuis la fenêtre : elle revient tant qu'il reste des tirages
	local function pull()
		local state = ctx.state
		if playing or not state then
			return
		end
		if rolls(state) > 0 then
			ctx.send("roll")
		elseif ctx.canBuy("rolls3") then
			ctx.openCapsuleOdds()
		else
			ctx.message(ctx.tr("caps_empty", { Config.Capsules.presses - state.capsules.progress }))
		end
	end
	local roll = Fenetres.action(panel, UDim2.fromOffset(112, 90), UDim2.fromOffset(336, 78), "red", function()
		reopen = false
		pull()
	end, 40)
	-- Le même bouton dans la fenêtre des familiers : pas besoin de marcher jusqu'à la machine
	local bagRoll = Fenetres.action(bag.face, UDim2.fromOffset(250, 420), UDim2.fromOffset(320, 64), "red", function()
		reopen = true
		pull()
	end, 36)
	bagRoll.button.Name = "TirerIci"
	ctx.bagRoll = bagRoll.button
	local bagOdds = Fenetres.action(bag.face, UDim2.fromOffset(586, 426), UDim2.fromOffset(120, 52), "info", ctx.openCapsuleOdds, 22)
	roll.button.Name = "Tirer"
	local see = Fenetres.action(panel, UDim2.fromOffset(0, 94), UDim2.fromOffset(104, 70), "info", ctx.openCapsuleOdds, 22)
	local mine = Fenetres.action(panel, UDim2.fromOffset(456, 94), UDim2.fromOffset(104, 70), "purple", ctx.openBag, 22)

	------------------------------------------------------------------------------------------------
	-- L'ouverture : les objets défilent de plus en plus lentement, « Luck » relance avec plus de chance
	local stage = UI.make("TextButton", { Name = "Ouverture", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(3, 3), BackgroundColor3 = Color3.fromHex("1d0d3a"), BackgroundTransparency = 0.25, AutoButtonColor = false, Text = "", Visible = false, ZIndex = 50, Parent = ctx.gui })
	local center = UI.make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(620, 560), BackgroundTransparency = 1, ZIndex = 51, Parent = stage })
	local halo = UI.make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(310, 220), Size = UDim2.fromOffset(300, 300), BackgroundColor3 = WHITE, ZIndex = 51, Parent = center }, { UI.corner(150), UI.stroke(WHITE, 8) })
	local haloScale = UI.make("UIScale", { Parent = halo })
	local rays = UI.make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(310, 220), Size = UDim2.fromOffset(10, 10), BackgroundTransparency = 1, ZIndex = 50, Parent = center })
	local beams = {}
	for i = 1, 12 do
		beams[i] = UI.make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(34, 900), Rotation = i * 15, BorderSizePixel = 0, BackgroundTransparency = 0.82, ZIndex = 50, Parent = rays })
	end
	local content = UI.make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(310, 220), Size = UDim2.fromOffset(250, 250), BackgroundTransparency = 1, ZIndex = 53, Parent = center })
	local contentScale = UI.make("UIScale", { Parent = content })
	local luckText = UI.text({ Position = UDim2.fromOffset(110, 6), Size = UDim2.fromOffset(400, 46), Max = 42, TextColor3 = Color3.fromHex("a6ff5a"), ZIndex = 54, Parent = center })
	local title = UI.text({ Position = UDim2.fromOffset(20, 392), Size = UDim2.fromOffset(580, 62), Max = 56, ZIndex = 54, Parent = center })
	local under = UI.text({ Position = UDim2.fromOffset(20, 456), Size = UDim2.fromOffset(580, 34), Max = 30, ZIndex = 54, Parent = center })
	local extra = UI.text({ Position = UDim2.fromOffset(20, 494), Size = UDim2.fromOffset(580, 34), Max = 28, TextColor3 = UI.Colors.cash, ZIndex = 54, Parent = center })
	local views: { [string]: Frame } = {}
	local function view(name: string): Frame
		if not views[name] then
			views[name] = UI.make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Visible = false, ZIndex = 53, Parent = content })
			Icone.fill(views[name], if name == "clover" then name else "item:" .. name)
		end
		return views[name]
	end
	local shown: Frame? = nil
	local function display(name: string, color: Color3)
		if shown then
			shown.Visible = false
		end
		shown = view(name);
		(shown :: Frame).Visible = true
		halo.BackgroundColor3 = color:Lerp(WHITE, 0.35);
		(halo:FindFirstChildOfClass("UIStroke") :: UIStroke).Color = color
		for _, beam in beams do
			beam.BackgroundColor3 = color
		end
	end
	local function punch(scale: UIScale, from: number, seconds: number)
		scale.Scale = from
		TweenService:Create(scale, TweenInfo.new(seconds, Enum.EasingStyle.Back), { Scale = 1 }):Play()
	end
	RunService.RenderStepped:Connect(function()
		if stage.Visible then
			rays.Rotation = os.clock() * 22 % 360
		end
	end)

	local skip = false
	stage.Activated:Connect(function()
		skip = true
	end)
	local function rest(seconds: number)
		local ends = os.clock() + seconds
		while os.clock() < ends and not skip do
			RunService.RenderStepped:Wait()
		end
	end
	-- Défilement qui ralentit. again : pour ne pas montrer deux fois de suite le même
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
			index = if index == last then index % #ITEMS + 1 else index
			last = index
			display(ITEMS[index].key, rarityColor(ITEMS[index].rarity))
			title.Text = "?"
			punch(contentScale, 0.86, 0.08)
			ctx.sound("click", 0.9 + t * 0.7)
			task.wait(0.045 + t * t * 0.2)
		end
	end

	ctx.onEvent("rolled", function(info: any)
		playing = true
		skip = false
		ctx.fenetres.close()
		stage.Visible = true
		panel.Visible = false
		center.Visible = true
		local luck = info.start
		for step = 1, info.steps do
			spin(luck)
			luck *= Config.Capsules.againLuck
			display("clover", Color3.fromHex("5cf06a"))
			title.Text = ctx.tr("caps_again")
			UI.paint(title, Color3.fromHex("a6ff5a"))
			under.Text = ctx.tr("caps_luck", { luck })
			luckText.Text = ""
			punch(contentScale, 0.2, 0.3)
			punch(haloScale, 0.6, 0.35)
			ctx.flash(Color3.fromHex("5cf06a"))
			ctx.sound("level", 0.9 + step * 0.18)
			task.wait(0.35)
			skip = false
			UI.paint(title, WHITE)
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
		if info.new then
			dot.Visible = not waiting.frame.Visible
		end
		skip = false
		rest(SHOW)
		stage.Visible = false
		playing = false
		if reopen and ctx.state and ctx.state.tutorial == 0 and rolls(ctx.state) > 0 then
			ctx.fenetres.open(bag)
			drawBag()
		end
	end)
	ctx.onEvent("capsuleWin", function(name: string, key: string, rarity: number)
		local item = Tirages.item(Config, key) :: Tirages.Item
		ctx.message(ctx.tr("msg_announce", { name, item.name, ctx.tr("rarity_" .. Config.Rarities[rarity].key) }), "sel")
	end)
	bag.frame:GetPropertyChangedSignal("Visible"):Connect(function()
		if bag.frame.Visible then
			dot.Visible = false
		end
	end)

	------------------------------------------------------------------------------------------------
	local function draw()
		local state = ctx.state
		if not state or not state.capsules or not state.passes then
			return
		end
		local count = rolls(state)
		roll.set(ctx.tr("caps_roll") .. " (" .. count .. ")", if count > 0 then "red" else "off")
		bagRoll.set(ctx.tr("caps_roll") .. " (" .. count .. ")", if count > 0 then "red" else "off")
		bagOdds.set(ctx.tr("ui_odds"), "info")
		waiting.set(tostring(count))
		waiting.frame.Visible = count > 0 and (state.tutorial == 0 or state.tutorial > 5)
		if waiting.frame.Visible then
			dot.Visible = false
		end
		see.set(ctx.tr("ui_odds"), "info")
		mine.set(ctx.tr("ui_pets"), "purple")
		left.set(if boosted(state) then ctx.tr("caps_boost_left", { Config.Capsules.boostLuck, state.capsules.boost }) else ctx.tr("caps_next", { Config.Capsules.presses - state.capsules.progress }))
		for key, offer in offers do
			offer.button.Visible = state.tutorial == 0 and ctx.canBuy(key)
			offer.set(ctx.tr("shop_" .. key) .. " " .. ctx.price(key), Config.Products[key].tone)
		end
		drawBag()
	end
	ctx.onState(draw)
	ctx.onPrices(draw)

	-- Enseigne au-dessus de la machine
	local host = Instance.new("Part")
	host.Anchored, host.CanCollide, host.CanQuery, host.CanTouch = true, false, false, false
	host.Transparency = 1
	host.Size = Vector3.one
	host.Position = Carte.capsules().Position + Vector3.new(0, 34, 0)
	host.Parent = workspace
	local gui = UI.make("BillboardGui", { Size = UDim2.fromScale(30, 5), LightInfluence = 0, MaxDistance = 190, Parent = host })
	local sign = UI.text({ Size = UDim2.fromScale(1, 1), TextColor3 = UI.Colors.cash, Parent = gui })
	local function name()
		sign.Text = ctx.tr("sign_capsules")
	end
	ctx.onLanguage(name)
	name()

	task.spawn(function()
		while true do
			task.wait(0.2)
			local root = ctx.player.Character and ctx.player.Character.PrimaryPart
			local near = root ~= nil and (root.Position - Carte.capsules().Position).Magnitude < PANEL_REACH
			panel.Visible = near and ctx.state ~= nil and not stage.Visible
			-- La barre de la presse automatique et le bouton de retour occupent déjà le bas de l'écran
			panel.Position = UDim2.new(0.5, 0, 1, -98)
		end
	end)
end

return Capsules
