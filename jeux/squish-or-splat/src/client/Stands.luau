-- Dessine les six stands d'après ce que le serveur raconte : presse, blocs, jouet en cours, étagères, vote du public.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Format = require(ReplicatedStorage.Commun.Format)
local Carte = require(ReplicatedStorage.Shared.Carte)
local Config = require(ReplicatedStorage.Shared.Config)
local Jouets = require(ReplicatedStorage.Shared.Jouets)
local UI = require(script.Parent.Composants)
local Effets = require(script.Parent.Effets)
local ModeleBloc = require(script.Parent.ModeleBloc)
local ModeleJouet = require(script.Parent.ModeleJouet)
local ModelePresse = require(script.Parent.ModelePresse)
local Portes = require(script.Parent.Portes)

local Stands = {}

local BLOCK_SCALE, TOY_SCALE, SHELF_SCALE = 1.0, 1.5, 0.82
local SHELF_TALL, SHELF_WIDE = 2.75, 2.95 -- place d'un jouet entre deux planches
local BLOCK_HEIGHT, TOY_HEIGHT = 4, 4.6 -- hauteurs, à l'échelle 1
local BEAM_SECONDS = 14 -- rayon de lumière du jouet secret
local HOP_EVERY = 0.45 -- un jouet de l'étagère saute, à tour de rôle

local folder: Folder
local views: { [number]: any } = {}
local ctx: any

local function rarityColor(r: number): Color3
	return UI.rgb(Config.Rarities[r].color)
end
Stands.rarityColor = rarityColor

-- fn(part de 0 à 1) à chaque image pendant `seconds` ; s'arrête si le stand a changé d'animation
local function animate(view: any, seconds: number, fn: (number) -> ())
	view.run += 1
	local run = view.run
	local started = os.clock()
	while view.run == run and view.alive do
		local t = math.min(1, (os.clock() - started) / seconds)
		fn(t)
		if t >= 1 then
			return true
		end
		RunService.RenderStepped:Wait()
	end
	return false
end

local function easeBack(t: number): number
	local c = 2.2
	return 1 + (c + 1) * (t - 1) ^ 3 + c * (t - 1) ^ 2
end

local function clearBlocks(view: any)
	for _, block in view.blocks do
		block.pate:destroy()
		if block.hit then
			block.hit:Destroy()
		end
	end
	view.blocks = {}
end

local function clearToy(view: any)
	if view.toy then
		view.toy.pate:destroy()
		view.toy = nil
	end
	if view.label then
		view.label:Destroy()
		view.label = nil
	end
end

local function bedCFrame(view: any): CFrame
	return Carte.press(view.slot) * CFrame.new(0, ModelePresse.BED, 0)
end

-- Étiquette au-dessus du jouet de la presse : nom, rareté et gain
local function showLabel(view: any, toy: any)
	if view.label then
		view.label:Destroy()
	end
	local host = Instance.new("Part")
	host.Anchored = true
	host.CanCollide = false
	host.CanQuery = false
	host.Transparency = 1
	host.Size = Vector3.one
	host.CFrame = bedCFrame(view) * CFrame.new(0, 7.6, -5)
	host.Parent = folder
	local gui = UI.make("BillboardGui", { Size = UDim2.fromScale(15, 4.4), LightInfluence = 0, MaxDistance = 110, Parent = host })
	UI.text({ Size = UDim2.fromScale(1, 0.5), Text = Jouets.name(toy.f, toy.r), Parent = gui })
	local rarity = UI.text({ Position = UDim2.fromScale(0, 0.52), Size = UDim2.fromScale(1, 0.42), Text = "", TextColor3 = rarityColor(toy.r), Parent = gui })
	local line = rarity:FindFirstChildOfClass("UIStroke") :: UIStroke
	line.Enabled = true
	line.Color = if toy.r == Config.MaxRarity then Color3.fromHex("ff8af0") else UI.Colors.outline
	local name = ctx.tr("rarity_" .. Config.Rarities[toy.r].key)
	name = if toy.s then ctx.tr("var_" .. toy.s) .. " · " .. name else name
	rarity.Text = if toy.flat then ctx.tr("toy_pancake") .. " · " .. name else name
	view.label = host
