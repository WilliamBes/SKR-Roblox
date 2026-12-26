-- Le menu Progression : le chemin des chapitres, du premier blé au dirigeable, et les missions de celui qu'on regarde. Un bouton du
-- bandeau montre à la place les défis : les missions permanentes à paliers. Règles : shared/Chapitres et shared/Missions.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Chapitres = require(ReplicatedStorage.Shared.Chapitres)
local Config = require(ReplicatedStorage.Shared.Config)
local Format = require(ReplicatedStorage.Commun.Format)
local Marche = require(ReplicatedStorage.Shared.Marche)
local Missions = require(ReplicatedStorage.Shared.Missions)
local Fenetres = require(script.Parent.Fenetres)
local LigneMission = require(script.Parent.LigneMission)
local UI = require(script.Parent.Composants)

local FenetreProgression = {}

local WIDTH, HEIGHT = 840, 524
local CHAPTERS = Config.Chapters
-- Le chemin : milieu du premier et du dernier chapitre, hauteurs où ils alternent, taille d'un rond
local FIRST, LAST = 54, WIDTH - 54
-- (nom au-dessus des ronds du haut, en dessous de ceux du bas : aucun voisin ne le cache)
local ROWS = { 63, 86 }
local NODE = 52
local NOW = 1.24 -- le chapitre en cours est plus grand
local BANK = 154 -- hauteur du paysage
local CURVE = 8 -- morceaux d'un virage
local DIRT, DIRT_EDGE = Color3.fromHex("e2bd88"), Color3.fromHex("9a6b3c")
local GOLD = UI.Tones.sel[2]
local SKY = ColorSequence.new({
	ColorSequenceKeypoint.new(0, Color3.fromHex("cdeffc")),
	ColorSequenceKeypoint.new(0.55, Color3.fromHex("e4f7d2")),
	ColorSequenceKeypoint.new(1, Color3.fromHex("bfe59b")),
})
-- Les missions d'un chapitre
local LIST = Vector2.new(20, 200)
local LIST_WIDTH = 562
local SMALL, TALL, GAP = 50, 72, 6
local GOALS = 4
local DONE, DONE_EDGE, DONE_INK = Color3.fromHex("eef8ea"), Color3.fromHex("cfe8c6"), Color3.fromHex("5c7a58")
local FOLLOWED = Color3.fromHex("fff5cf")

