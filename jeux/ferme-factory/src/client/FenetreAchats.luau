-- La boutique en Robux, dans le menu, en quatre onglets : packs, bonus permanents, boosts du joueur et boosts de serveur.
-- Elle ne s'ouvre jamais seule. Le prix vient de Roblox ; un article qui n'est pas en vente reste caché, un onglet vide
-- aussi, et le bouton du menu quand il n'y a rien à vendre. Une page se dessine quand on l'ouvre la première fois.
local MarketplaceService = game:GetService("MarketplaceService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Achats = require(ReplicatedStorage.Shared.Achats)
local Config = require(ReplicatedStorage.Shared.Config)
local Format = require(ReplicatedStorage.Commun.Format)
local Fenetres = require(script.Parent.Fenetres)
local UI = require(script.Parent.Composants)

local FenetreAchats = {}

local WIDTH, HEIGHT = 860, 446
local INNER = WIDTH - 44
local AREA = 284 -- hauteur des cartes d'une page, entre les onglets et la phrase du bas
local TOP = 5 -- marge sous les onglets
local GAP = 10
local HEAD = 50 -- en-tête d'un pack
local ROBUX = utf8.char(0xE002) .. " " -- symbole du Robux dans les polices de Roblox
local WHITE = Color3.new(1, 1, 1)
local TABS = {
	{ key = "packs", text = "shop_packs" },
	{ key = "permanent", text = "shop_passes" },
	{ key = "boosts", text = "shop_boosts" },
	{ key = "server", text = "shop_server" },
}

-- Les articles de chaque onglet, dans l'ordre où leurs prix sont demandés. columns : cartes par ligne ; list et prefix : où
-- les trouver dans Config
type Shelf = { tab: string, columns: number, kind: Enum.InfoType, order: { string }, list: any, prefix: string }
local SHELVES: { Shelf } = {
	{ tab = "permanent", columns = 2, kind = Enum.InfoType.GamePass, order = Config.PassOrder, list = Config.Passes, prefix = "" },
	{ tab = "boosts", columns = 2, kind = Enum.InfoType.Product, order = Config.ProductOrder, list = Config.Products, prefix = "" },
	{ tab = "packs", columns = 3, kind = Enum.InfoType.Product, order = Config.PackOrder, list = Config.Products, prefix = "" },
	{ tab = "server", columns = 2, kind = Enum.InfoType.Product, order = Config.ServerBoostOrder, list = Config.Products, prefix = "server_" },
}

-- Un article en vente : sa carte, son prix, et de quoi réécrire ce qui change
type Item = { card: Frame, price: number, write: (any, number) -> () }
type Page = { shelf: Shelf, items: { [string]: Item }, fill: () -> () }

-- Sous quel nom on retient le prix d'un article
local function named(shelf: Shelf, key: string): string
	return (if shelf.kind == Enum.InfoType.GamePass then "pass_" else "product_") .. shelf.prefix .. key
end

-- Le prix si l'article est en vente, sinon nil. Dans Studio, un article pas encore créé montre son prix conseillé.
local function priceOf(info: any, kind: Enum.InfoType): number?
	if info.id == 0 then
		return if RunService:IsStudio() then info.price else nil
	end
	local ok, found = pcall(function()
		return MarketplaceService:GetProductInfoAsync(info.id, kind)
	end)
	return if ok and found.IsForSale then found.PriceInRobux else nil
end

function FenetreAchats.start(ctx: any)
	local fenetres = ctx.fenetres
	local prices: { [string]: number } = {} -- les articles en vente
	local pages: { [string]: Page } = {} -- les pages déjà dessinées
	local tabs: Fenetres.Tabs? = nil -- une fois la fenêtre dessinée
	local asked: string? = nil -- l'onglet demandé, si la fenêtre n'est pas encore dessinée

	-- Achète un article. Pas encore créé sur Roblox, il s'essaie gratuitement dans Studio (voir ShopService).
	local function buy(kind: string, key: string)
		local info = if kind == "pass" then Config.Passes[key] else Config.Products[key]
		if info.id == 0 then
			if kind ~= "pass" then
				ctx.send("testBuy", key)
			end
		elseif kind == "pass" then
			MarketplaceService:PromptGamePassPurchase(ctx.player, info.id)
		else
			MarketplaceService:PromptProductPurchase(ctx.player, info.id)
		end
	end
	local function buyButton(card: Frame, key: string, position: UDim2, size: UDim2, onClick: () -> ()): Fenetres.Action
		local action = Fenetres.action(card, position, size, "go", onClick, 20)
		action.button.Name = "Acheter_" .. key
		return action
	end
	-- Dessin d'un article dans un rond de couleur
	local function badge(card: Frame, icon: string, x: number, y: number, size: number, tone: string)
		UI.make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(size, size), BackgroundColor3 = WHITE, ZIndex = 2, Parent = card }, {
			UI.make("UICorner", { CornerRadius = UDim.new(0.5, 0) }),
			UI.make("UIGradient", { Rotation = 90, Color = ColorSequence.new(UI.Tones[tone][1]:Lerp(WHITE, 0.72), UI.Tones[tone][1]:Lerp(WHITE, 0.3)) }),
		})
		UI.emoji(card, icon, UDim2.fromOffset(x, y), math.floor(size * 0.72))
	end

	----------------------------------------------------------------------------------------------------
	-- Packs : ce qu'il y a dedans, ce que le joueur a déjà, et ce qu'il économise

	-- Le contenu d'un pack, ligne par ligne : icône, texte, bonus permanent, et place prise
	local function content(product: any): { { icon: string, text: () -> string, pass: string?, room: number } }
		local lines = {}
		for _, pass in product.passes do
			table.insert(lines, {
				icon = Config.Passes[pass].icon,
				pass = pass,
				room = 1,
				text = function()
					return ctx.tr("pass_" .. pass)
				end,
			})
		end
		for _, kind in Config.BoostOrder do
			local seconds = product.boosts[kind]
			if seconds then
				table.insert(lines, {
					icon = Config.Products[kind].icon,
					room = 1,
					text = function()
						return ctx.tr("boost_" .. kind) .. ", " .. ctx.tr("long_hours", { seconds / 3600 })
					end,
				})
			end
		end
		if product.server then
			table.insert(lines, {
				icon = Config.ServerBoosts[product.server].icon,
				room = 1.6, -- un texte plus long, sur deux lignes
				text = function()
					return ctx.tr("pack_server", { ctx.tr("server_" .. product.server) })
				end,
			})
		end
		return lines
	end

	local function pack(page: Frame, key: string, price: number): Item
		local product = Config.Products[key]
		local tone = UI.Tones[product.tone]
		local wide = (INNER - 2 * GAP) / #Config.PackOrder
		local card = Fenetres.card(page, UDim2.new(), UDim2.fromOffset(wide, AREA));
		(card:FindFirstChildOfClass("UIStroke") :: UIStroke).Color = tone[3]
		-- L'en-tête dépasse sous le contenu blanc, qui cache ses coins du bas
		local head = UI.make("Frame", { Name = "Entete", Size = UDim2.new(1, 0, 0, HEAD + 18), BackgroundColor3 = WHITE, ZIndex = 2, Parent = card }, {
			UI.corner(18),
			UI.make("UIGradient", { Rotation = 90, Color = ColorSequence.new(tone[1], tone[2]) }),
		})
		UI.reflect(head, product.tone, 18)
		UI.make("Frame", { Position = UDim2.fromOffset(0, HEAD), Size = UDim2.new(1, 0, 0, 20), BackgroundColor3 = WHITE, BorderSizePixel = 0, ZIndex = 2, Parent = card })
		UI.make("Frame", { Position = UDim2.fromOffset(0, HEAD), Size = UDim2.new(1, 0, 0, 2), BackgroundColor3 = tone[3], BorderSizePixel = 0, ZIndex = 2, Parent = card })
		UI.emoji(card, product.icon, UDim2.fromOffset(34, 25), 44)
		UI.text({ Position = UDim2.fromOffset(62, 11), Size = UDim2.new(1, -74, 0, 28), Max = 21, TextXAlignment = Enum.TextXAlignment.Left, Outline = tone[4], Text = ctx.tr("pack_" .. key), Parent = card })
		local save = UI.pill({ Position = UDim2.new(1, -66, 0, -9), Size = UDim2.fromOffset(72, 28), Rotation = 7, Max = 18, ZIndex = 6, Parent = card }, "", "red")

		-- Plus il y a de lignes, plus elles sont serrées
		local lines, room = content(product), 0
		for _, line in lines do
			room += line.room
		end
		local step = math.min(33, (AREA - HEAD - 62) / room)
		local rows = {}
		local y = HEAD + 9
		for _, line in lines do
			UI.emoji(card, line.icon, UDim2.fromOffset(26, y + step / 2), math.floor(step * 0.88))
			local text = UI.note({ Position = UDim2.fromOffset(46, y), Size = UDim2.new(1, -76, 0, step * line.room), Max = if step > 28 then 16 else 14, TextWrapped = true, TextColor3 = UI.Colors.ink, TextXAlignment = Enum.TextXAlignment.Left, Parent = card })
			table.insert(rows, { line = line, text = text, check = UI.glyph(card, "check", UDim2.new(1, -20, 0, y + step / 2), 16, UI.Tones.go[2]) })
			y += step * line.room
		end
		local before = UI.text({ Position = UDim2.new(0, 14, 1, -47), Size = UDim2.fromOffset(98, 38), Max = 20, RichText = true, TextColor3 = UI.Colors.soft, Parent = card })
		local have = UI.note({ Position = UDim2.new(0, 12, 1, -49), Size = UDim2.fromOffset(108, 40), Max = 13, TextWrapped = true, TextColor3 = UI.Tones.orange[4], Parent = card })
		local buying = buyButton(card, key, UDim2.new(1, -140, 1, -50), UDim2.fromOffset(128, 38), function()
			local count, total = Achats.owned(ctx.state, product)
			if count < total then
				buy("product", key)
			end
		end)
		return {
			card = card,
			price = price,
			write = function(state)
				local count, total = Achats.owned(state, product)
				for _, row in rows do
					row.text.Text = row.line.text()
					row.check.Visible = row.line.pass ~= nil and Achats.has(state, row.line.pass)
				end
				local value = Achats.value(Config, state, product, function(kind, name)
					return prices[kind .. "_" .. name]
				end)
				local cheaper = value ~= nil and value > price and count < total
				save.frame.Visible = cheaper
				before.Visible = cheaper and count == 0
				if cheaper and value then
					save.set(ctx.tr("pack_save", { math.floor(100 * (1 - price / value)) }))
					before.Text = "<s>" .. ROBUX .. math.floor(value) .. "</s>"
				end
				have.Visible = count > 0 and count < total
				have.Text = ctx.tr("pack_have", { count, total })
				if count == total then
					buying.set(ctx.tr("shop_owned"), "card")
				else
					buying.set(ROBUX .. price, "go")
				end
			end,
		}
	end

	----------------------------------------------------------------------------------------------------
	-- Une grande carte : dessin, nom, explication et prix. Sert aux bonus permanents et aux boosts du joueur.

	local function big(page: Frame, key: string, icon: string, tone: string, tall: number, onBuy: () -> ()): (Frame, TextLabel, TextLabel, Fenetres.Action)
		local wide = (INNER - GAP) / 2
		local side = math.min(118, tall - 42) -- côté du rond
		local left = side + 26
		local card = Fenetres.card(page, UDim2.new(), UDim2.fromOffset(wide, tall))
		badge(card, icon, side / 2 + 13, side / 2 + 14, side, tone)
		local title = UI.text({ Position = UDim2.fromOffset(left, 14), Size = UDim2.new(1, -left - 14, 0, 28), Max = 22, TextColor3 = UI.Colors.ink, TextXAlignment = Enum.TextXAlignment.Left, Parent = card })
		local text = UI.note({ Position = UDim2.fromOffset(left, 45), Size = UDim2.new(1, -left - 14, 0, tall - 101), Max = if tall > 160 then 17 else 15, TextWrapped = true, TextColor3 = UI.Colors.soft, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, Parent = card })
		local action = buyButton(card, key, UDim2.new(1, -146, 1, -53), UDim2.fromOffset(134, 41), onBuy)
		return card, title, text, action
	end

	local function permanent(page: Frame, key: string, price: number): Item
		local card, title, text, action = big(page, key, Config.Passes[key].icon, "purple", (AREA - GAP) / 2, function()
			if not Achats.has(ctx.state, key) then
				buy("pass", key)
			end
		end)
		return {
			card = card,
			price = price,
			write = function(state)
				title.Text = ctx.tr("pass_" .. key)
				text.Text = ctx.tr("pass_" .. key .. "_text")
				if Achats.has(state, key) then
					action.set(ctx.tr("shop_owned"), "card")
				else
					action.set(ROBUX .. price, "go")
				end
			end,
		}
	end

	local function boost(page: Frame, key: string, price: number): Item
		local product = Config.Products[key]
		local card, title, text, action = big(page, key, product.icon, "orange", 216, function()
			buy("product", key)
		end)
		local left = UI.pill({ Position = UDim2.new(0, 16, 1, -51), Size = UDim2.fromOffset(112, 36), Max = 21, Parent = card }, "", "orange")
		return {
			card = card,
			price = price,
			write = function(state, since)
				title.Text = ctx.tr("boost_" .. key)
				text.Text = ctx.tr("boost_" .. key .. "_text", { product.boosts[key] / 60 })
				action.set(ROBUX .. price, "go")
				local seconds = (state.boosts[key] or 0) - since
				left.frame.Visible = seconds > 0
				left.set(Format.time(math.ceil(seconds)))
			end,
		}
	end

	----------------------------------------------------------------------------------------------------
	-- Boosts de serveur : ce qu'ils font, ou qui offre celui qui est en cours

	local function server(page: Frame, kind: string, price: number): Item
		local tall = (AREA - 3 * 8) / 4
		local card = Fenetres.card(page, UDim2.new(), UDim2.fromOffset((INNER - GAP) / 2, tall))
		if kind == Config.ServerBoostOrder[1] then -- le plus complet, mis en avant
			UI.make("UIGradient", { Color = ColorSequence.new(Color3.fromRGB(255, 240, 186), WHITE), Parent = card })
		end
		-- La durée, ou le temps qui reste, au pied du dessin
		badge(card, Config.ServerBoosts[kind].icon, 40, 25, 46, "sel")
		local time = UI.pill({ Position = UDim2.fromOffset(8, tall - 23), Size = UDim2.fromOffset(64, 20), Max = 15, ZIndex = 5, Parent = card }, "", "card")
		local title = UI.text({ Position = UDim2.fromOffset(80, 6), Size = UDim2.new(1, -206, 0, 24), Max = 19, TextColor3 = UI.Colors.ink, TextXAlignment = Enum.TextXAlignment.Left, Parent = card })
		local text = UI.note({ Position = UDim2.fromOffset(80, 29), Size = UDim2.new(1, -206, 0, 34), Max = 14, TextWrapped = true, TextColor3 = UI.Colors.soft, TextXAlignment = Enum.TextXAlignment.Left, Parent = card })
		local action = buyButton(card, "server_" .. kind, UDim2.new(1, -118, 0.5, -23), UDim2.fromOffset(106, 41), function()
			if ctx.state and ctx.state.waiting[kind] then
				ctx.send("launchBoost", kind)
			else
				buy("product", "server_" .. kind)
			end
		end)
		return {
			card = card,
			price = price,
			write = function(state, since)
				title.Text = ctx.tr("server_" .. kind)
				local running = nil
				for _, one in state.running do
					if one.kind == kind and one.left > since then
						running = one
					end
				end
				if running then
					time.set(Format.time(math.ceil(running.left - since)), "go")
					text.Text = ctx.tr("server_from", { table.concat(running.names, ", ") })
				else
					time.set(ctx.tr("long_minutes", { Config.ServerBoosts[kind].seconds / 60 }), "card")
					text.Text = ctx.tr("server_" .. kind .. "_text")
				end
				text.TextColor3 = if running then UI.Tones.go[3] else UI.Colors.soft
				-- Du temps payé lors d'une visite précédente se relance d'abord
				local waiting = state.waiting[kind]
				if waiting then
					action.set(ctx.tr("server_start", { Format.time(waiting) }), "sel")
				else
					action.set(ROBUX .. price, "go")
				end
			end,
		}
	end

	----------------------------------------------------------------------------------------------------

	local BUILD: { [string]: (Frame, string, number) -> Item } = { packs = pack, permanent = permanent, boosts = boost, server = server }

	local function refresh()
		if not ctx.state then
			return
		end
		for _, page in pages do
			for _, item in page.items do
				item.write(ctx.state, os.clock() - ctx.stateAt)
			end
		end
	end

	-- Dessine la page d'un onglet. fill : ajoute les articles dont le prix vient d'arriver, et range sans laisser de trou
	local function draw(shelf: Shelf, frame: Frame)
		UI.note({ Name = "Phrase", Position = UDim2.fromOffset(24, TOP + AREA + 4), Size = UDim2.new(1, -48, 0, 22), Max = 15, TextColor3 = UI.Colors.ink, Text = ctx.tr(if shelf.tab == "server" then "shop_server_hint" else "shop_hint"), Parent = frame })
		if shelf.tab == "boosts" then
			UI.note({ Position = UDim2.fromOffset(24, TOP + 232), Size = UDim2.new(1, -48, 0, 28), Max = 18, TextColor3 = UI.Colors.ink, Text = ctx.tr("boost_time"), Parent = frame })
		end
		local items: { [string]: Item } = {}
		local function fill()
			local shown = 0
			for _, key in shelf.order do
				local price = prices[named(shelf, key)]
				if price then
					local item = items[key] or BUILD[shelf.tab](frame, key, price)
					items[key] = item
					local size = item.card.Size
					item.card.Position = UDim2.fromOffset(22 + shown % shelf.columns * (size.X.Offset + GAP), TOP + shown // shelf.columns * (size.Y.Offset + (if shelf.tab == "server" then 8 else GAP)))
					shown += 1
				end
			end
		end
		fill()
		pages[shelf.tab] = { shelf = shelf, items = items, fill = fill }
		refresh()
	end

	-- Un onglet a-t-il quelque chose à vendre ?
	function ctx.sells(tab: string): boolean
		for _, shelf in SHELVES do
			if shelf.tab == tab then
				for _, key in shelf.order do
					if prices[named(shelf, key)] then
						return true
					end
				end
			end
		end
		return false
	end

	local window = fenetres.lazy("Achats", "robux_title", "⚡", WIDTH, HEIGHT, "purple", function(built: Fenetres.Window)
		local list: { Fenetres.Tab } = {}
		for _, tab in TABS do
			for _, shelf in SHELVES do
				if shelf.tab == tab.key then
					table.insert(list, {
						key = tab.key,
						text = tab.text,
						hidden = not ctx.sells(tab.key),
						draw = function(frame: Frame)
							draw(shelf, frame)
						end,
					})
				end
			end
		end
		tabs = Fenetres.tabs(ctx, built, "purple", list, asked)
		-- Les durées qui restent diminuent
		task.spawn(function()
			while true do
				task.wait(0.5)
				if built.frame.Visible then
					refresh()
				end
			end
		end)
		return refresh
	end)
	local button = ctx.addButton("Achats", "⚡", "robux_title", "purple", function()
		fenetres.toggle(window)
	end)
	button.Visible = false

	-- Les prix, demandés l'un après l'autre : Roblox limite le nombre de demandes
	task.spawn(function()
		for _, shelf in SHELVES do
			for _, key in shelf.order do
				local price = priceOf(shelf.list[shelf.prefix .. key], shelf.kind)
				if price then
					prices[named(shelf, key)] = price
					button.Visible = true
					if pages[shelf.tab] then
						pages[shelf.tab].fill()
						refresh()
					end
					if tabs then
						tabs.allow(shelf.tab, true)
					end
				end
			end
		end
	end)

	-- Ouvre la boutique sur un onglet, à la demande du joueur
	function ctx.openShop(tab: string)
		if ctx.sells(tab) then
			asked = tab
			fenetres.open(window)
			if tabs then
				tabs.show(tab)
			end
		end
	end
end

return FenetreAchats
