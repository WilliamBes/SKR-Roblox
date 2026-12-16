-- La boutique de l'étal de graines : une section par culture (le blé pour l'instant), où un curseur choisit
-- combien de graines acheter, de 1 à la place qui reste, et les chances affichées sur demande. Puis
-- l'ouverture : chaque graine se retourne et montre sa rareté ; un gros achat montre le total par rareté.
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

local GRID = Vector2.new(520, 300) -- place des graines dans la fenêtre d'ouverture
local TOO_EXPENSIVE = Color3.fromRGB(255, 92, 80)

function BoutiqueGraines.start(ctx: any)
	local fenetres = ctx.fenetres

	local shop = fenetres.create("Graines", ctx.tr("shop_title"), 600, 430, UI.Colors.green)
	local stock = UI.text({ Position = UDim2.fromOffset(20, 36), Size = UDim2.new(1, -40, 0, 30), Text = "", Parent = shop.face })

	----------------------------------------------------------------------------------------------------
	-- Les graines de blé

	local card = Fenetres.card(shop.face, UDim2.fromOffset(20, 76), UDim2.new(1, -40, 0, 196))
	UI.emoji(card, "🌱", UDim2.fromOffset(58, 60), 84)
	UI.text({ Position = UDim2.fromOffset(112, 14), Size = UDim2.fromOffset(240, 34), Text = ctx.tr("shop_wheat"), TextXAlignment = Enum.TextXAlignment.Left, Parent = card })
	local amount = UI.text({
		Name = "Nombre",
		Position = UDim2.fromOffset(112, 52),
		Size = UDim2.fromOffset(240, 46),
		Text = "×1",
		TextColor3 = UI.Colors.cash,
		TextXAlignment = Enum.TextXAlignment.Left,
		Parent = card,
	})
	local wanted = 1 -- graines à acheter
	local room = 1 -- place qui reste
	local buy = Fenetres.action(card, UDim2.new(1, -206, 0, 22), UDim2.fromOffset(190, 72), UI.Colors.green, function()
		ctx.send("buyBag", wanted)
	end)
	buy.button.Name = "Acheter"

	local slider: any
	local function show()
		wanted = math.clamp(wanted, 1, math.max(1, room))
		amount.Text = "×" .. wanted
		local state = ctx.state
		if not state then
			return
		end
		local block = Boutique.bagBlock(Config, state, wanted)
		if block == "room" then
			buy.set(ctx.tr("flows_full"), UI.Colors.grey)
		else
			buy.set(Marche.money(Boutique.bagPrice(Config, wanted)), if block then UI.Colors.grey else UI.Colors.green, if block then TOO_EXPENSIVE else nil)
		end
	end
	local function choose(count: number)
		wanted = count
		show()
		slider.set(if room > 1 then (wanted - 1) / (room - 1) else 1)
	end
	local function slide(value: number)
		wanted = 1 + math.floor(value * (room - 1) + 0.5)
		show()
	end
	-- Le curseur, entre deux boutons pour choisir à une graine près
	slider = UI.slider(card, UDim2.fromOffset(92, 130), UDim2.new(1, -184, 0, 48), 0, UI.Colors.green, slide, slide)
	slider.frame.Name = "CurseurGraines"
	for _, side in { { "Moins", "−", UDim2.fromOffset(16, 130), -1 }, { "Plus", "+", UDim2.new(1, -72, 0, 130), 1 } } do
		local step = Fenetres.action(card, side[3] :: UDim2, UDim2.fromOffset(56, 46), UI.Colors.blue, function()
			choose(wanted + (side[4] :: number))
		end)
		step.button.Name = side[1] :: string
		step.set(side[2] :: string, UI.Colors.blue)
	end

	-- Les chances de chaque rareté, avant d'acheter
	local odds = UI.make("Frame", {
		Name = "Chances",
		Position = UDim2.fromOffset(20, 350),
		Size = UDim2.new(1, -40, 0, 50),
		BackgroundTransparency = 1,
		Visible = false,
		Parent = shop.face,
	})
	local chips: { [number]: TextLabel } = {}
	for rarity, info in Config.Rarities do
		local chip = UI.make("Frame", {
			Position = UDim2.new((rarity - 1) / #Config.Rarities, 5, 0, 0),
			Size = UDim2.new(1 / #Config.Rarities, -10, 1, 0),
			BackgroundColor3 = UI.rgb(info.color),
			Parent = odds,
		}, { UI.corner(12), UI.stroke(UI.Colors.dark, 2) })
		chips[rarity] = UI.text({ Position = UDim2.fromOffset(6, 10), Size = UDim2.new(1, -12, 1, -20), Text = "", Parent = chip })
	end
	local oddsButton = Fenetres.action(shop.face, UDim2.new(0.5, -90, 0, 290), UDim2.fromOffset(180, 44), UI.Colors.blue, function()
		odds.Visible = not odds.Visible
	end)
	oddsButton.set(ctx.tr("shop_odds"), UI.Colors.blue)
	oddsButton.button.Name = "BoutonChances"

	ctx.onState(function(state)
		stock.Text = ctx.tr("shop_stock", { Travail.seedCount(state), Boutique.seedLimit(Config, state) })
		for rarity, info in Config.Rarities do
			chips[rarity].Text = ctx.tr("rarity_" .. info.key) .. " " .. Config.SeedOdds[rarity] .. "%"
		end
		local left = Boutique.seedRoom(Config, state)
		if left ~= room then
			room = left
			choose(wanted)
		else
			show()
		end
	end)

	----------------------------------------------------------------------------------------------------
	-- Ouverture

	local pack = fenetres.create("Sac", ctx.tr("bag_title"), 560, 430, UI.Colors.orange)
	local grid = UI.make("Frame", { Position = UDim2.fromOffset(20, 40), Size = UDim2.fromOffset(GRID.X, GRID.Y), BackgroundTransparency = 1, Parent = pack.face })
	local ok = Fenetres.action(pack.face, UDim2.new(0.5, -90, 1, -70), UDim2.fromOffset(180, 52), UI.Colors.green, function()
		fenetres.open(shop)
	end)
	ok.set(ctx.tr("ui_ok"), UI.Colors.green)
	ok.button.Name = "OK"

	-- La carte se retourne : elle s'écrase, change de face puis reprend sa largeur
	local function reveal(flipped: Frame, icon: Frame, side: number, rarity: number)
		if not flipped.Parent then
			return
		end
		TweenService:Create(flipped, TweenInfo.new(0.1), { Size = UDim2.fromOffset(0, side) }):Play()
		task.wait(0.1)
		local info = Config.Rarities[rarity]
		flipped.BackgroundColor3 = UI.rgb(info.color)
		UI.setEmoji(icon, "🌱")
		-- Le nom de la rareté ne tient que sur les grandes cartes
		if side >= 80 then
			icon.Position = UDim2.fromScale(0.5, 0.38)
			UI.text({ Position = UDim2.new(0, 4, 1, -28), Size = UDim2.new(1, -8, 0, 22), Text = ctx.tr("rarity_" .. info.key), Parent = flipped })
		end
		TweenService:Create(flipped, TweenInfo.new(0.2, Enum.EasingStyle.Back), { Size = UDim2.fromOffset(side, side) }):Play()
	end

	-- Côté et nombre de colonnes qui donnent les plus grandes cartes
	local function layout(count: number): (number, number)
		local best, bestColumns = 0, 1
		for columns = 1, math.min(count, 10) do
			local cell = math.min(170, GRID.X // columns, GRID.Y // math.ceil(count / columns))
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
		local side = cell - (if cell > 80 then 10 else 6)
		for i, rarity in seeds do
			local column, row = (i - 1) % columns, (i - 1) // columns
			local flipped = UI.make("Frame", {
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromOffset(GRID.X / 2 + (column - (columns - 1) / 2) * cell, GRID.Y / 2 + (row - (rows - 1) / 2) * cell),
				Size = UDim2.fromOffset(side, side),
				BackgroundColor3 = UI.Colors.card,
				Parent = grid,
			}, { UI.corner(side // 6), UI.stroke(UI.Colors.dark, 3) })
			local icon = UI.emoji(flipped, "❔", UDim2.fromScale(0.5, 0.5), side * 0.55)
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
				Size = UDim2.fromOffset(width - 16, 230),
				BackgroundColor3 = UI.rgb(info.color),
				Parent = grid,
			}, { UI.corner(22), UI.stroke(UI.Colors.dark, 3) })
			UI.emoji(total, "🌱", UDim2.new(0.5, 0, 0, 62), 88)
			UI.text({ Position = UDim2.fromOffset(8, 116), Size = UDim2.new(1, -16, 0, 56), Text = "×" .. totals[rarity], Parent = total })
			UI.text({ Position = UDim2.fromOffset(8, 182), Size = UDim2.new(1, -16, 0, 32), Text = ctx.tr("rarity_" .. info.key), Parent = total })
			local pop = UI.make("UIScale", { Scale = 0, Parent = total })
			TweenService:Create(pop, TweenInfo.new(0.3, Enum.EasingStyle.Back, Enum.EasingDirection.Out, 0, false, 0.15 + 0.2 * (rarity - 1)), { Scale = 1 }):Play()
		end
	end

	-- seeds : la rareté de chaque graine, ou nil pour un gros achat
	ctx.onEvent("bag", function(totals: { number }, seeds: { number }?)
		grid:ClearAllChildren()
		fenetres.open(pack)
		if seeds then
			showSeeds(seeds)
		else
			showTotals(totals)
		end
	end)

	----------------------------------------------------------------------------------------------------
	-- La boutique se ferme quand on s'éloigne de l'étal

	local openedAt: Vector3? = nil
	local function position(): Vector3?
		local character = ctx.player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		return if root and root:IsA("BasePart") then root.Position else nil
	end
	ctx.onEvent("seedShop", function()
		openedAt = position()
		odds.Visible = false
		choose(1)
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
