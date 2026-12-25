-- La fiche de l'arbre d'améliorations, à droite de l'écran : ce que change la branche choisie, ce qu'on a et ce qu'on aurait, puis
-- un bouton pour l'acheter, ou pour remettre en service une étape déjà achetée. Revenir plus bas que la dernière achetée pose
-- d'abord une question.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Arbre = require(ReplicatedStorage.Shared.Arbre)
local Config = require(ReplicatedStorage.Shared.Config)
local Garage = require(ReplicatedStorage.Shared.Garage)
local Marche = require(ReplicatedStorage.Shared.Marche)
local Progression = require(ReplicatedStorage.Shared.Progression)
local Alveoles = require(script.Parent.Alveoles)
local Fenetres = require(script.Parent.Fenetres)
local MagasinVehicules = require(script.Parent.MagasinVehicules)
local UI = require(script.Parent.Composants)

local ArbreFiche = {}

local SHEET = 340 -- largeur de la fiche
local BOX = 74 -- hauteur du cadre d'une valeur
local PRICE = 112 -- largeur de l'étiquette du prix, sur le bouton
local FEW = 7 -- rangs au-delà desquels leurs points se resserrent
ArbreFiche.WIDTH = SHEET

function ArbreFiche.id(branch: any): string
	return branch.name or branch.key
end
local id = ArbreFiche.id

-- Couleur d'un prix sur une étiquette foncée : rouge si l'argent manque, vert si l'étape s'achète tout de suite (open), crème
-- s'il faut autre chose d'abord
function ArbreFiche.priceColor(state: any, cost: number, open: boolean): Color3
	if cost > state.money + 1e-9 then
		return UI.Colors.unpayable
	end
	return if open then UI.Colors.payable else UI.Colors.cream
end

-- Panneau crème, au bord et à la tranche dorés. Renvoie le panneau, puis sa face
local function panel(props: any): (Frame, Frame)
	local edge = UI.Tones.sel[3]
	props.BackgroundTransparency = 1
	props.Active = true
	local holder = UI.make("Frame", props)
	UI.make("Frame", { Position = UDim2.fromOffset(0, 5), Size = UDim2.fromScale(1, 1), BackgroundColor3 = edge, Parent = holder }, { UI.corner(24), UI.stroke(edge, 2) })
	local face = UI.make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = UI.Colors.cream, ZIndex = 2, Parent = holder }, { UI.corner(24), UI.stroke(edge, 2) })
	return holder, face
end

