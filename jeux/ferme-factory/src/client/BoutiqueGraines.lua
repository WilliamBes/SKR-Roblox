-- La boutique de graines du marchand : sacs de 1, 5 ou 25 graines, les chances affichées sur
-- demande, puis l'ouverture du sac où chaque graine se retourne et montre sa rareté.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Boutique = require(ReplicatedStorage.Shared.Boutique)
local Config = require(ReplicatedStorage.Shared.Config)
local Marche = require(ReplicatedStorage.Shared.Marche)
local Travail = require(ReplicatedStorage.Shared.Travail)
local Fenetres = require(script.Parent.Fenetres)
local UI = require(script.Parent.Composants)

local BoutiqueGraines = {}

local BAG_WIDTH = 180
local GRID = Vector2.new(520, 300) -- place des graines dans la fenêtre d'ouverture

function BoutiqueGraines.start(ctx: any)
	local fenetres = ctx.fenetres

	local shop = fenetres.create("Graines", ctx.tr("shop_title"), 600, 420, UI.Colors.green)
	local stock = UI.text({ Position = UDim2.fromOffset(20, 36), Size = UDim2.new(1, -40, 0, 30), Text = "", Parent = shop.face })
	local buys: { [number]: Fenetres.Action } = {}
	for i, count in Config.SeedBags do
		local card = Fenetres.card(shop.face, UDim2.fromOffset(20 + (i - 1) * (BAG_WIDTH + 10), 76), UDim2.fromOffset(BAG_WIDTH, 190))
		UI.emoji(card, "🌱", UDim2.new(0.5, 0, 0, 48), 64)
		UI.text({ Position = UDim2.fromOffset(10, 84), Size = UDim2.new(1, -20, 0, 36), Text = "×" .. count, Parent = card })
		local buy = Fenetres.action(card, UDim2.new(0, 12, 1, -62), UDim2.new(1, -24, 0, 50), UI.Colors.green, function()
			ctx.send("buyBag", count)
		end)
		buy.button.Name = "Sac" .. count
		buys[count] = buy
	end

	-- Les chances de chaque rareté, avant d'acheter
	local odds = UI.make("Frame", {
		Name = "Chances",
		Position = UDim2.fromOffset(20, 338),
		Size = UDim2.new(1, -40, 0, 50),
		BackgroundTransparency = 1,
		Visible = false,
		Parent = shop.face,
	})
	for rarity, info in Config.Rarities do
		local chip = UI.make("Frame", {
			Position = UDim2.new((rarity - 1) / #Config.Rarities, 5, 0, 0),
			Size = UDim2.new(1 / #Config.Rarities, -10, 1, 0),
			BackgroundColor3 = UI.rgb(info.color),
			Parent = odds,
		}, { UI.corner(12), UI.stroke(UI.Colors.dark, 2) })
		UI.text({ Position = UDim2.fromOffset(6, 10), Size = UDim2.new(1, -12, 1, -20), Text = ctx.tr("rarity_" .. info.key) .. " " .. Config.SeedOdds[rarity] .. "%", Parent = chip })
	end
	local oddsButton = Fenetres.action(shop.face, UDim2.new(0.5, -90, 0, 280), UDim2.fromOffset(180, 44), UI.Colors.blue, function()
		odds.Visible = not odds.Visible
	end)
	oddsButton.set(ctx.tr("shop_odds"), UI.Colors.blue)
	oddsButton.button.Name = "BoutonChances"

	ctx.onState(function(state)
		stock.Text = ctx.tr("shop_stock", { Travail.seedCount(state), Boutique.seedLimit(Config, state) })
		for count, buy in buys do
			local blocked = Boutique.bagBlock(Config, state, count)
			buy.set(Marche.money(Boutique.bagPrice(Config, count)), if blocked then UI.Colors.grey else UI.Colors.green)
		end
	end)

	----------------------------------------------------------------------------------------------------
	-- Ouverture d'un sac

	local pack = fenetres.create("Sac", ctx.tr("bag_title"), 560, 430, UI.Colors.orange)
	local grid = UI.make("Frame", { Position = UDim2.fromOffset(20, 40), Size = UDim2.fromOffset(GRID.X, GRID.Y), BackgroundTransparency = 1, Parent = pack.face })
	local ok = Fenetres.action(pack.face, UDim2.new(0.5, -90, 1, -70), UDim2.fromOffset(180, 52), UI.Colors.green, function()
		fenetres.open(shop)
	end)
	ok.set(ctx.tr("ui_ok"), UI.Colors.green)
	ok.button.Name = "OK"

	-- La carte se retourne : elle s'écrase, change de face puis reprend sa largeur
	local function reveal(card: Frame, icon: Frame, side: number, rarity: number)
		if not card.Parent then
			return
		end
		TweenService:Create(card, TweenInfo.new(0.1), { Size = UDim2.fromOffset(0, side) }):Play()
		task.wait(0.1)
		local info = Config.Rarities[rarity]
		card.BackgroundColor3 = UI.rgb(info.color)
		UI.setEmoji(icon, "🌱")
		-- Le nom de la rareté ne tient que sur les grandes cartes
		if side >= 80 then
			icon.Position = UDim2.fromScale(0.5, 0.38)
			UI.text({ Position = UDim2.new(0, 4, 1, -28), Size = UDim2.new(1, -8, 0, 22), Text = ctx.tr("rarity_" .. info.key), Parent = card })
		end
		TweenService:Create(card, TweenInfo.new(0.2, Enum.EasingStyle.Back), { Size = UDim2.fromOffset(side, side) }):Play()
	end

	ctx.onEvent("bag", function(seeds: { number })
		grid:ClearAllChildren()
		fenetres.open(pack)
		local count = #seeds
		local columns = math.min(count, 5)
		local rows = math.ceil(count / columns)
		local cell = math.min(170, GRID.X // columns, GRID.Y // rows)
		local side = cell - 10
		for i, rarity in seeds do
			local column, row = (i - 1) % columns, (i - 1) // columns
			local card = UI.make("Frame", {
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromOffset(GRID.X / 2 + (column - (columns - 1) / 2) * cell, GRID.Y / 2 + (row - (rows - 1) / 2) * cell),
				Size = UDim2.fromOffset(side, side),
				BackgroundColor3 = UI.Colors.card,
				Parent = grid,
			}, { UI.corner(side // 6), UI.stroke(UI.Colors.dark, 3) })
			local icon = UI.emoji(card, "❔", UDim2.fromScale(0.5, 0.5), side * 0.55)
			-- Un petit sac se retourne graine par graine, un gros d'un seul coup
			local wait = if count <= 5 then 0.3 + 0.35 * (i - 1) else 0.6
			task.delay(wait, reveal, card, icon, side, rarity)
		end
	end)

	----------------------------------------------------------------------------------------------------
	-- La boutique se ferme quand on s'éloigne du marchand

	local openedAt: Vector3? = nil
	local function position(): Vector3?
		local character = ctx.player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		return if root and root:IsA("BasePart") then root.Position else nil
	end
	ctx.onEvent("seedShop", function()
		openedAt = position()
		odds.Visible = false
		fenetres.open(shop)
	end)
	RunService.Heartbeat:Connect(function()
		if openedAt and (fenetres.isOpen(shop) or fenetres.isOpen(pack)) then
			local here = position()
			if here and (here - openedAt).Magnitude > Config.PromptReach / 2 then
				fenetres.close()
			end
		end
	end)
end

return BoutiqueGraines
