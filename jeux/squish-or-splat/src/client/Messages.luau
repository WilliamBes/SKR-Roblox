-- Messages courts en haut de l'écran, grandes annonces et éclair de couleur.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Config = require(ReplicatedStorage.Shared.Config)
local Economie = require(ReplicatedStorage.Shared.Economie)
local Jouets = require(ReplicatedStorage.Shared.Jouets)
local UI = require(script.Parent.Composants)

local Messages = {}

local KEPT, SECONDS = 3, 3.2

function Messages.start(ctx: any)
	local holder = UI.make("Frame", { Name = "Messages", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 6), Size = UDim2.fromOffset(470, 160), BackgroundTransparency = 1, ZIndex = 40, Parent = ctx.gui }, {
		UI.make("UIListLayout", { Padding = UDim.new(0, 7), HorizontalAlignment = Enum.HorizontalAlignment.Center, SortOrder = Enum.SortOrder.LayoutOrder }),
	})
	-- Les messages passent sous la bulle du guide ou le tableau du duel quand ils sont là
	task.spawn(function()
		local guide, duel = ctx.gui:WaitForChild("Guide"), ctx.gui:WaitForChild("Duel")
		local spot = ctx.phone.top(holder)
		local function place()
			spot.setY(if duel.Visible then 100 elseif guide.Visible then 70 else 6)
		end
		guide:GetPropertyChangedSignal("Visible"):Connect(place)
		duel:GetPropertyChangedSignal("Visible"):Connect(place)
		place()
	end)
	local order = 0
	function ctx.message(text: string, tone: string?)
		order -= 1
		local color = if tone == "good" then "go" elseif tone == "bad" then "red" elseif tone then tone else "purple"
		local pill = UI.pill({ Name = "Message", Size = UDim2.fromOffset(math.clamp(#text * 10 + 50, 180, 470), 40), LayoutOrder = order, ZIndex = 40, Max = 20, Parent = holder }, text, color)
		local scale = UI.make("UIScale", { Scale = 0.5, Parent = pill.frame })
		TweenService:Create(scale, TweenInfo.new(0.22, Enum.EasingStyle.Back), { Scale = 1 }):Play()
		local shown = {}
		for _, child in holder:GetChildren() do
			if child:IsA("Frame") then
				table.insert(shown, child)
			end
		end
		table.sort(shown, function(a, b)
			return a.LayoutOrder < b.LayoutOrder
		end)
		for i = KEPT + 1, #shown do
			shown[i]:Destroy()
		end
		task.delay(SECONDS, function()
			if pill.frame.Parent then
				TweenService:Create(scale, TweenInfo.new(0.16), { Scale = 0 }):Play()
				task.wait(0.17)
				pill.frame:Destroy()
			end
		end)
	end

	-- Éclair de couleur sur les bords de l'écran
	local flash = UI.make("Frame", { Name = "Eclair", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(3, 3), BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = 1, Parent = ctx.gui })
	function ctx.flash(color: Color3)
		flash.BackgroundColor3 = color
		flash.BackgroundTransparency = 0.6
		TweenService:Create(flash, TweenInfo.new(0.45), { BackgroundTransparency = 1 }):Play()
	end

	-- Grand titre au milieu : découverte, rebirth
	local big = UI.make("Frame", { Name = "GrandTitre", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.27), Size = UDim2.fromOffset(620, 120), BackgroundTransparency = 1, Visible = false, ZIndex = 30, Parent = ctx.gui })
	local bigTitle = UI.text({ Size = UDim2.new(1, 0, 0, 70), Max = 58, ZIndex = 31, Parent = big })
	local bigNote = UI.text({ Position = UDim2.fromOffset(0, 72), Size = UDim2.new(1, 0, 0, 36), Max = 28, ZIndex = 31, Parent = big })
	local bigScale = UI.make("UIScale", { Parent = big })
	local bigRun = 0
	function ctx.big(title: string, note: string, color: Color3)
		bigRun += 1
		local run = bigRun
		bigTitle.Text = title
		UI.paint(bigTitle, color);
		(bigTitle:FindFirstChildOfClass("UIStroke") :: UIStroke).Enabled = true
		bigNote.Text = note
		big.Visible = true
		bigScale.Scale = 0.3
		TweenService:Create(bigScale, TweenInfo.new(0.35, Enum.EasingStyle.Back), { Scale = 1 }):Play()
		task.wait(1.9)
		if bigRun == run then
			TweenService:Create(bigScale, TweenInfo.new(0.18), { Scale = 0 }):Play()
			task.wait(0.2)
			if bigRun == run then
				big.Visible = false
			end
		end
	end

	ctx.onEvent("notify", function(key: string, args: { any }?, tone: string?)
		ctx.message(ctx.tr(key, args), tone)
		if tone == "good" then
			ctx.sound("good")
		elseif tone == "bad" then
			ctx.sound("bad")
		end
	end)
	ctx.onEvent("announce", function(name: string, toy: string, rarity: number)
		ctx.message(ctx.tr("msg_announce", { name, toy, ctx.tr("rarity_" .. Config.Rarities[rarity].key) }), "sel")
	end)
	local hinted = false
	ctx.onEvent("stored", function(info: any)
		-- Première paire de jumeaux d'un nouveau joueur : la règle de la fusion, une seule fois
		if not hinted and info.slot and not info.fused and ctx.state and ctx.state.stats.fusions == 0 and #Economie.twins(Config, ctx.state, info.toy) >= 1 then
			hinted = true
			ctx.message(ctx.tr("fusion_hint"), "sel")
		end
		if info.fused then
			ctx.sound("level", 1.15)
			ctx.big(ctx.tr("fusion") .. "!", ctx.toyName(info.fused), UI.rgb(if info.fused.s then Config.Variants[info.fused.s].color else Config.Rarities[info.fused.r].color :: any))
		elseif info.toy.r > Config.MaxRarity then
			return -- secret ou jouet de la semaine : déjà fêté quand il est sorti du bloc (Stands)
		elseif info.new then
			ctx.big(ctx.tr(if info.toy.flat then "new_pancake" else "new_toy"), ctx.toyName(info.toy), UI.rgb(Config.Rarities[info.toy.r].color:: any))
		elseif not info.slot and not (ctx.state and ctx.state.autoOn) then
			ctx.message(ctx.tr("msg_recycled", { ctx.money(info.recycled) }))
		end
	end)
	ctx.onEvent("rebirth", function(userId: number, name: string, count: number)
		if userId == ctx.player.UserId then
			ctx.sound("level")
			ctx.flash(Color3.fromHex("ffe14a"))
			ctx.fenetres.close()
			ctx.big(ctx.tr("rebirth_done"), ctx.tr("rebirth_done_note", { math.floor(Config.Rebirth.bonus * count * 100 + 0.5) }), Color3.fromHex("ffe14a"))
		else
			ctx.message(ctx.tr("msg_rebirth", { name, count }), "sel")
		end
	end)
	ctx.onEvent("secret", function(userId: number, name: string, family: number)
		if userId ~= ctx.player.UserId then
			ctx.sound("level", 0.8)
			ctx.flash(UI.rgb(Config.Rarities[Config.Secret.rarity].color :: any))
			ctx.big(ctx.tr("secret_title"), ctx.tr("secret_found", { name, Jouets.name(family, Config.Secret.rarity) }), UI.rgb(Config.Rarities[Config.Secret.rarity].color :: any))
		end
	end)
	ctx.onEvent("trialEnd", function()
		ctx.message(ctx.tr("trial_end"))
	end)
end

return Messages