-- Place du chapitre i sur le chemin
local function spot(i: number): Vector2
	return Vector2.new(FIRST + (LAST - FIRST) * (i - 1) / (#CHAPTERS - 1), ROWS[(i - 1) % 2 + 1])
end

-- Un bout du chemin : le bord d'abord, la terre par-dessus. Renvoie la terre, à dorer
local function stretch(parent: GuiObject, from: Vector2, to: Vector2): Frame
	local line = to - from
	local function strip(width: number, color: Color3, layer: number): Frame
		return UI.make("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromOffset((from.X + to.X) / 2, (from.Y + to.Y) / 2),
			Size = UDim2.fromOffset(line.Magnitude + width * 0.6, width),
			Rotation = math.deg(math.atan2(line.Y, line.X)),
			BackgroundColor3 = color,
			BorderSizePixel = 0,
			ZIndex = layer,
			Parent = parent,
		}, { UI.make("UICorner", { CornerRadius = UDim.new(0.5, 0) }) })
	end
	strip(20, DIRT_EDGE, 2)
	return strip(14, DIRT, 3)
end

-- Rond posé dans un coin : coche ou cadenas
local function stamp(parent: GuiObject, kind: string, color: Color3, position: UDim2, size: number, edge: number): Frame
	local frame = UI.make("Frame", { Name = "Marque", AnchorPoint = Vector2.new(0.5, 0.5), Position = position, Size = UDim2.fromOffset(size, size), BackgroundColor3 = color, ZIndex = 6, Parent = parent }, { UI.make("UICorner", { CornerRadius = UDim.new(0.5, 0) }) })
	if edge > 0 then
		UI.stroke(Color3.new(1, 1, 1), edge).Parent = frame
	end
	UI.glyph(frame, kind, UDim2.fromScale(0.5, 0.5), size * 0.6, Color3.new(1, 1, 1))
	return frame
end

----------------------------------------------------------------------------------------------------
-- Le chemin

type Path = { write: (state: any, seen: number) -> () }

local function path(page: GuiObject, ctx: any, choose: (number) -> ()): Path
	local bank = UI.make("Frame", { Name = "Chemin", Size = UDim2.new(1, 0, 0, BANK), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, ZIndex = 2, Parent = page }, { UI.make("UIGradient", { Rotation = 90, Color = SKY }) })
	UI.make("Frame", { Position = UDim2.fromScale(0, 1), Size = UDim2.new(1, 0, 0, 2), BackgroundColor3 = UI.Colors.line, BorderSizePixel = 0, Parent = bank })

	local ways: { { Frame } } = {} -- ways[i] : du chapitre i au suivant
	for i = 1, #CHAPTERS - 1 do
		local from, to = spot(i), spot(i + 1)
		ways[i] = {}
		local before = from
		for k = 1, CURVE do
			local t = k / CURVE
			local after = Vector2.new(from.X + (to.X - from.X) * t, from.Y + (to.Y - from.Y) * (1 - math.cos(math.pi * t)) / 2)
			table.insert(ways[i], stretch(bank, before, after))
			before = after
		end
	end

	local nodes = {}
	for i, chapter in CHAPTERS do
		local place = spot(i)
		local button, face = UI.bubbleButton({ Name = "Chapitre" .. i, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(place.X, place.Y), Size = UDim2.fromOffset(NODE, NODE), ZIndex = 5, Parent = bank }, "off", NODE / 2, function()
			choose(i)
		end)
		nodes[i] = {
			button = button,
			scale = UI.make("UIScale", { Parent = button }),
			icon = UI.emoji(face, chapter.icon, UDim2.fromScale(0.5, 0.5), 34),
			done = stamp(button, "check", UI.Tones.go[2], UDim2.new(1, -5, 1, -4), 22, 2),
			locked = stamp(button, "lock", UI.Tones.future[2], UDim2.new(1, -5, 1, -4), 22, 2),
			ring = UI.make("Frame", { Name = "Choisi", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, 2), Size = UDim2.new(1, 8, 1, 8), BackgroundTransparency = 1, ZIndex = 1, Parent = button }, { UI.make("UICorner", { CornerRadius = UDim.new(0.5, 0) }), UI.stroke(Color3.new(1, 1, 1), 4) }),
			label = UI.text({ AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromOffset(place.X, if place.Y == ROWS[1] then 5 else place.Y + NODE / 2 + 19), Size = UDim2.fromOffset(134, 18), Max = 15, TextColor3 = UI.Colors.ink, Text = "", ZIndex = 5, Parent = bank }),
		}
	end

	return {
		write = function(state, seen)
			local current = state.chapters + 1
			for i, parts in ways do
				for _, part in parts do
					part.BackgroundColor3 = if i < current then GOLD else DIRT
				end
			end
			for i, node in nodes do
				UI.recolor(node.button, if i < current then "go" elseif i == current then "sel" else "off")
				-- Un chapitre à venir ne montre que sa silhouette
				UI.setEmoji(node.icon, CHAPTERS[i].icon, if i > current then UI.Tones.off[3] else nil)
				node.done.Visible, node.locked.Visible = i < current, i > current
				node.scale.Scale = if i == current then NOW else 1
				node.ring.Visible = i == seen
				node.label.Text = ctx.tr("chapter_" .. CHAPTERS[i].key)
			end
		end,
	}
end

----------------------------------------------------------------------------------------------------
-- Une mission du chapitre regardé

type Row = { card: Frame, write: (state: any, goal: any, y: number, followed: boolean, open: boolean) -> number }

