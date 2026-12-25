-- Le magasin de véhicules du village, côté écran : le menu du vendeur. À gauche, tous les véhicules ; à droite, la fiche de
-- celui qu'on regarde, comparé à celui qu'on conduit, et le bouton pour l'acheter ou partir au volant. On l'ouvre en parlant
-- au vendeur, ou depuis l'étiquette d'un véhicule exposé ; il se ferme quand on s'éloigne.
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Config = require(ReplicatedStorage.Shared.Config)
local Garage = require(ReplicatedStorage.Shared.Garage)
local Marche = require(ReplicatedStorage.Shared.Marche)
local Fenetres = require(script.Parent.Fenetres)
local Hud = require(script.Parent.Hud)
local UI = require(script.Parent.Composants)

local MagasinVehicules = {}

local ORDER = Config.VehicleOrder
local MARGIN, GAP = 20, 10
local CARD = Vector2.new(126, 198) -- carte d'un véhicule
local COLUMNS = 4
local ROWS = math.ceil(#ORDER / COLUMNS)
local BODY = ROWS * (CARD.Y + GAP) - GAP -- hauteur de la grille et de la fiche
local SHEET = 306 -- largeur de la fiche
local LEFT = MARGIN * 2 + COLUMNS * (CARD.X + GAP) - GAP -- où commence la fiche
local HEADER = 62 -- bandeau de la fenêtre (voir Fenetres)
local SPARE = 4 -- secondes après un achat, avant de rappeler qu'un véhicule est libre pour le livreur
local LEAVE = 16 -- studs : plus loin, le menu se ferme
local ARRIVED = 22 -- studs : à cette distance du vendeur, la flèche qui y mène s'efface

local GAIN, LOSS = "1f6427", "a3172a" -- mieux ou moins bien que le sien

-- Le plus rapide et le plus grand, pour la longueur des barres
local best = { speed = 0, slots = 0 }
for _, vehicle in Config.Vehicles do
	best.speed, best.slots = math.max(best.speed, vehicle.speed), math.max(best.slots, vehicle.slots)
end

type Card = { button: TextButton, pill: UI.Pill, lock: Frame, veil: Frame }

-- Où se tenir devant ce comptoir, et le point de la place du village par où passer
function MagasinVehicules.chemin(counter: Vector3): (Vector3, Vector3)
	local spot = Config.Map.vehicleShop
	local toward = Vector3.new(spot[1], 0, spot[2]).Unit
	return Vector3.new(counter.X, 0.5, counter.Z) - toward * 5, toward * (Config.Map.plaza / 2 + 2)
end

-- Mène le joueur au magasin, par la place du village
function MagasinVehicules.montrer(ctx: any)
	local world = workspace:FindFirstChild("Monde")
	local shop = world and world:FindFirstChild("MagasinVehicules", true)
	local counter = shop and shop:FindFirstChild("Comptoir")
	if counter and counter:IsA("BasePart") then
		local target, via = MagasinVehicules.chemin(counter.Position)
		ctx.showWay({ icon = "vendeur", text = "way_vehicles", target = target, via = via, near = ARRIVED })
	end
end

-- Dessine le menu. Renvoie de quoi choisir le véhicule de la fiche, et de quoi s'accorder à l'état du joueur
local function draw(window: Fenetres.Window, ctx: any): ((string) -> (), () -> ())
	local face = window.face
	Hud.money(ctx, UDim2.new(1, -72, 0, 7), Vector2.new(1, 0), face.Parent)

	local chosen = ORDER[1] -- véhicule de la fiche
	local show: () -> ()

	----------------------------------------------------------------------------------------------------
	-- Tous les véhicules

	local cards: { [string]: Card } = {}
	for i, kind in ORDER do
		local vehicle = Config.Vehicles[kind]
		local column, row = (i - 1) % COLUMNS, (i - 1) // COLUMNS
		local button, plate = UI.bubbleButton({
			Name = kind,
			Position = UDim2.fromOffset(MARGIN + column * (CARD.X + GAP), 14 + row * (CARD.Y + GAP)),
			Size = UDim2.fromOffset(CARD.X, CARD.Y),
			ZIndex = 3,
			Parent = face,
		}, "card", 16, function()
			chosen = kind
			show()
		end)
		local stage = UI.backdrop(plate, UDim2.fromOffset(8, 8), UDim2.new(1, -16, 0, 88), 11)
		UI.emoji(stage, vehicle.icon, UDim2.fromScale(0.5, 0.5), 76)
		-- Pas encore en vente : dessin voilé, et un cadenas
		local veil = UI.make("Frame", { Name = "Voile", Size = UDim2.fromScale(1, 1), BackgroundColor3 = UI.Colors.cream, BackgroundTransparency = 0.38, ZIndex = 5, Parent = stage }, { UI.corner(11) })
		local lock = UI.glyph(stage, "lock", UDim2.new(1, -17, 0, 17), 20, UI.Tones.off[4], 6)
		UI.text({ Position = UDim2.fromOffset(6, 100), Size = UDim2.new(1, -12, 0, 23), Max = 17, Text = ctx.tr("name_" .. kind), TextColor3 = UI.Colors.ink, Parent = plate })
		-- Vitesse et caisses
		UI.emoji(plate, "⚡", UDim2.fromOffset(23, 138), 19)
		UI.text({ Position = UDim2.fromOffset(34, 128), Size = UDim2.fromOffset(26, 20), Max = 16, Text = tostring(vehicle.speed), TextColor3 = UI.Colors.ink, TextXAlignment = Enum.TextXAlignment.Left, Parent = plate })
		UI.emoji(plate, "📦", UDim2.fromOffset(77, 138), 20)
		UI.text({ Position = UDim2.fromOffset(90, 128), Size = UDim2.fromOffset(28, 20), Max = 16, Text = tostring(vehicle.slots), TextColor3 = UI.Colors.ink, TextXAlignment = Enum.TextXAlignment.Left, Parent = plate })
		local pill = UI.pill({ Name = "Etat", Position = UDim2.new(0, 10, 1, -40), Size = UDim2.new(1, -20, 0, 29), Max = 17, ZIndex = 3, Parent = plate }, "", "card")
		cards[kind] = { button = button, pill = pill, lock = lock, veil = veil }
	end

	----------------------------------------------------------------------------------------------------
	-- La fiche du véhicule choisi

	local sheet = Fenetres.card(face, UDim2.fromOffset(LEFT, 14), UDim2.fromOffset(SHEET, BODY))
	local stage = UI.backdrop(sheet, UDim2.fromOffset(10, 10), UDim2.new(1, -20, 0, 142), 12)
	-- L'estrade ronde du hall d'exposition
	for i, disc in { { 214, 32, UI.Tones.sel[3], 6 }, { 214, 32, UI.Tones.sel[2], 0 }, { 186, 24, UI.Tones.sel[1], 0 } } do
		UI.make("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.new(0.5, 0, 1, -26 + disc[4]),
			Size = UDim2.fromOffset(disc[1], disc[2]),
			BackgroundColor3 = disc[3],
			ZIndex = i,
			Parent = stage,
		}, { UI.make("UICorner", { CornerRadius = UDim.new(0.5, 0) }) })
	end
	local picture = UI.make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.46), Size = UDim2.fromOffset(122, 122), BackgroundTransparency = 1, ZIndex = 5, Parent = stage })
	local drawing = UI.emoji(picture, Config.Vehicles[chosen].icon, UDim2.fromScale(0.5, 0.5), 122)
	local bounce = UI.make("UIScale", { Parent = picture })
	local name = UI.text({ Name = "Nom", Position = UDim2.fromOffset(14, 157), Size = UDim2.new(1, -28, 0, 29), Max = 25, TextColor3 = UI.Colors.ink, Parent = sheet })

	-- Ce qu'en dit le vendeur, dans sa bulle
	UI.emoji(sheet, "vendeur", UDim2.fromOffset(34, 214), 46)
	local bubble = UI.make("Frame", { Position = UDim2.fromOffset(66, 191), Size = UDim2.new(1, -80, 0, 46), BackgroundColor3 = Color3.fromHex("eef6fe"), ZIndex = 3, Parent = sheet }, { UI.corner(12) })
	UI.make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0, 1, 0.5, 0), Size = UDim2.fromOffset(11, 11), Rotation = 45, BackgroundColor3 = Color3.fromHex("eef6fe"), BorderSizePixel = 0, ZIndex = 1, Parent = bubble })
	local words = UI.note({ Name = "Phrase", Position = UDim2.fromOffset(10, 4), Size = UDim2.new(1, -20, 1, -8), Max = 15, TextColor3 = UI.Colors.ink, TextXAlignment = Enum.TextXAlignment.Left, Parent = bubble })

	-- Une mesure : son nom, sa valeur et l'écart avec le véhicule du joueur, puis une barre
	local function measure(y: number, icon: string, key: string, tone: string): (number, number, number) -> ()
		UI.emoji(sheet, icon, UDim2.fromOffset(27, y + 16), 28)
		UI.note({ Position = UDim2.fromOffset(48, y - 1), Size = UDim2.fromOffset(160, 19), Max = 14, Text = ctx.tr(key), TextXAlignment = Enum.TextXAlignment.Left, Parent = sheet })
		local value = UI.text({ Position = UDim2.new(1, -106, 0, y - 2), Size = UDim2.fromOffset(92, 20), Max = 17, RichText = true, TextColor3 = UI.Colors.ink, TextXAlignment = Enum.TextXAlignment.Right, Parent = sheet })
		local bar = UI.bar(sheet, UDim2.fromOffset(49, y + 21), UDim2.new(1, -63, 0, 12), tone)
		return function(now: number, mine: number, most: number)
			local change = now - mine
			local color = if change > 0 then GAIN else LOSS
			value.Text = now .. (if change == 0 then "" else `  <font color="#{color}">{if change > 0 then "+" else "−"}{math.abs(change)}</font>`)
			bar.set(math.max(0.04, now / most))
		end
	end
	local speed = measure(246, "⚡", "veh_speed", "orange")
	local crates = measure(286, "📦", "veh_crates", "go")

	local left = UI.note({ Name = "Reste", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -4), Size = UDim2.new(1, -28, 0, 20), Max = 15, Parent = sheet })
	local press: () -> ()
	local action = Fenetres.action(sheet, UDim2.new(0, 14, 1, -80), UDim2.new(1, -28, 0, 50), "go", function()
		press()
	end, 22)
	action.button.Name = "Acheter"

	----------------------------------------------------------------------------------------------------

	-- Ce que fait le bouton d'un véhicule déjà acheté : sa phrase, sa teinte, et s'il permet de partir au volant
	local function owned(state: any): (string, string, boolean)
		local garage = state.garage
		if garage.want.player == chosen then
			if garage.now.player ~= chosen then
				return "veh_empty", "off", false
			elseif state.vehicle == "" then
				return "veh_drive", "go", true
			end
			return "veh_yours", "sel", false
		elseif state.owned.courier and garage.want.courier == chosen then
			return "veh_courier", "sel", false
		end
		return "shop_owned", "sel", false
	end

	function press()
		local state = ctx.state
		local block, detail = Garage.block(Config, state, chosen)
		if block == "owned" then
			local _, _, drive = owned(state)
			if drive then
				ctx.fenetres.close()
				ctx.send("driveOut")
			end
		elseif block == "level" then
			ctx.message(ctx.tr("hint_needLevel", { detail }), "bad")
		elseif block == "money" then
			ctx.message(ctx.tr("hint_noMoney"), "bad")
		elseif not block then
			ctx.send("buyVehicle", chosen)
		end
	end

	local drawn = ""
	function show()
		local state = ctx.state
		if not state then
			return
		end
		for kind, card in cards do
			local block, detail = Garage.block(Config, state, kind)
			local locked = block == "level"
			card.lock.Visible, card.veil.Visible = locked, locked
			UI.recolor(card.button, if kind == chosen then "sel" else "card")
			if block == "owned" then
				card.pill.set(ctx.tr("shop_owned"), "go")
			elseif locked then
				card.pill.set(ctx.tr("ui_level", { detail }), "off")
			else
				card.pill.set(Marche.money(Config.Vehicles[kind].price), if block then "off" else "dark", if block then UI.Colors.poor else UI.Colors.cash)
			end
		end

		local vehicle, mine = Config.Vehicles[chosen], Config.Vehicles[Garage.driven(Config, state, "player")]
		if drawn ~= chosen then
			drawn = chosen
			UI.setEmoji(drawing, vehicle.icon)
			bounce.Scale = 0.75
			TweenService:Create(bounce, TweenInfo.new(0.25, Enum.EasingStyle.Back), { Scale = 1 }):Play()
		end
		name.Text = ctx.tr("name_" .. chosen)
		words.Text = ctx.tr("ride_" .. chosen)
		speed(vehicle.speed, mine.speed, best.speed)
		crates(vehicle.slots, mine.slots, best.slots)

		local block, detail = Garage.block(Config, state, chosen)
		local price = Marche.money(vehicle.price)
		left.Text = ""
		if block == "owned" then
			local key, tone = owned(state)
			action.set(ctx.tr(key), tone)
		elseif block == "level" then
			action.set(ctx.tr("ui_needLevel", { ctx.tr("name_player"), detail }), "off")
			left.Text = price
		elseif block then
			action.set(ctx.tr("ui_buy") .. " · " .. price, "off", UI.Colors.poor)
			left.Text = ctx.tr("ui_missing", { Marche.money(vehicle.price - state.money + 0.005) })
		else
			action.set(ctx.tr("ui_buy") .. " · " .. UI.cash(price), "go")
			left.Text = ctx.tr("ui_left", { Marche.money(state.money - vehicle.price) })
		end
	end
	return function(kind: string)
		chosen = kind
		show()
	end, show
