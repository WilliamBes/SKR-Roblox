-- La fenêtre des titres, dans le menu : celui des boosts de serveur offerts et ses sept styles, puis les titres gratuits, un
-- exploit chacun. Le joueur choisit celui que les autres voient au-dessus de sa tête, ou aucun ; le serveur vérifie.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config)
local Format = require(ReplicatedStorage.Commun.Format)
local Titres = require(ReplicatedStorage.Shared.Titres)
local DessinTitre = require(script.Parent.DessinTitre)
local Fenetres = require(script.Parent.Fenetres)
local UI = require(script.Parent.Composants)

local FenetreTitres = {}

local WIDTH, HEIGHT = 860, 430
local INNER = WIDTH - 44
local TOP = 56 -- sous la phrase d'explication
local GIVER = 152 -- hauteur de la carte des boosts offerts
local ROW = 66
local STEP = 1 / 20 -- secondes entre deux changements de couleur
local NIGHT = Color3.fromRGB(62, 40, 74) -- fond sombre, où les lueurs se voient

-- Ce qu'il faut faire pour un titre gratuit
local function goal(ctx: any, title: any): string
	if title.counter then
		return ctx.tr("mission_" .. title.counter, { Format.number(title.target) })
	end
	return ctx.tr("title_" .. title.key .. "_text", if title.streak then { title.streak } else nil)
end

