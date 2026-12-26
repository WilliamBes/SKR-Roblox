-- Le tutoriel à l'écran : une carte qui dit quoi faire, la flèche et la traînée vers le bon endroit,
-- et un doigt qui montre l'outil à prendre. Le serveur donne l'objectif (state.guide).
-- La même flèche mène aussi le joueur à un lieu qu'il a demandé (ctx.showWay), jusqu'à ce qu'il y soit ou qu'il ferme la carte.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Champ = require(ReplicatedStorage.Shared.Champ)
local Marche = require(ReplicatedStorage.Shared.Marche)
local Tutoriel = require(ReplicatedStorage.Shared.Tutoriel)
local Cases = require(script.Parent.Cases)
local Fenetres = require(script.Parent.Fenetres)
local Fleche = require(script.Parent.Fleche)
local MagasinVehicules = require(script.Parent.MagasinVehicules)
local UI = require(script.Parent.Composants)

local GuideTutoriel = {}

local ICONS = { hoe = "houe", plant = "🌱", water = "seau", fill = "💧", refill = "💧", harvest = "🌾", wait = "🌾", take = "📦", ride = "gyropode", sell = "💰", seeds = "🌱", upgrade = "houe", earn = "💰", topup = "💰", buycoop = "🐔", feed = "🐔", hatch = "🥚", egg = "🥚", vehicles = "vendeur" }
-- Où mène la flèche pour chaque objectif hors du champ : la clé de l'état qui donne le lieu
local PLACES = { seeds = "seedMerchant", upgrade = "upgradePad", fill = "fill", refill = "fill", take = "output", ride = "vehicle", buycoop = "coopButton", feed = "coopInput", hatch = "coopOutput", egg = "coopOutput" }
local FREE = { earn = true, topup = true } -- le joueur s'organise : ni flèche ni traînée
local TOOL = { hoe = "hoe", plant = "seed", water = "can" } -- outil à tenir pour l'objectif
local FIELD = { hoe = true, plant = true, water = true, harvest = true, wait = true }
local OBJECTIVES = Tutoriel.WHEAT_DONE - 1 -- points de la carte, au plus
local NARROW = 960 -- sous cette largeur, la carte passe sous le compteur d'argent

