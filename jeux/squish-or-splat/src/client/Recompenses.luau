-- Récompense du jour (série de 7 jours) et gains de l'absence.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Format = require(ReplicatedStorage.Commun.Format)
local Config = require(ReplicatedStorage.Shared.Config)
local Quotidien = require(ReplicatedStorage.Shared.Quotidien)
local UI = require(script.Parent.Composants)
local Fenetres = require(script.Parent.Fenetres)

local Recompenses = {}

function Recompenses.start(ctx: any)
	local window = ctx.fenetres.create("Quotidien", ctx.tr("daily_title"), "gift", 640, 420, "orange")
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

	local button, dot
	local function draw(state)
		if not state or not state.daily then
			return
		end
		dot.Visible = state.dailyReady == true
		if not window.frame.Visible then
			return
		end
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
		ctx.message("+" .. ctx.money(amount) .. (if block then "  " .. Config.Blocks[block].icon .. " " .. ctx.tr("block_" .. block) else ""), "good")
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
