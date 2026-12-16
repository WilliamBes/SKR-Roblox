-- Le tutoriel à l'écran : une carte qui dit quoi faire, la flèche et la traînée vers le bon endroit,
-- et un doigt qui montre l'outil à prendre. Le serveur donne l'objectif (state.guide).
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Champ = require(ReplicatedStorage.Shared.Champ)
local Marche = require(ReplicatedStorage.Shared.Marche)
local Tutoriel = require(ReplicatedStorage.Shared.Tutoriel)
local Fleche = require(script.Parent.Fleche)
local UI = require(script.Parent.Composants)

local GuideTutoriel = {}

local ICONS = { hoe = "houe", plant = "🌱", water = "seau", fill = "💧", harvest = "🌾", wait = "🌾", take = "📦", ride = "🚲", sell = "💰", seeds = "🌱", buycoop = "🐔", feed = "🐔", hatch = "🥚", egg = "🥚" }
-- Où mène la flèche pour chaque objectif hors du champ : la clé de l'état qui donne le lieu
local PLACES = { seeds = "seedMerchant", fill = "fill", take = "output", ride = "bike", buycoop = "coopButton", feed = "coopInput", hatch = "coopOutput", egg = "coopOutput" }
local TOOL = { hoe = "hoe", plant = "seed", water = "can" } -- outil à tenir pour l'objectif
local FIELD = { hoe = true, plant = true, water = true, harvest = true, wait = true }
local OBJECTIVES = Tutoriel.WHEAT_DONE - 1 -- points de la carte, au plus
local SMALL_SCREEN, SMALL_CARD = 500, 0.75 -- sous cette hauteur (téléphone), la carte rétrécit et monte
local PLUM = Color3.fromRGB(48, 26, 52)
local SUN = Color3.fromRGB(255, 204, 40)
local LEAF = Color3.fromRGB(86, 200, 64)

-- La case convient-elle à l'objectif ?
local function suits(goal: string, tile: Instance, now: number): boolean
	local state = tile:GetAttribute("S")
	local ripe = state == Champ.PLANTED and now >= ((tile:GetAttribute("T") :: number?) or 0)
	if goal == "hoe" then
		return state == Champ.DIRT
	elseif goal == "plant" then
		return state == Champ.TILLED
	elseif goal == "water" then
		return state == Champ.PLANTED and not ripe and tile:GetAttribute("W") ~= true
	elseif goal == "harvest" then
		return ripe
	end
	return state == Champ.PLANTED
end

