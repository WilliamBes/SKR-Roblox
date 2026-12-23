-- Récompense du jour (série de 7 jours) et gains de l'absence.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Format = require(ReplicatedStorage.Commun.Format)
local Config = require(ReplicatedStorage.Shared.Config)
local Jouets = require(ReplicatedStorage.Shared.Jouets)
local Quotidien = require(ReplicatedStorage.Shared.Quotidien)
local UI = require(script.Parent.Composants)
local Fenetres = require(script.Parent.Fenetres)
local Vitrine = require(script.Parent.Vitrine)

local Recompenses = {}

function Recompenses.start(ctx: any)
	local window = ctx.fenetres.create("Quotidien", ctx.tr("daily_title"), "gift", 640, 580, "orange")
	local cards = {}
	for i, reward in Config.Daily do
		local x, y = (i - 1) % 4, (i - 1) // 4
		local last = i == #Config.Daily
		local holder = UI.make("Frame", { Position = UDim2.fromOffset(20 + x * 152, 14 + y * 134), Size = UDim2.fromOffset(if last then 296 else 144, 122), BackgroundTransparency = 1, Parent = window.face })
		local face = UI.surface(holder, "card", 16)
		UI.text({ Position = UDim2.fromOffset(4, 6), Size = UDim2.new(1, -8, 0, 24), Max = 19, Text = ctx.tr("daily_day", { i }), Tone = "card", Parent = face })
		UI.icon(face, if reward.block then Config.Blocks[reward.block].icon elseif last then "gift" else "cash", UDim2.fromOffset(if last then 148 else 72, 58), 46)
		local amount = UI.text({ Position = UDim2.fromOffset(4, 88), Size = UDim2.new(1, -8, 0, 26), Max = 21, Tone = "card", Parent = face })
		cards[i] = { holder = holder, amount = amount }
	end
	local claim = Fenetres.action(window.face, UDim2.fromOffset(170, 288), UDim2.fromOffset(300, 56), "go", function()
		ctx.send("daily")
	end, 30)
	claim.button.Name = "Prendre"

	-- Cadeaux de temps joué
	UI.text({ Position = UDim2.fromOffset(20, 358), Size = UDim2.fromOffset(400, 24), Max = 20, TextColor3 = UI.Colors.ink, TextXAlignment = Enum.TextXAlignment.Left, Text = ctx.tr("gift_title"), Parent = window.face })
	local gifts = {}
	for i, gift in Config.Gifts do
		local button, face = UI.bubbleButton({ Name = "Cadeau" .. i, Position = UDim2.fromOffset(20 + (i - 1) * 81, 386), Size = UDim2.fromOffset(75, 112), Parent = window.face }, "card", 14, function()
			ctx.send("gift")
		end)
		UI.icon(face, if gift.block then Config.Blocks[gift.block].icon else "capsule", UDim2.new(0.5, 0, 0, 34), 46)
		UI.text({ Position = UDim2.fromOffset(4, 58), Size = UDim2.new(1, -8, 0, 20), Max = 17, TextColor3 = UI.Colors.ink, Text = if gift.tickets then "x" .. gift.tickets else ctx.tr("block_" .. gift.block), Parent = face })
		local left = UI.text({ Position = UDim2.fromOffset(4, 80), Size = UDim2.new(1, -8, 0, 24), Max = 18, TextColor3 = UI.Colors.ink, Parent = face })
		gifts[i] = { button = button, left = left, gift = gift }
	end
	-- Le jouet du jour à trouver soi-même
	local hunt = Fenetres.card(window.face, UDim2.fromOffset(432, 356), UDim2.fromOffset(188, 146))
	UI.text({ Position = UDim2.fromOffset(6, 4), Size = UDim2.new(1, -12, 0, 22), Max = 19, TextColor3 = UI.Colors.ink, Text = ctx.tr("hunt_title"), Parent = hunt })
	local huntView = UI.make("Frame", { Position = UDim2.fromOffset(52, 24), Size = UDim2.fromOffset(84, 76), BackgroundTransparency = 1, Parent = hunt })
	local huntName = UI.text({ Position = UDim2.fromOffset(6, 100), Size = UDim2.new(1, -12, 0, 20), Max = 17, TextColor3 = UI.Colors.ink, Parent = hunt })
	local huntNote = UI.note({ Position = UDim2.fromOffset(6, 121), Size = UDim2.new(1, -12, 0, 20), Max = 14, Parent = hunt })
	local huntKey = 0
	local function drawToday(state: any)
		local _, wait = Quotidien.nextGift(Config, state)
		for i, cell in gifts do
			local taken = i <= state.today.gifts
			local current = i == state.today.gifts + 1
			local ready = current and wait <= 0
			UI.recolor(cell.button, if ready then "sel" elseif taken then "go" else "card")
			cell.left.Text = if taken then "✓" elseif ready then ctx.tr("daily_claim") elseif current then Format.time(wait) else cell.gift.at .. " min"
		end
		local key = state.today.f * 10 + state.today.r
		if key ~= huntKey and state.today.f > 0 then
			huntKey = key
			huntView:ClearAllChildren()
			Vitrine.show(huntView, UDim2.new(), UDim2.fromScale(1, 1), state.today.f, state.today.r)
			huntName.Text = Jouets.name(state.today.f, state.today.r)
		end
		huntNote.Text = if state.today.found then "✓ " .. ctx.tr("shop_owned") else ctx.tr("hunt_note", { Config.Hunt.tickets })
		hunt.BackgroundColor3 = if state.today.found then UI.Tones.go[1]:Lerp(Color3.new(1, 1, 1), 0.5) else UI.rgb(Config.Rarities[Config.Hunt.rarity].color):Lerp(Color3.new(1, 1, 1), 0.65)
	end
	ctx.onEvent("gift", function(gift: any)
		ctx.sound("level")
		ctx.message(if gift.tickets then ctx.tr("msg_ticket", { gift.tickets }) else "+ " .. ctx.tr("block_" .. gift.block), "good")
	end)

	local button, dot
	local function draw(state)
		if not state or not state.daily then
			return
		end
		local gift, wait = Quotidien.nextGift(Config, state)
		dot.Visible = state.dailyReady == true or (gift ~= nil and wait <= 0)
		if not window.frame.Visible then
			return
		end
		drawToday(state)
		local slot = Quotidien.slot(Config, state, state.now)
		for i, card in cards do
			card.amount.Text = ctx.money(Quotidien.amount(Config, i, state.income))
			local taken = i < slot or (i == slot and not state.dailyReady)
			UI.recolor(card.holder, if taken then "go" elseif i == slot then "sel" else "card")
		end
		claim.set(ctx.tr(if state.dailyReady then "daily_claim" else "daily_tomorrow"), if state.dailyReady then "go" else "off")
	end
	button = ctx.addButton("Quotidien", "gift", "ui_daily", "orange", function()
		ctx.fenetres.toggle(window)
		draw(ctx.state)
	end)
	dot = UI.dot(button)
	ctx.onState(draw)
	ctx.onEvent("daily", function(_, amount: number, block: string?)
		ctx.sound("level")
		ctx.message("+" .. ctx.money(amount) .. (if block then "  + " .. ctx.tr("block_" .. block) else ""), "good")
	end)

	-- De retour : ce que l'étagère a rapporté
	local away = ctx.fenetres.create("Absence", ctx.tr("away_title"), "moon", 460, 320, "info")
	local note = UI.note({ Position = UDim2.fromOffset(20, 16), Size = UDim2.fromOffset(420, 46), Max = 19, TextWrapped = true, TextColor3 = UI.Colors.ink, Parent = away.face })
	local sum = UI.text({ Position = UDim2.fromOffset(20, 70), Size = UDim2.fromOffset(420, 72), Max = 60, TextColor3 = UI.Colors.cash, Parent = away.face })
	local ok = Fenetres.action(away.face, UDim2.fromOffset(110, 166), UDim2.fromOffset(240, 58), "go", function()
		ctx.fenetres.close()
	end, 32)
	ctx.onEvent("away", function(amount: number, seconds: number)
		note.Text = ctx.tr("away_note", { Format.duration(seconds) })
		sum.Text = "+" .. ctx.money(amount)
		ok.set("OK", "go")
		ctx.fenetres.open(away)
	end)
end

return Recompenses