local function row(page: GuiObject, ctx: any, name: string): Row
	local card = Fenetres.card(page, UDim2.fromOffset(LIST.X, LIST.Y), UDim2.fromOffset(LIST_WIDTH, SMALL))
	local edge = card:FindFirstChildOfClass("UIStroke") :: UIStroke
	local icon = UI.emoji(card, "🌾", UDim2.new(0, 33, 0.5, 0), 38)
	local title = UI.text({ Size = UDim2.fromOffset(300, 24), Max = 18, TextColor3 = UI.Colors.ink, TextXAlignment = Enum.TextXAlignment.Left, Text = "", Parent = card })
	local check = stamp(card, "check", UI.Tones.go[2], UDim2.new(1, -28, 0.5, 0), 30, 0)
	local bar = UI.bar(card, UDim2.fromOffset(0, 0), UDim2.fromOffset(100, 14), "go")
	local count = UI.text({ Size = UDim2.fromOffset(86, 20), Max = 16, TextColor3 = UI.Colors.ink, Text = "", Parent = card })
	local level = UI.pill({ Size = UDim2.fromOffset(176, 24), Max = 15, ZIndex = 3, Parent = card }, "", "card")
	local price = UI.pill({ Size = UDim2.fromOffset(118, 24), Max = 15, ZIndex = 3, Parent = card }, "", "dark")
	local wanted: any = nil
	local go = Fenetres.action(card, UDim2.new(1, -140, 0.5, -29), UDim2.fromOffset(130, 56), "go", function()
		if wanted then
			ctx.goTo(wanted)
		end
	end, 18)
	go.button.Name = "YAller_" .. name

	return {
		card = card,
		-- open : le chapitre en cours ou déjà fait ; un chapitre à venir montre seulement ses missions
		write = function(state, goal, y, followed, open)
			local now = Chapitres.goal(Config, state, goal)
			local done = now.done
			followed = followed and not done
			local tall = if followed then TALL else SMALL
			card.Position, card.Size = UDim2.fromOffset(LIST.X, y), UDim2.fromOffset(LIST_WIDTH, tall)
			card.BackgroundColor3 = if done then DONE elseif followed then FOLLOWED else Color3.new(1, 1, 1)
			edge.Color, edge.Thickness = if done then DONE_EDGE elseif followed then UI.Tones.sel[2] else UI.Colors.line, if followed then 3 else 2
			UI.setEmoji(icon, Chapitres.icon(Config, goal))
			title.Text = ctx.tr(Chapitres.text(goal))
			UI.paint(title, if done then DONE_INK else UI.Colors.ink)
			check.Visible = done

			-- L'avancée : à droite, ou sous le texte de la mission suivie
			local counted = not done and open and now.target > 1
			local buys = goal.counter == nil
			go.button.Visible = followed and buys
			go.set(ctx.tr("prog_go"), "go")
			wanted = goal
			bar.frame.Visible, count.Visible = counted and not (followed and buys), counted
			bar.set(now.value / now.target)
			count.Text = Format.number(now.value) .. " / " .. Format.number(now.target)
			title.Size = UDim2.fromOffset(if done then 440 elseif followed and buys then 300 elseif counted then 262 else 340, 24)
			title.Position = UDim2.fromOffset(62, if followed and buys then 9 else tall / 2 - 12)
			if followed and buys then
				count.Position = UDim2.new(1, -230, 0, 12)
			else
				bar.frame.Position, count.Position = UDim2.new(1, -206, 0.5, -7), UDim2.new(1, -98, 0.5, -10)
			end

			-- Ce qu'il manque pour l'achat, seulement sur la mission suivie
			level.frame.Visible = followed and now.need ~= nil
			price.frame.Visible = followed and buys and now.price ~= nil
			if now.need then
				level.frame.Position = UDim2.fromOffset(62, 39)
				level.set("⭐ " .. ctx.tr("name_" .. now.need[1]) .. "  " .. now.need[2] .. " / " .. now.need[3], "card")
			end
			if now.price then
				price.frame.Position = UDim2.fromOffset(if now.need then 246 else 62, 39)
				FenetreProgression.price(price, state, now.price)
			end
			return y + tall + GAP
		end,
	}
end

-- Le prix d'une mission : vert dès qu'on peut le payer, sinon l'argent déjà réuni
function FenetreProgression.price(pill: UI.Pill, state: any, price: number)
	if state.money + 1e-9 >= price then
		pill.set(Marche.money(price), "go")
	else
		pill.set(Marche.money(state.money) .. " / " .. Marche.money(price), "dark", UI.Colors.cash)
	end
end

----------------------------------------------------------------------------------------------------

