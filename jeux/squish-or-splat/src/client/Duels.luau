-- Duel de presses : à qui le proposer, le défi reçu, le tableau pendant le duel et le résultat. Règles : DuelService.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Carte = require(ReplicatedStorage.Shared.Carte)
local Config = require(ReplicatedStorage.Shared.Config)
local UI = require(script.Parent.Composants)
local Fenetres = require(script.Parent.Fenetres)
local Stands = require(script.Parent.Stands)

local Duels = {}

local ROW = 66

function Duels.start(ctx: any)
	------------------------------------------------------------------------------------------------
	-- À qui le proposer
	local list = ctx.fenetres.create("Duels", ctx.tr("duel_title"), "trophy", 520, 470, "orange")
	local note = UI.note({ Position = UDim2.fromOffset(20, 10), Size = UDim2.fromOffset(480, 60), Max = 17, TextWrapped = true, TextColor3 = UI.Colors.ink, Parent = list.face })
	local scroll = Fenetres.scroll(list.face, UDim2.fromOffset(18, 76), UDim2.fromOffset(488, 316))
	local function draw()
		note.Text = ctx.tr("duel_note", { Config.Duel.seconds })
		scroll:ClearAllChildren()
		local n = 0
		for _, other in Players:GetPlayers() do
			if other ~= ctx.player then
				local row = Fenetres.card(scroll, UDim2.fromOffset(4, 4 + n * ROW), UDim2.fromOffset(468, 58))
				UI.text({ Position = UDim2.fromOffset(16, 13), Size = UDim2.fromOffset(270, 32), Max = 24, TextColor3 = UI.Colors.ink, TextXAlignment = Enum.TextXAlignment.Left, Text = other.DisplayName, Parent = row })
				Fenetres.action(row, UDim2.fromOffset(306, 7), UDim2.fromOffset(150, 42), "orange", function()
					ctx.send("duelAsk", other.UserId)
				end, 22).set(ctx.tr("duel_ask"), "orange")
				n += 1
			end
		end
		if n == 0 then
			UI.text({ Position = UDim2.fromOffset(20, 90), Size = UDim2.fromOffset(440, 60), Max = 24, TextColor3 = UI.Colors.soft, TextWrapped = true, Text = ctx.tr("trade_nobody"), Parent = scroll })
		end
		scroll.CanvasSize = UDim2.fromOffset(0, n * ROW + 8)
	end
	ctx.addButton("DuelBouton", "trophy", "ui_duel", "orange", function()
		ctx.fenetres.toggle(list)
		draw()
	end)
	for _, signal in { Players.PlayerAdded, Players.PlayerRemoving } do
		signal:Connect(function()
			task.wait()
			if list.frame.Visible then
				draw()
			end
		end)
	end

	------------------------------------------------------------------------------------------------
	-- Défi reçu : une carte qui n'interrompt pas le jeu
	local ask = UI.make("Frame", { Name = "Defi", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 60), Size = UDim2.fromOffset(400, 112), BackgroundTransparency = 1, Visible = false, ZIndex = 36, Parent = ctx.gui })
	ctx.phone.top(ask)
	local askFace = UI.surface(ask, "orange", 20)
	local askText = UI.text({ Position = UDim2.fromOffset(14, 8), Size = UDim2.new(1, -28, 0, 38), Max = 24, Parent = askFace })
	local asker: number? = nil
	local function answer(value: boolean)
		ctx.send("duelAnswer", asker, value)
		ask.Visible = false
	end
	local yes = Fenetres.action(askFace, UDim2.fromOffset(14, 54), UDim2.fromOffset(180, 46), "go", function()
		answer(true)
	end, 26)
	local no = Fenetres.action(askFace, UDim2.fromOffset(206, 54), UDim2.fromOffset(180, 46), "red", function()
		answer(false)
	end, 26)
	yes.button.Name, no.button.Name = "Accepter", "Refuser"
	ctx.onEvent("duelAsk", function(id: number, name: string)
		asker = id
		askText.Text = ctx.tr("duel_asked", { name })
		yes.set(ctx.tr("ui_yes"), "go")
		no.set(ctx.tr("ui_no"), "red")
		ask.Visible = true
		ctx.sound("good")
		task.wait(Config.Duel.askTimeout)
		if asker == id then
			ask.Visible = false
		end
	end)

	------------------------------------------------------------------------------------------------
	-- Pendant le duel : le meilleur jouet de chacun, et le temps qui reste
	local board = UI.make("Frame", { Name = "Duel", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 4), Size = UDim2.fromOffset(560, 90), BackgroundTransparency = 1, Visible = false, ZIndex = 14, Parent = ctx.gui })
	ctx.phone.top(board)
	local face = UI.surface(board, "dark", 20)
	local function column(right: boolean)
		local x = if right then 1 else 0
		local side = if right then -1 else 1
		local icon = UI.icon(face, "question", UDim2.new(x, side * 40, 0, 42), 64)
		local align = if right then Enum.TextXAlignment.Right else Enum.TextXAlignment.Left
		local anchor = Vector2.new(x, 0)
		local name = UI.text({ AnchorPoint = anchor, Position = UDim2.new(x, side * 78, 0, 12), Size = UDim2.fromOffset(142, 26), Max = 21, TextXAlignment = align, Parent = face })
		local toy = UI.text({ AnchorPoint = anchor, Position = UDim2.new(x, side * 78, 0, 42), Size = UDim2.fromOffset(142, 26), Max = 19, TextXAlignment = align, Parent = face })
		return function(who: string, best: any)
			name.Text = who
			UI.setIcon(icon, if best then "toy:" .. best.f .. ":" .. best.r else "question")
			toy.Text = if not best then "..." elseif best.flat then ctx.tr("toy_pancake") else (if best.s then ctx.tr("var_" .. best.s) .. " " else "") .. ctx.tr("rarity_" .. Config.Rarities[best.r].key)
			UI.paint(toy, if best and not best.flat then Stands.rarityColor(best.r):Lerp(Color3.new(1, 1, 1), 0.35) else UI.Colors.soft)
		end
	end
	local mine, theirs = column(false), column(true)
	local clock = UI.text({ AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 8), Size = UDim2.fromOffset(84, 46), Max = 42, TextColor3 = UI.Colors.cash, Parent = face })
	local hint = UI.text({ AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 56), Size = UDim2.fromOffset(110, 20), Max = 15, TextWrapped = true, Parent = face })

	local match: any = nil
	ctx.onEvent("duel", function(info: any)
		if not match then
			ask.Visible = false
			ctx.fenetres.close()
			ctx.sound("level", 0.9)
			-- Le duel se joue devant sa presse
			local slot = ctx.player:GetAttribute("Stand")
			local root = ctx.player.Character and ctx.player.Character.PrimaryPart
			if slot and root and (root.Position - Carte.stand(slot).Position).Magnitude > Config.Press.reach - 5 then
				ctx.send("home")
			end
		elseif info.mine and not (match.mine and match.mine.r == info.mine.r) then
			ctx.sound("good")
		end
		match = info
		mine(ctx.tr("duel_you"), info.mine)
		theirs(info.with, info.theirs)
		board.Visible = true
	end)
	ctx.onEvent("duelEnd", function(info: any)
		match = nil
		board.Visible = false
		local won = info.result == "win"
		ctx.sound(if info.result == "lose" then "good" else "level")
		if won then
			ctx.flash(Color3.fromHex("ffe14a"))
		end
		ctx.big(ctx.tr("duel_" .. info.result), "+" .. ctx.money(info.prize), Color3.fromHex(if won then "ffe14a" elseif info.result == "draw" then "7cf6ff" else "ffb0d8"))
	end)
	task.spawn(function()
		local last = -1
		while true do
			task.wait(0.1)
			if match then
				local now = workspace:GetServerTimeNow()
				local waiting = now < match.starts
				local left = math.max(0, math.ceil((if waiting then match.starts else match.ends) - now))
				clock.Text = tostring(left)
				UI.paint(clock, if left <= 5 then Color3.fromHex("ff8a94") else UI.Colors.cash)
				hint.Text = ctx.tr(if waiting then "duel_ready" else "duel_hint")
				if left ~= last and left <= 5 then
					ctx.sound("select", if waiting then 1.2 else 1.6)
				end
				last = left
			end
		end
	end)
end

return Duels
