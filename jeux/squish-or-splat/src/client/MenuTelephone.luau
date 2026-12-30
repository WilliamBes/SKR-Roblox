-- L'écran d'un téléphone : trois gros boutons (Menu, Quêtes, Améliorer) qui ouvrent chacun un panneau, un seul à la fois.
-- Le menu, les missions et les améliorations sont les mêmes que sur ordinateur : ils changent seulement de place.
-- Tient aussi à l'écart des boutons et du panneau ouvert ce qui s'affiche en haut au milieu (guide, duel, messages).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Economie = require(ReplicatedStorage.Shared.Economie)
local Etagere = require(ReplicatedStorage.Shared.Etagere)
local UI = require(script.Parent.Composants)

local MenuTelephone = {}

local EDGE, TOP = 14, 18 -- marge sur les côtés, et sous la barre du haut
local DOOR = { width = 88, wide = 106, height = 79, step = 93 } -- les trois boutons ; wide : Améliorer
local PANEL = { x = 123, y = 12, margin = 20 }
local TILE = { zoom = 1.28, x = 113, y = 116, width = 100, height = 97, columns = 5 } -- x et y : d'une tuile à la suivante
local ORDER = { "Boutique", "Blocs", "Collection", "Quotidien", "Familiers", "DuelBouton", "Echange", "Inviter", "ListeJoueurs", "Reglages" }
local AIR = 10 -- entre un panneau et ce qui s'affiche à côté
local NARROW = 280 -- moins de place que ça à côté du panneau : on passe dessous

type Door = { button: TextButton, frame: Frame, tone: string, count: (number) -> (), paint: () -> () }

