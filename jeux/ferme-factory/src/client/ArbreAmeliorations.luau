-- L'arbre d'améliorations du personnage ou d'un bâtiment : à gauche, une branche d'alvéoles par amélioration,
-- tout ce qui reste à découvrir en gris ; à droite, la fiche de la branche choisie, qui explique ce qu'elle change
-- et permet de l'acheter. Il s'ouvre en marchant sur le panneau au sol, et se rouvre avec l'invite du panneau.
-- Une branche shop (les véhicules) ne s'achète pas ici : une seule case, et une fiche qui montre le chemin du magasin.
-- Glisser pour se déplacer, molette ou pincement pour zoomer.
local CollectionService = game:GetService("CollectionService")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Arbre = require(ReplicatedStorage.Shared.Arbre)
local Config = require(ReplicatedStorage.Shared.Config)
local Dessins = require(ReplicatedStorage.Shared.Dessins)
local Garage = require(ReplicatedStorage.Shared.Garage)
local Marche = require(ReplicatedStorage.Shared.Marche)
local Progression = require(ReplicatedStorage.Shared.Progression)
local Fenetres = require(script.Parent.Fenetres)
local Hud = require(script.Parent.Hud)
local MagasinVehicules = require(script.Parent.MagasinVehicules)
local UI = require(script.Parent.Composants)

local ArbreAmeliorations = {}

local HEIGHT = 88 -- hauteur d'une alvéole
local WIDTH = HEIGHT * math.sqrt(3) / 2
local STEP = 112 -- distance entre deux alvéoles d'une branche
local SPACE = 34 -- vide entre les premières alvéoles de deux branches voisines
local FIRST = 122 -- distance minimale entre le centre et la première
local LABEL = Vector2.new(190, 44) -- nom d'une branche, au bout
local LAYOUT = { width = WIDTH + SPACE, minimum = FIRST, step = STEP, fork = 200, spread = math.rad(34) }
local DRAG = 10 -- pixels à partir desquels un appui devient un glissement
local ZOOM_MIN, ZOOM_MAX, ZOOM_STEP = 0.36, 1.5, 1.2
local SHEET = 340 -- largeur de la fiche
local MARGIN = 16

local WHITE = Color3.new(1, 1, 1)
local CASH = UI.Colors.cash
local TOO_EXPENSIVE = Color3.fromRGB(255, 208, 202)

-- Alvéole pointue en haut, faite de trois rectangles tournés, en dégradé du haut vers le bas
local function hexagon(parent: GuiObject, height: number, top: Color3, bottom: Color3, zIndex: number, drop: number?)
	for _, turn in { 0, 60, 120 } do
		-- Le rectangle droit ne couvre que la moitié du milieu : il prend le milieu du dégradé
		local from, to = if turn == 0 then 0.25 else 0, if turn == 0 then 0.75 else 1
		UI.make("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.new(0.5, 0, 0.5, drop or 0),
			Size = UDim2.fromOffset(height * math.sqrt(3) / 2, height / 2),
			Rotation = turn,
			BackgroundColor3 = WHITE,
			BorderSizePixel = 0,
			ZIndex = zIndex,
			Parent = parent,
		}, {
			UI.corner(height * 0.05),
			UI.make("UIGradient", { Rotation = 90 - turn, Color = ColorSequence.new(top:Lerp(bottom, from), top:Lerp(bottom, to)) }),
		})
	end
end

