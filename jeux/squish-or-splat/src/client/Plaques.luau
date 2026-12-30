-- Plaques au sol : rester un instant dessus agit. Celle de l'étagère achète une place de plus avec l'argent du jeu, tant
-- qu'on y reste, celle de la boutique de blocs ouvre sa fenêtre. Les autres ouvrent la fenêtre d'achat de Roblox.
-- Un article lié à un tirage ouvre d'abord ses chances. Une plaque disparaît quand le joueur ne peut plus l'acheter.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Carte = require(ReplicatedStorage.Shared.Carte)
local Config = require(ReplicatedStorage.Shared.Config)
local Economie = require(ReplicatedStorage.Shared.Economie)
local UI = require(script.Parent.Composants)

local Plaques = {}

local folder = Instance.new("Folder")
folder.Name = "Plaques"

local function disc(model: Model, height: number, diameter: number, at: CFrame, color: Color3, material: Enum.Material?): Part
	local p = Instance.new("Part")
	p.Shape = Enum.PartType.Cylinder
	p.Size = Vector3.new(height, diameter, diameter)
	p.CFrame = at * CFrame.Angles(0, 0, math.pi / 2)
	p.Color = color
	p.Material = material or Enum.Material.SmoothPlastic
	p.Anchored = true
	p.CanCollide = false
	p.CanTouch = false
	p.CanQuery = false
	p.CastShadow = false
	p.Parent = model
	return p
end

-- Le disque, sa jauge, et au-dessus une icône, un nom et un prix. near : enseigne plus petite, pour ne pas cacher l'étagère
local function build(modelName: string, toneName: string, iconName: string, at: CFrame, near: boolean?)
	local tone = UI.Tones[toneName]
	local size = Config.Pads.radius * 2
	local model = Instance.new("Model")
	model.Name = modelName
	local edge = disc(model, 0.3, size + 1, at * CFrame.new(0, 0.1, 0), tone[3])
	disc(model, 0.3, size + 0.3, at * CFrame.new(0, 0.18, 0), Color3.new(1, 1, 1))
	local wide = disc(model, 0.3, size - 0.4, at * CFrame.new(0, 0.24, 0), tone[2])
	local middle = disc(model, 0.3, size * 0.55, at * CFrame.new(0, 0.3, 0), tone[1])
	local fill = disc(model, 0.3, 0.1, at * CFrame.new(0, 0.36, 0), Color3.new(1, 1, 1), Enum.Material.Neon)
	-- Icône, nom et prix au-dessus
	local host = disc(model, 0.1, 0.1, at * CFrame.new(0, if near then 4.5 else 5.4, 0), tone[2])
	host.Transparency = 1
	local gui = UI.make("BillboardGui", { Size = if near then UDim2.fromScale(6, 5.5) else UDim2.fromScale(7, 6.4), LightInfluence = 0, MaxDistance = 85, Parent = host })
	local holder = UI.make("Frame", { Size = UDim2.fromScale(1, 0.58), BackgroundTransparency = 1, Parent = gui })
	local icon = UI.make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1, 1), SizeConstraint = Enum.SizeConstraint.RelativeYY, BackgroundTransparency = 1, Parent = holder })
	UI.setIcon(icon, iconName)
	local name = UI.text({ Position = UDim2.fromScale(0, 0.58), Size = UDim2.fromScale(1, 0.2), Parent = gui })
	local price = UI.text({ Position = UDim2.fromScale(0, 0.78), Size = UDim2.fromScale(1, 0.22), TextColor3 = UI.Colors.cash, Parent = gui })
	return {
		position = at.Position,
		hold = Config.Pads.hold,
		name = name,
		price = price,
		paint = function(newTone: string)
			local colors = UI.Tones[newTone]
			edge.Color, wide.Color, middle.Color = colors[3], colors[2], colors[1]
		end,
		model = model,
		fill = fill,
		icon = icon,
		gui = gui,
		time = 0,
		ready = true,
	}
end

