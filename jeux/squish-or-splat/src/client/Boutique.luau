-- La boutique et la fenêtre des chances. Les prix viennent de Roblox (ils changent selon le pays), sinon de Config.
-- Les articles liés à un tirage sont absents pour les joueurs restreints, et leurs chances sont écrites avant l'achat.
local MarketplaceService = game:GetService("MarketplaceService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config)
local Jouets = require(ReplicatedStorage.Shared.Jouets)
local Presse = require(ReplicatedStorage.Shared.Presse)
local Quotidien = require(ReplicatedStorage.Shared.Quotidien)
local UI = require(script.Parent.Composants)
local Fenetres = require(script.Parent.Fenetres)
local Vitrine = require(script.Parent.Vitrine)

local Boutique = {}

local WIDTH, HEIGHT = 800, 560
local CARD_W, CARD_H = 374, 122

local function percent(chance: number): string
	local value = math.floor(chance * 1000 + 0.5) / 10
	return (if value == math.floor(value) then string.format("%d", value) else string.format("%.1f", value)) .. "%"
end

function Boutique.start(ctx: any)
	local prices: { [string]: number } = {}

	-- L'article existe-t-il pour ce joueur, et ne l'a-t-il pas déjà ?
	function ctx.canBuy(key: string): boolean
		local pass, product = Config.Passes[key], Config.Products[key]
		local item = pass or product
		local state = ctx.state
		if not state or (item.id == 0 and not RunService:IsStudio()) then
			return false
		end
		if item.random and state.restricted then
			return false
		end
		return not (pass and state.owned and state.owned[key])
	end
	function ctx.buy(key: string)
		if ctx.canBuy(key) then
			ctx.send("buyRobux", key)
		end
	end
	function ctx.price(key: string): string
		local item = Config.Passes[key] or Config.Products[key]
		return utf8.char(0xE002) .. " " .. (prices[key] or item.price)
	end
	local listeners = {}
	-- fn() quand un vrai prix arrive de Roblox
	function ctx.onPrices(fn: () -> ())
		table.insert(listeners, fn)
	end
	-- Propose un article posé hors de la boutique : ses chances d'abord s'il touche à un tirage
	function ctx.offer(key: string)
		if not ctx.canBuy(key) then
			return
		end
		if key == "luck" then
			ctx.openOdds()
		elseif key == "giant" then
			ctx.openGiantOdds()
		elseif Config.Products[key] and Config.Products[key].random then
			ctx.openCapsuleOdds()
		elseif key == "toy" then
			ctx.openShop("toy")
		else
			ctx.buy(key)
		end
	end
	local function load(list: any, kind: Enum.InfoType)
		for key, item in list do
			if item.id ~= 0 then
				task.spawn(function()
					local ok, info = pcall(function()
						return MarketplaceService:GetProductInfoAsync(item.id, kind)
					end)
					if ok and info and info.PriceInRobux then
						prices[key] = info.PriceInRobux
						for _, fn in listeners do
							fn()
						end
					end
				end)
			end
		end
	end
	load(Config.Passes, Enum.InfoType.GamePass)
	load(Config.Products, Enum.InfoType.Product)

	------------------------------------------------------------------------------------------------
	-- Chances : 1re pression, puis chaque pression risquée
	local odds = ctx.fenetres.create("Chances", ctx.tr("odds_title"), "dice", 640, 580, "mint")
	local oddsBody = UI.make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Parent = odds.face })
	local oddsKey = ""
	local oddsKind: string? = nil -- bloc dont on montre les chances ; nil : un bloc ordinaire
	-- Le jouet secret : une chance fixe, tirée avant toutes les autres
	local function secretOdds(): string
		return string.format("%g%%", Config.Secret.chance * 100)
	end
	local function drawOdds()
		local state = ctx.state
		if not state or not odds.frame.Visible then
			return
		end
		local kind = oddsKind
		-- Ce qui s'achète ici : le bloc montré s'il se vend, sinon la chance améliorée
		local pass = kind and Config.Blocks[kind].pass
		local selling = if pass and ctx.canBuy(pass) then pass else "luck"
		local buyable = ctx.canBuy(selling)
		local key = state.upgrades.power .. tostring(state.lucky) .. tostring(buyable) .. ctx.locale() .. (prices[selling] or 0) .. selling .. (kind or "")
		if key == oddsKey then
			return
		end
		oddsKey = key
		oddsBody:ClearAllChildren()
		UI.text({ Position = UDim2.fromOffset(20, 8), Size = UDim2.fromOffset(290, 26), Max = 21, TextColor3 = UI.Colors.ink, Text = (if kind then ctx.tr("block_" .. kind) .. " · " else "") .. ctx.tr("odds_first"), Parent = oddsBody })
		local chances = Presse.baseChances(Config, state.upgrades.power, kind)
		for i = 1, Config.Secret.rarity do
			local rarity = Config.Rarities[i]
			local y = 36 + (i - 1) * 31
			local color = UI.rgb(rarity.color)
			local row = UI.make("Frame", { Position = UDim2.fromOffset(20, y), Size = UDim2.fromOffset(290, 28), BackgroundColor3 = color:Lerp(Color3.new(1, 1, 1), 0.65), ZIndex = 2, Parent = oddsBody }, { UI.corner(10) })
			UI.text({ Position = UDim2.fromOffset(10, 3), Size = UDim2.fromOffset(170, 22), Max = 19, TextColor3 = UI.Colors.ink, TextXAlignment = Enum.TextXAlignment.Left, Text = ctx.tr("rarity_" .. rarity.key), Parent = row })
			UI.text({ Position = UDim2.fromOffset(185, 3), Size = UDim2.fromOffset(95, 22), Max = 19, TextColor3 = UI.Colors.ink, TextXAlignment = Enum.TextXAlignment.Right, Text = if chances[i] then percent(chances[i]) else secretOdds(), Parent = row })
		end
		UI.note({ Position = UDim2.fromOffset(20, 318), Size = UDim2.fromOffset(290, 34), Max = 15, TextWrapped = true, Text = ctx.tr("odds_power"), Parent = oddsBody })
		-- Versions rares et jauge
		local special = {}
		local variants = Presse.variantChances(Config, kind)
		for _, name in Config.VariantOrder do
			local info = Config.Variants[name]
			table.insert(special, ctx.tr("var_" .. name) .. " " .. string.format("%g%%", math.floor(variants[name] * 1000 + 0.5) / 10) .. " (x" .. info.value .. ")")
		end
		UI.note({ Position = UDim2.fromOffset(20, 353), Size = UDim2.fromOffset(290, 48), Max = 15, TextWrapped = true, Text = ctx.tr("odds_variant") .. " " .. table.concat(special, ", "), Parent = oddsBody })
		UI.note({ Position = UDim2.fromOffset(20, 402), Size = UDim2.fromOffset(290, 34), Max = 15, TextWrapped = true, Text = ctx.tr("odds_safe", { Config.Press.gauge }), Parent = oddsBody })
		UI.note({ Position = UDim2.fromOffset(20, 437), Size = UDim2.fromOffset(290, 36), Max = 15, TextWrapped = true, Text = ctx.tr("odds_secret", { secretOdds() }), Parent = oddsBody })
		UI.note({ Position = UDim2.fromOffset(20, 474), Size = UDim2.fromOffset(600, 36), Max = 15, TextWrapped = true, Text = ctx.tr("odds_week", { math.floor(1 / Config.Weekly.chance + 0.5), Config.Weekly.sure }), Parent = oddsBody })

		UI.text({ Position = UDim2.fromOffset(330, 8), Size = UDim2.fromOffset(290, 26), Max = 21, TextColor3 = UI.Colors.ink, Text = ctx.tr("odds_again"), Parent = oddsBody })
		-- Sans et avec la chance améliorée, côte à côte
		local columns = if ctx.canBuy("luck") or state.lucky then { false, true } else { false }
		for c, lucky in columns do
			UI.text({ Position = UDim2.fromOffset(386 + (c - 1) * 118, 38), Size = UDim2.fromOffset(112, 24), Max = 17, TextColor3 = UI.Colors.soft, Text = if lucky then "+" .. percent(Config.Press.luckBonus) else ctx.tr("odds_normal"), Parent = oddsBody })
		end
		for n = 2, Config.Press.maxPresses do
			local y = 66 + (n - 2) * 74
			local row = Fenetres.card(oddsBody, UDim2.fromOffset(330, y), UDim2.fromOffset(290, 68))
			UI.text({ Position = UDim2.fromOffset(4, 18), Size = UDim2.fromOffset(50, 32), Max = 28, TextColor3 = UI.Colors.ink, Text = "#" .. n, Parent = row })
			for c, lucky in columns do
				local chance = Presse.odds(Config, n, 1, kind, lucky) :: number
				local x = 56 + (c - 1) * 118
				local mine = lucky == state.lucky
				UI.pill({ Position = UDim2.fromOffset(x, 7), Size = UDim2.fromOffset(110, 25), Parent = row }, "x2  " .. percent(chance), if mine then "go" else "off")
				UI.pill({ Position = UDim2.fromOffset(x, 36), Size = UDim2.fromOffset(110, 25), Parent = row }, ctx.tr("splat") .. " " .. percent(1 - chance), if mine then "red" else "off")
			end
		end
		UI.note({ Position = UDim2.fromOffset(330, 290), Size = UDim2.fromOffset(290, 60), Max = 15, TextWrapped = true, Text = ctx.tr("odds_jelly", { percent(Config.Blocks.jelly.odds), percent(Config.Press.maxOdds) }), Parent = oddsBody })
		if buyable then
			local buy = Fenetres.action(oddsBody, UDim2.fromOffset(330, 362), UDim2.fromOffset(290, 62), "mint", function()
				ctx.buy(selling)
			end, 25)
			buy.set(ctx.tr(if selling == "luck" then "shop_luck" else "block_" .. kind) .. "  " .. ctx.price(selling), "mint")
			UI.leading(buy.label, Config.Passes[selling].icon, 44)
			buy.button.Name = "AcheterChance"
			UI.note({ Position = UDim2.fromOffset(330, 432), Size = UDim2.fromOffset(290, 24), Max = 15, Text = ctx.tr(if selling == "luck" then "odds_forever" else "auto_forever"), Parent = oddsBody })
		end
	end
	-- kind : bloc dont on veut les chances
	function ctx.openOdds(kind: string?)
		ctx.fenetres.open(odds)
		oddsKind = kind
		oddsKey = ""
		drawOdds()
	end

	------------------------------------------------------------------------------------------------
	-- La boutique
	local window = ctx.fenetres.create("Boutique", ctx.tr("ui_shop"), "cart", WIDTH, HEIGHT, "pink")
	local scroll = Fenetres.scroll(window.face, UDim2.fromOffset(16, 10), UDim2.fromOffset(WIDTH - 28, HEIGHT - 62 - 18))
	local shopKey = ""

	local function card(key: string, x: number, y: number)
		local item = Config.Passes[key] or Config.Products[key]
		local state = ctx.state
		local owned = Config.Passes[key] and state.owned[key]
		local box = Fenetres.card(scroll, UDim2.fromOffset(x, y), UDim2.fromOffset(CARD_W, CARD_H))
		box.Name = "Article_" .. key
		box.BackgroundColor3 = UI.Tones[item.tone][1]:Lerp(Color3.new(1, 1, 1), 0.6);
		(box:FindFirstChildOfClass("UIStroke") :: UIStroke).Color = UI.Tones[item.tone][2]
		if key == "toy" then
			local family, rarity = Quotidien.toy(Config, state.now)
			Vitrine.show(box, UDim2.fromOffset(4, 8), UDim2.fromOffset(104, 104), family, rarity)
			UI.text({ Position = UDim2.fromOffset(110, 8), Size = UDim2.fromOffset(256, 28), Max = 23, TextColor3 = UI.Colors.ink, TextXAlignment = Enum.TextXAlignment.Left, Text = Jouets.name(family, rarity), Parent = box })
			UI.note({ Position = UDim2.fromOffset(110, 36), Size = UDim2.fromOffset(256, 34), Max = 15, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, Text = ctx.tr("shop_toy_note", { ctx.tr("rarity_" .. Config.Rarities[rarity].key) }), Parent = box })
		else
			UI.icon(box, item.icon, UDim2.fromOffset(56, 60), 74)
			UI.text({ Position = UDim2.fromOffset(110, 8), Size = UDim2.fromOffset(256, 28), Max = 23, TextColor3 = UI.Colors.ink, TextXAlignment = Enum.TextXAlignment.Left, Text = ctx.tr("shop_" .. key), Parent = box })
			UI.note({ Position = UDim2.fromOffset(110, 36), Size = UDim2.fromOffset(256, 34), Max = 15, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, Text = ctx.tr("shop_" .. key .. "_note"), Parent = box })
		end
		if owned then
			UI.pill({ Position = UDim2.fromOffset(110, 78), Size = UDim2.fromOffset(150, 34), Parent = box }, "✓ " .. ctx.tr("shop_owned"), "go")
			-- Un pass acheté se coupe et se rallume quand on veut
			local on = state.passes[key] == true
			local switch = Fenetres.action(box, UDim2.fromOffset(276, 74), UDim2.fromOffset(90, 40), "go", function()
				ctx.send("passToggle", key)
			end, 20)
			switch.set(ctx.tr(if on then "ui_on" else "ui_off"), if on then "go" else "off")
			switch.button.Name = "Activer_" .. key
			return
		end
		local width = if item.random then 126 else 170
		local buy = Fenetres.action(box, UDim2.fromOffset(110, 74), UDim2.fromOffset(width, 40), item.tone, function()
			ctx.buy(key)
		end, 24)
		buy.set(ctx.price(key), item.tone)
		buy.button.Name = "Acheter_" .. key
		if item.random then
			-- Les chances exactes, avant l'achat
			local see = Fenetres.action(box, UDim2.fromOffset(244, 74), UDim2.fromOffset(122, 40), "info", function()
				if key == "giant" then
					ctx.openGiantOdds()
				else
					ctx.openOdds()
				end
			end, 19)
			see.set(ctx.tr("ui_odds"), "info")
		end
		if key == "auto" and not state.trialUsed then
			local free = Fenetres.action(box, UDim2.fromOffset(288, 74), UDim2.fromOffset(80, 40), "go", function()
				ctx.send("trial")
				ctx.send("auto", true)
				ctx.fenetres.close()
			end, 19)
			free.set(ctx.tr("shop_try"), "go")
			free.button.Name = "Essai"
			ctx.trialButton = free.button
		end
	end

	local function draw()
		local state = ctx.state
		if not state or not state.owned or not window.frame.Visible then
			return
		end
		local key = ctx.locale() .. tostring(state.restricted) .. tostring(state.trialUsed) .. Quotidien.day(state.now)
		for _, name in Config.PassOrder do
			key ..= tostring(state.owned[name]) .. tostring(state.passes[name]) .. (prices[name] or "")
		end
		for _, name in Config.ProductOrder do
			key ..= prices[name] or ""
		end
		if key == shopKey then
			return
		end
		shopKey = key
		ctx.trialButton = nil
		scroll:ClearAllChildren()
		-- L'essai gratuit d'abord, tant qu'il n'a pas servi
		local order = {}
		if not state.trialUsed then
			table.insert(order, "auto")
		end
		table.insert(order, "toy")
		for _, list in { Config.PassOrder, Config.ProductOrder } do
			for _, name in list do
				if not table.find(order, name) then
					table.insert(order, name)
				end
			end
		end
		local n = 0
		for _, name in order do
			if ctx.canBuy(name) or (state.owned[name] and Config.Passes[name]) or (name == "auto" and not state.trialUsed) then
				card(name, 3 + n % 2 * (CARD_W + 10), 4 + n // 2 * (CARD_H + 10))
				n += 1
			end
		end
		scroll.CanvasSize = UDim2.fromOffset(0, math.ceil(n / 2) * (CARD_H + 10) + 10)
	end
	table.insert(listeners, draw)

	-- focus : article à montrer en premier
	function ctx.openShop(focus: string?)
		ctx.fenetres.open(window)
		shopKey = ""
		draw()
		ctx.send("shopOpened")
		scroll.CanvasPosition = Vector2.zero
		local target = focus and scroll:FindFirstChild("Article_" .. focus)
		if target then
			local base = ctx.scale.Scale
			scroll.CanvasPosition = Vector2.new(0, math.max(0, target.Position.Y.Offset - 10) * base)
		end
	end
	ctx.shopButton = ctx.addButton("Boutique", "cart", "ui_shop", "pink", function()
		ctx.openShop()
	end)

	------------------------------------------------------------------------------------------------
	-- Contenu du bloc géant : mêmes tirages, une rareté plus haut
	local giant = ctx.fenetres.create("ChancesGeant", ctx.tr("shop_giant"), "gift", 420, 480, "pink")
	local giantBody = UI.make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Parent = giant.face })
	function ctx.openGiantOdds()
		ctx.fenetres.open(giant)
		giantBody:ClearAllChildren()
		UI.note({ Position = UDim2.fromOffset(20, 8), Size = UDim2.fromOffset(380, 48), Max = 16, TextWrapped = true, Text = ctx.tr("giant_odds"), Parent = giantBody })
		local chances = Presse.baseChances(Config, ctx.state.upgrades.power)
		for i = 1, Config.MaxRarity do
			local rarity = Config.Rarities[i]
			local chance = chances[i - Config.Giant.rarity] or 0
			if i == Config.MaxRarity then
				chance += chances[i]
			end
			local row = UI.make("Frame", { Position = UDim2.fromOffset(30, 60 + (i - 1) * 35), Size = UDim2.fromOffset(360, 31), BackgroundColor3 = UI.rgb(rarity.color):Lerp(Color3.new(1, 1, 1), 0.65), ZIndex = 2, Parent = giantBody }, { UI.corner(10) })
			UI.text({ Position = UDim2.fromOffset(10, 4), Size = UDim2.fromOffset(220, 23), Max = 19, TextColor3 = UI.Colors.ink, TextXAlignment = Enum.TextXAlignment.Left, Text = ctx.tr("rarity_" .. rarity.key), Parent = row })
			UI.text({ Position = UDim2.fromOffset(250, 4), Size = UDim2.fromOffset(100, 23), Max = 19, TextColor3 = UI.Colors.ink, TextXAlignment = Enum.TextXAlignment.Right, Text = percent(chance), Parent = row })
		end
		local buy = Fenetres.action(giantBody, UDim2.fromOffset(110, 350), UDim2.fromOffset(200, 54), "pink", function()
			ctx.buy("giant")
		end, 26)
		buy.set(ctx.price("giant"), "pink")
	end

	ctx.onState(function()
		draw()
		drawOdds()
	end)
end

return Boutique
