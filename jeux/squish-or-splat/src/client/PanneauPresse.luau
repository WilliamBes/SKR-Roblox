-- Le bas de l'écran : choisir un bloc et presser, puis garder ou presser encore. Presse automatique et vote du public.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Carte = require(ReplicatedStorage.Shared.Carte)
local Collection = require(ReplicatedStorage.Shared.Collection)
local Config = require(ReplicatedStorage.Shared.Config)
local Economie = require(ReplicatedStorage.Shared.Economie)
local Jouets = require(ReplicatedStorage.Shared.Jouets)
local Presse = require(ReplicatedStorage.Shared.Presse)
local UI = require(script.Parent.Composants)
local Fenetres = require(script.Parent.Fenetres)
local Hud = require(script.Parent.Hud)
local Stands = require(script.Parent.Stands)

local PanneauPresse = {}

local WIDTH = 470

local function percent(chance: number): string
	return math.floor(chance * 100 + 0.5) .. "%"
end

function PanneauPresse.start(ctx: any)
	-- Le jouet vient de finir en crêpe : le récupérer, un court instant
	local save = UI.make("Frame", { Name = "Rachat", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -222), Size = UDim2.fromOffset(360, 76), BackgroundTransparency = 1, Visible = false, Parent = ctx.gui })
	local saveFace = UI.surface(save, "go", 18)
	local saveIcon = UI.icon(saveFace, "teddy", UDim2.fromOffset(38, 36), 60)
	local saveTitle = UI.text({ Position = UDim2.fromOffset(76, 6), Size = UDim2.fromOffset(150, 30), Max = 22, TextXAlignment = Enum.TextXAlignment.Left, Parent = saveFace })
	local saveName = UI.text({ Position = UDim2.fromOffset(76, 37), Size = UDim2.fromOffset(150, 26), Max = 19, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = UI.Colors.cash, Parent = saveFace })
	local saveBuy = Fenetres.action(saveFace, UDim2.fromOffset(234, 12), UDim2.fromOffset(114, 48), "sel", function()
		ctx.buy("save")
		save.Visible = false
	end, 24)
	saveBuy.button.Name = "Acheter_save"
	local saveRun = 0
	ctx.onEvent("lost", function(toy: any)
		if not ctx.canBuy("save") or ctx.state.tutorial ~= 0 then
			return
		end
		saveRun += 1
		local run = saveRun
		task.wait(0.9) -- laisse voir l'écrasement
		UI.setIcon(saveIcon, "toy:" .. toy.f .. ":" .. toy.r)
		saveTitle.Text = ctx.tr("shop_save")
		saveName.Text = Jouets.name(toy.f, toy.r)
		saveBuy.set(ctx.price("save"), "sel")
		save.Visible = true
		task.wait(Config.SaveOffer.seconds)
		if run == saveRun then
			save.Visible = false
		end
	end)

	local root = UI.make("Frame", { Name = "PanneauPresse", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -16), Size = UDim2.fromOffset(WIDTH, 196), BackgroundTransparency = 1, Visible = false, Parent = ctx.gui })

	------------------------------------------------------------------------------------------------
	-- Choix du bloc
	local choose = UI.make("Frame", { Name = "Blocs", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Parent = root })
	local cards = {}
	local selected = 1
	local sent = 0 -- évite d'envoyer deux fois le même geste avant la réponse

	local function once(action: string, ...: any)
		if os.clock() - sent > 0.25 then
			sent = os.clock()
			ctx.send(action, ...)
		end
	end

	local function paintCards()
		for i, card in cards do
			UI.recolor(card.button, if i == selected then "sel" else "card")
			card.scale.Scale = if i == selected then 1.06 else 0.96
		end
	end
	local function pick(index: number)
		selected = index
		Stands.select(index)
		ctx.pressView()
		paintCards()
		ctx.sound("select", 0.9 + index * 0.12)
	end
	ctx.selectBlock = pick

	for i = 1, 3 do
		local button, face = UI.bubbleButton({ Name = "Bloc" .. i, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromOffset(WIDTH * (i - 0.5) / 3, 0), Size = UDim2.fromOffset(148, 94), Parent = choose }, "card", 18, function()
			pick(i)
		end)
		local chip = UI.make("Frame", { Position = UDim2.fromOffset(8, 8), Size = UDim2.new(1, -16, 0, 48), BackgroundColor3 = Color3.new(1, 1, 1), ZIndex = 2, Parent = face }, { UI.corner(13) })
		local icon = UI.icon(chip, "question", UDim2.fromOffset(26, 24), 34)
		local family = UI.icon(chip, "question", UDim2.new(1, -24, 0, 24), 30)
		local name = UI.text({ Position = UDim2.fromOffset(46, 8), Size = UDim2.new(1, -92, 0, 32), Max = 20, Parent = chip })
		local note = UI.note({ Position = UDim2.fromOffset(6, 59), Size = UDim2.new(1, -12, 0, 28), Max = 16, TextColor3 = UI.Colors.ink, Parent = face })
		cards[i] = { button = button, chip = chip, icon = icon, family = family, name = name, note = note, scale = UI.make("UIScale", { Parent = button }) }
	end

	local function pressNow()
		local state = ctx.state
		if state and state.step == "blocks" then
			ctx.pressView()
			once("choose", selected)
		end
	end
	local big, bigFace = UI.bubbleButton({ Name = "Presser", Position = UDim2.fromOffset(84, 108), Size = UDim2.fromOffset(302, 78), Parent = choose }, "red", 24, pressNow)
	local bigLabel = UI.text({ Position = UDim2.fromOffset(12, 9), Size = UDim2.new(1, -24, 1, -18), Max = 48, Text = ctx.tr("ui_press"), Tone = "red", Parent = bigFace })
	ctx.pressButton = big

	-- La toute première amélioration : un seul gros bouton, à la place des blocs et de « Presser »
	local function upgradeNow()
		once("upgrade", "power")
	end
	local first, firstFace = UI.bubbleButton({ Name = "PremiereAmelioration", Position = UDim2.fromOffset(20, 66), Size = UDim2.fromOffset(WIDTH - 40, 116), Visible = false, Parent = root }, "pink", 26, upgradeNow)
	UI.icon(firstFace, "power", UDim2.fromOffset(58, 55), 80)
	local firstTitle = UI.text({ Position = UDim2.fromOffset(108, 10), Size = UDim2.new(1, -122, 0, 50), Max = 24, TextXAlignment = Enum.TextXAlignment.Left, Tone = "pink", Parent = firstFace })
	local firstPrice = UI.text({ Position = UDim2.fromOffset(108, 60), Size = UDim2.new(1, -122, 0, 40), Max = 36, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = UI.Colors.cash, Parent = firstFace })
	ctx.firstUpgrade = first

	-- Chances de chaque rareté, avec le mot en toutes lettres
	local oddsButton = Fenetres.action(choose, UDim2.fromOffset(394, 116), UDim2.fromOffset(76, 62), "info", function()
		-- Celles du bloc choisi
		local block = ctx.state and ctx.state.blocks[selected]
		ctx.openOdds(block and block.kind)
	end, 20)
	-- À quoi sert chaque bloc
	local help, helpFace = UI.bubbleButton({ Name = "AideBlocs", Position = UDim2.fromOffset(WIDTH + 6, 18), Size = UDim2.fromOffset(62, 58), Parent = choose }, "mint", 16, function()
		ctx.openBlocks()
	end)
	UI.icon(helpFace, "question", UDim2.fromScale(0.5, 0.5), 44)

	------------------------------------------------------------------------------------------------
	-- Garder ou presser encore
	local decide = UI.make("Frame", { Name = "Choix", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Visible = false, Parent = root })
	local info = UI.make("Frame", { Size = UDim2.fromOffset(WIDTH, 82), BackgroundTransparency = 1, Parent = decide })
	local infoFace = UI.surface(info, "dark", 18)
	local toyName = UI.text({ Position = UDim2.fromOffset(14, 6), Size = UDim2.fromOffset(270, 30), Max = 27, TextXAlignment = Enum.TextXAlignment.Left, Parent = infoFace })
	local toyGain = UI.text({ Position = UDim2.new(1, -174, 0, 6), Size = UDim2.fromOffset(160, 30), Max = 25, TextColor3 = UI.Colors.cash, TextXAlignment = Enum.TextXAlignment.Right, Parent = infoFace })
	-- Barre des chances : vert « plus rare », rouge « splat », avec les deux pourcentages
	local track = UI.make("Frame", { Position = UDim2.fromOffset(12, 42), Size = UDim2.new(1, -24, 0, 30), BackgroundColor3 = UI.Tones.red[2], ZIndex = 3, Parent = infoFace }, { UI.corner(12), UI.stroke(UI.Tones.dark[4], 2) })
	local win = UI.make("Frame", { Size = UDim2.fromScale(0.75, 1), BackgroundColor3 = UI.Tones.go[2], ZIndex = 3, Parent = track }, { UI.corner(12) })
	local winText = UI.text({ Position = UDim2.fromOffset(10, 3), Size = UDim2.new(0.62, -10, 1, -6), Max = 20, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 5, Parent = track })
	local loseText = UI.text({ AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -10, 0, 3), Size = UDim2.new(0.36, 0, 1, -6), Max = 20, TextXAlignment = Enum.TextXAlignment.Right, ZIndex = 5, Parent = track })

	local keep, keepFace = UI.bubbleButton({ Name = "Garder", Position = UDim2.fromOffset(0, 96), Size = UDim2.fromOffset(212, 88), Parent = decide }, "go", 24, function()
		once("keep")
	end)
	UI.text({ Position = UDim2.fromOffset(10, 8), Size = UDim2.new(1, -20, 0, 44), Max = 40, Text = ctx.tr("ui_keep"), Tone = "go", Parent = keepFace })
	local keepNote = UI.text({ Position = UDim2.fromOffset(10, 53), Size = UDim2.new(1, -20, 0, 26), Max = 21, TextColor3 = UI.Colors.cash, Parent = keepFace })
	local again, againFace = UI.bubbleButton({ Name = "PresserEncore", Position = UDim2.fromOffset(222, 96), Size = UDim2.fromOffset(248, 88), Parent = decide }, "orange", 24, function()
		once("again")
	end)
	UI.text({ Position = UDim2.fromOffset(10, 8), Size = UDim2.new(1, -20, 0, 44), Max = 34, Text = ctx.tr("ui_again"), Tone = "orange", Parent = againFace })
	local againNote = UI.text({ Position = UDim2.fromOffset(10, 53), Size = UDim2.new(1, -20, 0, 26), Max = 21, Parent = againFace })
	ctx.keepButton, ctx.againButton = keep, again
	-- La chance améliorée se propose ici, et mène à la fenêtre des chances avant tout achat
	local luck, luckFace = UI.bubbleButton({ Name = "Chance", AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, 0, 0, -8), Size = UDim2.fromOffset(150, 40), Parent = decide }, "mint", 13, function()
		ctx.openOdds(ctx.state and ctx.state.block and ctx.state.block.kind)
	end)
	UI.leading(UI.text({ Position = UDim2.new(0, 6, 0.12, 0), Size = UDim2.new(1, -12, 0.76, 0), Max = 20, Text = "+" .. percent(Config.Press.luckBonus), Tone = "mint", Parent = luckFace }), "clover", 32)
	-- Garder ce jouet ferait une fusion, ou en rapproche
	local fusion = UI.pill({ Name = "Fusion", Position = UDim2.fromOffset(176, -46), Size = UDim2.fromOffset(138, 36), Visible = false, Parent = decide }, "", "sel")
	local votes = UI.pill({ Name = "Votes", Position = UDim2.fromOffset(0, -46), Size = UDim2.fromOffset(170, 36), Visible = false, Parent = decide }, "", "purple")

	------------------------------------------------------------------------------------------------
	-- Presse automatique : à gauche du gros bouton
	local auto, autoFace = UI.bubbleButton({ Name = "Auto", Position = UDim2.fromOffset(0, 116), Size = UDim2.fromOffset(76, 62), Parent = choose }, "info", 16, function()
		if ctx.state and ctx.state.autoAllowed then
			ctx.send("auto", not ctx.state.autoOn)
		else
			ctx.openShop("auto")
		end
	end)
	UI.icon(autoFace, "robot", UDim2.fromScale(0.5, 0.36), 32)
	UI.text({ Position = UDim2.new(0, 4, 0.62, 0), Size = UDim2.new(1, -8, 0.34, 0), Max = 18, Text = ctx.tr("ui_auto"), Tone = "info", Parent = autoFace })

	local autoBar = UI.make("Frame", { Name = "AutoBarre", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -16), Size = UDim2.fromOffset(WIDTH, 122), BackgroundTransparency = 1, Visible = false, Parent = ctx.gui })
	local autoBarFace = UI.surface(autoBar, "dark", 20)
	-- En haut la question, au milieu un bouton par nombre de pressions avec sa chance d'aller au bout, en bas ce que le choix donne
	local autoText = UI.text({ Position = UDim2.fromOffset(14, 7), Size = UDim2.fromOffset(280, 25), Max = 21, TextXAlignment = Enum.TextXAlignment.Left, Parent = autoBarFace })
	local autoNote = UI.text({ Position = UDim2.fromOffset(14, 91), Size = UDim2.fromOffset(442, 23), Max = 18, TextColor3 = UI.Colors.cash, Parent = autoBarFace })
	local targets = {}
	for i = 1, Config.Press.maxPresses do
		local button, buttonFace = UI.bubbleButton({ Name = "Viser" .. i, Position = UDim2.fromOffset(12 + (i - 1) * 92, 36), Size = UDim2.fromOffset(86, 48), ZIndex = 3, Parent = autoBarFace }, "card", 14, function()
			ctx.send("autoTarget", i)
		end)
		UI.text({ Position = UDim2.fromOffset(4, 3), Size = UDim2.new(1, -8, 0, 25), Max = 24, Text = "x" .. i, Tone = "card", Parent = buttonFace })
		local chance = UI.text({ Position = UDim2.fromOffset(4, 27), Size = UDim2.new(1, -8, 0, 18), Max = 16, Tone = "card", Parent = buttonFace })
		targets[i] = { button = button, chance = chance }
	end
	local stop = Fenetres.action(autoBarFace, UDim2.fromOffset(382, 36), UDim2.fromOffset(76, 48), "red", function()
		ctx.send("auto", false)
	end, 22)

	------------------------------------------------------------------------------------------------
	-- Loin de sa presse : y revenir. Devant celle d'un autre : voter.
	local home = Fenetres.action(ctx.gui, UDim2.new(0.5, -150, 1, -84), UDim2.fromOffset(300, 64), "pink", function()
		ctx.send("home")
	end, 28)
	home.button.Name = "Retour"
	home.button.Visible = false
	local vote = UI.make("Frame", { Name = "Vote", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -96), Size = UDim2.fromOffset(380, 108), BackgroundTransparency = 1, Visible = false, Parent = ctx.gui })
	UI.text({ Size = UDim2.new(1, 0, 0, 34), Max = 28, Text = ctx.tr("vote_title"), Parent = vote })
	local voting: number? = nil
	local voteKeep = Fenetres.action(vote, UDim2.fromOffset(0, 42), UDim2.fromOffset(184, 60), "go", function()
		ctx.send("vote", voting, "keep")
	end, 28)
	local votePress = Fenetres.action(vote, UDim2.fromOffset(196, 42), UDim2.fromOffset(184, 60), "orange", function()
		ctx.send("vote", voting, "press")
	end, 28)

	local near = true
	local function refresh()
		local state = ctx.state
		if not state or not state.step then
			return
		end
		root.Visible = near and not state.autoOn
		first.Visible = state.step == "blocks" and state.tutorial == 3
		choose.Visible = state.step == "blocks" and not first.Visible
		decide.Visible = state.step == "choice" and state.toy ~= nil and state.odds ~= nil
		autoBar.Visible = state.autoOn
		home.button.Visible = not near and not state.autoOn and voting == nil
		vote.Visible = voting ~= nil
	end

	------------------------------------------------------------------------------------------------
	-- À gauche de la presse : la jauge de pression garantie, et la série en cours
	local meter = UI.make("Frame", { Name = "Jauge", Position = UDim2.fromOffset(-184, 104), Size = UDim2.fromOffset(170, 80), BackgroundTransparency = 1, Visible = false, Parent = root })
	local meterFace = UI.surface(meter, "dark", 16)
	local meterText = UI.text({ Position = UDim2.fromOffset(10, 8), Size = UDim2.new(1, -20, 0, 26), Max = 20, Parent = meterFace })
	local meterBar = UI.bar(meterFace, UDim2.fromOffset(12, 40), UDim2.new(1, -24, 0, 22), "orange", true)
	local meterCount = UI.text({ Position = UDim2.fromOffset(12, 41), Size = UDim2.new(1, -24, 0, 20), Max = 17, ZIndex = 5, Parent = meterFace })
	-- Jauge pleine : tout le panneau devient un bouton qui active ou coupe l'écrasement sûr
	local arm = UI.make("TextButton", { Name = "ActiverSur", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "", ZIndex = 6, Visible = false, Parent = meter })
	arm.Activated:Connect(function()
		ctx.sound("click")
		ctx.send("safe", not ctx.state.armed)
	end)
	local streak = UI.pill({ Name = "Serie", Position = UDim2.fromOffset(-184, 62), Size = UDim2.fromOffset(170, 36), Visible = false, Parent = root }, "", "orange")
	UI.leading(streak.label, "bolt", 30)
	local streakScale = UI.make("UIScale", { Parent = streak.frame })
	local lastStreak = 0
	ctx.onState(function(state)
		if not state.streak then
			return
		end
		local full = Presse.safe(Config, state)
		meter.Visible = state.gauge > 0
		meterText.Text = ctx.tr(if not full then "ui_safe" elseif state.armed then "ui_safe_on" else "ui_safe_ready")
		arm.Visible = full
		UI.recolor(meter, if state.armed then "go" elseif full then "orange" else "dark")
		meterBar.set(state.gauge / Config.Press.gauge, if full then "go" else "orange")
		meterCount.Text = state.gauge .. "/" .. Config.Press.gauge
		streak.frame.Visible = state.streak >= 2
		streak.set(ctx.tr("ui_streak", { state.streak }))
		if state.streak > lastStreak then
			streakScale.Scale = 1.35
			TweenService:Create(streakScale, TweenInfo.new(0.35, Enum.EasingStyle.Back), { Scale = 1 }):Play()
		end
		lastStreak = state.streak
	end)

	local lastBlocks: any = nil
	local function blocksKey(blocks: any): string
		local key = ""
		for _, block in blocks do
			key ..= block.kind .. block.family .. ";"
		end
		return key
	end

	ctx.onState(function(state)
		if not state.step then
			return
		end
		if state.step == "blocks" then
			-- Un bloc rare se fait remarquer : il est choisi d'office
			local key = blocksKey(state.blocks)
			if key ~= lastBlocks then
				lastBlocks = key
				selected = Presse.best(Config, state.blocks)
				Stands.select(selected)
			end
			for i, block in state.blocks do
				local kind = Config.Blocks[block.kind]
				local card = cards[i]
				local color = UI.rgb(kind.color)
				card.chip.BackgroundColor3 = color
				UI.setIcon(card.icon, kind.icon)
				UI.setIcon(card.family, Jouets.Families[block.family].icon)
				card.name.Text = ctx.tr("block_" .. block.kind);
				(card.name:FindFirstChildOfClass("UIStroke") :: UIStroke).Enabled = true
				card.note.Text = ctx.tr("block_" .. block.kind .. "_note")
			end
			paintCards()
		else
			lastBlocks = nil
		end
		if state.toy and state.odds then
			local toy = state.toy
			local gain = toy.v * Economie.multiplier(Config, state, { passes = state.passes, friends = state.friends })
			toyName.Text = (if toy.s then ctx.tr("var_" .. toy.s) .. " " else "") .. Jouets.name(toy.f, toy.r)
			UI.paint(toyName, Stands.rarityColor(toy.r):Lerp(Color3.new(1, 1, 1), 0.35))
			toyGain.Text = "+" .. ctx.money(gain) .. "/s"
			local up = ctx.tr("rarity_" .. Config.Rarities[toy.r + 1].key)
			win.Size = UDim2.fromScale(state.odds, 1)
			winText.Text = percent(state.odds) .. " " .. up
			loseText.Text = if state.odds < 1 then percent(1 - state.odds) .. " " .. ctx.tr("splat") else ""
			local twins = #Economie.twins(Config, state, toy)
			fusion.frame.Visible = twins > 0 and state.tutorial ~= 2 and state.tutorial ~= 5
			fusion.set(ctx.tr("fusion") .. (if twins + 1 >= Config.Fusion.count then "!" else " " .. twins + 1 .. "/" .. Config.Fusion.count), if twins + 1 >= Config.Fusion.count then "go" else "sel")
			keepNote.Text = "+" .. ctx.money(gain) .. "/s"
			againNote.Text = "x2  " .. percent(state.odds)
			-- La toute première fois, il n'y a qu'un bouton : presser encore
			keep.Visible = state.tutorial ~= 5
			again.Position = UDim2.fromOffset(if state.tutorial == 5 then 0 else 222, 96)
			again.Size = UDim2.fromOffset(if state.tutorial == 5 then WIDTH else 248, 88)
		end
		luck.Visible = ctx.canBuy("luck") and state.tutorial == 0
		oddsButton.set(ctx.tr("ui_odds"), "info")
		auto.Visible = state.tutorial == 0 or state.tutorial > 5
		help.Visible = auto.Visible
		UI.recolor(auto, if state.autoAllowed then "go" else "info")
		-- Pendant l'essai gratuit, le temps qui reste prend la place de la question
		autoText.Text = if state.passes.auto then ctx.tr("auto_target") else ctx.tr("auto_left", { math.ceil(state.trial) })
		for i, target in targets do
			UI.recolor(target.button, if state.autoTarget == i then "sel" else "card")
			target.chance.Text = percent(Presse.reach(Config, i, state.lucky))
		end
		local reach = Presse.reach(Config, state.autoTarget, state.lucky)
		autoNote.Text = if state.autoTarget == 1 then ctx.tr("auto_keep") else ctx.tr("auto_risk", { percent(reach), state.autoTarget - 1, percent(1 - reach) })
		stop.set(ctx.tr("ui_stop"), "red")
		home.set(ctx.tr("ui_home"), "pink")
		voteKeep.set(ctx.tr("ui_keep"), "go")
		votePress.set(ctx.tr("ui_press"), "orange")
		bigLabel.Text = ctx.tr("ui_press")
		firstTitle.Text = ctx.tr("tuto_3")
		firstPrice.Text = ctx.money(Economie.cost(Config, state, "power") or 0)
		refresh()
	end)

	-- Le conseil d'un autre joueur : sa photo et ce qu'il dit, et le bouton conseillé qui clignote
	local bubble = UI.make("Frame", { Name = "Conseil", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 0, -56), Size = UDim2.fromOffset(430, 76), BackgroundTransparency = 1, ZIndex = 8, Visible = false, Parent = decide })
	local bubbleScale = UI.make("UIScale", { Parent = bubble })
	local bubbleFace = UI.surface(bubble, "go", 22)
	local portrait = UI.make("ImageLabel", { Position = UDim2.fromOffset(10, 8), Size = UDim2.fromOffset(58, 58), BackgroundColor3 = Color3.new(1, 1, 1), ZIndex = 4, Parent = bubbleFace }, { UI.corner(29), UI.stroke(Color3.new(1, 1, 1), 3) })
	local adviceText = UI.text({ Position = UDim2.fromOffset(78, 10), Size = UDim2.new(1, -90, 0, 54), Max = 34, TextWrapped = true, ZIndex = 4, Parent = bubbleFace })

	local function halo(button: GuiObject): (Frame, Tween)
		local ring = UI.make("Frame", { Name = "Halo", AnchorPoint = Vector2.new(0.5, 0.5), BackgroundTransparency = 1, Visible = false, ZIndex = 6, Parent = decide }, { UI.corner(30) })
		local stroke = UI.stroke(UI.Colors.cash, 11)
		stroke.Parent = ring
		-- Suit le bouton, qui change de taille pendant le tutoriel
		local function follow()
			ring.Position = button.Position + UDim2.fromOffset(button.Size.X.Offset / 2, button.Size.Y.Offset / 2)
			ring.Size = button.Size + UDim2.fromOffset(10, 10)
		end
		button:GetPropertyChangedSignal("Position"):Connect(follow)
		button:GetPropertyChangedSignal("Size"):Connect(follow)
		follow()
		return ring, TweenService:Create(stroke, TweenInfo.new(0.35, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { Thickness = 5, Transparency = 0.2 })
	end
	local halos = { keep = { halo(keep) }, press = { halo(again) } }
	local advice: any = nil

	local function showAdvice()
		bubble.Visible = advice ~= nil
		for choice, entry in halos do
			local on = advice ~= nil and advice.vote == choice and (if choice == "keep" then keep else again).Visible
			local ring, pulse = entry[1] :: Frame, entry[2] :: Tween
			ring.Visible = on
			if on then
				pulse:Play()
			else
				pulse:Cancel()
			end
		end
		if advice then
			UI.recolor(bubble, if advice.vote == "keep" then "go" else "orange")
			portrait.Image = "rbxthumb://type=AvatarHeadShot&id=" .. advice.id .. "&w=150&h=150"
			adviceText.Text = ctx.tr(if advice.vote == "keep" then "advice_keep" else "advice_press", { advice.name })
		end
	end
	ctx.onEvent("advice", function(given: any)
		advice = given
		showAdvice()
		bubbleScale.Scale = 0.5
		TweenService:Create(bubbleScale, TweenInfo.new(0.3, Enum.EasingStyle.Back), { Scale = 1 }):Play()
		ctx.sound("good", 1.2)
	end)

	-- Les votes reçus sur sa propre presse
	ctx.onEvent("stand", function(slot: number, fields: any)
		if slot == ctx.player:GetAttribute("Stand") and fields.choice ~= nil then
			local choice = fields.choice
			local any = choice and choice.keep + choice.press > 0
			-- Un seul conseil : la bulle suffit
			votes.frame.Visible = choice ~= false and choice.keep + choice.press > 1
			if not any and advice then
				advice = nil
				showAdvice()
			end
			if any then
				votes.set(ctx.tr("ui_keep") .. " " .. choice.keep .. "  ·  " .. ctx.tr("ui_press") .. " " .. choice.press)
			end
		end
	end)

	task.spawn(function()
		while true do
			task.wait(0.2)
			local slot = ctx.player:GetAttribute("Stand")
			local character = ctx.player.Character
			local position = character and character.PrimaryPart and character.PrimaryPart.Position
			if slot and position then
				near = (position - Carte.stand(slot).Position).Magnitude <= Config.Press.reach - 3
				voting = if near then nil else Stands.voting(position)
				refresh()
			end
		end
	end)

	-- Les gros boutons respirent
	for _, button in { big, first } do
		local pulse = UI.make("UIScale", { Parent = button })
		TweenService:Create(pulse, TweenInfo.new(0.6, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { Scale = 1.05 }):Play()
	end

	-- Clavier : 1, 2, 3 choisissent, E presse ou presse encore, F garde
	UserInputService.InputBegan:Connect(function(input, processed)
		if processed or not ctx.state or not root.Visible then
			return
		end
		local key = input.KeyCode
		local digit = ({ [Enum.KeyCode.One] = 1, [Enum.KeyCode.Two] = 2, [Enum.KeyCode.Three] = 3 })[key]
		if digit and choose.Visible then
			pick(digit)
		elseif key == Enum.KeyCode.E then
			if choose.Visible then
				pressNow()
			elseif first.Visible then
				upgradeNow()
			elseif decide.Visible and again.Visible then
				once("again")
			end
		elseif key == Enum.KeyCode.F and decide.Visible and keep.Visible then
			once("keep")
		end
	end)

	function ctx.toyName(toy: any): string
		return (if toy.s then ctx.tr("var_" .. toy.s) .. " " else "") .. Jouets.name(toy.f, toy.r) .. " · " .. ctx.tr("rarity_" .. Config.Rarities[toy.r].key)
	end
	-- Utile à la fenêtre des chances et à la collection
	ctx.collection = Collection
	Hud.offer(ctx, autoBar, "auto", UDim2.fromOffset(304, 4), UDim2.fromOffset(154, 28), ctx.tr("auto_forever"), nil, "robot")
end

return PanneauPresse
