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

local ICONS = { hoe = "houe", plant = "🌱", water = "seau", fill = "💧", refill = "💧", harvest = "🌾", wait = "🌾", take = "📦", ride = "gyropode", sell = "💰", seeds = "🌱", upgrade = "houe", earn = "💰", topup = "💰", buycoop = "🐔", feed = "🐔", hatch = "🥚", egg = "🥚" }
-- Où mène la flèche pour chaque objectif hors du champ : la clé de l'état qui donne le lieu
local PLACES = { seeds = "seedMerchant", upgrade = "upgradePad", fill = "fill", refill = "fill", take = "output", ride = "vehicle", buycoop = "coopButton", feed = "coopInput", hatch = "coopOutput", egg = "coopOutput" }
local FREE = { earn = true, topup = true } -- le joueur s'organise : ni flèche ni traînée
local TOOL = { hoe = "hoe", plant = "seed", water = "can" } -- outil à tenir pour l'objectif
local FIELD = { hoe = true, plant = true, water = true, harvest = true, wait = true }
local OBJECTIVES = Tutoriel.WHEAT_DONE - 1 -- points de la carte, au plus
local NARROW = 960 -- sous cette largeur, la carte passe sous le compteur d'argent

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
		AnchorPoint = Vector2.new(0.5, 0),
		Size = UDim2.fromOffset(400, 66),
		BackgroundTransparency = 1,
		Visible = false,
		Parent = ctx.gui,
	})
	local pop = UI.make("UIScale", { Parent = card })
	local face = UI.surface(card, "sel", 22)
	local badge = UI.make("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0, 26, 0.5, 0),
		Size = UDim2.fromOffset(80, 80),
		BackgroundColor3 = UI.Colors.cream,
		ZIndex = 3,
		Parent = face,
	}, { UI.corner(40), UI.stroke(UI.Tones.sel[3], 2.5) })
	local icon = UI.emoji(badge, "houe", UDim2.fromScale(0.5, 0.5), 54, 4)
	local title = UI.text({ Position = UDim2.fromOffset(78, 9), Size = UDim2.new(1, -92, 0, 27), Max = 21, Text = "", Tone = "sel", Parent = face })
	local dots = {}
	for i = 1, OBJECTIVES do
		dots[i] = UI.make("Frame", { Size = UDim2.fromOffset(20, 11), ZIndex = 3, Parent = face }, { UI.corner(6), UI.stroke(UI.Tones.sel[4], 2) })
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
				dot.Position = UDim2.new(0.5, 32 + (i - 1 - count / 2) * 27, 1, -22)
				dot.BackgroundColor3 = if i < current then UI.Tones.go[2] elseif i == current then UI.Colors.cream else UI.Tones.sel[3]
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
		if FREE[goal] then
			return nil
		elseif FIELD[goal] then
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
			ctx.messagesBelowGoal(false)
			arrow.show(nil, nil, nil, clock)
			return
		end
		if since >= 0.2 then
			since = 0
			target = targetOf(root.Position)
		end
		pop.Scale += (1 - pop.Scale) * math.min(1, dt * 10)

		local goal = guide.goal
		local tool = TOOL[goal]
		local pick = tool ~= nil and ctx.toolSelected() ~= tool
		local text = if pick then ctx.tr("tut_pick", { ctx.tr("tool_" .. tool) }) else ctx.tr("tut_" .. goal, if goal == "earn" then { Marche.money(guide.save.price) } else nil)
		if not pick and guide.done then
			text ..= "  " .. guide.done .. "/" .. guide.total
		elseif not pick and guide.save then
			-- Ce qui est vendu, ou l'argent réuni pour le poulailler
			text ..= "  " .. Marche.money(guide.save.money) .. " / " .. Marche.money(guide.save.price)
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
		local drop = if workspace.CurrentCamera.ViewportSize.X / ctx.scale.Scale < NARROW then 62 else 0
		card.Position = UDim2.new(0.5, 10, 0, 14 + drop)
		ctx.messagesBelowGoal(card.Visible, drop)
		arrow.show(target, root.Position, guide.farm, clock)
	end)
end

return GuideTutoriel