function FenetreTitres.start(ctx: any)
	local fenetres = ctx.fenetres
	local window = fenetres.create("Titres", ctx.tr("titles_title"), "🏅", WIDTH, HEIGHT, "sel")
	local face = window.face
	local giver = Titres.find(Config, Config.GiverTitle)
	local moving: { DessinTitre.Title } = {} -- ceux dont les couleurs bougent

	UI.note({ Position = UDim2.fromOffset(26, 14), Size = UDim2.new(1, -250, 0, 28), Max = 17, TextColor3 = UI.Colors.ink, TextXAlignment = Enum.TextXAlignment.Left, Text = ctx.tr("titles_hint"), Parent = face })
	local none = Fenetres.action(face, UDim2.new(1, -196, 0, 10), UDim2.fromOffset(174, 36), "card", function()
		ctx.send("title", "")
	end, 17)
	none.button.Name = "AucunTitre"

	-- Bouton d'un titre gagné : le montrer
	local function choose(card: Frame, key: string, position: UDim2): Fenetres.Action
		local action = Fenetres.action(card, position, UDim2.fromOffset(116, 42), "go", function()
			ctx.send("title", key)
		end, 17)
		action.button.Name = "Montrer_" .. key
		return action
	end
	local function mark(action: Fenetres.Action, shown: boolean)
		action.set(ctx.tr(if shown then "title_shown" else "title_show"), if shown then "sel" else "go")
	end

	----------------------------------------------------------------------------------------------------
	-- Les boosts offerts : le titre tel que les autres le voient, le chemin jusqu'au style suivant, et les sept styles

	local top = Fenetres.card(face, UDim2.fromOffset(22, TOP), UDim2.fromOffset(INNER, GIVER))
	UI.make("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.fromRGB(255, 232, 242), Color3.new(1, 1, 1)), Parent = top })
	local preview = DessinTitre.new(top, UDim2.fromOffset(196, 38), 28)
	table.insert(moving, preview)
	local next = UI.note({ Position = UDim2.fromOffset(394, 13), Size = UDim2.fromOffset(276, 24), Max = 16, TextColor3 = UI.Colors.ink, TextXAlignment = Enum.TextXAlignment.Left, Parent = top })
	local bar = UI.bar(top, UDim2.fromOffset(396, 43), UDim2.fromOffset(266, 14), "pink")
	local showGiver = choose(top, giver.key, UDim2.new(1, -130, 0, 14))
	local offer = Fenetres.action(top, UDim2.new(1, -130, 0, 14), UDim2.fromOffset(116, 42), "purple", function()
		ctx.openShop("server")
	end, 17)
	offer.button.Name = "OffrirBoost"

	local tiles: { { stroke: UIStroke, veil: Frame } } = {}
	local each = (INNER - 24 + 8) / #giver.tiers
	for i, from in giver.tiers do
		local tile = UI.make("Frame", { Name = "Style" .. i, Position = UDim2.fromOffset(12 + (i - 1) * each, 78), Size = UDim2.fromOffset(each - 8, 62), BackgroundColor3 = NIGHT, ZIndex = 3, Parent = top }, { UI.corner(14) })
		local stroke = UI.stroke(UI.Tones.sel[2], 3)
		stroke.Parent = tile
		local drawn = DessinTitre.new(tile, UDim2.fromScale(0.5, 0.52), 22)
		drawn.set("×" .. from, giver.styles[i], giver.icon)
		table.insert(moving, drawn)
		-- Pas encore gagné : assombri, sous un cadenas
		local veil = UI.make("Frame", { Name = "Voile", Size = UDim2.fromScale(1, 1), BackgroundColor3 = NIGHT, BackgroundTransparency = 0.45, ZIndex = 8, Parent = tile }, { UI.corner(14) })
		UI.glyph(veil, "lock", UDim2.new(1, -14, 0, 14), 16, Color3.new(1, 1, 1))
		tiles[i] = { stroke = stroke, veil = veil }
	end

	----------------------------------------------------------------------------------------------------
	-- Les titres gratuits, sur deux colonnes

	local list = Fenetres.scroll(face, UDim2.new(), UDim2.new())
	local cards = {}
	local wide = (WIDTH - 28 - 16) / 2
	for _, title in Config.Titles do
		if title == giver then
			continue
		end
		local i = #cards
		local card = Fenetres.card(list, UDim2.fromOffset(8 + i % 2 * wide, 3 + i // 2 * ROW), UDim2.fromOffset(wide - 8, ROW - 8))
		local drawn = DessinTitre.new(card, UDim2.fromOffset(13, 20), 20)
		drawn.frame.AnchorPoint = Vector2.new(0, 0.5)
		local text = UI.note({ Position = UDim2.fromOffset(15, 34), Size = UDim2.fromOffset(wide - 172, 19), Max = 14, TextColor3 = UI.Colors.soft, TextXAlignment = Enum.TextXAlignment.Left, Parent = card })
		local progress = UI.bar(card, UDim2.new(1, -140, 0, 14), UDim2.fromOffset(124, 13), "go")
		local count = UI.text({ Position = UDim2.new(1, -140, 0, 32), Size = UDim2.fromOffset(124, 18), Max = 14, TextColor3 = UI.Colors.ink, Parent = card })
		local lock = UI.glyph(card, "lock", UDim2.new(1, -78, 0.5, 0), 28, UI.Tones.off[3])
		table.insert(cards, { title = title, drawn = drawn, text = text, progress = progress, count = count, lock = lock, show = choose(card, title.key, UDim2.new(1, -130, 0.5, -23)) })
	end
	list.CanvasSize = UDim2.fromOffset(0, math.ceil(#cards / 2) * ROW + 4)

	----------------------------------------------------------------------------------------------------

	local written = "" -- dernier titre dessiné en haut
	local function write(state: any)
		none.set(ctx.tr("title_none"), if state.title == "" then "sel" else "card")
		-- Le premier titre reste caché tant qu'aucun boost de serveur n'est en vente
		local given = state.given
		top.Visible = given > 0 or ctx.sells("server")
		list.Position = UDim2.fromOffset(14, TOP + (if top.Visible then GIVER + 6 else 0))
		list.Size = UDim2.new(1, -28, 1, -list.Position.Y.Offset - 10)
		local rank, after = Titres.tier(giver, given)
		local text = DessinTitre.text(ctx, giver, given)
		if text .. rank ~= written then
			written = text .. rank
			DessinTitre.show(ctx, preview, giver, given)
		end
		if rank == 0 then
			next.Text = ctx.tr("title_benefactor_text")
		else
			next.Text = if after then ctx.tr("title_next", { after - given }) else ""
		end
		local from = if rank > 0 then giver.tiers[rank] else 0
		bar.frame.Visible = after ~= nil
		bar.set(if after then (given - from) / (after - from) else 1)
		offer.button.Visible = rank == 0
		offer.set(ctx.tr("shop_server"), "purple")
		showGiver.button.Visible = rank > 0
		mark(showGiver, state.title == giver.key)
		for i, tile in tiles do
			tile.stroke.Enabled = i == rank
			tile.veil.Visible = i > rank
		end

		for _, card in cards do
			local value, target = Titres.progress(state, card.title)
			local earned = value >= target
			card.text.Text = goal(ctx, card.title)
			card.show.button.Visible = earned
			-- « 0 / 1 » ne dit rien : un cadenas suffit
			card.lock.Visible = not earned and target == 1
			card.progress.frame.Visible = not earned and target > 1
			card.count.Visible = card.progress.frame.Visible
			card.progress.set(value / target)
			card.count.Text = Format.number(math.floor(value)) .. " / " .. Format.number(target)
			mark(card.show, state.title == card.title.key)
		end
	end

	local function name()
		for _, card in cards do
			DessinTitre.show(ctx, card.drawn, card.title, 0)
		end
	end
	name()
	ctx.onLanguage(name)

	----------------------------------------------------------------------------------------------------

	local button = ctx.addButton("Titres", "🏅", "titles_title", "sel", function()
		fenetres.toggle(window)
	end)
	local dot = UI.dot(button)
	local function remind(on: boolean)
		dot.Visible = on
		ctx.remind("Titres", on)
	end
	window.frame:GetPropertyChangedSignal("Visible"):Connect(function()
		if window.frame.Visible then
			remind(false)
			if ctx.state then
				write(ctx.state)
			end
		end
	end)

	-- Un titre vient d'être gagné : un petit message, et le menu le rappelle
	local before: { [string]: number }? = nil
	ctx.onState(function(state)
		local now = { [giver.key] = (Titres.tier(giver, state.given)) }
		for _, card in cards do
			now[card.title.key] = if Titres.earned(state, card.title) then 1 else 0
		end
		if before then
			for _, title in Config.Titles do
				if now[title.key] > before[title.key] then
					ctx.message(ctx.tr("msg_title", { DessinTitre.text(ctx, title, state.given) }), "goal", title.icon)
					remind(not window.frame.Visible)
				end
			end
		end
		before = now
		if window.frame.Visible then
			write(state)
		end
	end)

	local since = 0
	RunService.Heartbeat:Connect(function(dt)
		since += dt
		if since >= STEP and window.frame.Visible then
			since = 0
			for _, drawn in moving do
				drawn.step(os.clock())
			end
		end
	end)
end

return FenetreTitres