-- Le bouton de l'étagère : une place de plus à chaque remplissage de la jauge
local function shelfPad(ctx: any, slot: number): any
	local pad: any = build("BoutonEtagere", "go", "up", Carte.upgrade(slot), true)
	pad.hold = Config.Pads.upgradeHold
	pad.repeats = true
	local function cost(): number?
		return Economie.cost(Config, ctx.state, "shelf")
	end
	pad.shown = function(): boolean
		return ctx.state.tutorial == 0 or ctx.state.tutorial > 5
	end
	pad.usable = function(): boolean
		local price = cost()
		return price ~= nil and ctx.state.money >= price
	end
	pad.act = function()
		ctx.send("upgrade", "shelf")
	end
	pad.write = function()
		local price, lock = cost(), Economie.lock(Config, ctx.state, "shelf")
		pad.name.Text = ctx.tr("up_shelf") .. " +1"
		pad.price.Text = if price then ctx.money(price) elseif lock then ctx.tr("lock_rebirth", { lock }) else ctx.tr("ui_max")
		local rich = pad.usable()
		UI.paint(pad.price, if rich then UI.Colors.cash else Color3.fromHex("ffc4cc"))
		pad.paint(if rich then "go" else "off")
	end
	return pad
end

function Plaques.start(ctx: any)
	folder.Parent = workspace
	local pads = {}
	local function add(key: string, at: CFrame)
		local item = Config.Passes[key] or Config.Products[key]
		local pad: any = build("Plaque_" .. key, item.tone, item.icon, at)
		-- Rien à vendre pendant le tutoriel
		pad.shown = function(): boolean
			return ctx.state.tutorial == 0 and ctx.canBuy(key)
		end
		pad.usable = function(): boolean
			return true
		end
		pad.act = function()
			ctx.sound("select")
			ctx.offer(key)
		end
		pad.write = function()
			pad.name.Text = ctx.tr("shop_" .. key)
			pad.price.Text = ctx.price(key)
		end
		pad.write()
		table.insert(pads, pad)
		return pad
	end
	for _, spec in Config.Pads.plaza do
		add(spec[1], Carte.pad(spec[2]))
	end
	for _, spec in Config.Pads.machine do
		add(spec[1], Carte.capsules() * CFrame.new(spec[2], 0, spec[3]))
	end
	-- La boutique de blocs : sa plaque ouvre la fenêtre des blocs
	local shop: any = build("Plaque_blocs", "mint", "question", Carte.blockShop() * CFrame.new(0, 0.6, Config.BlockShop.pad), true)
	shop.shown = function(): boolean
		return ctx.state.tutorial == 0
	end
	shop.usable = function(): boolean
		return true
	end
	shop.act = function()
		ctx.sound("select")
		ctx.openBlocks()
	end
	-- Un seul mot, au ras du comptoir : plus haut, il cacherait le vendeur
	shop.icon.Visible = false
	shop.price.Visible = false
	shop.gui.StudsOffset = Vector3.new(0, -1.6, 0)
	shop.write = function()
		shop.name.Text = ctx.tr("ui_allBlocks")
	end
	shop.write()
	table.insert(pads, shop)
	-- Celles du stand attendent de savoir où il est
	local mine: any = nil
	local function refresh()
		local state = ctx.state
		if not state then
			return
		end
		local slot = ctx.player:GetAttribute("Stand")
		if not mine and slot then
			mine = shelfPad(ctx, slot)
			table.insert(pads, mine)
			for _, spec in Config.Pads.stand do
				add(spec[1], Carte.stand(slot) * CFrame.new(spec[2], 0, spec[3]))
			end
		end
		if mine then
			mine.write()
		end
		for _, pad in pads do
			pad.model.Parent = if pad.shown() then folder else nil
		end
	end
	ctx.onState(refresh)
	local function rewrite()
		for _, pad in pads do
			pad.write()
		end
	end
	ctx.onLanguage(rewrite)
	ctx.onPrices(rewrite)

	RunService.Heartbeat:Connect(function(dt)
		local root = ctx.player.Character and ctx.player.Character.PrimaryPart
		if not root then
			return
		end
		for _, pad in pads do
			if not pad.model.Parent then
				continue
			end
			pad.icon.Position = UDim2.fromScale(0.5, 0.5 + math.sin(os.clock() * 2.4 + pad.position.X) * 0.05)
			local offset = root.Position - pad.position
			local on = Vector3.new(offset.X, 0, offset.Z).Magnitude < Config.Pads.radius and math.abs(offset.Y) < 8
			if not on then
				pad.ready = true
			end
			pad.time = if on and pad.ready and pad.usable() and not ctx.fenetres.any() then pad.time + dt else 0
			local part = math.min(1, pad.time / pad.hold)
			local size = math.max(0.1, part * Config.Pads.radius * 2 - 0.4)
			if pad.fill.Size.Y ~= size then
				pad.fill.Size = Vector3.new(0.3, size, size)
			end
			if part >= 1 then
				-- Une seule fois par passage, sauf le bouton de l'étagère, qui recommence
				pad.ready = pad.repeats == true
				pad.time = 0
				pad.act()
			end
		end
	end)
end

return Plaques
