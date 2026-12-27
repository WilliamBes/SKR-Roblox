-- La boutique de l'étal de graines, sur le côté pour laisser voir le jeu : combien de graines acheter (boutons,
-- nombres tout prêts ou curseur, de 1 à la place qui reste), de quelle culture, et les chances de chaque rareté. Puis l'ouverture :
-- chaque graine se retourne et montre sa rareté ; un gros achat montre le total par rareté. De là, on peut
-- racheter le même nombre d'un appui.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Boutique = require(ReplicatedStorage.Shared.Boutique)
local Config = require(ReplicatedStorage.Shared.Config)
local Marche = require(ReplicatedStorage.Shared.Marche)
local Semences = require(ReplicatedStorage.Shared.Semences)
local Travail = require(ReplicatedStorage.Shared.Travail)
local Fenetres = require(script.Parent.Fenetres)
local UI = require(script.Parent.Composants)

local BoutiqueGraines = {}

local usual = Config.SeedPurchase.amounts[1] -- quantité proposée à l'ouverture : la dernière achetée
local crop = Semences.FIRST -- la culture dont on achète les graines : la dernière choisie

local WIDTH, HEIGHT = 376, 552
local TABS = 52 -- place des cultures, en haut
local INNER = WIDTH - 44
local GRID = Vector2.new(616, 236) -- place des graines dans la fenêtre d'ouverture
local LEAVE = Config.PromptReach / 2 -- studs : plus loin de l'étal, la boutique se ferme

-- Le dessin de ses graines : une pousse pour le blé, l'article pour les autres cultures
local function bagIcon(): string
	return if crop == Semences.FIRST then "🌱" else Config.Items[crop].icon
end

-- Un bouton qui achète count graines : son prix, ou ce qui l'empêche
local function setBuy(ctx: any, action: Fenetres.Action, count: number, words: string)
	local block = Boutique.bagBlock(Config, ctx.state, count, crop)
	local price = Marche.money(Boutique.bagPrice(Config, count, crop))
	if block == "room" then
		action.set(ctx.tr("flows_full"), "off", UI.Colors.poor)
	elseif block then
		action.set(words .. " · " .. price, "off", UI.Colors.poor)
	else
		action.set(words .. " · " .. UI.cash(price), "go")
	end
end