-- Un lieu où mener le joueur : text, clé de la carte ; via, un point du chemin ; near, à combien de studs il y est arrivé
export type Way = { icon: string, text: string, target: Vector3, via: Vector3?, near: number }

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

	local dotCount = 0 -- objectifs de la partie en cours
	local way: Way? = nil
	local cross = Fenetres.cross(face, UDim2.new(1, -8, 0, 8), function()
		way = nil
	end)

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
	-- Montre le chemin vers un lieu, à la place de l'objectif du tutoriel
	function ctx.showWay(wanted: Way)
		way = wanted
		ctx.fenetres.close()
	end
	ctx.onState(function(state)
		guide = state.guide
		if guide then
			-- Un point par objectif de la partie en cours : le blé et la vente, puis le poulailler
			local second = state.tutorial >= Tutoriel.WHEAT_DONE
			local first = if second then Tutoriel.WHEAT_DONE - 1 else 0
			local count = if second then #Tutoriel.STEPS - Tutoriel.WHEAT_DONE else OBJECTIVES
			local current = state.tutorial - first
			dotCount = count
			for i, dot in dots do
				dot.Visible = not way and i <= count
				dot.Position = UDim2.new(0.5, 32 + (i - 1 - count / 2) * 27, 1, -22)
				dot.BackgroundColor3 = if i < current then UI.Tones.go[2] elseif i == current then UI.Colors.cream else UI.Tones.sel[3]
			end
		end
	end)

	-- La case à montrer : la plus proche qui convient, chez le joueur
	local function nearestTile(goal: string, position: Vector3): Vector3?
		local now = workspace:GetServerTimeNow()
		local best, bestDistance = nil, math.huge
		for tile, place in Cases.miennes() do
			local distance = (place - position).Magnitude
			if distance < bestDistance and suits(goal, tile, now) then
				best, bestDistance = place, distance
			end
		end
		return best
	end

	-- Le but, et un point du chemin quand il y en a un
	local function targetOf(position: Vector3): (Vector3?, Vector3?)
		local goal = guide.goal
		if FREE[goal] then
			return nil
		elseif FIELD[goal] then
			return nearestTile(goal, position)
		elseif goal == "vehicles" then
			-- Le magasin n'est pas encore debout : la carte seule
			if not guide.dealer then
				return nil
			end
			return MagasinVehicules.chemin(guide.dealer)
		end
		return guide[PLACES[goal] or "merchant"]
	end

	-- Taille et texte de la carte, à chaque nouvel objectif avec un petit rebond. La croix prend la place des points.
	local function present(goal: string, picture: string, crossed: boolean)
		if goal == shownGoal then
			return
		end
		shownGoal = goal
		UI.setEmoji(icon, picture)
		pop.Scale = 0.7
		cross.Visible = crossed
		title.Position = UDim2.fromOffset(78, if crossed then 7 else 9)
		title.Size = UDim2.new(1, if crossed then -146 else -92, 0, if crossed then 50 else 27)
		for i, dot in dots do
			dot.Visible = not crossed and i <= dotCount
		end
	end

	local arrow = Fleche.new()
	local target: Vector3?, through: Vector3? = nil, nil
	local since, clock = 0, 0
	-- Passé le point du chemin, on va tout droit
	local function lead(goal: Vector3?, position: Vector3, via: Vector3?)
		local direct = goal ~= nil and via ~= nil and (position - goal).Magnitude < (via - goal).Magnitude + 6
		arrow.show(goal, position, ctx.state.farm, clock, if direct then nil else via)
	end
	RunService.Heartbeat:Connect(function(dt)
		clock += dt
		since += dt
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		if way and root and root:IsA("BasePart") and (root.Position - way.target).Magnitude < way.near then
			way = nil -- arrivé
		end
		local open = ctx.fenetres.any()
		local drop = if workspace.CurrentCamera.ViewportSize.X / ctx.scale.Scale < NARROW then 62 else 0
		if not (guide or way) or not root or not root:IsA("BasePart") then
			card.Visible = false
			finger.Visible = false
			-- La place revient à la mission suivie (voir SuiviMission)
			ctx.messagesBelowGoal(ctx.showMission(not (guide or way) and not open, drop), drop)
			arrow.show(nil, nil, nil, clock)
			return
		end
		ctx.showMission(false, 0)
		pop.Scale += (1 - pop.Scale) * math.min(1, dt * 10)
		card.Visible = not open
		card.Position = UDim2.new(0.5, 10, 0, 14 + drop)
		ctx.messagesBelowGoal(not open, drop)

		local going = way
		if going then
			present(going.text, going.icon, true)
			title.Text = ctx.tr(going.text)
			finger.Visible = false
			lead(going.target, root.Position, going.via)
			return
		end

		if since >= 0.2 then
			since = 0
			target, through = targetOf(root.Position)
		end
		local goal = guide.goal
		present(goal, ICONS[goal], false)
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

		finger.Visible = pick and not open
		if pick then
			local button = ctx.toolButton(tool)
			local scale = ctx.scale.Scale
			local top = button.AbsolutePosition + Vector2.new(button.AbsoluteSize.X / 2, 0)
			-- Les graines ont leurs compteurs de rareté au-dessus : le doigt se pose plus haut
			local above = if tool == "seed" then 40 else 4
			finger.Position = UDim2.fromOffset(top.X / scale, top.Y / scale - above - math.abs(math.sin(clock * 5)) * 14)
		end
		lead(target, root.Position, through)
	end)
end

return GuideTutoriel
