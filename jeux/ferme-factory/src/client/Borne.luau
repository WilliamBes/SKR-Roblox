-- La borne du garage, côté écran : qui conduit quoi. En haut, les deux places du garage, la 1 pour le joueur et la 2 pour
-- son livreur ; on en touche une, puis en bas le véhicule à y garer. On l'ouvre devant la borne ; elle se ferme quand on
-- s'éloigne. Le serveur vérifie tout (voir server/Services/GarageService).
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Garage = require(ReplicatedStorage.Shared.Garage)
local Fenetres = require(script.Parent.Fenetres)
local MagasinVehicules = require(script.Parent.MagasinVehicules)
local UI = require(script.Parent.Composants)

local Borne = {}

local PLACES = { "player", "courier" } -- la place 1, puis la 2
local ORDER = Config.VehicleOrder
local SERVICE = Config.Workers.courier.service -- le vélo prêté au livreur
local MARGIN, GAP = 20, 10
local CELL = Vector2.new(126, 112) -- carte d'un véhicule
local COLUMNS = 5
local WIDTH = MARGIN * 2 + COLUMNS * (CELL.X + GAP) - GAP
local SPOT = Vector2.new((WIDTH - MARGIN * 2 - 12) / 2, 122) -- carte d'une place
local GRID = 14 + SPOT.Y + 36 -- où commencent les véhicules
local HEIGHT = 62 + GRID + 2 * CELL.Y + GAP + 20 -- bandeau compris
local LEAVE = 14 -- studs : plus loin de la borne, la fenêtre se ferme
local WHITE = Color3.new(1, 1, 1)
local NUMBERS = { UI.Tones.red[2], UI.Tones.info[2] } -- comme les numéros peints au sol

-- Pastille ronde qui porte le numéro d'une place
local function badge(parent: GuiObject, number: number, position: UDim2, size: number): Frame
	local disc = UI.make("Frame", {
		Name = "Place" .. number,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = position,
		Size = UDim2.fromOffset(size, size),
		BackgroundColor3 = NUMBERS[number],
		ZIndex = 7,
		Parent = parent,
	}, { UI.corner(size / 2), UI.stroke(WHITE, 2.5) })
	UI.text({ Position = UDim2.fromScale(0, 0.13), Size = UDim2.fromScale(1, 0.74), Text = tostring(number), Parent = disc })
	return disc
end

type Spot = { button: TextButton, drawing: Frame, name: TextLabel, stats: Frame, measure: (any) -> (), status: TextLabel }
type Cell = { button: TextButton, veil: Frame, lock: Frame, badges: { Frame } }

