-- Page « Expéditions » de la fenêtre Familiers : une ligne par place, et un panneau pour choisir mission et familier.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Format = require(ReplicatedStorage.Commun.Format)
local UI = require(script.Parent.Composants)
local Fenetres = require(script.Parent.Fenetres)

local PageExpeditions = {}

local SOFT = Color3.fromRGB(215, 225, 255)
local ROW_HEIGHT, ROW_GAP = 66, 8
local CONFIRM_SECONDS = 4 -- délai pour confirmer un rappel
local PET_WIDTH, PET_HEIGHT = 270, 70
local DEFAULT_MISSION = 2

-- 15:00, 2:00:00
local function clock(seconds: number): string
	seconds = math.max(0, math.ceil(seconds))
	if seconds >= 3600 then
		return string.format("%d:%02d:%02d", seconds // 3600, seconds % 3600 // 60, seconds % 60)
	end
	return Format.time(seconds)
end

-- send(action, valeur, valeur) : « sendExpedition », « claimExpedition » ou « recallExpedition », vérifiés par le serveur
function PageExpeditions.new(parent: GuiObject, tr: (string, { any }?) -> string, send: (string, any?, any?) -> (), onReady: () -> ())
	local page = Fenetres.page(parent)
	local lastState: any = nil
	local mission = DEFAULT_MISSION
	local refreshPanel: () -> ()
	local tick: () -> ()

	-- « Odyssey · 8:00:00 », suivi d'un œuf quand la mission peut en rapporter un
	local function missionLabel(info): string
		local text = tr("mission_" .. info.key) .. " · " .. clock(info.minutes * 60)
		return if info.egg then text .. " · 🥚" else text
	end

	local title = UI.text({ Position = UDim2.fromOffset(16, 0), Size = UDim2.new(1, -32, 0, 24), Text = "", Parent = page })
	local list = Fenetres.scroll(page, UDim2.fromOffset(10, 30), UDim2.new(1, -20, 1, -34), Enum.ScrollingDirection.Y)
	local places = #Config.Expedition.slotRebirths
	list.CanvasSize = UDim2.fromOffset(0, places * (ROW_HEIGHT + ROW_GAP) + 4)

	------------------------------------------------------------------------
	-- Panneau de départ : mission en haut, familiers libres dessous
	------------------------------------------------------------------------
	page.Name = "PageExpeditions"
	list.Name = "ListeExpeditions"
	local panel = UI.make("Frame", { Name = "PanneauEnvoi", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Visible = false, Parent = page })
	local missionButtons: { Fenetres.Action } = {}
	local buttonWidth = (600 - 20 - 16) / #Config.Expedition.missions
	for i, info in Config.Expedition.missions do
		missionButtons[i] = Fenetres.action(
			panel,
			UDim2.fromOffset(10 + (i - 1) * (buttonWidth + 8), 0),
			UDim2.fromOffset(buttonWidth, 50),
			UI.Colors.grey,
			function()
				mission = i
				if lastState then
					refreshPanel()
				end
			end
		)
		missionButtons[i].button.Name = "Mission" .. i
		missionButtons[i].set(missionLabel(info), UI.Colors.grey)
	end
	local pickHint = UI.text({ Name = "AideEnvoi", Position = UDim2.fromOffset(16, 58), Size = UDim2.new(1, -32, 0, 22), Text = tr("exp_pick"), TextColor3 = SOFT, Parent = panel })
	local grid = Fenetres.scroll(panel, UDim2.fromOffset(10, 84), UDim2.new(1, -20, 1, -144), Enum.ScrollingDirection.Y)
	grid.Name = "GrilleEnvoi"
	UI.make("UIPadding", { PaddingLeft = UDim.new(0, 8), PaddingTop = UDim.new(0, 6), Parent = grid })
	UI.make("UIGridLayout", {
		CellSize = UDim2.fromOffset(PET_WIDTH, PET_HEIGHT),
		CellPadding = UDim2.fromOffset(10, 10),
		FillDirectionMaxCells = 2,
		SortOrder = Enum.SortOrder.LayoutOrder,
		Parent = grid,
	})
	local noPets = UI.text({ Name = "AucunFamilier", Position = UDim2.fromOffset(20, 150), Size = UDim2.new(1, -40, 0, 30), Text = tr("exp_no_pets"), Parent = panel })
	local back = Fenetres.action(panel, UDim2.new(0.5, -90, 1, -56), UDim2.fromOffset(180, 48), UI.Colors.orange, function()
		panel.Visible = false
		list.Visible = true
		title.Visible = true
	end)
	back.set(tr("exp_back"), UI.Colors.orange)

	local petCells = {}
	for order, key in Config.AllPetOrder do
		local info = Config.Pets[key]
		local cell = UI.make("Frame", { Name = key, LayoutOrder = order, BackgroundTransparency = 1, Visible = false, Parent = grid })
		local _, face = UI.bubbleButton({ Size = UDim2.fromScale(1, 1), Parent = cell }, UI.Colors.card, 16, function()
			send("sendExpedition", key, Config.Expedition.missions[mission].key)
			panel.Visible = false
			list.Visible = true
			title.Visible = true
		end)
		Fenetres.petView(face, UDim2.fromOffset(4, 2), UDim2.fromOffset(62, 62), key)
		local petLabel = UI.text({ Position = UDim2.fromOffset(72, 6), Size = UDim2.new(1, -78, 0, 24), Text = Fenetres.petName(tr, key), TextColor3 = info.color, Parent = face })
		local reward = UI.text({ Position = UDim2.fromOffset(72, 34), Size = UDim2.new(1, -78, 0, 24), Text = "", TextColor3 = UI.Colors.cash, Parent = face })
		petCells[key] = { cell = cell, name = petLabel, reward = reward }
	end

	refreshPanel = function()
		local state = lastState
		local free = state.petsFree or state.pets or {}
		local missionKey = Config.Expedition.missions[mission].key
		for i, button in missionButtons do
			local info = Config.Expedition.missions[i]
			button.set(missionLabel(info), if i == mission then UI.Colors.green else UI.Colors.grey)
		end
		local shown = 0
		for key, cell in petCells do
			local count = free[key] or 0
			cell.cell.Visible = count > 0
			if count > 0 then
				shown += 1
				cell.name.Text = Fenetres.petName(tr, key) .. " ×" .. count
				cell.reward.Text = "≈ " .. Format.number(Config.expeditionReward(state, key, missionKey)) .. " $"
			end
		end
		grid.CanvasSize = UDim2.fromOffset(0, 6 + math.ceil(shown / 2) * (PET_HEIGHT + 10))
		noPets.Visible = shown == 0
		pickHint.Visible = shown > 0
		local egg = Config.Expedition.missions[mission].egg
		pickHint.Text = if egg then tr("exp_egg_chance", { math.floor(egg * 100 + 0.5) }) else tr("exp_pick")
	end

	------------------------------------------------------------------------
	-- Une ligne par place
	------------------------------------------------------------------------
	local rows = {}
	for i = 1, places do
		local face = Fenetres.card(list, UDim2.fromOffset(4, 4 + (i - 1) * (ROW_HEIGHT + ROW_GAP)), UDim2.new(1, -18, 0, ROW_HEIGHT))
		local name = UI.text({ Position = UDim2.fromOffset(78, 6), Size = UDim2.new(1, -250, 0, 26), Text = "", Parent = face })
		name.TextXAlignment = Enum.TextXAlignment.Left
		local sub = UI.text({ Position = UDim2.fromOffset(78, 34), Size = UDim2.new(1, -250, 0, 22), Text = "", TextColor3 = SOFT, Parent = face })
		sub.TextXAlignment = Enum.TextXAlignment.Left
		local row = {
			face = face,
			name = name,
			sub = sub,
			key = nil :: string?,
			view = nil :: ViewportFrame?,
			endsClock = 0,
			trip = nil :: any,
			confirm = false,
			confirmRun = 0,
			announced = "",
		}
		row.action = Fenetres.action(face, UDim2.new(1, -164, 0, 6), UDim2.fromOffset(152, ROW_HEIGHT - 18), UI.Colors.grey, function()
			if not lastState then
				return
			end
			local trip = row.trip
			if not trip then
				mission = DEFAULT_MISSION
				refreshPanel()
				panel.Visible = true
				list.Visible = false
				title.Visible = false
			elseif os.clock() >= row.endsClock then
				send("claimExpedition", i)
			elseif row.confirm then
				row.confirm = false
				row.confirmRun += 1
				send("recallExpedition", i)
			else
				-- Rappel en deux appuis : le voyage en cours serait perdu
				row.confirm = true
				row.confirmRun += 1
				local current = row.confirmRun
				tick()
				task.delay(CONFIRM_SECONDS, function()
					if row.confirmRun == current then
						row.confirm = false
						tick()
					end
				end)
			end
		end)
		row.action.button.Name = "Action" .. i
		rows[i] = row
	end

	-- Compte à rebours et texte des boutons, chaque seconde
	tick = function()
		for _, row in rows do
			local trip = row.trip
			if trip then
				local left = row.endsClock - os.clock()
				if left <= 0 then
					local id = trip.pet .. trip.mission
					if row.announced ~= id then
						row.announced = id
						onReady()
					end
					row.sub.Text = "+" .. Format.number(trip.reward) .. " $"
					row.sub.TextColor3 = UI.Colors.cash
					row.action.set(tr("exp_claim"), UI.Colors.green)
				else
					row.sub.Text = clock(left) .. " · +" .. Format.number(trip.reward) .. " $"
					row.sub.TextColor3 = SOFT
					row.action.set(tr(if row.confirm then "exp_recall_confirm" else "exp_recall"), if row.confirm then UI.Colors.orange else UI.Colors.grey)
				end
			end
		end
	end
	task.spawn(function()
		while true do
			task.wait(1)
			tick()
		end
	end)

	local function refresh(state)
		lastState = state
		local info = state.expedition or { slots = 1, trips = {} }
		title.Text = tr("exp_title", { #info.trips, info.slots })
		for i, row in rows do
			local trip = info.trips[i]
			row.trip = trip
			row.confirm = false
			local key = if trip then trip.pet else nil
			if key ~= row.key then
				row.key = key
				if row.view then
					row.view:Destroy()
					row.view = nil
				end
				if key then
					row.view = Fenetres.petView(row.face, UDim2.fromOffset(6, 2), UDim2.fromOffset(62, 62), key)
				end
			end
			UI.recolor(row.face.Parent, if i > info.slots then UI.Colors.greyPurple else UI.Colors.card)
			if i > info.slots then
				row.name.Text = tr("exp_locked", { Config.Expedition.slotRebirths[i] })
				row.sub.Text = ""
				row.action.button.Visible = false
			elseif trip then
				row.endsClock = os.clock() + trip.remaining + 1 -- 1 s de marge : le serveur arrondit
				row.name.Text = tr("mission_" .. trip.mission) .. " · " .. Fenetres.petName(tr, trip.pet)
				row.action.button.Visible = true
			else
				row.announced = ""
				row.name.Text = tr("exp_empty")
				row.sub.Text = ""
				row.sub.TextColor3 = SOFT
				row.action.button.Visible = true
				row.action.set(tr("exp_send"), UI.Colors.green)
			end
		end
		tick()
		if panel.Visible then
			refreshPanel()
		end
	end

	return { page = page, refresh = refresh }
end

return PageExpeditions