-- Ce que donne un rang : un texte, ou les icônes de ce qu'il concerne
local function gain(parent: GuiObject, position: UDim2, width: number, height: number, text: string, props: any)
	local keys = Dessins.split(text)
	if keys then
		for i, key in keys do
			UI.emoji(parent, key, position + UDim2.fromOffset((i - (#keys + 1) / 2) * height, height / 2), height, 4)
		end
		return
	end
	props.AnchorPoint = Vector2.new(0.5, 0)
	props.Position = position
	props.Size = UDim2.fromOffset(width, height)
	props.Text = text
	props.ZIndex = 4
	props.Parent = parent
	UI.text(props)
end

local function id(branch: any): string
	return branch.name or branch.key
end

-- Branches que l'arbre montre pour l'instant
local function shownBranches(state: any, building: string): { any }
	local list = {}
	for _, branch in Config.Trees[building] do
		if Progression.shown(state, building, branch) then
			table.insert(list, branch)
		end
	end
	return list
end

function ArbreAmeliorations.start(ctx: any)
	local player = ctx.player
	local fenetres = ctx.fenetres

	local function branchName(building: string, key: string): string
		local branch = Progression.branch(Config, building, key)
		return ctx.tr("branch_" .. id(branch), if branch.key == "worker" then { ctx.tr("name_" .. branch.employee) } else nil)
	end
	local function titleOf(branch: any): string
		return ctx.tr("up_" .. id(branch), if branch.key == "worker" then { ctx.tr("name_" .. branch.employee) } else nil)
	end

	-- Les tailles relatives suivent déjà l'écran : l'UIScale du ScreenGui ne réduit que les pixels
	local screen = UI.make("Frame", { Name = "Arbre", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1 })
	local window = fenetres.adopt(screen)
	-- Les invites du monde se dessinent devant l'écran : cachées tant que l'arbre est ouvert
	function window.onClose()
		ProximityPromptService.Enabled = true
	end
	-- Fond : un bouton, pour que le doigt qui glisse ne fasse pas tourner la caméra
	UI.make("TextButton", {
		Name = "Fond",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(3, 3),
		BackgroundColor3 = UI.Tones.dark[3],
		BackgroundTransparency = 0.08,
		AutoButtonColor = false,
		Text = "",
		ZIndex = 1,
		Parent = screen,
	})
	-- Ce qui se déplace et grossit
	local content = UI.make("Frame", { Name = "Contenu", BackgroundTransparency = 1, ZIndex = 2, Parent = screen })
	local zoom = UI.make("UIScale", { Parent = content })
	local tree = UI.make("Frame", { Name = "Cases", BackgroundTransparency = 1, Parent = content })

	local building = ""
	local chosen = "" -- branche montrée par la fiche
	local drawn = "" -- résumé de ce qui est dessiné, pour ne redessiner que si ça change
	local pan = Vector2.zero
	local dragged = false
	local moved = false -- le joueur a déplacé ou zoomé l'arbre : il ne se recentre plus seul

	----------------------------------------------------------------------------------------------------
	-- Habillage fixe : titre, niveau et compteur à gauche, argent, fiche et croix à droite

	local title = UI.text({ Position = UDim2.fromOffset(MARGIN + 2, 12), Size = UDim2.fromOffset(330, 32), Max = 25, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 5, Parent = screen })
	local bar = UI.bar(screen, UDim2.fromOffset(MARGIN + 2, 50), UDim2.fromOffset(220, 14), "go", true)
	bar.frame.ZIndex = 5
	local function caption(position: UDim2, anchor: Vector2): TextLabel
		return UI.note({ AnchorPoint = anchor, Position = position, Size = UDim2.fromOffset(300, 24), Max = 17, TextColor3 = WHITE, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 5, Parent = screen })
	end
	local nextLevel = caption(UDim2.fromOffset(MARGIN + 2, 69), Vector2.zero)
	local counter = caption(UDim2.new(0, MARGIN + 2, 1, -10), Vector2.new(0, 1))
	-- En bas, à côté du bouton d'achat : en haut, les messages passeraient dessus
	Hud.money(ctx, UDim2.new(1, -SHEET - MARGIN * 2 - 4, 1, -MARGIN), Vector2.new(1, 1), screen)

	local sheet = UI.make("Frame", {
		Name = "Fiche",
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -MARGIN, 0.5, -3),
		Size = UDim2.new(0, SHEET, 1, -26),
		BackgroundTransparency = 1,
		Active = true,
		ZIndex = 5,
		Parent = screen,
	}, { UI.make("UISizeConstraint", { MaxSize = Vector2.new(SHEET, 560) }) })
	local edge = UI.Tones.sel[3]
	UI.make("Frame", { Position = UDim2.fromOffset(0, 5), Size = UDim2.fromScale(1, 1), BackgroundColor3 = edge, Parent = sheet }, { UI.corner(24), UI.stroke(edge, 2) })
	local paper = UI.make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = UI.Colors.cream, ZIndex = 2, Parent = sheet }, { UI.corner(24), UI.stroke(edge, 2) })
	local page = UI.make("Frame", { Name = "Page", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 2, Parent = paper })
	Fenetres.cross(paper, UDim2.new(1, -12, 0, 12), fenetres.close)
	local left = UI.note({ Name = "Reste", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -12), Size = UDim2.new(1, -40, 0, 22), Max = 16, ZIndex = 3, Parent = paper })
	local buy
	buy = Fenetres.action(paper, UDim2.new(0, 20, 1, -100), UDim2.new(1, -40, 0, 58), "go", function()
		local state = ctx.state
		if Progression.branch(Config, building, chosen).shop then
			MagasinVehicules.montrer(ctx)
			return
		end
		local rank = Progression.rank(state, building, chosen)
		local block, detail = Progression.upgradeBlock(Config, state, building, chosen)
		if Progression.rankSoon(Config, building, chosen, rank + 1) then
			ctx.message(ctx.tr("hint_soon"))
		elseif block == "level" then
			ctx.message(ctx.tr("hint_needLevel", { detail }), "bad")
		elseif block == "employee" then
			ctx.message(ctx.tr("hint_needHire", { ctx.tr("name_" .. detail) }), "bad")
		elseif block == "needs" then
			ctx.message(ctx.tr("hint_needFirst", { branchName(building, detail) }), "bad")
		elseif block == "money" then
			ctx.message(ctx.tr("hint_noMoney"), "bad")
		elseif not block then
			ctx.send("upgrade", building, chosen)
		end
	end, 23)
	buy.button.Name = "Ameliorer"

	local function place()
		content.Position = UDim2.new(0.5, pan.X - (SHEET + MARGIN) / 2, 0.5, pan.Y)
	end
	local function setZoom(value: number)
		local wanted = math.clamp(value, ZOOM_MIN, ZOOM_MAX)
		pan *= wanted / zoom.Scale
		zoom.Scale = wanted
		place()
	end

	-- Effet d'un rang, écrit en entier : les réserves se comptent en caisses, et un véhicule a un nom
	local function effect(branch: any, rank: number): string
		if branch.shop then
			return ctx.tr("name_" .. Garage.driven(Config, ctx.state, "player"))
		end
		local text = Arbre.effect(Config, building, branch, branch.values[rank + 1])
		return if Arbre.inCrates(building, branch.key) then ctx.tr("tree_crates", { text }) else text
	end

	----------------------------------------------------------------------------------------------------
	-- La fiche

	-- Cadre d'une valeur, vert pour ce qu'on gagne ou ce qu'on a déjà
	local function frameOf(position: UDim2, size: UDim2, green: boolean): Frame
		return UI.make("Frame", {
			Position = position,
			Size = size,
			BackgroundColor3 = if green then Color3.fromHex("dcf3d3") else Color3.fromHex("f1eaf5"),
			ZIndex = 2,
			Parent = page,
		}, { UI.corner(14), UI.stroke(if green then Color3.fromHex("7cc76c") else Color3.fromHex("e0d3e6"), 2) })
	end

	-- Case d'une valeur, sous son titre « Maintenant » ou « Après »
	local BOX, SMALL_BOX = 74, 42 -- hauteurs, avec ou sans titre
	local function box(x: UDim2, width: number, y: number, key: string?, value: string, after: boolean)
		local color = if after then UI.Colors.gain else UI.Colors.ink
		local frame = frameOf(x + UDim2.fromOffset(0, y), UDim2.fromOffset(width, if key then BOX else SMALL_BOX), after)
		if key then
			UI.note({ Position = UDim2.fromOffset(6, 7), Size = UDim2.new(1, -12, 0, 20), Max = 15, TextColor3 = if after then color else nil, Text = ctx.tr(key), Parent = frame })
		end
		gain(frame, UDim2.new(0.5, 0, 0, if key then 30 else 7), width - 16, if key then 34 else 28, value, { Max = if key then 29 else 23, TextColor3 = color })
	end

	-- Ce qu'on a et, s'il reste un rang, ce qu'on aura ; dessous, ce que ces valeurs comptent. Renvoie où continuer.
	local function compare(y: number, titled: boolean, now: string, after: string?, unit: string): number
		local height = if titled then BOX else SMALL_BOX
		local before = if titled then "tree_before" else nil
		if after then
			box(UDim2.fromOffset(20, 0), 126, y, before, now, false)
			box(UDim2.new(1, -146, 0, 0), 126, y, if titled then "tree_after" else nil, after, true)
			UI.glyph(page, "arrow", UDim2.new(0.5, 0, 0, y + height / 2), 26, UI.Tones.go[2])
		else
			box(UDim2.fromOffset(20, 0), SHEET - 40, y, before, now, true)
		end
		UI.note({ Position = UDim2.fromOffset(20, y + height + 6), Size = UDim2.new(1, -40, 0, 20), Max = 15, Text = unit, Parent = page })
		return y + height + 26
	end

	local function note(y: number, height: number, text: string, color: Color3?)
		UI.note({ Position = UDim2.fromOffset(20, y), Size = UDim2.new(1, -40, 0, height), Max = 16, Text = text, TextColor3 = color, TextXAlignment = Enum.TextXAlignment.Left, Parent = page })
	end

	-- En-tête : dessin, titre, et un point par rang, plein s'il est acheté
	local function head(branch: any, picture: string, rank: number, max: number)
		local icon = UI.make("Frame", { Position = UDim2.fromOffset(16, 16), Size = UDim2.fromOffset(66, 74), BackgroundTransparency = 1, ZIndex = 2, Parent = page })
		local tone = UI.Tones[branch.tone]
		hexagon(icon, 74, tone[3], tone[3], 1)
		hexagon(icon, 66, tone[1], tone[2], 2)
		UI.emoji(icon, picture, UDim2.fromScale(0.5, 0.5), 38, 4)
		UI.text({
			Position = UDim2.fromOffset(94, 16),
			Size = UDim2.new(1, -94 - 68, 0, 50),
			Max = 23,
			Text = titleOf(branch),
			TextColor3 = UI.Colors.ink,
			TextXAlignment = Enum.TextXAlignment.Left,
			Parent = page,
		})
		for i = 1, max do
			UI.make("Frame", {
				Position = UDim2.fromOffset(95 + (i - 1) * 22, 74),
				Size = UDim2.fromOffset(17, 10),
				BackgroundColor3 = if i <= rank then UI.Tones.sel[2] else UI.Colors.track,
				ZIndex = 3,
				Parent = page,
			}, { UI.corner(5), UI.stroke(if i <= rank then UI.Tones.sel[3] else UI.Colors.trackEdge, 2) })
		end
		UI.note({ Position = UDim2.fromOffset(97 + max * 22, 69), Size = UDim2.fromOffset(90, 20), Max = 15, Text = ctx.tr("tree_rank", { rank, max }), TextXAlignment = Enum.TextXAlignment.Left, Parent = page })
	end

	-- Fiche des véhicules : combien le joueur en a, celui qu'il conduit, puis tous ceux du magasin, voilés tant qu'ils ne sont
	-- pas à lui, avec le premier qui vaut mieux que les siens
	local function writeShop(state: any, branch: any)
		local owned, total = Garage.count(Config, state)
		local kind = Garage.driven(Config, state, "player")
		head(branch, branch.icon, owned, total)
		note(100, 60, ctx.tr("upinfo_" .. id(branch)), UI.Colors.ink)
		box(UDim2.fromOffset(20, 0), SHEET - 40, 168, "tree_before", ctx.tr("name_" .. kind), true)
		UI.note({ Position = UDim2.fromOffset(20, 245), Size = UDim2.new(1, -40, 0, 20), Max = 15, Text = `{Config.Vehicles[kind].slots} {ctx.tr("unit_vehicle")}`, Parent = page })
		local each = (SHEET - 40 + 8) / 4
		local better: string? = nil
		for i, other in Config.VehicleOrder do
			local mine = Garage.owns(Config, state, other)
			local tile = frameOf(UDim2.fromOffset(20 + (i - 1) % 4 * each, 306 + (i - 1) // 4 * 70), UDim2.fromOffset(each - 8, 62), mine)
			UI.emoji(tile, Config.Vehicles[other].icon, UDim2.fromScale(0.5, 0.5), 50)
			if mine then
				better = nil
			else
				better = better or other
				UI.make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = UI.Colors.cream, BackgroundTransparency = 0.35, ZIndex = 4, Parent = tile }, { UI.corner(14) })
			end
		end
		if better then
			note(274, 22, ctx.tr("tree_then", { ctx.tr("name_" .. better), Config.Vehicles[better].level }))
		end
	end

	local function writeSheet(state: any)
		page:ClearAllChildren()
		local branch = Progression.branch(Config, building, chosen)
		if branch.shop then
			writeShop(state, branch)
			return
		end
		local rank, max = Progression.rank(state, building, chosen), #branch.costs
		head(branch, branch.icon, rank, max)
		note(102, 46, ctx.tr("upinfo_" .. id(branch)), UI.Colors.ink)
		local now, after = branch.values[rank + 1], branch.values[rank + 2]
		local y = compare(158, true, Arbre.effect(Config, building, branch, now), after and Arbre.effect(Config, building, branch, after), ctx.tr("unit_" .. id(branch)))
		-- Le seau change aussi la zone arrosée
		if Arbre.zone(Config, branch, now) then
			y = compare(y + 6, false, Arbre.zone(Config, branch, now) :: string, after and Arbre.zone(Config, branch, after), ctx.tr("unit_farmerCan"))
		end

		-- Le niveau exigé, puis ce qui vient après
		if rank < max then
			local level = branch.levels[rank + 1]
			local enough = Progression.hasLevel(Config, state, building, level)
			local color = if enough then UI.Tones.go[2] else UI.Colors.poor
			UI.glyph(page, if enough then "check" else "lock", UDim2.fromOffset(31, y + 26), 20, color)
			UI.note({
				Position = UDim2.fromOffset(50, y + 15),
				Size = UDim2.new(1, -70, 0, 22),
				Max = 16,
				Text = ctx.tr(if enough then "tree_levelOk" else "tree_levelNo", { ctx.tr("name_" .. building), level }),
				TextColor3 = if enough then UI.Colors.ink else color,
				TextXAlignment = Enum.TextXAlignment.Left,
				Parent = page,
			})
			note(y + 46, 22, if rank + 1 >= max then ctx.tr("tree_last") else ctx.tr("tree_then", { effect(branch, rank + 2), branch.levels[rank + 2] }))
		end
	end

	-- Le bouton d'achat dit toujours ce qui bloque
	local function writeBuy(state: any)
		local branch = Progression.branch(Config, building, chosen)
		if branch.shop then
			buy.set(ctx.tr("tree_way"), "go")
			left.Text = ""
			return
		end
		local rank = Progression.rank(state, building, chosen)
		local block, detail = Progression.upgradeBlock(Config, state, building, chosen)
		local cost = branch.costs[rank + 1]
		left.Text = ""
		if block == "max" then
			buy.set(ctx.tr("ui_max"), "sel")
		elseif Progression.rankSoon(Config, building, chosen, rank + 1) then
			buy.set(ctx.tr("ui_soon"), "off")
		elseif block == "level" then
			buy.set(ctx.tr("ui_needLevel", { ctx.tr("name_" .. building), detail }), "off")
			left.Text = Marche.money(cost)
		elseif block == "employee" then
			buy.set(ctx.tr("hint_needHire", { ctx.tr("name_" .. detail) }), "off")
		elseif block == "needs" then
			buy.set(ctx.tr("hint_needFirst", { branchName(building, detail) }), "off")
		elseif block == "money" then
			buy.set(ctx.tr("ui_upgrade") .. " · " .. Marche.money(cost), "off", UI.Colors.poor)
			left.Text = ctx.tr("ui_missing", { Marche.money(cost - state.money + 0.005) })
		else
			buy.set(ctx.tr("ui_upgrade") .. " · " .. UI.cash(Marche.money(cost)), "go")
			left.Text = ctx.tr("ui_left", { Marche.money(state.money - cost) })
		end
	end

	----------------------------------------------------------------------------------------------------
	-- Les cases

	-- Fond d'une case. look : "bought", "next", "locked", "later" ou "future"
	local function hex(name: string, x: number, y: number, height: number, tone: string, look: string, selected: boolean): TextButton
		local colors = UI.Tones[tone]
		local holder = UI.make("TextButton", {
			Name = name,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromOffset(x, y),
			Size = UDim2.fromOffset(height * math.sqrt(3) / 2, height),
			BackgroundTransparency = 1,
			Text = "",
			ZIndex = if selected then 4 else 3,
			Parent = tree,
		})
		if selected or look == "next" then
			hexagon(holder, height + (if selected then 14 else 8), if selected then CASH else WHITE, if selected then CASH else WHITE, 1, 1)
		end
		local dim = look == "locked" or look == "later"
		hexagon(holder, height, colors[4], colors[4], 2, 3)
		hexagon(holder, height, if dim then colors[4] else colors[3], if dim then colors[4] else colors[3], 2)
		local top, bottom = colors[1], colors[2]
		if look == "later" then
			top, bottom = colors[3]:Lerp(colors[4], 0.4), colors[4]
		elseif look == "locked" then
			top, bottom = colors[3], colors[3]
		end
		hexagon(holder, height - 9, top, bottom, 3)
		-- Reflet en diagonale
		UI.make("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.33, 0.45),
			Size = UDim2.fromScale(0.26, 0.6),
			Rotation = 22,
			BackgroundColor3 = WHITE,
			BackgroundTransparency = if dim or look == "future" then 0.94 else 0.84,
			ZIndex = 3,
			Parent = holder,
		}, { UI.corner(6) })
		return holder
	end

	local refresh: (any, boolean?) -> ()

	-- Une case de la branche : son dessin, ce qu'elle donne, et son prix ou le niveau demandé. Celle des véhicules n'a que
	-- son dessin.
	local function cell(state: any, branch: any, x: number, y: number, n: number, kind: string)
		local look, foot, tint = kind, "", CASH
		if kind ~= "bought" then
			local block = if kind == "next" then Progression.upgradeBlock(Config, state, building, branch.key) else nil
			local level = branch.levels[n]
			if not Progression.hasLevel(Config, state, building, level) then
				foot, tint = ctx.tr("ui_level", { level }), WHITE
				look = if kind == "next" then "locked" else "later"
			else
				foot = Marche.money(branch.costs[n])
				if block == "employee" or block == "needs" then
					look = "locked"
				elseif block == "money" then
					tint = TOO_EXPENSIVE
				end
			end
		end
		local outline = UI.Tones[branch.tone][4]
		local holder = hex(branch.key .. n, x, y, HEIGHT, branch.tone, look, (kind == "next" or branch.shop) and branch.key == chosen)
		local plain = foot == ""
		if branch.shop then
			UI.emoji(holder, branch.icon, UDim2.fromScale(0.5, 0.5), 46, 4)
		else
			UI.emoji(holder, branch.icon, UDim2.fromScale(0.5, if plain then 0.36 else 0.27), if plain then 36 else 27, 4)
			gain(holder, UDim2.fromScale(0.5, if plain then 0.6 else 0.42), WIDTH - 12, 21, Arbre.effect(Config, building, branch, branch.values[n + 1]), { Max = 18, Outline = outline })
		end
		if not plain then
			gain(holder, UDim2.fromScale(0.5, 0.67), WIDTH - 22, 18, foot, { Max = 16, Outline = outline, TextColor3 = tint })
		end
		holder.Activated:Connect(function()
			if not dragged then
				chosen = branch.key
				drawn = ""
				refresh(ctx.state)
			end
		end)
	end

	-- Une branche : ses cases reliées, puis son nom et son effet actuel au bout, écrits vers l'extérieur
	local function drawBranch(state: any, plan: any)
		local branch, tone = plan.branch, UI.Tones[plan.branch.tone]
		for n, kind in plan.cells do
			local x, y = Arbre.spot(plan.at, branch.bend, STEP, n)
			local fromX, fromY = Arbre.spot(plan.at, branch.bend, STEP, n - 1)
			-- Trait depuis la case d'avant
			UI.make("Frame", {
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromOffset((fromX + x) / 2, (fromY + y) / 2),
				Size = UDim2.fromOffset(math.sqrt((x - fromX) ^ 2 + (y - fromY) ^ 2), 10),
				Rotation = math.deg(math.atan2(y - fromY, x - fromX)),
				BackgroundColor3 = if kind == "future" then UI.Tones.future[3] else tone[3],
				BorderSizePixel = 0,
				ZIndex = 1,
				Parent = tree,
			})
			if kind == "future" then
				hex(branch.key .. n, x, y, HEIGHT, "future", "future", false).Interactable = false
			else
				cell(state, branch, x, y, n, kind)
			end
		end
		if plan.corner then
			local words = UI.make("Frame", { Position = UDim2.fromOffset(plan.corner.X, plan.corner.Y), Size = UDim2.fromOffset(LABEL.X, LABEL.Y), BackgroundTransparency = 1, ZIndex = 5, Parent = tree })
			UI.text({ Size = UDim2.new(1, 0, 0, 24), Max = 18, Text = titleOf(branch), TextColor3 = tone[1]:Lerp(WHITE, 0.4), TextXAlignment = plan.align, Parent = words })
			UI.note({
				Position = UDim2.fromOffset(0, 23),
				Size = UDim2.new(1, 0, 0, 20),
				Max = 15,
				Text = ctx.tr("tree_now", { effect(branch, plan.rank) }),
				TextColor3 = WHITE,
				TextXAlignment = plan.align,
				Parent = words,
			})
		end
	end

	-- Dessine l'arbre et renvoie ses bords : gauche, haut, droite, bas. growing : une branche par image, pour que l'ouverture
	-- ne fige rien
	local drawing = 0
	local function render(state: any, growing: boolean): (number, number, number, number)
		tree:ClearAllChildren()
		local places = Arbre.layout(Config.Trees[building], LAYOUT)
		-- Au moins la case du centre, avec un peu d'air
		local minX, minY, maxX, maxY = -HEIGHT, -HEIGHT, HEIGHT, HEIGHT
		local plans = {}
		for _, branch in Config.Trees[building] do
			local at = places[branch.key]
			local rank = Progression.rank(state, building, branch.key)
			local shown = Progression.shown(state, building, branch)
			local cells = if branch.shop then { "bought" } else Arbre.cells(rank, #branch.costs, shown)
			local plan: any = { branch = branch, at = at, rank = rank, cells = cells }
			table.insert(plans, plan)
			for n in cells do
				local x, y = Arbre.spot(at, branch.bend, STEP, n)
				minX, minY = math.min(minX, x - HEIGHT / 2), math.min(minY, y - HEIGHT / 2)
				maxX, maxY = math.max(maxX, x + HEIGHT / 2), math.max(maxY, y + HEIGHT / 2)
			end
			if shown then
				local endX, endY, dx, dy = Arbre.spot(at, branch.bend, STEP, #cells)
				local beyond = HEIGHT / 2 + 8
				local side = if dx < -0.3 then 1 elseif dx > 0.3 then 0 else 0.5
				local corner = Vector2.new(endX + dx * beyond, endY + dy * beyond) - Vector2.new(side, 0.5 - dy * 0.5) * LABEL
				plan.corner = corner
				plan.align = if side == 1 then Enum.TextXAlignment.Right elseif side == 0 then Enum.TextXAlignment.Left else Enum.TextXAlignment.Center
				minX, minY = math.min(minX, corner.X), math.min(minY, corner.Y)
				maxX, maxY = math.max(maxX, corner.X + LABEL.X), math.max(maxY, corner.Y + LABEL.Y)
			end
		end
		local center = hex("Centre", 0, 0, HEIGHT + 14, "card", "bought", false)
		UI.emoji(center, Config.BuildingIcons[building], UDim2.fromScale(0.5, 0.5), 56, 4)
		drawing += 1
		local turn = drawing
		task.spawn(function()
			for _, plan in plans do
				if growing then
					task.wait()
				end
				-- Redessiné entre-temps
				if turn ~= drawing then
					return
				end
				drawBranch(state, plan)
			end
		end)
		return minX, minY, maxX, maxY
	end

	-- Tout l'arbre visible dans la place à gauche de la fiche
	local function fit(minX: number, minY: number, maxX: number, maxY: number)
		local size = screen.AbsoluteSize / ctx.scale.Scale
		local width, height = size.X - SHEET - MARGIN * 4, size.Y - 24
		local scale = math.clamp(math.min(width / (maxX - minX), height / (maxY - minY)), ZOOM_MIN, 1.3)
		zoom.Scale = scale
		pan = -Vector2.new(minX + maxX, minY + maxY) / 2 * scale
		place()
	end

	function refresh(state: any, growing: boolean?)
		local level, gained, needed = Progression.level(state.xp[building] or 0, Config.Levels[building])
		title.Text = ctx.tr("name_" .. building) .. " · " .. ctx.tr("ui_level", { level })
		bar.set(gained / needed)
		nextLevel.Text = ctx.tr("level_next", { level + 1, math.ceil(needed - gained) })
		counter.Text = ctx.tr("tree_count", { Progression.count(Config, state, building) })

		local summary: { any } = { building, chosen, ctx.locale(), level, Garage.driven(Config, state, "player"), Garage.count(Config, state) }
		for _, branch in shownBranches(state, building) do
			local block = Progression.upgradeBlock(Config, state, building, branch.key)
			table.insert(summary, Progression.rank(state, building, branch.key) .. (block or ""))
		end
		local wanted = table.concat(summary, ".")
		if wanted ~= drawn then
			drawn = wanted
			local minX, minY, maxX, maxY = render(state, growing == true)
			if not moved then
				fit(minX, minY, maxX, maxY)
			end
			writeSheet(state)
		end
		writeBuy(state)
	end

	ctx.onState(function(state)
		if fenetres.isOpen(window) then
			refresh(state)
		end
	end)

	ctx.onEvent("upgraded", function(key: string, branch: string)
		ctx.message(ctx.tr("msg_upgraded", { branchName(key, branch) }), "upgrade", Progression.branch(Config, key, branch).icon)
	end)

	-- La branche montrée à l'ouverture : la première qu'on peut acheter, sinon la première qui s'achète ici
	local function suggest(state: any): string
		local first = ""
		for _, branch in shownBranches(state, building) do
			if not Progression.upgradeBlock(Config, state, building, branch.key) then
				return branch.key
			elseif first == "" and not branch.shop then
				first = branch.key
			end
		end
		return first
	end

	local function open(key: string)
		if not ctx.state then
			return
		end
		building = key
		chosen = suggest(ctx.state)
		drawn = ""
		moved = false
		fenetres.open(window)
		ProximityPromptService.Enabled = false
		refresh(ctx.state, true)
	end

	----------------------------------------------------------------------------------------------------
	-- Glisser, molette et pincement

	local press: InputObject? = nil
	local start, last = Vector2.zero, Vector2.zero
	local pinching = false
	local pinchFrom = 1

	local function point(input: InputObject): Vector2
		return Vector2.new(input.Position.X, input.Position.Y)
	end
	local function onSheet(input: InputObject): boolean
		return input.Position.X >= sheet.AbsolutePosition.X
	end

	UserInputService.InputBegan:Connect(function(input)
		local kind = input.UserInputType
		if not fenetres.isOpen(window) or (kind ~= Enum.UserInputType.MouseButton1 and kind ~= Enum.UserInputType.Touch) or onSheet(input) then
			return
		end
		if not press then
			press = input
			start, last = point(input), point(input)
			dragged = false
		end
	end)
	UserInputService.InputChanged:Connect(function(input)
		if not fenetres.isOpen(window) then
			return
		end
		if input.UserInputType == Enum.UserInputType.MouseWheel then
			moved = true
			setZoom(zoom.Scale * (if input.Position.Z > 0 then ZOOM_STEP else 1 / ZOOM_STEP))
			return
		end
		if not press or pinching then
			return
		end
		local mouse = press.UserInputType == Enum.UserInputType.MouseButton1 and input.UserInputType == Enum.UserInputType.MouseMovement
		if not mouse and input ~= press then
			return
		end
		local here = point(input)
		if (here - start).Magnitude > DRAG then
			dragged = true
			moved = true
		end
		if dragged then
			pan += (here - last) / ctx.scale.Scale
			place()
		end
		last = here
	end)
	UserInputService.InputEnded:Connect(function(input)
		if press and (input == press or input.UserInputType == Enum.UserInputType.MouseButton1) then
			press = nil
		end
	end)
	UserInputService.TouchPinch:Connect(function(_, scale: number, _, phase: Enum.UserInputState)
		if not fenetres.isOpen(window) then
			return
		end
		if phase == Enum.UserInputState.Begin then
			pinching = true
			dragged = true
			moved = true
			pinchFrom = zoom.Scale
		elseif phase == Enum.UserInputState.Change then
			setZoom(pinchFrom * scale)
		else
			pinching = false
			press = nil
		end
	end)

	----------------------------------------------------------------------------------------------------
	-- Marcher sur un panneau de sa ferme ouvre l'arbre ; s'en éloigner le ferme. Une fois fermé, l'invite du
	-- panneau le rouvre sans bouger

	local standing: Instance? = nil
	local openedOn: BasePart? = nil
	ProximityPromptService.PromptTriggered:Connect(function(prompt: ProximityPrompt)
		local pad = prompt.Parent
		if pad and pad:IsA("BasePart") and pad:HasTag("PanneauArbre") and not fenetres.any() then
			openedOn = pad
			open(pad:GetAttribute("Building") :: any)
		end
	end)
	local since = 0
	RunService.Heartbeat:Connect(function(dt)
		since += dt
		if since < 0.15 then
			return
		end
		since = 0
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		if not root or not root:IsA("BasePart") then
			return
		end
		local found: BasePart? = nil
		for _, pad in CollectionService:GetTagged("PanneauArbre") do
			if pad:IsA("BasePart") and pad:GetAttribute("Owner") == player.UserId then
				local offset = root.Position - pad.Position
				if Vector2.new(offset.X, offset.Z).Magnitude <= Config.Pads.radius and math.abs(offset.Y) <= Config.Pads.height then
					found = pad
				end
			end
		end
		-- Fermer d'abord : on peut passer d'un panneau à l'autre d'un seul coup
		if openedOn and fenetres.isOpen(window) and (root.Position - openedOn.Position).Magnitude > Config.Pads.leave then
			fenetres.close()
		end
		if found and found ~= standing and not fenetres.any() then
			openedOn = found
			open(found:GetAttribute("Building") :: any)
		end
		standing = found
	end)
end

return ArbreAmeliorations