end

function MagasinVehicules.start(ctx: any)
	local fenetres = ctx.fenetres
	local choose: (string) -> ()
	local window = fenetres.lazy("MagasinVehicules", "sign_vehicles", "vendeur", LEFT + SHEET + MARGIN, HEADER + 14 + BODY + 18, "info", function(built: Fenetres.Window)
		local show
		choose, show = draw(built, ctx)
		return show
	end)

	-- Le premier véhicule que le joueur peut acheter ; sinon le prochain ; sinon le sien
	local function suggest(state: any): string
		local next: string? = nil
		for _, kind in ORDER do
			local block = Garage.block(Config, state, kind)
			if not block then
				return kind
			elseif block ~= "owned" then
				next = next or kind
			end
		end
		return next or state.garage.want.player
	end
	ProximityPromptService.PromptTriggered:Connect(function(prompt: ProximityPrompt)
		if prompt.Name ~= "Vehicules" or not ctx.state then
			return
		end
		fenetres.openHere(window, LEAVE)
		local shown = prompt:GetAttribute("Vehicule") -- parlé au vendeur : aucun en particulier
		choose(if type(shown) == "string" then shown else suggest(ctx.state))
	end)

	-- mine : ce véhicule devient celui du joueur ; ready : il peut déjà le conduire
	ctx.onEvent("vehicleBought", function(kind: string, mine: boolean, ready: boolean)
		local detail = if ready then "veh_ready" elseif mine then "veh_empty" else nil
		ctx.banner(Config.Vehicles[kind].icon, ctx.tr("msg_bought", { ctx.tr("name_" .. kind) }), if detail then ctx.tr(detail) else nil)
		-- Un véhicule que personne ne conduit irait bien au livreur
		task.delay(SPARE, function()
			local spare = if ctx.state.owned.courier then Garage.spare(Config, ctx.state) else nil
			if spare then
				ctx.message(ctx.tr("garage_spare", { ctx.tr("name_" .. spare) }))
			end
		end)
	end)
end

return MagasinVehicules