local function draw(window: Fenetres.Window, ctx: any): (any) -> ()
	local face = window.face
	local journey = UI.make("Frame", { Name = "Chapitres", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 2, Parent = face })
	local challenges = UI.make("Frame", { Name = "Defis", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Visible = false, ZIndex = 2, Parent = face })
	local seen = 1
	local write: (any) -> ()

	local road = path(journey, ctx, function(i)
		seen = i
		write(ctx.state)
	end)
	local title = UI.text({ Position = UDim2.fromOffset(LIST.X + 2, 166), Size = UDim2.fromOffset(330, 27), Max = 22, TextColor3 = UI.Colors.ink, TextXAlignment = Enum.TextXAlignment.Left, Text = "", Parent = journey })
	local hint = UI.note({ Position = UDim2.fromOffset(LIST.X + 340, 169), Size = UDim2.fromOffset(380, 22), Max = 15, TextXAlignment = Enum.TextXAlignment.Right, Text = "", Parent = journey })
	local total = UI.text({ Position = UDim2.new(1, -92, 0, 168), Size = UDim2.fromOffset(70, 23), Max = 18, TextColor3 = UI.Colors.ink, TextXAlignment = Enum.TextXAlignment.Right, Text = "", Parent = journey })
	local rows: { Row } = {}
	for i = 1, GOALS do
		rows[i] = row(journey, ctx, "Mission" .. i)
	end

	-- Le cadeau du chapitre
	local prize = Fenetres.card(journey, UDim2.fromOffset(598, LIST.Y), UDim2.fromOffset(220, 240))
	UI.text({ Position = UDim2.fromOffset(8, 9), Size = UDim2.new(1, -16, 0, 22), Max = 16, TextColor3 = UI.Colors.ink, Text = ctx.tr("prog_end"), Parent = prize })
	local gift = UI.emoji(prize, "🎁", UDim2.new(0.5, 0, 0, 68), 62)
	local fill = LigneMission.pills(prize, 150, function(i)
		return UDim2.new(0.5, -75, 0, 106 + (i - 1) * 27)
	end)
	local claim = Fenetres.action(prize, UDim2.new(0, 14, 1, -53), UDim2.new(1, -28, 0, 40), "off", function()
		if Chapitres.complete(Config, ctx.state) then
			ctx.celebrate()
		end
	end, 17)
	claim.button.Name = "PrendreChapitre"

	-- Les défis : une ligne par mission permanente
	local tracks = {}
	for i, kind in Config.Missions.order do
		tracks[kind] = LigneMission.row(ctx, challenges, 18 + (i - 1) * LigneMission.HEIGHT, kind, function()
			ctx.send("mission", kind)
		end)
	end
	local swap: Fenetres.Action
	swap = Fenetres.action(face.Parent :: any, UDim2.new(1, -236, 0, 5), UDim2.fromOffset(156, 50), "sel", function()
		challenges.Visible = not challenges.Visible
		journey.Visible = not challenges.Visible
		write(ctx.state)
	end, 18)
	swap.button.Name = "Defis"
	local waiting = UI.dot(swap.button)

	function write(state)
		swap.set(ctx.tr(if challenges.Visible then "prog_chapters" else "prog_challenges"), "sel")
		waiting.Visible = if challenges.Visible then Chapitres.complete(Config, state) else Missions.permanentWaiting(Config, state)
		for kind, line in tracks do
			-- Tous ses paliers finis, elle reste, cochée
			line(state, kind, Missions.current(Config, state, kind) or Missions.last(Config, kind))
		end

		local chapter = CHAPTERS[seen]
		local current = state.chapters + 1
		local done, count = Chapitres.count(Config, state, chapter)
		road.write(state, seen)
		title.Text = ctx.tr("prog_chapter", { seen }) .. " · " .. ctx.tr("chapter_" .. chapter.key)
		hint.Text = ctx.tr(if seen > current then "prog_locked" elseif state.chapters >= #CHAPTERS then "prog_all" else "chapter_" .. chapter.key .. "_text")
		total.Text = done .. " / " .. count
		local followed = if seen == current then Chapitres.followed(Config, state) else nil
		local y = LIST.Y
		for i, line in rows do
			local goal = chapter.goals[i]
			line.card.Visible = goal ~= nil
			if goal then
				y = line.write(state, goal, y, goal == followed, seen <= current)
			end
		end

		fill(state, chapter.reward)
		UI.setEmoji(gift, if seen < current then "✅" else "🎁")
		if seen < current then
			claim.set(ctx.tr("rewards_done"), "card")
		elseif seen == current and done == count then
			claim.set(ctx.tr("rewards_claim"), "go")
		else
			claim.set(ctx.tr("prog_left", { count - done }), "off")
		end
	end

	-- À chaque ouverture : le chapitre en cours
	local function rewind()
		if window.frame.Visible and ctx.state then
			seen = math.min(ctx.state.chapters + 1, #CHAPTERS)
			challenges.Visible, journey.Visible = false, true
			write(ctx.state)
		end
	end
	window.frame:GetPropertyChangedSignal("Visible"):Connect(rewind)
	-- Le chapitre suivant se montre dès que celui-ci est encaissé
	local before = ctx.state.chapters
	seen = math.min(before + 1, #CHAPTERS)
	return function(state)
		if state.chapters ~= before then
			before = state.chapters
			seen = math.min(before + 1, #CHAPTERS)
		end
		write(state)
	end
end

function FenetreProgression.start(ctx: any)
	local fenetres = ctx.fenetres
	local window = fenetres.lazy("Progression", "prog_title", "🗺️", WIDTH, HEIGHT, "mint", draw)
	function ctx.openProgress()
		fenetres.open(window)
	end
	local button = ctx.addButton("Progression", "🗺️", "prog_title", "mint", function()
		fenetres.toggle(window)
	end)
	local dot = UI.dot(button)
	ctx.onState(function(state)
		local on = Chapitres.complete(Config, state) or Missions.permanentWaiting(Config, state)
		dot.Visible = on
		ctx.remind("Progression", on)
	end)
end

return FenetreProgression