-- Dessine la boutique. Renvoie de quoi choisir un nombre de graines, et de quoi s'accorder à l'état du joueur
local function drawShop(shop: Fenetres.Window, ctx: any): ((number) -> (), (any) -> ())
	-- Une culture par onglet : celles que le champ n'a pas encore ouvertes montrent le niveau demandé
	local tabs: { [string]: { button: TextButton, label: TextLabel } } = {}
	local update: (any) -> ()
	local span = (INNER + 8) / #Config.CropOrder
	for i, kind in Config.CropOrder do
		local button, face = UI.bubbleButton({ Name = "Culture_" .. kind, Position = UDim2.fromOffset(22 + (i - 1) * span, 12), Size = UDim2.fromOffset(span - 8, 44), ZIndex = 3, Parent = shop.face }, "card", 14, function()
			if ctx.state and Semences.open(Config, ctx.state, kind) then
				crop = kind
				update(ctx.state)
			end
		end)
		UI.emoji(face, Config.Items[kind].icon, UDim2.new(0, 26, 0.5, 0), 32)
		tabs[kind] = { button = button, label = UI.text({ Position = UDim2.new(0, 46, 0.2, 0), Size = UDim2.new(1, -54, 0.6, 0), Max = 18, Text = "", Tone = "card", Parent = face }) }
	end
	local area = UI.make("Frame", { Position = UDim2.fromOffset(22, 14 + TABS), Size = UDim2.new(1, -44, 1, -20 - TABS), BackgroundTransparency = 1, Parent = shop.face })

	----------------------------------------------------------------------------------------------------
	-- La réserve et le nombre de graines

	UI.note({ Size = UDim2.fromOffset(170, 22), Max = 16, TextXAlignment = Enum.TextXAlignment.Left, Text = ctx.tr("shop_reserve"), Parent = area })
	local stock = UI.text({ Position = UDim2.new(1, -150, 0, 0), Size = UDim2.fromOffset(150, 22), Max = 18, TextXAlignment = Enum.TextXAlignment.Right, TextColor3 = UI.Colors.ink, Parent = area })
	local reserve = UI.bar(area, UDim2.fromOffset(1, 28), UDim2.new(1, -2, 0, 14), "go")

	local amount = UI.text({ Name = "Nombre", Position = UDim2.fromOffset(90, 54), Size = UDim2.new(1, -180, 0, 40), Max = 38, Text = "1", TextColor3 = UI.Colors.ink, Parent = area })
	UI.note({ Position = UDim2.fromOffset(90, 92), Size = UDim2.new(1, -180, 0, 18), Max = 15, Text = ctx.tr("tool_seed"), Parent = area })

	local wanted = 1 -- graines à acheter
	local most = 1 -- le plus qu'on peut acheter, selon la place et l'argent
	local slider: any
	local buy: Fenetres.Action
	local quick: { { count: number, action: Fenetres.Action } } = {}

	local function show()
		wanted = math.clamp(wanted, 1, math.max(1, most))
		amount.Text = tostring(wanted)
		for _, entry in quick do
			local count = if entry.count > 0 then entry.count else most
			entry.action.set(if entry.count > 0 then tostring(entry.count) else ctx.tr("shop_max"), if count == wanted then "sel" elseif count > most or most < 1 then "off" else "card")
		end
		setBuy(ctx, buy, wanted, ctx.tr("ui_buy"))
	end
	local function choose(count: number)
		wanted = count
		show()
		slider.set(if most > 1 then (wanted - 1) / (most - 1) else 1)
	end
	local function slide(value: number)
		wanted = 1 + math.floor(value * (most - 1) + 0.5)
		show()
	end

	local big = UDim2.fromOffset(54, 46)
	Fenetres.sign(area, "Moins", "minus", UDim2.fromOffset(24, 58), big, function()
		choose(wanted - 1)
	end)
	Fenetres.sign(area, "Plus", "plus", UDim2.new(1, -78, 0, 58), big, function()
		choose(wanted + 1)
	end)
	-- Nombres tout prêts ; 0 : le plus possible
	local counts = table.clone(Config.SeedPurchase.amounts)
	table.insert(counts, 0)
	local each = (INNER + 8) / #counts
	for i, count in counts do
		local action = Fenetres.action(area, UDim2.fromOffset((i - 1) * each, 124), UDim2.fromOffset(each - 8, 38), "card", function()
			choose(if count > 0 then count else most)
		end, 18)
		action.button.Name = "Nombre" .. count
		quick[i] = { count = count, action = action }
	end
	slider = UI.slider(area, UDim2.fromOffset(16, 174), UDim2.new(1, -32, 0, 38), 0, "go", slide, slide)
	slider.frame.Name = "CurseurGraines"
	buy = Fenetres.action(area, UDim2.fromOffset(0, 222), UDim2.new(1, 0, 0, 54), "go", function()
		usual = wanted
		ctx.send("buyBag", wanted, crop)
	end, 24)
	buy.button.Name = "Acheter"

	-- Les chances de chaque rareté
	UI.note({ Position = UDim2.fromOffset(0, 292), Size = UDim2.new(1, 0, 0, 20), Max = 15, TextXAlignment = Enum.TextXAlignment.Left, Text = ctx.tr("shop_yourOdds"), Parent = area })
	for rarity, info in Config.Rarities do
		local y = 318 + (rarity - 1) * 33
		UI.pill({ Name = "Chance" .. rarity, Position = UDim2.fromOffset(1, y), Size = UDim2.fromOffset(120, 26), Max = 15, Parent = area }, ctx.tr("rarity_" .. info.key), info.tone)
		local bar = UI.bar(area, UDim2.fromOffset(134, y + 7), UDim2.new(1, -192, 0, 12), info.tone)
		bar.set(math.max(0.04, Config.SeedOdds[rarity] / 100))
		UI.text({ Position = UDim2.new(1, -52, 0, y + 3), Size = UDim2.fromOffset(52, 20), Max = 16, TextXAlignment = Enum.TextXAlignment.Right, TextColor3 = UI.Colors.ink, Text = Config.SeedOdds[rarity] .. "%", Parent = area })
	end

	update = function(state)
		if not Semences.open(Config, state, crop) then
			crop = Semences.FIRST -- le joueur a recommencé à zéro
		end
		for kind, tab in tabs do
			local open = Semences.open(Config, state, kind)
			local tone = if kind == crop then "sel" elseif open then "card" else "off"
			tab.label.Text = if open then ctx.tr("item_" .. kind) else ctx.tr("ui_needLevel", { ctx.tr("name_field"), Config.Crops[kind].level })
			UI.recolor(tab.button, tone)
			UI.paint(tab.label, UI.onTone(tone))
		end
		local held, limit = Travail.seedCount(state, crop), Boutique.seedLimit(Config, state)
		stock.Text = held .. " / " .. limit
		reserve.set(held / limit)
		local now = Boutique.seedMax(Config, state, crop)
		if now ~= most then
			most = now
			choose(wanted)
		else
			show()
		end
	end
	return choose, update