function GuideTutoriel.start(ctx: any)
	local player = ctx.player

	local card = UI.make("Frame", {
		Name = "Tutoriel",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -152),
		Size = UDim2.fromOffset(440, 78),
		BackgroundTransparency = 1,
		Visible = false,
		Parent = ctx.gui,
	})
	local pop = UI.make("UIScale", { Parent = card })
	local face = UI.surface(card, SUN, 24, 0.6)
	local badge = UI.make("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0, 36, 0.5, 0),
		Size = UDim2.fromOffset(88, 88),
		BackgroundColor3 = UI.Colors.cream,
		ZIndex = 3,
		Parent = face,
	}, { UI.corner(44), UI.stroke(PLUM, 4) })
	local icon = UI.emoji(badge, "houe", UDim2.fromScale(0.5, 0.5), 60, 4)
	local title = UI.text({ Position = UDim2.fromOffset(92, 9), Size = UDim2.new(1, -108, 0, 34), Text = "", Parent = face })
	local dots = {}
	for i = 1, OBJECTIVES do
		dots[i] = UI.make("Frame", {
			Position = UDim2.new(0, 150 + (i - 1) * 30, 1, -22),
			Size = UDim2.fromOffset(20, 12),
			ZIndex = 3,
			Parent = face,
		}, { UI.corner(6), UI.stroke(PLUM, 2.5) })
	end

	-- Doigt au-dessus de l'outil à prendre
	local finger = UI.text({
		Name = "Doigt",
		AnchorPoint = Vector2.new(0.5, 1),
		Size = UDim2.fromOffset(64, 64),
		Text = "👇",
		ZIndex = 20,
		Visible = false,
		Parent = ctx.gui,
	})

	local guide: any = nil
	local shownGoal = ""
	ctx.onState(function(state)
		guide = state.guide
		-- La plateforme des cartes est refaite à chaque nouvel objectif, avec un petit rebond
		if guide and guide.goal ~= shownGoal then
			shownGoal = guide.goal
			UI.setEmoji(icon, ICONS[guide.goal])
			pop.Scale = 0.7
		end
		if guide then
			-- Un point par objectif de la partie en cours : le blé et la vente, puis le poulailler
			local second = state.tutorial >= Tutoriel.WHEAT_DONE
			local first = if second then Tutoriel.WHEAT_DONE - 1 else 0
			local count = if second then #Tutoriel.STEPS - Tutoriel.WHEAT_DONE else OBJECTIVES
			local current = state.tutorial - first
			for i, dot in dots do
				dot.Visible = i <= count
				dot.Position = UDim2.new(0, 150 + (i - 1) * 30 + (OBJECTIVES - count) * 15, 1, -22)
				dot.BackgroundColor3 = if i < current then LEAF elseif i == current then UI.Colors.cream else UI.Colors.chip
			end
		end
	end)

	-- La case à montrer : la plus proche qui convient, chez le joueur
	local function nearestTile(goal: string, position: Vector3): Vector3?
		local now = workspace:GetServerTimeNow()
		local best, bestDistance = nil, math.huge
		for _, tile in CollectionService:GetTagged("Case") do
			local parcel = tile.Parent
			local folder = parcel and parcel.Parent
			local farm = folder and folder.Parent
			if tile:IsA("BasePart") and farm and farm:GetAttribute("Owner") == player.UserId and suits(goal, tile, now) then
				local distance = (tile.Position - position).Magnitude
				if distance < bestDistance then
					best, bestDistance = tile.Position, distance
				end
			end
		end
		return best
	end

	local function targetOf(position: Vector3): Vector3?
		local goal = guide.goal
		if FIELD[goal] then
			return nearestTile(goal, position)
		end
		return guide[PLACES[goal] or "merchant"]
	end

	local arrow = Fleche.new()
	local target: Vector3? = nil
	local since, clock = 0, 0
	RunService.Heartbeat:Connect(function(dt)
		clock += dt
		since += dt
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		if not guide or not root or not root:IsA("BasePart") then
			card.Visible = false
			finger.Visible = false
			arrow.show(nil, nil, nil, clock)
			return
		end
		if since >= 0.2 then
			since = 0
			target = targetOf(root.Position)
		end
		local small = workspace.CurrentCamera.ViewportSize.Y < SMALL_SCREEN
		pop.Scale += ((if small then SMALL_CARD else 1) - pop.Scale) * math.min(1, dt * 10)

		local goal = guide.goal
		local tool = TOOL[goal]
		local pick = tool ~= nil and ctx.toolSelected() ~= tool
		local text = if pick then ctx.tr("tut_pick", { ctx.tr("tool_" .. tool) }) else ctx.tr("tut_" .. goal)
		if not pick and guide.done then
			text ..= "  " .. guide.done .. "/" .. guide.total
		elseif not pick and guide.save then
			-- L'argent réuni pour le poulailler
			text ..= "  🐔 " .. Marche.money(guide.save.money) .. " / " .. Marche.money(guide.save.price)
		end
		title.Text = text

		local open = ctx.fenetres.any()
		card.Visible = not open
		finger.Visible = pick and not open
		if pick then
			local button = ctx.toolButton(tool)
			local scale = ctx.scale.Scale
			local top = button.AbsolutePosition + Vector2.new(button.AbsoluteSize.X / 2, 0)
			-- Les graines ont leurs compteurs de rareté au-dessus : le doigt se pose plus haut
			local above = if tool == "seed" then 40 else 4
			finger.Position = UDim2.fromOffset(top.X / scale, top.Y / scale - above - math.abs(math.sin(clock * 5)) * 14)
		end
		-- En bas, la carte laisse la place au doigt. Sur téléphone elle cacherait le personnage :
		-- elle passe sous le compteur d’argent
		card.AnchorPoint = Vector2.new(0.5, if small then 0 else 1)
		card.Position = if small then UDim2.new(0.5, 0, 0, 70) else UDim2.new(0.5, 0, 1, if pick then -256 else -152)
		arrow.show(target, root.Position, guide.farm, clock)
	end)
end

return GuideTutoriel