end

local function setToy(view: any, toy: any)
	if view.toy then
		view.toy.pate:destroy()
	end
	local pate = ModeleJouet.build(toy.f, toy.r, toy.flat, not view.mine, toy.s)
	pate.model.Parent = folder
	view.toy = { pate = pate, data = toy }
	showLabel(view, toy)
end

----------------------------------------------------------------------------------------------------
-- Étagères

-- Taille d'un jouet sur l'étagère : les plus grands sont réduits pour ne pas traverser la planche du dessus
local function shelfScale(pate: any): number
	ModeleJouet.pose(pate, CFrame.identity, 1)
	local top, wide = 0, 0
	for _, piece in pate.pieces do
		local cf, half = piece.part.CFrame, piece.part.Size / 2
		top = math.max(top, cf.Y + math.abs(cf.XVector.Y) * half.X + math.abs(cf.YVector.Y) * half.Y + math.abs(cf.ZVector.Y) * half.Z)
		wide = math.max(wide, math.abs(cf.X) + math.abs(cf.XVector.X) * half.X + math.abs(cf.YVector.X) * half.Y + math.abs(cf.ZVector.X) * half.Z)
	end
	return math.min(SHELF_SCALE, SHELF_TALL / math.max(0.1, top), SHELF_WIDE / math.max(0.1, wide * 2))
end

-- Étiquette de prix sur le bord de la planche : ce que le jouet rapporte par seconde
local function priceTag(view: any, index: number, toy: any): any
	local rarity = toy.r
	local variant = toy.s and UI.rgb(Config.Variants[toy.s].color)
	local host = Instance.new("Part")
	host.Name = "Gain"
	host.Anchored = true
	host.CanCollide = false
	host.CanQuery = false
	host.CanTouch = false
	host.CastShadow = false
	host.Material = Enum.Material.SmoothPlastic
	host.Color = if rarity == Config.MaxRarity then Color3.fromHex("ff8af0") else rarityColor(rarity)
	host.Size = Vector3.new(3, 1.25, 0.16)
	host.CFrame = Carte.shelf(view.slot, index) * CFrame.new(0, -0.5, -1.92)
	local gui = UI.make("SurfaceGui", { Face = Enum.NormalId.Front, SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud, PixelsPerStud = 50, LightInfluence = 0, MaxDistance = 90, Parent = host })
	local back = UI.make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(1, -10, 1, -10), BackgroundColor3 = if variant then variant:Lerp(Color3.new(), 0.45) else Color3.fromHex("2b1650"), BorderSizePixel = 0, Parent = gui })
	if variant then
		UI.make("UIStroke", { Color = variant, Thickness = 5, Parent = back })
	end
	UI.make("UICorner", { CornerRadius = UDim.new(0, 10), Parent = back })
	local label = UI.text({ AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(1, -8, 1, -4), Text = "", Max = 40, TextColor3 = UI.Colors.cash, Parent = back })
	return { host = host, label = label }
end

local function setGains(view: any)
	for _, entry in view.shelf do
		local gain = entry.v * (view.mult or 1)
		-- Au tout début, un jouet peut rapporter moins d'un dollar : jamais « $0 »
		entry.tag.label.Text = "+" .. (if gain < 10 then "$" .. string.format("%.1f", math.max(0.1, gain)) else ctx.money(gain)) .. "/s"
	end
end

local function placeShelf(view: any, index: number, entry: any, scale: number, lift: number?, spin: number?)
	local cf = Carte.shelf(view.slot, index) * CFrame.new(0, lift or 0, 0) * CFrame.Angles(0, spin or 0, 0)
	ModeleJouet.pose(entry.pate, cf, entry.scale * scale)
end