-- screen : l'écran de l'arbre ; margin : le vide autour de la fiche
function ArbreFiche.new(ctx: any, screen: Frame, margin: number)
	local building, key = "", "" -- la branche montrée
	local wanted: number? = nil -- étape achetée à remettre en service ; sans elle, la fiche parle de la prochaine à acheter

	local sheet, paper = panel({
		Name = "Fiche",
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -margin, 0.5, -3),
		Size = UDim2.new(0, SHEET, 1, -26),
		ZIndex = 5,
		Parent = screen,
	})
	UI.make("UISizeConstraint", { MaxSize = Vector2.new(SHEET, 560), Parent = sheet })
	local page = UI.make("Frame", { Name = "Page", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 2, Parent = paper })
	Fenetres.cross(paper, UDim2.new(1, -12, 0, 12), ctx.fenetres.close)
	local left = UI.note({ Name = "Reste", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -12), Size = UDim2.new(1, -40, 0, 22), Max = 16, ZIndex = 3, Parent = paper })

	----------------------------------------------------------------------------------------------------
	-- Les mots

	local function named(prefix: string, branch: any): string
		return ctx.tr(prefix .. id(branch), if branch.key == "worker" then { ctx.tr("name_" .. branch.employee) } else nil)
	end
	local function branchName(where: string, branch: string): string
		return named("branch_", Progression.branch(Config, where, branch))
	end
	local function title(branch: any): string
		return named("up_", branch)
	end
	local function value(where: string, branch: any, rank: number): string
		return Arbre.effect(Config, where, branch, branch.values[rank + 1])
	end
	-- Effet d'un rang, écrit en entier : les réserves se comptent en caisses, et un véhicule a un nom
	local function effect(state: any, where: string, branch: any, rank: number): string
		if branch.shop then
			return ctx.tr("name_" .. Garage.driven(Config, state, "player"))
		end
		local text = value(where, branch, rank)
		return if Arbre.inCrates(where, branch.key) then ctx.tr("tree_crates", { text }) else text
	end

	----------------------------------------------------------------------------------------------------
	-- La question avant de revenir en arrière : un appui de travers ne change rien

	local question = UI.make("TextButton", {
		Name = "Question",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(3, 3),
		BackgroundColor3 = UI.Colors.veil,
		BackgroundTransparency = 0.4,
		AutoButtonColor = false,
		Text = "",
		Visible = false,
		ZIndex = 8,
		Parent = screen,
	})
	local function leave()
		question.Visible = false
	end
	local function use()
		leave()
		if wanted then
			ctx.send("pick", building, key, wanted)
		end
	end
	question.Activated:Connect(leave)
	local _, card = panel({ Name = "Carte", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(480, 232), Parent = question })
	local asked = UI.text({ Position = UDim2.fromOffset(24, 24), Size = UDim2.new(1, -48, 0, 36), Max = 28, TextColor3 = UI.Colors.ink, ZIndex = 2, Parent = card })
	local reason = UI.note({ Position = UDim2.fromOffset(34, 68), Size = UDim2.new(1, -68, 0, 62), Max = 18, ZIndex = 2, Parent = card })
	local cancel = Fenetres.action(card, UDim2.new(0, 24, 1, -84), UDim2.new(0.5, -32, 0, 56), "card", leave, 21)
	local confirm = Fenetres.action(card, UDim2.new(0.5, 8, 1, -84), UDim2.new(0.5, -32, 0, 56), "info", use, 21)
	confirm.button.Name = "Confirmer"
	local function ask(rank: number, bought: number)
		asked.Text = ctx.tr("tree_ask", { rank })
		reason.Text = ctx.tr("tree_askInfo", { bought })
		cancel.set(ctx.tr("reset_cancel"), "card")
		confirm.set(ctx.tr("tree_use", { rank }), "info")
		question.Visible = true
	end

	local action = Fenetres.action(paper, UDim2.new(0, 20, 1, -100), UDim2.new(1, -40, 0, 58), "go", function()
		local state = ctx.state
		if Progression.branch(Config, building, key).shop then
			MagasinVehicules.montrer(ctx)
			return
		end
		local bought = Progression.rank(state, building, key)
		if wanted then
			if wanted < bought then
				ask(wanted, bought)
			else
				use()
			end
			return
		end
		local block, detail = Progression.upgradeBlock(Config, state, building, key)
		if Progression.rankSoon(Config, building, key, bought + 1) then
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
			ctx.send("upgrade", building, key)
		end
	end, 23)
	action.button.Name = "Ameliorer"
	-- Le prix, à droite du bouton
	local tag = UI.make("Frame", { Name = "Prix", AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -9, 0.5, 0), Size = UDim2.fromOffset(PRICE, 38), BackgroundColor3 = UI.Tones.dark[3], ZIndex = 3, Parent = action.button:FindFirstChild("Face") }, { UI.corner(19) })
	local price = UI.text({ Position = UDim2.fromOffset(9, 5), Size = UDim2.new(1, -18, 1, -10), Max = 22, Outline = UI.Tones.dark[3], Parent = tag })
	-- Ce que dit le bouton, avec le prix de l'étape s'il s'achète
	local function offer(text: string, tone: string, state: any?, cost: number?)
		action.set(text, tone)
		tag.Visible = cost ~= nil
		action.label.Size = UDim2.new(1, if cost then -PRICE - 26 else -20, 0.72, 0)
		if cost then
			price.Text = Marche.money(cost)
			price.TextColor3 = ArbreFiche.priceColor(state, cost, true)
		end
	end

	----------------------------------------------------------------------------------------------------
	-- La page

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

	-- Case d'une valeur, sous son titre
	local function box(x: UDim2, width: number, y: number, name: string, text: string, green: boolean)
		local color = if green then UI.Colors.gain else UI.Colors.ink
		local frame = frameOf(x + UDim2.fromOffset(0, y), UDim2.fromOffset(width, BOX), green)
		UI.note({ Position = UDim2.fromOffset(6, 7), Size = UDim2.new(1, -12, 0, 20), Max = 15, TextColor3 = if green then color else nil, Text = name, Parent = frame })
		Alveoles.gain(frame, UDim2.new(0.5, 0, 0, 30), width - 16, 34, text, { Max = 29, TextColor3 = color })
	end

	local function note(y: number, height: number, text: string, color: Color3?, x: number?)
		UI.note({ Position = UDim2.fromOffset(x or 20, y), Size = UDim2.new(1, -20 - (x or 20), 0, height), Max = 16, Text = text, TextColor3 = color, TextXAlignment = Enum.TextXAlignment.Left, Parent = page })
	end

	-- Une ligne avec son signe : coche, ou cadenas
	local function mark(y: number, fine: boolean, text: string)
		UI.glyph(page, if fine then "check" else "lock", UDim2.fromOffset(31, y + 11), 20, if fine then UI.Tones.go[2] else UI.Colors.poor)
		note(y, 22, text, if fine then UI.Colors.ink else UI.Colors.poor, 50)
	end

	-- En-tête : dessin, titre, et un point par rang, plein s'il est acheté. active : le rang en service, en vert si un plus
	-- haut est acheté
	local function head(branch: any, bought: number, max: number, active: number)
		local icon = UI.make("Frame", { Position = UDim2.fromOffset(16, 16), Size = UDim2.fromOffset(66, 74), BackgroundTransparency = 1, ZIndex = 2, Parent = page })
		local tone = UI.Tones[branch.tone]
		Alveoles.shape(icon, 74, tone[3], tone[3], 1)
		Alveoles.shape(icon, 66, tone[1], tone[2], 2)
		UI.emoji(icon, branch.icon, UDim2.fromScale(0.5, 0.5), 38, 4)
		UI.text({
			Position = UDim2.fromOffset(94, 16),
			Size = UDim2.new(1, -94 - 68, 0, 50),
			Max = 23,
			Text = title(branch),
			TextColor3 = UI.Colors.ink,
			TextXAlignment = Enum.TextXAlignment.Left,
			Parent = page,
		})
		local pitch = if max > FEW then 15 else 22
		for i = 1, max do
			local dot = if i == active and active < bought then UI.Tones.go else UI.Tones.sel
			UI.make("Frame", {
				Position = UDim2.fromOffset(95 + (i - 1) * pitch, 74),
				Size = UDim2.fromOffset(pitch - 5, 10),
				BackgroundColor3 = if i <= bought then dot[2] else UI.Colors.track,
				ZIndex = 3,
				Parent = page,
			}, { UI.corner(5), UI.stroke(if i <= bought then dot[3] else UI.Colors.trackEdge, 2) })
		end
		UI.note({ Position = UDim2.fromOffset(97 + max * pitch, 69), Size = UDim2.new(1, -112 - max * pitch, 0, 20), Max = 15, Text = ctx.tr("tree_rank", { bought, max }), TextXAlignment = Enum.TextXAlignment.Left, Parent = page })
		note(102, 46, ctx.tr("upinfo_" .. id(branch)), UI.Colors.ink)
	end

	-- Fiche des véhicules : combien le joueur en a, celui qu'il conduit, puis tous ceux du magasin, voilés tant qu'ils ne sont
	-- pas à lui, avec le premier qui vaut mieux que les siens
	local function writeShop(state: any, branch: any)
		local owned, total = Garage.count(Config, state)
		local kind = Garage.driven(Config, state, "player")
		head(branch, owned, total, owned)
		box(UDim2.fromOffset(20, 0), SHEET - 40, 168, ctx.tr("tree_before"), ctx.tr("name_" .. kind), true)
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

	local function writePage(state: any)
		page:ClearAllChildren()
		local branch = Progression.branch(Config, building, key)
		if branch.shop then
			writeShop(state, branch)
			return
		end
		local bought, active, max = Progression.rank(state, building, key), Progression.active(state, building, key), #branch.costs
		head(branch, bought, max, active)

		-- Ce qu'on a et, s'il reste un rang ou si on en a touché un, ce qu'on aurait ; dessous, ce que ces valeurs comptent
		local other = wanted or if bought < max then bought + 1 else nil
		local now = value(building, branch, active)
		if other then
			box(UDim2.fromOffset(20, 0), 126, 158, ctx.tr("tree_before"), now, false)
			box(UDim2.new(1, -146, 0, 0), 126, 158, ctx.tr(if wanted then "tree_step" else "tree_after", { other }), value(building, branch, other), other > active)
			UI.glyph(page, "arrow", UDim2.new(0.5, 0, 0, 158 + BOX / 2), 26, UI.Tones.go[2])
		else
			box(UDim2.fromOffset(20, 0), SHEET - 40, 158, ctx.tr("tree_before"), now, true)
		end
		UI.note({ Position = UDim2.fromOffset(20, 164 + BOX), Size = UDim2.new(1, -40, 0, 20), Max = 15, Text = ctx.tr("unit_" .. id(branch)), Parent = page })

		-- Le niveau exigé, puis ce qui vient après
		if wanted then
			mark(274, true, ctx.tr("tree_owned"))
		elseif bought < max then
			local level = branch.levels[bought + 1]
			local enough = Progression.hasLevel(Config, state, building, level)
			mark(274, enough, ctx.tr(if enough then "tree_levelOk" else "tree_levelNo", { ctx.tr("name_" .. building), level }))
			note(304, 22, if bought + 1 >= max then ctx.tr("tree_last") else ctx.tr("tree_then", { effect(state, building, branch, bought + 2), branch.levels[bought + 2] }))
		end
		-- L'étape en service si ce n'est pas la dernière achetée, ou comment en changer
		if active < bought then
			mark(346, true, ctx.tr("tree_inUse", { active, bought }))
		elseif bought > 1 and not wanted then
			note(338, 42, ctx.tr("tree_pick"))
		end
	end

	-- Le bouton dit toujours ce qui bloque
	local function writeAction(state: any)
		local branch = Progression.branch(Config, building, key)
		left.Text, left.TextColor3 = "", UI.Colors.soft
		if branch.shop then
			offer(ctx.tr("tree_way"), "go")
			return
		elseif wanted then
			offer(ctx.tr("tree_use", { wanted }), "info")
			return
		end
		local bought = Progression.rank(state, building, key)
		local block, detail = Progression.upgradeBlock(Config, state, building, key)
		local cost = branch.costs[bought + 1]
		if block == "max" then
			offer(ctx.tr("ui_max"), "sel")
		elseif Progression.rankSoon(Config, building, key, bought + 1) then
			offer(ctx.tr("ui_soon"), "off")
		elseif block == "level" then
			offer(ctx.tr("ui_needLevel", { ctx.tr("name_" .. building), detail }), "off")
			left.Text = Marche.money(cost)
			left.TextColor3 = if cost <= state.money + 1e-9 then UI.Colors.gain else UI.Colors.poor
		elseif block == "employee" then
			offer(ctx.tr("hint_needHire", { ctx.tr("name_" .. detail) }), "off")
		elseif block == "needs" then
			offer(ctx.tr("hint_needFirst", { branchName(building, detail) }), "off")
		elseif block == "money" then
			offer(ctx.tr("ui_upgrade"), "off", state, cost)
			left.Text = ctx.tr("ui_missing", { Marche.money(cost - state.money + 0.005) })
		else
			offer(ctx.tr("ui_upgrade"), "go", state, cost)
			left.Text = ctx.tr("ui_left", { Marche.money(state.money - cost) })
		end
	end

	local written = "" -- résumé de la page, pour ne la réécrire que si elle change
	return {
		frame = sheet,
		title = title,
		branchName = branchName,
		effect = effect,
		leave = leave,
		-- Une question attend sa réponse
		asking = function(): boolean
			return question.Visible
		end,
		-- Montre une branche. rank : l'étape achetée qu'on a touchée
		show = function(state: any, where: string, branch: string, rank: number?)
			building, key, wanted = where, branch, rank
			local level = Progression.level(state.xp[where] or 0, Config.Levels[where])
			local parts: { any } = {
				where,
				branch,
				rank or 0,
				Progression.rank(state, where, branch),
				Progression.active(state, where, branch),
				level,
				Garage.driven(Config, state, "player"),
				(Garage.count(Config, state)),
				ctx.locale(),
			}
			local summary = table.concat(parts, ".")
			if summary ~= written then
				written = summary
				writePage(state)
			end
			writeAction(state)
		end,
	}
end

return ArbreFiche