-- Dessine la fenêtre. Renvoie de quoi choisir une place, et de quoi s'accorder à l'état du joueur
local function draw(window: Fenetres.Window, ctx: any): ((string) -> (), () -> ())
	local face = window.face
	local chosen = PLACES[1] -- la place dont on choisit le véhicule
	local show: () -> ()

	----------------------------------------------------------------------------------------------------
	-- Les deux places

	local spots: { [string]: Spot } = {}
	local store: Fenetres.Action
	for number, place in PLACES do
		local button, plate = UI.bubbleButton({
			Name = "Garage" .. number,
			Position = UDim2.fromOffset(MARGIN + (number - 1) * (SPOT.X + 12), 14),
			Size = UDim2.fromOffset(SPOT.X, SPOT.Y),
			ZIndex = 3,
			Parent = face,
		}, "card", 16, function()
			chosen = place
			show()
		end)
		local stage = UI.backdrop(plate, UDim2.fromOffset(9, 9), UDim2.fromOffset(112, SPOT.Y - 18), 11)
		local drawing = UI.emoji(stage, Config.Vehicles[SERVICE].icon, UDim2.fromScale(0.5, 0.52), 88)
		badge(stage, number, UDim2.fromOffset(17, 17), 27)
		UI.note({ Position = UDim2.fromOffset(131, 9), Size = UDim2.new(1, -141, 0, 20), Max = 15, Text = ctx.tr(if place == "player" then "garage_you" else "name_courier"), TextXAlignment = Enum.TextXAlignment.Left, Parent = plate })
		local name = UI.text({ Name = "Nom", Position = UDim2.fromOffset(131, 28), Size = UDim2.new(1, -141, 0, 26), Max = 22, Text = "", TextColor3 = UI.Colors.ink, TextXAlignment = Enum.TextXAlignment.Left, Parent = plate })
		local stats = UI.make("Frame", { Position = UDim2.fromOffset(131, 56), Size = UDim2.fromOffset(110, 22), BackgroundTransparency = 1, ZIndex = 3, Parent = plate })
		local status = UI.note({ Name = "Etat", Position = UDim2.fromOffset(131, 82), Size = UDim2.new(1, -141, 0, 31), Max = 14, TextColor3 = UI.Colors.poor, TextXAlignment = Enum.TextXAlignment.Left, Parent = plate })
		spots[place] = { button = button, drawing = drawing, name = name, stats = stats, measure = UI.vehicleStats(stats, 9, 11), status = status }
		if place == "player" then
			-- Laissé quelque part sur la carte, son véhicule revient d'un appui
			store = Fenetres.action(plate, UDim2.fromOffset(130, 80), UDim2.new(1, -140, 0, 34), "go", function()
				ctx.send("storeVehicle")
			end, 18)
			store.set(ctx.tr("garage_store"), "go")
			store.button.Name = "Ranger"
		end
	end
	UI.note({ Name = "Aide", Position = UDim2.fromOffset(MARGIN + 4, 14 + SPOT.Y + 9), Size = UDim2.new(1, -MARGIN * 2 - 8, 0, 21), Max = 16, Text = ctx.tr("garage_hint"), Parent = face })

	----------------------------------------------------------------------------------------------------
	-- Les véhicules, puis le chemin du magasin et le vélo de service

	-- lines : nombre de lignes de son nom
	local function cell(index: number, icon: string, text: string, lines: number, onClick: () -> ()): (TextButton, Frame, Frame)
		local column, row = (index - 1) % COLUMNS, (index - 1) // COLUMNS
		local button, plate = UI.bubbleButton({
			Name = "Case" .. index,
			Position = UDim2.fromOffset(MARGIN + column * (CELL.X + GAP), GRID + row * (CELL.Y + GAP)),
			Size = UDim2.fromOffset(CELL.X, CELL.Y),
			ZIndex = 3,
			Parent = face,
		}, "card", 14, onClick)
		local stage = UI.backdrop(plate, UDim2.fromOffset(7, 7), UDim2.new(1, -14, 0, 56), 9)
		UI.emoji(stage, icon, UDim2.fromScale(0.5, 0.5), 52)
		UI.text({ Position = UDim2.fromOffset(6, 65), Size = UDim2.new(1, -12, 0, 19 * lines), Max = 15, Text = text, TextColor3 = UI.Colors.ink, Parent = plate })
		return button, plate, stage
	end
	local function pick(kind: string)
		local state = ctx.state
		if kind ~= "" and not Garage.owns(Config, state, kind) then
			ctx.message(ctx.tr("hint_shopFar"), "bad")
		elseif not Garage.fits(Config, chosen, kind) then
			ctx.message(ctx.tr("garage_noRacks"), "bad")
		elseif state.garage.want[chosen] ~= kind then
			ctx.send("garage", chosen, kind)
		end
	end

	local cells: { [string]: Cell } = {}
	local function vehicle(index: number, kind: string, icon: string, text: string)
		local button, plate, stage = cell(index, icon, text, 1, function()
			pick(kind)
		end)
		UI.vehicleStats(plate, 26, 95)(Config.Vehicles[if kind == "" then SERVICE else kind])
		-- Pas encore acheté : dessin voilé, et un cadenas
		local veil = UI.make("Frame", { Name = "Voile", Size = UDim2.fromScale(1, 1), BackgroundColor3 = UI.Colors.cream, BackgroundTransparency = 0.32, Visible = false, ZIndex = 5, Parent = stage }, { UI.corner(9) })
		local lock = UI.glyph(stage, "lock", UDim2.new(1, -15, 0, 15), 18, UI.Tones.off[4], 6)
		local badges = {}
		for number in PLACES do
			badges[number] = badge(stage, number, UDim2.fromOffset(13, 13), 22)
		end
		cells[kind] = { button = button, veil = veil, lock = lock, badges = badges }
	end
	for i, kind in ORDER do
		vehicle(i, kind, Config.Vehicles[kind].icon, ctx.tr("name_" .. kind))
	end
	cell(#ORDER + 1, "vendeur", ctx.tr("sign_vehicles"), 2, function()
		MagasinVehicules.montrer(ctx)
	end)
	vehicle(#ORDER + 2, "", Config.Vehicles[SERVICE].icon, ctx.tr("garage_service"))

	----------------------------------------------------------------------------------------------------

	-- Ce qui retarde un changement déjà demandé ; nil si rien
	local function delay(state: any, place: string): string?
		if state.garage.want[place] == state.garage.now[place] then
			return nil
		elseif place == "player" and not Garage.empty(Config, state) then
			return "veh_empty"
		end
		return if state.owned.courier then "garage_wait" else nil
	end

	function show()
		local state = ctx.state
		if not state then
			return
		end
		local want, hired = state.garage.want, state.owned.courier == true
		for place, spot in spots do
			local kind = want[place]
			-- Sans livreur ni véhicule promis, la place 2 est libre
			local free = kind == "" and not hired
			local shown = if kind == "" then SERVICE else kind
			UI.recolor(spot.button, if place == chosen then "sel" else "card")
			UI.setEmoji(spot.drawing, Config.Vehicles[shown].icon)
			spot.drawing.Visible, spot.stats.Visible = not free, not free
			spot.name.Text = ctx.tr(if free then "garage_free" elseif kind == "" then "garage_service" else "name_" .. kind)
			spot.measure(Config.Vehicles[shown])
			local wait = delay(state, place) or (if place == "courier" and not hired then "garage_noDriver" else nil)
			spot.status.Text = if wait then ctx.tr(wait) else ""
		end
		local away = state.vehicleAway == true and state.vehicle == ""
		store.button.Visible = away
		if away then
			spots.player.status.Text = ""
		end

		for kind, item in cells do
			local locked = kind ~= "" and not Garage.owns(Config, state, kind)
			item.veil.Visible, item.lock.Visible = locked, locked
			local fits = Garage.fits(Config, chosen, kind)
			UI.recolor(item.button, if want[chosen] == kind then "sel" elseif locked or not fits then "off" else "card")
			for number, place in PLACES do
				item.badges[number].Visible = want[place] == kind and (kind ~= "" or hired)
			end
			item.button.Visible = kind ~= "" or chosen == "courier"
		end
	end
	return function(place: string)
		chosen = place
		show()
	end, show
end

function Borne.start(ctx: any)
	local fenetres = ctx.fenetres
	local choose: (string) -> ()
	local window = fenetres.lazy("Garage", "sign_garage", "pickup", WIDTH, HEIGHT, "orange", function(window: Fenetres.Window)
		local show
		choose, show = draw(window, ctx)
		return show
	end)

	ProximityPromptService.PromptTriggered:Connect(function(prompt: ProximityPrompt)
		local state = ctx.state
		if prompt.Name ~= "Garage" or not state then
			return
		end
		fenetres.openHere(window, LEAVE)
		-- Un véhicule libre vaut mieux que celui du livreur : c'est sans doute pour lui qu'on vient
		choose(if state.owned.courier and Garage.spare(Config, state) then "courier" else "player")
	end)
end

return Borne