local function setShelf(view: any, list: { any })
	local delayed = view.ready
	for index = 1, Config.ShelfMax do
		local toy = list[index]
		local key = if toy then toy.f .. "." .. toy.r .. "." .. tostring(toy.flat == true) .. (toy.s or "") else nil
		local entry = view.shelf[index]
		if (entry and entry.key) ~= key or (toy and entry and entry.v ~= toy.v) then
			if entry then
				entry.pate:destroy()
				entry.tag.host:Destroy()
				view.shelf[index] = nil
			end
			if toy then
				local pate = ModeleJouet.build(toy.f, toy.r, toy.flat, not view.mine, toy.s)
				local new = { key = key, v = toy.v, pate = pate, scale = shelfScale(pate), tag = priceTag(view, index, toy), busy = true }
				view.shelf[index] = new
				task.spawn(function()
					if delayed then
						task.wait(0.4)
					end
					if view.shelf[index] ~= new or not view.alive then
						return
					end
					placeShelf(view, index, new, 1)
					new.pate.model.Parent = folder
					new.tag.host.Parent = folder
					if delayed then
						local started = os.clock()
						while view.shelf[index] == new and os.clock() - started < 0.3 do
							placeShelf(view, index, new, math.max(0.05, easeBack((os.clock() - started) / 0.3)))
							RunService.RenderStepped:Wait()
						end
						if view.shelf[index] == new then
							placeShelf(view, index, new, 1)
						end
					end
					new.busy = false
				end)
			end
		end
	end
	view.list = list
	setGains(view)
end

