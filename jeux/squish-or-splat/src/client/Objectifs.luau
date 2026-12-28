-- Toujours un petit but à l'écran : les trois missions courtes, celle de l'étagère, et l'annonce du bloc géant avec un bouton pour y aller.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Format = require(ReplicatedStorage.Commun.Format)
local Carte = require(ReplicatedStorage.Shared.Carte)
local Config = require(ReplicatedStorage.Shared.Config)
local Etagere = require(ReplicatedStorage.Shared.Etagere)
local Missions = require(ReplicatedStorage.Shared.Missions)
local UI = require(script.Parent.Composants)

local Objectifs = {}

local ROW = 34
local SHELF_ROW = 46 -- la mission d'étagère : sa récompense, puis ce qu'il faut faire
local TALL = 828 -- hauteur de l'interface, à l'échelle 1, à partir de laquelle les missions tiennent entre l'argent et le menu

function Objectifs.start(ctx: any)
	local holder = UI.make("Frame", { Name = "Missions", BackgroundTransparency = 1, Visible = false, Parent = ctx.gui })
	local rows = {}
	for i = 1, Config.Missions.count do
		local button, face = UI.bubbleButton({ Name = "Mission" .. i, Position = UDim2.fromOffset(0, (i - 1) * (ROW + 4)), Size = UDim2.new(1, 0, 0, ROW), Parent = holder }, "dark", 11, function()
			local mission = ctx.state and ctx.state.missions.list[i]
			if mission and mission.n >= mission.goal then
				ctx.send("mission", i)
			end
		end)
		local bar = UI.make("Frame", { Name = "Avance", Size = UDim2.fromScale(0, 1), BackgroundColor3 = UI.Tones.go[2], BackgroundTransparency = 0.55, BorderSizePixel = 0, Parent = face }, { UI.corner(10) })
		local text = UI.text({ Position = UDim2.fromOffset(9, 5), Size = UDim2.new(1, -92, 0, ROW - 11), Max = 17, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 5, Parent = face })
		local count = UI.text({ AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -32, 0, 5), Size = UDim2.fromOffset(48, ROW - 11), Max = 17, TextColor3 = UI.Colors.cash, TextXAlignment = Enum.TextXAlignment.Right, ZIndex = 5, Parent = face })
		UI.icon(face, "capsule", UDim2.new(1, -16, 0, ROW / 2 - 2), 26, 5)
		rows[i] = { button = button, bar = bar, text = text, count = count, scale = UI.make("UIScale", { Parent = button }), ready = false }
	end

	-- La mission d'étagère : une place de plus, pour toujours
	local shelf, shelfFace = UI.bubbleButton({ Name = "MissionEtagere", Position = UDim2.fromOffset(0, Config.Missions.count * (ROW + 4)), Size = UDim2.new(1, 0, 0, SHELF_ROW), Parent = holder }, "purple", 11, function()
		local mission, done = Etagere.current(Config, ctx.state)
		if mission and done >= mission.goal then
			ctx.send("shelfMission")
		end
	end)
	local shelfBar = UI.make("Frame", { Name = "Avance", Size = UDim2.fromScale(0, 1), BackgroundColor3 = UI.Tones.go[2], BackgroundTransparency = 0.55, BorderSizePixel = 0, Parent = shelfFace }, { UI.corner(10) })
	local shelfGain = UI.text({ Position = UDim2.fromOffset(9, 4), Size = UDim2.new(1, -44, 0, 18), Max = 16, TextColor3 = UI.Colors.cash, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 5, Parent = shelfFace })
	local shelfText = UI.text({ Position = UDim2.fromOffset(9, 22), Size = UDim2.new(1, -112, 0, 19), Max = 17, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 5, Parent = shelfFace })
	local shelfCount = UI.text({ AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -34, 0, 22), Size = UDim2.fromOffset(66, 19), Max = 17, TextColor3 = UI.Colors.cash, TextXAlignment = Enum.TextXAlignment.Right, ZIndex = 5, Parent = shelfFace })
	UI.icon(shelfFace, "teddy", UDim2.new(1, -18, 0, SHELF_ROW / 2 - 2), 30, 5)
	local shelfScale = UI.make("UIScale", { Parent = shelf })
	local shelfReady = false

	-- Sous l'argent sur un grand écran, à côté sur un téléphone ou une tablette
	local under = true
	local function place()
		under = ctx.gui.AbsoluteSize.Y / ctx.scale.Scale >= TALL
		holder.Position = if under then UDim2.fromOffset(14, 98) else UDim2.fromOffset(272, 8)
		holder.Size = UDim2.fromOffset(if under then 250 else 208, (ROW + 4) * Config.Missions.count + SHELF_ROW)
		local friends = ctx.friendsPill
		if friends then
			friends.Position = if under then UDim2.fromOffset(258, 4) else UDim2.fromOffset(4, 90)
		end
	end
	ctx.scale:GetPropertyChangedSignal("Scale"):Connect(place)
	ctx.gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(place)
	place()

	-- Pas pendant les tout premiers gestes. Sur téléphone, la bulle du guide ou le duel prend leur place.
	local function show()
		local state = ctx.state
		local guide, duel = ctx.gui:FindFirstChild("Guide"), ctx.gui:FindFirstChild("Duel")
		holder.Visible = not ctx.hidden and state ~= nil and state.missions ~= nil and (state.tutorial == 0 or state.tutorial > 5) and (under or not ((guide and guide.Visible) or (duel and duel.Visible)))
	end

	ctx.onState(function(state)
		if not state.missions then
			return
		end
		local goal, done = Etagere.current(Config, state)
		shelf.Visible = goal ~= nil
		if goal then
			local ready = done >= goal.goal
			shelfGain.Text = ctx.tr("shelf_gain")
			shelfText.Text = if ready then ctx.tr("daily_claim") .. "!" else ctx.tr("shelf_" .. goal.key)
			shelfCount.Text = if ready then "✓" else done .. "/" .. goal.goal
			shelfBar.Size = UDim2.fromScale(done / goal.goal, 1)
			shelfBar.Visible = not ready
			UI.recolor(shelf, if ready then "go" else "purple")
			if ready and not shelfReady then
				ctx.sound("good", 1.25)
			end
			shelfReady = ready
		end
		for i, row in rows do
			local mission = state.missions.list[i]
			row.button.Visible = mission ~= nil
			if mission then
				local info = Missions.info(Config, mission.key)
				local ready = mission.n >= mission.goal
				if info.rarity then
					row.text.Text = ctx.tr("mis_keep", { ctx.tr("rarity_" .. Config.Rarities[info.rarity].key) })
				else
					row.text.Text = ctx.tr("mis_" .. mission.key)
				end
				row.count.Text = if ready then "✓" else mission.n .. "/" .. mission.goal
				row.bar.Size = UDim2.fromScale(mission.n / mission.goal, 1)
				row.bar.Visible = not ready
				if ready then
					row.text.Text = ctx.tr("daily_claim") .. "!"
				end
				if ready ~= row.ready then
					row.ready = ready
					UI.recolor(row.button, if ready then "go" else "dark")
				end
			end
		end
	end)
	ctx.onEvent("missionDone", function()
		ctx.sound("good", 1.25)
	end)

	------------------------------------------------------------------------------------------------
	-- Bloc géant : compte à rebours, puis bouton pour y aller
	local giant, face = UI.bubbleButton({ Name = "AllerAuGeant", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 72), Size = UDim2.fromOffset(330, 50), Visible = false, ZIndex = 11, Parent = ctx.gui }, "pink", 18, function()
		ctx.send("goGiant")
		-- Une fois arrivé, la caméra se tourne vers le bloc
		local ends = os.clock() + 2
		while os.clock() < ends do
			task.wait()
			local root = ctx.player.Character and ctx.player.Character.PrimaryPart
			local center = Carte.giant().Position
			if root and (root.Position - center).Magnitude < Config.Giant.reach then
				task.wait(0.1) -- la vue de la presse rend la main
				local away = (root.Position - center) * Vector3.new(1, 0, 1)
				workspace.CurrentCamera.CFrame = CFrame.lookAt(root.Position + away.Unit * 16 + Vector3.new(0, 9, 0), center + Vector3.new(0, 8, 0))
				break
			end
		end
	end)
	local label = UI.text({ Position = UDim2.fromOffset(14, 8), Size = UDim2.new(1, -28, 1, -16), Max = 26, Tone = "pink", Parent = face })
	UI.leading(label, "party", 42)
	local beat = UI.make("UIScale", { Parent = giant })

	task.spawn(function()
		while true do
			task.wait(0.1)
			show()
			-- Les missions finies battent doucement
			local wave = 1 + math.max(0, math.sin(os.clock() * 5)) * 0.05
			for _, row in rows do
				row.scale.Scale = if row.ready then wave else 1
			end
			shelfScale.Scale = if shelfReady then wave else 1
			local alive = (workspace:GetAttribute("GiantHp") or 0) > 0
			local left = (workspace:GetAttribute("GiantAt") or 0) - workspace:GetServerTimeNow()
			local root = ctx.player.Character and ctx.player.Character.PrimaryPart
			local far = root ~= nil and (root.Position - Carte.giant().Position).Magnitude > Config.Giant.reach - 3
			giant.Visible = far and ctx.state ~= nil and not ctx.fenetres.any() and (alive or (left > 0 and left <= Config.Giant.warning))
			if giant.Visible then
				label.Text = if alive then ctx.tr("giant_go") else ctx.tr("giant_soon", { Format.time(left) })
				beat.Scale = if alive then wave else 1
			end
		end
	end)
end

return Objectifs