function MenuTelephone.start(ctx: any)
	local small = false
	local opened: string? = nil
	local doors: { [string]: Door } = {}
	local tops: { () -> () } = {}
	local phone: any = { margin = PANEL.margin }
	ctx.phone = phone

	local function width(): number
		return ctx.gui.AbsoluteSize.X / ctx.scale.Scale
	end

	local function refresh()
		for name, door in doors do
			door.frame.Visible = small and opened == name
			door.paint()
		end
		for _, place in tops do
			place()
		end
	end

	function phone.close()
		if opened then
			opened = nil
			refresh()
		end
	end
	ctx.fenetres.onOpen(phone.close)

	-- Un bouton et son panneau. sign : dessiné en traits si l'icône n'est pas donnée
	local function door(name: string, key: string, tone: string, icon: string?, x: UDim, y: number, wide: number, frame: Frame)
		local button, face = UI.bubbleButton({ Name = "Ouvrir" .. name, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(x, UDim.new(0, y + DOOR.height / 2)), Size = UDim2.fromOffset(wide, DOOR.height), Visible = false, ZIndex = 10, Parent = ctx.gui }, tone, 18, function()
			if opened == name then
				phone.close()
			else
				ctx.fenetres.close()
				opened = name
				refresh()
			end
		end)
		local center = UDim2.fromScale(0.5, 0.4)
		local sign = if icon then UI.icon(face, icon, center, 46) else UI.glyph(face, "menu", center, 38, Color3.new(1, 1, 1))
		local cross = UI.glyph(face, "cross", center, 34, Color3.new(1, 1, 1))
		local label = UI.text({ Position = UDim2.new(0, 4, 1, -26), Size = UDim2.new(1, -8, 0, 21), Max = 18, Tone = tone, Parent = face })
		-- Ce qui attend derrière le bouton : le nombre se cache quand le panneau est ouvert
		local counter, waiting = UI.counter(button), 0
		local entry: Door
		entry = {
			button = button,
			frame = frame,
			tone = tone,
			count = function(count: number)
				waiting = count
				counter(if opened == name then 0 else count)
			end,
			paint = function()
				local open = opened == name
				counter(if open then 0 else waiting)
				sign.Visible, cross.Visible = not open, open
				label.Text = ctx.tr(if open then "ui_close" else key)
				UI.recolor(button, if open then "red" else entry.tone)
			end,
		}
		doors[name] = entry
		return UI.make("UIScale", { Parent = button })
	end

	local function panel(name: string): Frame
		local stroke = UI.stroke(Color3.new(1, 1, 1), 3)
		stroke.Transparency = 0.72
		return UI.make("Frame", { Name = "Panneau" .. name, Position = UDim2.fromOffset(PANEL.x, PANEL.y), BackgroundColor3 = UI.Tones.dark[4], BackgroundTransparency = 0.18, Active = true, Visible = false, ZIndex = 10, Parent = ctx.gui }, { UI.corner(27), stroke })
	end
	phone.menu, phone.quests = panel("Menu"), panel("Quetes")
	phone.upgrades = UI.make("Frame", { Name = "PanneauAmeliorer", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -EDGE - DOOR.wide - TOP, 0, TOP), Size = UDim2.fromOffset(208, 218), BackgroundTransparency = 1, Visible = false, ZIndex = 10, Parent = ctx.gui })
	door("Menu", "ui_menu", "info", nil, UDim.new(0, EDGE + DOOR.width / 2), TOP, DOOR.width, phone.menu)
	local questBeat = door("Quetes", "ui_quests", "purple", "star", UDim.new(0, EDGE + DOOR.width / 2), TOP + DOOR.step, DOOR.width, phone.quests)
	local upgradeBeat = door("Ameliorer", "ui_upgrade", "go", "up", UDim.new(1, -EDGE - DOOR.wide / 2), TOP, DOOR.wide, phone.upgrades)
	ctx.onLanguage(refresh)

	-- Le bouton à toucher pour faire apparaître object, s'il est rangé dans un panneau fermé
	function phone.door(object: GuiObject): GuiObject?
		for name, entry in doors do
			if opened ~= name and object:IsDescendantOf(entry.frame) then
				return entry.button
			end
		end
		return nil
	end

	------------------------------------------------------------------------------------------------
	-- En haut au milieu : ce qui s'y affiche garde le milieu de l'écran s'il y tient, sinon il se pousse à côté du
	-- panneau ouvert et rétrécit. Écran trop étroit : il passe sous le panneau.
	local function zone(): (number, number, number)
		local left, right = EDGE + DOOR.width + AIR, width() - EDGE - DOOR.wide - AIR
		local from, to = left, right
		local frame = opened and doors[opened].frame
		if frame == phone.upgrades then
			local offer = ctx.upgradeColumn:FindFirstChild("Offre_fast", true) :: GuiObject?
			to = width() - EDGE - DOOR.wide - TOP - frame.Size.X.Offset - AIR - (if offer and offer.Visible then -offer.Position.X.Offset else 0)
		elseif frame then
			from = PANEL.x + frame.Size.X.Offset + AIR
		end
		if frame and to - from < NARROW then
			return left, right, frame.Position.Y.Offset + frame.Size.Y.Offset + AIR
		end
		return from, to, 0
	end

	-- frame : ancré en haut au milieu. Renvoie de quoi changer sa hauteur, et son échelle s'il a déjà la sienne
	function phone.top(frame: GuiObject)
		local wide, y, scale = frame.Size.X.Offset, frame.Position.Y.Offset, 1
		local fit = if frame:FindFirstChildOfClass("UIScale") then nil else UI.make("UIScale", { Parent = frame })
		local function place()
			if small then
				local left, right, down = zone()
				scale = math.min(1, (right - left) / wide)
				local half = wide * scale / 2
				frame.Position = UDim2.fromOffset(math.clamp(width() / 2, left + half, math.max(left + half, right - half)), y + down)
			else
				scale = 1
				frame.Position = UDim2.new(0.5, 0, 0, y)
			end
			if fit then
				fit.Scale = scale
			end
		end
		table.insert(tops, place)
		place()
		return {
			setY = function(newY: number)
				y = newY
				place()
			end,
			scale = function(): number
				return scale
			end,
		}
	end

	------------------------------------------------------------------------------------------------
	-- Les tuiles du menu : une grille sur téléphone, leurs deux colonnes habituelles sinon
	local arranged = ""
	local function arrange()
		local room = width() - PANEL.x - EDGE - DOOR.wide - AIR - PANEL.margin * 2
		local columns = math.clamp((room + TILE.x - TILE.width) // TILE.x, 2, TILE.columns)
		local shown = {}
		for _, tile in ctx.menuTiles do
			if tile.button.Visible then
				table.insert(shown, tile)
			end
		end
		local key = tostring(small) .. columns .. "/" .. #shown .. "/" .. #ctx.menuTiles
		if key == arranged then
			return
		end
		arranged = key
		for _, tile in ctx.menuTiles do
			tile.scale.Scale = if small then TILE.zoom else 1
			tile.button.Position = tile.home
		end
		if small then
			table.sort(shown, function(a, b)
				return (table.find(ORDER, a.name) or 99) < (table.find(ORDER, b.name) or 99)
			end)
			for i, tile in shown do
				tile.button.Position = UDim2.fromOffset((i - 1) % columns * TILE.x, (i - 1) // columns * TILE.y)
			end
			local lines = math.max(1, math.ceil(#shown / columns))
			phone.menu.Size = UDim2.fromOffset((columns - 1) * TILE.x + TILE.width + PANEL.margin * 2, (lines - 1) * TILE.y + TILE.height + PANEL.margin * 2)
		end
		refresh()
	end

	-- Le menu et la colonne des améliorations entrent dans leur panneau, ou retrouvent leur place d'ordinateur
	local homes: { [GuiObject]: { anchor: Vector2, position: UDim2 } } = {}
	local function move(object: GuiObject, frame: Frame, at: UDim2)
		homes[object] = homes[object] or { anchor = object.AnchorPoint, position = object.Position }
		local home = homes[object]
		object.Parent = if small then frame else ctx.gui
		object.AnchorPoint = if small then Vector2.zero else home.anchor
		object.Position = if small then at else home.position
	end

	-- À appeler une fois tous les boutons du menu ajoutés
	function phone.ready()
		ctx.onScreen(function(isSmall)
			small = isSmall
			if not small then
				opened = nil
			end
			move(ctx.menuFrame, phone.menu, UDim2.fromOffset(PANEL.margin, PANEL.margin))
			move(ctx.upgradeColumn, phone.upgrades, UDim2.new())
			doors.Menu.button.Visible, doors.Ameliorer.button.Visible = small, small
			doors.Quetes.button.Visible = small and ctx.missionsFrame ~= nil and ctx.missionsFrame.Visible
			arrange()
			refresh()
		end)

		local claims, rebirth = 0, false
		ctx.onState(function(state)
			if not state.missions or not state.upgrades then
				return
			end
			-- Missions finies, à récupérer
			claims = 0
			for _, mission in state.missions.list do
				claims += if mission.n >= mission.goal then 1 else 0
			end
			local goal, done = Etagere.current(Config, state)
			claims += if goal and done >= goal.goal then 1 else 0
			doors.Quetes.count(claims)
			-- Améliorations que le joueur peut payer. Le rebirth prêt se voit de loin : bouton rouge qui bat
			local cheap = 0
			for _, key in Config.UpgradeButtons do
				local cost = Economie.cost(Config, state, key)
				cheap += if cost and state.money >= cost then 1 else 0
			end
			rebirth = state.money >= Economie.rebirthCost(Config, state.rebirths)
			doors.Ameliorer.count(cheap + (if rebirth then 1 else 0))
			doors.Ameliorer.tone = if rebirth then "red" else "go"
			doors.Ameliorer.paint()
		end)

		task.spawn(function()
			while true do
				task.wait(0.1)
				if not small then
					continue
				end
				arrange()
				phone.quests.Size = ctx.missionsFrame.Size + UDim2.fromOffset(PANEL.margin * 2, PANEL.margin * 2)
				-- Les missions n'existent pas encore pendant les tout premiers gestes
				doors.Quetes.button.Visible = ctx.missionsFrame.Visible
				if opened == "Quetes" and not ctx.missionsFrame.Visible then
					phone.close()
				end
				local wave = 1 + math.max(0, math.sin(os.clock() * 5)) * 0.05
				questBeat.Scale = if claims > 0 and opened ~= "Quetes" then wave else 1
				upgradeBeat.Scale = if rebirth and opened ~= "Ameliorer" then wave else 1
				-- Ce qui attend dans le menu : les rappels allumés, et chaque tirage
				local waiting = 0
				for _, object in ctx.menuFrame:GetDescendants() do
					if object.Name == "Rappel" and object.Visible then
						waiting += 1
					elseif object.Name == "Tirages" and object.Visible then
						local label = object:FindFirstChildOfClass("TextLabel")
						waiting += label and tonumber(label.Text) or 1
					end
				end
				doors.Menu.count(waiting)
			end
		end)
	end
end

return MenuTelephone