-- Places ouvertes : une petite porte ferme les autres. Un jouet déjà posé garde la sienne ouverte (pass coupé).
local function setDoors(view: any)
	local open = math.max(view.slots or Config.ShelfStart, #view.list)
	local before = view.open
	if before == open then
		return
	end
	view.open = open
	view.doors:set(open, view.ready)
	if view.mine and view.ready and before and open > before then
		local at = Carte.shelf(view.slot, open).Position + Vector3.new(0, 1.6, 0)
		Effets.sparkle(at, UI.Colors.cash, 1)
		Effets.float(at + Vector3.new(0, 1.5, 0), ctx.tr("up_shelf") .. " +" .. open - before, UI.Colors.cash, 1)
	end
end

-- Sur son propre stand, les jouets sautent à tour de rôle en lâchant leur gain
local function hop(view: any)
	local index = view.hop % math.max(1, #view.list) + 1
	view.hop = index
	local entry = view.shelf[index]
	if not entry or entry.busy then
		return
	end
	entry.busy = true
	local state = ctx.state
	local total = 0
	for _, toy in view.list do
		total += toy.v
	end
	if state and total > 0 and #view.list > 0 then
		local amount = state.income * entry.v / total * HOP_EVERY * #view.list
		if amount >= 1 then
			Effets.float(Carte.shelf(view.slot, index).Position + Vector3.new(0, 2.6, 0), "+$" .. Format.number(amount), UI.Colors.cash, 0.42)
		end
	end
	local started = os.clock()
	while view.shelf[index] == entry and view.alive do
		local t = (os.clock() - started) / 0.4
		if t >= 1 then
			break
		end
		placeShelf(view, index, entry, 1 + math.sin(t * math.pi) * 0.04, math.sin(t * math.pi) * 0.3, math.sin(t * 2 * math.pi) * 0.25)
		RunService.RenderStepped:Wait()
	end
	if view.shelf[index] == entry and view.alive then
		placeShelf(view, index, entry, 1)
		entry.busy = false
	end
end

----------------------------------------------------------------------------------------------------
-- Blocs et presse

local function setBlocks(view: any, blocks: { any })
	clearBlocks(view)
	clearToy(view)
	for index, info in blocks do
		local pate = ModeleBloc.build(info.kind, info.family)
		local block: any = { pate = pate, info = info, index = index }
		view.blocks[index] = block
		if view.mine then
			-- Toucher un bloc le choisit
			local hit = Instance.new("Part")
			hit.Name = "Choix" .. index
			hit.Size = Vector3.new(5.5, 6, 5.5)
			hit.CFrame = Carte.block(view.slot, index) * CFrame.new(0, 2.5, 0)
			hit.Transparency = 1
			hit.Anchored = true
			hit.CanCollide = false
			local click = Instance.new("ClickDetector")
			click.MaxActivationDistance = 80
			click.MouseClick:Connect(function()
				if ctx.selectBlock then
					ctx.selectBlock(index)
				end
			end)
			click.Parent = hit
			hit.Parent = folder
			block.hit = hit
		end
		pate.model.Parent = folder
	end
	view.blocksAt = os.clock()
end

-- Les blocs respirent ; celui qui est choisi saute sur place
local function poseBlocks(view: any, now: number)
	for index, block in view.blocks do
		local age = now - view.blocksAt - index * 0.07
		local arrive = math.clamp(age / 0.35, 0, 1)
		local selected = view.mine and view.selected == index
		local wave = math.sin(now * (if selected then 9 else 3) + index)
		local squash = wave * (if selected then 0.09 else 0.035)
		local lift = if selected then math.max(0, math.sin(now * 9 + index)) * 0.7 else 0
		local cf = Carte.block(view.slot, index) * CFrame.new((1 - arrive) * 16, lift, 0) * CFrame.Angles(0, if selected then math.sin(now * 4) * 0.15 else 0, 0)
		local scale = BLOCK_SCALE * (if selected then 1.12 else 1) * math.max(0.02, arrive)
		block.pate:pose(cf, scale, 1 - squash * 0.6, 1 + squash, 1 - squash * 0.6)
	end
end

local ANIM = {}

function ANIM.choose(view: any, info: any)
	local chosen = view.blocks[info.index]
	if chosen then
		view.blocks[info.index] = nil
		if chosen.hit then
			chosen.hit:Destroy()
		end
	end
	view.chosen = chosen
	view.from = Carte.block(view.slot, info.index)
	-- Les deux autres rentrent sous terre
	for index, block in view.blocks do
		view.blocks[index] = nil
		if block.hit then
			block.hit:Destroy()
		end
		task.spawn(function()
			local started = os.clock()
			while os.clock() - started < 0.2 do
				block.pate:pose(Carte.block(view.slot, index), math.max(0.02, 1 - (os.clock() - started) / 0.2), 1, 1, 1)
				RunService.RenderStepped:Wait()
			end
			block.pate:destroy()
		end)
	end
end

-- La plaque descend, l'objet gonfle, tremble et s'écrase. pose(cframe, largeur, hauteur)
local function squeeze(view: any, seconds: number, height: number, jump: CFrame?, pose: (CFrame, number, number) -> ())
	local bed = bedCFrame(view)
	local slammed = false
	return animate(view, seconds, function(t)
		local start = 0
		if jump then
			start = 0.24
			if t < start then
				local k = t / start
				local place = jump:Lerp(bed, k)
				pose(place + Vector3.new(0, math.sin(k * math.pi) * 5, 0), 1 - math.sin(k * math.pi) * 0.12, 1 + math.sin(k * math.pi) * 0.2)
				view.press.set(ModelePresse.OPEN)
				return
			end
		end
		local k = (t - start) / (1 - start)
		local contact = 0.34 -- la plaque touche l'objet
		if k < contact then
			local d = (k / contact) ^ 2
			view.press.set(ModelePresse.OPEN + (ModelePresse.BED + height - ModelePresse.OPEN) * d)
			local fear = math.sin(os.clock() * 40) * 0.03 * d
			pose(bed, 1 + fear, 1 - fear)
			return
		end
		if not slammed then
			slammed = true
			if view.mine then
				ctx.sound("hit")
				Effets.shake(0.35)
			end
		end
		-- Résiste un peu, puis cède d'un coup
		local d = (k - contact) / (1 - contact)
		local crush = 0.45 * d + 0.4 * d ^ 5
		local wobble = math.sin(os.clock() * 55) * 0.05 * d
		local sy = 1 - crush + wobble * 0.3
		view.press.set(ModelePresse.BED + height * sy)
		pose(bed, 1 + crush * 0.75 + wobble, sy)
	end)
end

function ANIM.press(view: any, info: any)
	if view.label then
		view.label:Destroy()
		view.label = nil
	end
	if view.mine then
		ctx.zoom(true)
	end
	local seconds = info.seconds * 0.97 -- finit juste avant la réponse du serveur
	if info.number == 1 and view.chosen then
		local pate = view.chosen.pate
		squeeze(view, seconds, BLOCK_HEIGHT * 1.2, view.from, function(cf, sx, sy)
			pate:pose(cf, 1.2, sx, sy, sx)
		end)
	elseif view.toy then
		local toy = view.toy
		squeeze(view, seconds, TOY_HEIGHT * TOY_SCALE * toy.pate.size, nil, function(cf, sx, sy)
			if view.toy == toy then
				toy.pate:pose(cf, TOY_SCALE, sx, sy, sx)
			end
		end)
	end
end

-- La presse remonte et le jouet jaillit
local function reveal(view: any, toy: any, power: number)
	local bed = bedCFrame(view)
	setToy(view, toy)
	local shown = view.toy
	local from = view.press.height
	local center = bed.Position + Vector3.new(0, 3, 0)
	if view.mine then
		Effets.shake(0.7 + power * 0.25)
		ctx.zoom(false)
	end
	animate(view, 0.55, function(t)
		view.press.set(from + (ModelePresse.OPEN - from) * math.min(1, t * 1.7) ^ 0.6)
		if view.toy == shown then
			local grow = math.max(0.05, easeBack(t))
			local wobble = math.sin(t * 18) * (1 - t) * 0.22
			if toy.flat then
				ModeleJouet.pose(shown.pate, bed, TOY_SCALE * (0.8 + 0.2 * grow), true)
			else
				shown.pate:pose(bed * CFrame.new(0, math.sin(t * math.pi) * 1.6, 0) * CFrame.Angles(0, (1 - t) * 4, 0), TOY_SCALE * grow, 1 - wobble, 1 + wobble, 1 - wobble)
			end
		end
	end)
	return center
end

-- Le jouet vient de sortir énorme, doré ou arc-en-ciel : une fête à part
local function celebrate(view: any, info: any)
	if not info.special then
		return
	end
	local variant = Config.Variants[info.toy.s]
	local color = UI.rgb(variant.color)
	local center = bedCFrame(view).Position + Vector3.new(0, 4, 0)
	Effets.sparkle(center, color, if view.mine then 3 else 1)
	Effets.confetti(center, if view.mine then 3 else 1)
	if view.mine then
		ctx.sound("level", 1.3)
		ctx.flash(color)
		Effets.float(center + Vector3.new(0, 8, 0), ctx.tr("var_" .. info.toy.s) .. "!  x" .. variant.value, color, 1.8)
	end
end

-- Le jouet secret : la plus grande fête du jeu, avec un rayon de lumière que tout le serveur voit
local function secretParty(view: any, toy: any)
	local color = rarityColor(toy.r)
	local bed = bedCFrame(view).Position
	local beam = Instance.new("Part")
	beam.Name = "RayonSecret"
	beam.Shape = Enum.PartType.Cylinder
	beam.Size = Vector3.new(400, 9, 9)
	beam.CFrame = CFrame.new(bed + Vector3.new(0, 205, 0)) * CFrame.Angles(0, 0, math.pi / 2)
	beam.Color = color
	beam.Material = Enum.Material.Neon
	beam.Transparency = 0.35
	beam.Anchored = true
	beam.CanCollide = false
	beam.CanQuery = false
	beam.CanTouch = false
	beam.CastShadow = false
	beam.Parent = folder
	TweenService:Create(beam, TweenInfo.new(BEAM_SECONDS, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Transparency = 1, Size = Vector3.new(400, 1, 1) }):Play()
	task.delay(BEAM_SECONDS, beam.Destroy, beam)
	if view.mine then
		task.spawn(ctx.big, ctx.tr("secret_title"), Jouets.name(toy.f, toy.r), color)
	end
	for i = 1, 6 do
		local hue = Color3.fromHSV(i / 6, 0.7, 1)
		Effets.confetti(bed + Vector3.new(0, 3 + i, 0), if view.mine then 3 else 1.2)
		Effets.sparkle(bed + Vector3.new(0, 5, 0), hue, if view.mine then 3 else 1)
		Effets.wave(bed + Vector3.new(0, 0.3, 0), hue, 24 + i * 14)
		if view.mine then
			ctx.flash(hue)
			ctx.sound("level", 0.8 + i * 0.12)
			Effets.shake(1.2)
		end
		task.wait(0.28)
	end
end

-- Le jouet de la semaine : une fête plus courte, sans rayon
local function weeklyParty(view: any, toy: any)
	local color = rarityColor(toy.r)
	local bed = bedCFrame(view).Position
	if view.mine then
		task.spawn(ctx.big, ctx.tr("week_title"), Jouets.name(toy.f, toy.r), color)
	end
	for i = 1, 3 do
		local hue = Color3.fromHSV(i / 18, 0.75, 1)
		Effets.confetti(bed + Vector3.new(0, 3 + i, 0), if view.mine then 3 else 1)
		Effets.sparkle(bed + Vector3.new(0, 5, 0), hue, if view.mine then 2 else 1)
		Effets.wave(bed + Vector3.new(0, 0.3, 0), hue, 22 + i * 12)
		if view.mine then
			ctx.flash(hue)
			ctx.sound("level", 0.9 + i * 0.12)
		end
		task.wait(0.3)
	end
end

function ANIM.pop(view: any, info: any)
	if view.chosen then
		view.chosen.pate:destroy()
		view.chosen = nil
	end
	local center = bedCFrame(view).Position + Vector3.new(0, 3, 0)
	local block = Config.Blocks[info.block.kind]
	Effets.splash(center, UI.rgb(block.color), if view.mine then 16 else 7)
	Effets.confetti(center, if view.mine then 1 + info.toy.r * 0.25 else 0.6)
	Effets.wave(center - Vector3.new(0, 2.7, 0), rarityColor(info.toy.r), 26)
	if view.mine then
		ctx.sound("slam")
		ctx.sound("good")
		if info.cash >= 1 then
			Effets.float(center + Vector3.new(0, 1, 0), "+$" .. Format.number(info.cash), UI.Colors.cash, 1)
		end
	end
	celebrate(view, info)
	if info.toy.r == Config.Secret.rarity then
		task.spawn(secretParty, view, info.toy)
	elseif info.toy.r == Config.Weekly.rarity then
		task.spawn(weeklyParty, view, info.toy)
	end
	reveal(view, info.toy, info.toy.r)
end

function ANIM.up(view: any, info: any)
	local center = bedCFrame(view).Position + Vector3.new(0, 3, 0)
	Effets.sparkle(center, rarityColor(info.toy.r), if view.mine then 2 else 1)
	Effets.confetti(center, if view.mine then 1 + info.toy.r * 0.4 else 0.8)
	Effets.wave(center - Vector3.new(0, 2.7, 0), rarityColor(info.toy.r), 34)
	if view.mine then
		ctx.sound("slam")
		-- Le son monte avec la série
		ctx.sound("level", 1 + Config.Streak.pitch * (math.min(info.streak, Config.Streak.max) - 1))
		ctx.flash(rarityColor(info.toy.r))
		if info.cash >= 1 then
			Effets.float(center + Vector3.new(0, 1, 0), (if info.streak > 1 then "x" .. info.streak .. "  " else "") .. "+$" .. Format.number(info.cash), UI.Colors.cash, 1 + 0.08 * math.min(info.streak, Config.Streak.max))
		end
	end
	celebrate(view, info)
	reveal(view, info.toy, info.toy.r + 1)
end

function ANIM.splat(view: any, info: any)
	local center = bedCFrame(view).Position + Vector3.new(0, 1, 0)
	Effets.splash(center, UI.rgb(Jouets.Families[info.toy.f].color), if view.mine then 26 else 10)
	Effets.wave(center, UI.rgb(Jouets.Families[info.toy.f].second), 30)
	Effets.float(center + Vector3.new(0, 7, 0), ctx.tr("splat"), Color3.fromHex("ff5f6f"), 2.2)
	if view.mine then
		ctx.sound("splat")
		ctx.sound("bad")
	end
	reveal(view, info.toy, 3)
end

-- Le jouet s'envole vers sa place
function ANIM.store(view: any, info: any)
	if info.from then
		return
	end
	local toy = view.toy
	if not toy then
		return
	end
	view.toy = nil
	if view.label then
		view.label:Destroy()
		view.label = nil
	end
	if view.mine then
		ctx.sound(if info.slot then "keep" else "coin")
	end
	local from = bedCFrame(view)
	local to = if info.slot then Carte.shelf(view.slot, info.slot) else from * CFrame.new(0, -2, 0)
	local small = if info.slot then shelfScale(toy.pate) else 0.05
	-- Fusion : deux jumeaux quittent l'étagère et le rejoignent
	local twins = {}
	if info.fused then
		for n = 1, Config.Fusion.count - 1 do
			local pate = ModeleJouet.build(info.toy.f, info.toy.r, info.toy.flat, true, info.toy.s)
			twins[n] = { pate = pate, from = to * CFrame.new(if n % 2 == 0 then 5 else -5, 3, -4) }
			pate.model.Parent = folder
		end
	end
	local started = os.clock()
	while view.alive do
		local t = (os.clock() - started) / 0.4
		if t >= 1 then
			break
		end
		local scale = TOY_SCALE + (small - TOY_SCALE) * t
		ModeleJouet.pose(toy.pate, from:Lerp(to, t) + Vector3.new(0, math.sin(t * math.pi) * 6, 0), scale)
		for _, twin in twins do
			ModeleJouet.pose(twin.pate, twin.from:Lerp(to, t * t) * CFrame.Angles(0, t * 8, 0), SHELF_SCALE)
		end
		RunService.RenderStepped:Wait()
	end
	toy.pate:destroy()
	for _, twin in twins do
		twin.pate:destroy()
	end
	if info.fused and view.alive then
		local color = if info.fused.s then UI.rgb(Config.Variants[info.fused.s].color) else rarityColor(info.fused.r)
		local center = to.Position + Vector3.new(0, 1.5, 0)
		Effets.sparkle(center, color, if view.mine then 2 else 0.7)
		if view.mine then
			Effets.confetti(center, 1)
			ctx.flash(color)
		end
	end
end

----------------------------------------------------------------------------------------------------
-- Vote du public et panneau du nom

local function buildSign(view: any)
	local host = Instance.new("Part")
	host.Name = "Panneau"
	host.Anchored = true
	host.CanCollide = false
	host.CanQuery = false
	host.Transparency = 1
	host.Size = Vector3.new(ModelePresse.SIGN.X, ModelePresse.SIGN.Y, 0.1)
	host.CFrame = Carte.press(view.slot) * CFrame.new(0, 18.7, -2.62)
	host.Parent = folder
	local gui = UI.make("SurfaceGui", { Face = Enum.NormalId.Front, SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud, PixelsPerStud = 40, LightInfluence = 0, Parent = host })
	view.sign = host
	view.nameLabel = UI.text({ AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.92, 0.8), Text = "", Max = 90, Parent = gui })
end

local function setChoice(view: any, choice: any)
	if view.vote then
		if not choice then
			view.vote.host:Destroy()
			view.vote = nil
			return
		end
	elseif choice then
		local host = Instance.new("Part")
		host.Anchored = true
		host.CanCollide = false
		host.CanQuery = false
		host.Transparency = 1
		host.Size = Vector3.one
		host.CFrame = Carte.press(view.slot) * CFrame.new(0, 24.5, 0)
		host.Parent = folder
		local gui = UI.make("BillboardGui", { Size = UDim2.fromScale(17, 3), LightInfluence = 0, MaxDistance = 140, Parent = host })
		local keep = UI.pill({ Size = UDim2.fromScale(0.48, 0.9), Parent = gui }, "", "go")
		local press = UI.pill({ Position = UDim2.fromScale(0.52, 0), Size = UDim2.fromScale(0.48, 0.9), Parent = gui }, "", "orange")
		view.vote = { host = host, gui = gui, keep = keep, press = press }
	else
		return
	end
	view.vote.gui.Enabled = choice.keep + choice.press > 0
	view.vote.keep.set(ctx.tr("ui_keep") .. " " .. choice.keep)
	view.vote.press.set(ctx.tr("ui_press") .. " " .. choice.press)
end

local function setName(view: any)
	if view.nameLabel then
		view.nameLabel.Text = (if view.crown then "👑 " else "") .. (if view.vip then "VIP  " else "") .. (view.name or "")
	end
end

----------------------------------------------------------------------------------------------------

local function remove(slot: number)
	local view = views[slot]
	if not view then
		return
	end
	views[slot] = nil
	view.alive = false
	clearBlocks(view)
	clearToy(view)
	if view.chosen then
		view.chosen.pate:destroy()
	end
	setChoice(view, nil)
	for _, entry in view.shelf do
		entry.pate:destroy()
		entry.tag.host:Destroy()
	end
	view.doors:destroy()
	if view.press then
		view.press.model:Destroy()
	end
	if view.sign then
		view.sign:Destroy()
	end
end

local function apply(slot: number, fields: any)
	if fields.owner == 0 then
		remove(slot)
		return
	end
	local view = views[slot]
	if not view then
		if not fields.owner then
			return -- la suite arrivera avec l'état complet
		end
		view = { slot = slot, alive = true, run = 0, blocks = {}, blocksAt = 0, shelf = {}, list = {}, hop = 0, selected = 1, rebirths = 0, vip = false, ready = false }
		view.mine = fields.owner == ctx.player.UserId
		views[slot] = view
		view.doors = Portes.new(slot, folder, view.mine)
		buildSign(view)
	end
	if fields.name then
		view.name = fields.name
	end
	if fields.rebirths ~= nil or fields.vip ~= nil or not view.press then
		local before = view.press
		view.rebirths = if fields.rebirths ~= nil then fields.rebirths else view.rebirths
		view.vip = if fields.vip ~= nil then fields.vip else view.vip
		if before then
			before.model:Destroy()
		end
		view.press = ModelePresse.build(view.rebirths, view.vip, Carte.press(slot))
		view.press.model.Parent = folder
		setName(view)
	end
	if fields.crown ~= nil then
		view.crown = fields.crown
		setName(view)
	end
	if fields.mult then
		view.mult = fields.mult
		setGains(view)
	end
	if fields.shelf then
		setShelf(view, fields.shelf)
	end
	if fields.slots then
		view.slots = fields.slots
	end
	if fields.slots or fields.shelf then
		setDoors(view)
	end
	if fields.blocks then
		view.run += 1
		view.press.set(ModelePresse.OPEN)
		if view.chosen then
			view.chosen.pate:destroy()
			view.chosen = nil
		end
		setBlocks(view, fields.blocks)
	end
	-- Arrivé en cours de partie : le jouet déjà sous la presse
	if fields.toy and not view.ready then
		setToy(view, fields.toy)
		ModeleJouet.pose(view.toy.pate, bedCFrame(view), TOY_SCALE, true)
	end
	if fields.choice ~= nil then
		setChoice(view, fields.choice)
	end
	view.ready = true
end

-- Stand d'un autre joueur où l'on peut voter, le plus proche
function Stands.voting(position: Vector3): number?
	local best, distance = nil, Config.Press.voteReach - 5
	for slot, view in views do
		if view.vote and not view.mine then
			local d = (Carte.stand(slot).Position - position).Magnitude
			if d < distance then
				best, distance = slot, d
			end
		end
	end
	return best
end

function Stands.mine(): any
	for _, view in views do
		if view.mine then
			return view
		end
	end
	return nil
end

function Stands.select(index: number)
	local view = Stands.mine()
	if view then
		view.selected = index
	end
end

function Stands.start(context: any)
	ctx = context
	folder = Instance.new("Folder")
	folder.Name = "Stands"
	folder.Parent = workspace
	ctx.onEvent("stand", apply)
	ctx.onEvent("anim", function(slot: number, kind: string, info: any)
		local view = views[slot]
		if view and view.press and ANIM[kind] then
			ANIM[kind](view, info)
		end
	end)
	local sinceHop = 0
	RunService.RenderStepped:Connect(function(dt)
		local now = os.clock()
		local eye = workspace.CurrentCamera.CFrame.Position
		for slot, view in views do
			if next(view.blocks) and (view.mine or (Carte.stand(slot).Position - eye).Magnitude < 130 or now - view.blocksAt < 1) then
				poseBlocks(view, now)
			end
		end
		sinceHop += dt
		if sinceHop >= HOP_EVERY then
			sinceHop = 0
			local view = Stands.mine()
			if view and #view.list > 0 then
				task.spawn(hop, view)
			end
		end
	end)
end

return Stands