end

-- Dessine l'ouverture. Renvoie de quoi montrer un achat (seeds : la rareté de chaque graine, ou nil pour un gros achat),
-- et de quoi s'accorder à l'état du joueur
local function drawPack(pack: Fenetres.Window, ctx: any, back: () -> ()): (({ number }, { number }?) -> (), (any) -> ())
	local grid = UI.make("Frame", { Position = UDim2.fromOffset(22, 12), Size = UDim2.fromOffset(GRID.X, GRID.Y), BackgroundTransparency = 1, Parent = pack.face })
	local summary = UI.note({ Position = UDim2.new(0, 24, 1, -76), Size = UDim2.fromOffset(222, 50), Max = 17, TextColor3 = UI.Colors.ink, TextXAlignment = Enum.TextXAlignment.Left, Parent = pack.face })
	local bought = 1 -- graines du dernier achat
	local again = Fenetres.action(pack.face, UDim2.new(1, -392, 1, -78), UDim2.fromOffset(242, 52), "go", function()
		ctx.send("buyBag", bought, crop)
	end)
	again.button.Name = "Racheter"
	local ok = Fenetres.action(pack.face, UDim2.new(1, -138, 1, -78), UDim2.fromOffset(116, 52), "info", back)
	ok.set(ctx.tr("ui_ok"), "info")
	ok.button.Name = "OK"
	local function price()
		setBuy(ctx, again, bought, ctx.tr("bag_again", { bought }))
	end

	-- La carte se retourne : elle s'écrase, change de face puis reprend sa largeur
	local function reveal(flipped: Frame, icon: Frame, side: number, rarity: number)
		if not flipped.Parent then
			return
		end
		TweenService:Create(flipped, TweenInfo.new(0.1), { Size = UDim2.fromOffset(0, side) }):Play()
		task.wait(0.1)
		local info = Config.Rarities[rarity]
		UI.recolor(flipped, info.tone)
		UI.setEmoji(icon, bagIcon())
		local face = flipped:FindFirstChild("Face") :: Frame
		if rarity == #Config.Rarities then
			local ring = face:FindFirstChildOfClass("UIStroke") :: UIStroke
			ring.Color = Color3.fromHex("fff3b0")
			ring.Thickness = 4
		end
		-- Le nom de la rareté ne tient que sur les grandes cartes
		if side >= 80 then
			icon.Position = UDim2.fromScale(0.5, 0.4)
			UI.text({ Position = UDim2.new(0, 5, 1, -27), Size = UDim2.new(1, -10, 0, 20), Max = 16, Text = ctx.tr("rarity_" .. info.key), Outline = UI.Tones[info.tone][4], Parent = face })
		end
		TweenService:Create(flipped, TweenInfo.new(0.2, Enum.EasingStyle.Back), { Size = UDim2.fromOffset(side, side) }):Play()
	end

	-- Côté et nombre de colonnes qui donnent les plus grandes cartes
	local function layout(count: number): (number, number)
		local best, bestColumns = 0, 1
		for columns = 1, math.min(count, 13) do
			local cell = math.min(150, GRID.X // columns, GRID.Y // math.ceil(count / columns))
			if cell > best then
				best, bestColumns = cell, columns
			end
		end
		return best, bestColumns
	end

	local function showSeeds(seeds: { number })
		local count = #seeds
		local cell, columns = layout(count)
		local rows = math.ceil(count / columns)
		local side = cell - (if cell > 80 then 14 else 9)
		for i, rarity in seeds do
			local column, row = (i - 1) % columns, (i - 1) // columns
			local flipped = UI.make("Frame", {
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromOffset(GRID.X / 2 + (column - (columns - 1) / 2) * cell, GRID.Y / 2 + (row - (rows - 1) / 2) * cell),
				Size = UDim2.fromOffset(side, side),
				BackgroundTransparency = 1,
				Parent = grid,
			})
			local face = UI.surface(flipped, "card", side // 6, if side > 60 then 4 else 2)
			local icon = UI.emoji(face, "❔", UDim2.fromScale(0.5, 0.5), side * 0.55)
			-- Un petit achat se retourne graine par graine, un gros d'un seul coup
			local wait = if count <= 5 then 0.3 + 0.35 * (i - 1) else 0.6
			task.delay(wait, reveal, flipped, icon, side, rarity)
		end
	end

	-- Une grande carte par rareté, avec le nombre de graines obtenues
	local function showTotals(totals: { number })
		local width = GRID.X / #Config.Rarities
		for rarity, info in Config.Rarities do
			local total = UI.make("Frame", {
				Name = "Total" .. rarity,
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromOffset((rarity - 0.5) * width, GRID.Y / 2),
				Size = UDim2.fromOffset(width - 18, 210),
				BackgroundTransparency = 1,
				Parent = grid,
			})
			local face = UI.surface(total, info.tone, 22)
			UI.emoji(face, bagIcon(), UDim2.new(0.5, 0, 0, 60), 80)
			UI.text({ Position = UDim2.fromOffset(8, 108), Size = UDim2.new(1, -16, 0, 48), Max = 42, Text = "+" .. totals[rarity], Tone = info.tone, Parent = face })
			UI.text({ Position = UDim2.fromOffset(8, 164), Size = UDim2.new(1, -16, 0, 28), Max = 23, Text = ctx.tr("rarity_" .. info.key), Tone = info.tone, Parent = face })
			local pop = UI.make("UIScale", { Scale = 0, Parent = total })
			TweenService:Create(pop, TweenInfo.new(0.3, Enum.EasingStyle.Back, Enum.EasingDirection.Out, 0, false, 0.15 + 0.2 * (rarity - 1)), { Scale = 1 }):Play()
		end
	end

	return function(totals: { number }, seeds: { number }?)
		bought = 0
		for _, n in totals do
			bought += n
		end
		grid:ClearAllChildren()
		summary.Text = ctx.tr("bag_summary", totals)
		price()
		if seeds then
			showSeeds(seeds)
		else
			showTotals(totals)
		end
	end, price
end

function BoutiqueGraines.start(ctx: any)
	local fenetres = ctx.fenetres
	local choose: (number) -> ()
	local shop = fenetres.lazy("Graines", "tool_seed", "🌱", WIDTH, HEIGHT, "go", function(window: Fenetres.Window)
		local update
		choose, update = drawShop(window, ctx)
		return update
	end, true)
	local function openShop()
		fenetres.openHere(shop, LEAVE)
	end
	ctx.onEvent("seedShop", function()
		openShop()
		choose(usual)
	end)

	local show: ({ number }, { number }?) -> ()
	local pack = fenetres.lazy("Sac", "bag_title", "🌱", 660, 400, "orange", function(window: Fenetres.Window)
		local update
		show, update = drawPack(window, ctx, openShop)
		return update
	end)
	ctx.onEvent("bag", function(kind: string, totals: { number }, seeds: { number }?)
		crop = kind
		fenetres.openHere(pack, LEAVE)
		show(totals, seeds)
	end)
end

return BoutiqueGraines
