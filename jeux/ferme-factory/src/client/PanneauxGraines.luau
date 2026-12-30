-- Les panneaux de graine, devant chaque parcelle (tag « PanneauGraine ») : sur l'ardoise, le nom de ce qu'on y plante, la qualité qui
-- sera semée et combien il en reste, dans la langue du joueur. Devant celui d'une de ses parcelles, le joueur ouvre une petite
-- fenêtre sur le côté : une grande case par culture, puis une par qualité de graine. Le serveur vérifie et change.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Semences = require(ReplicatedStorage.Shared.Semences)
local Travail = require(ReplicatedStorage.Shared.Travail)
local Fenetres = require(script.Parent.Fenetres)
local Panneaux = require(script.Parent.Panneaux)
local UI = require(script.Parent.Composants)

local PanneauxGraines = {}

local PIXELS = 60 -- pixels par stud sur l'ardoise
local WIDTH, HEIGHT = 376, 430
local INNER = WIDTH - 44
local CROP, SEED = 128, 104 -- hauteur d'une case de culture, d'une case de qualité
local GAP = 10

-- Écrit l'ardoise d'un panneau, et la tient à jour
local function write(ctx: any, board: BasePart)
	local _, gui = UI.screen(board, "Graine", PIXELS, 30)
	local name = UI.text({ Position = UDim2.fromOffset(8, 8), Size = UDim2.new(1, -16, 0, 42), Max = 40, Text = "", Parent = gui })
	local pill = UI.pill({ AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 56), Size = UDim2.new(1, -34, 0, 34), Max = 26, Parent = gui }, "", "go")
	local quality = UI.text({ Position = UDim2.fromOffset(8, 94), Size = UDim2.new(1, -16, 0, 20), Max = 19, Text = "", TextColor3 = UI.Colors.cream, Parent = gui })
	local function show()
		local crop, rarity = board:GetAttribute("Crop") :: string, (board:GetAttribute("Rarity") :: number?) or 0
		name.Text = if crop and crop ~= "" then ctx.tr("item_" .. crop) else ""
		local info = Config.Rarities[rarity]
		pill.set("× " .. ((board:GetAttribute("Count") :: number?) or 0), if info then info.tone else "red")
		quality.Text = if info then ctx.tr("rarity_" .. info.key) else ctx.tr("tool_seed")
	end
	show()
	for _, attribute in { "Crop", "Rarity", "Count" } do
		board:GetAttributeChangedSignal(attribute):Connect(show)
	end
	board.Destroying:Once(ctx.onLanguage(show))
end

type Case = { button: TextButton, name: TextLabel, count: TextLabel }

-- Une grande case : le dessin, son nom et un nombre dessous
local function case(parent: GuiObject, name: string, icon: string, position: UDim2, size: Vector2, onClick: () -> ()): Case
	local button, face = UI.bubbleButton({ Name = name, Position = position, Size = UDim2.fromOffset(size.X, size.Y), Parent = parent }, "card", 18, onClick)
	local drawing = size.Y - 58
	UI.emoji(face, icon, UDim2.new(0.5, 0, 0, 8 + drawing / 2), drawing)
	local title = UI.text({ Position = UDim2.new(0, 6, 1, -48), Size = UDim2.new(1, -12, 0, 22), Max = 21, Text = "", Tone = "card", Parent = face })
	local count = UI.text({ Position = UDim2.new(0, 6, 1, -26), Size = UDim2.new(1, -12, 0, 17), Max = 16, Text = "", Tone = "card", Parent = face })
	return { button = button, name = title, count = count }
end

local function dye(entry: Case, tone: string)
	UI.recolor(entry.button, tone)
	for _, label in { entry.name, entry.count } do
		UI.paint(label, UI.onTone(tone))
	end
end

function PanneauxGraines.start(ctx: any)
	Panneaux.watch("PanneauGraine", function(board)
		if board:IsA("BasePart") then
			write(ctx, board)
		end
	end)

	local plot = 1 -- la parcelle dont il a ouvert le panneau
	local window = ctx.fenetres.lazy("Semis", "crop_title", "🌱", WIDTH, HEIGHT, "go", function(panel: Fenetres.Window)
		local crops: { [string]: Case } = {}
		local wide = (INNER + GAP) / #Config.CropOrder - GAP
		for i, crop in Config.CropOrder do
			crops[crop] = case(panel.face, "Planter_" .. crop, Config.Items[crop].icon, UDim2.fromOffset(22 + (i - 1) * (wide + GAP), 14), Vector2.new(wide, CROP), function()
				local state = ctx.state
				if state and Semences.open(Config, state, crop) and Semences.crop(Config, state, plot) ~= crop then
					ctx.send("crop", plot, crop)
				end
			end)
		end
		UI.note({ Position = UDim2.fromOffset(22, 26 + CROP), Size = UDim2.fromOffset(INNER, 22), Max = 17, TextXAlignment = Enum.TextXAlignment.Left, Text = ctx.tr("crop_quality"), Parent = panel.face })
		local seeds: { Case } = {}
		local each = (INNER + GAP) / #Config.Rarities - GAP
		for rarity, info in Config.Rarities do
			seeds[rarity] = case(panel.face, "Qualite" .. rarity, "🌱", UDim2.fromOffset(22 + (rarity - 1) * (each + GAP), 54 + CROP), Vector2.new(each, SEED), function()
				local state = ctx.state
				-- Celle qu'il a déjà choisie le reste (un second choix l'annulerait)
				if state and state.seedChoice ~= rarity then
					ctx.send("seed", rarity, Semences.crop(Config, state, plot))
				end
			end)
			seeds[rarity].name.Text = ctx.tr("rarity_" .. info.key)
		end
		local note = UI.note({ Position = UDim2.fromOffset(22, 68 + CROP + SEED), Size = UDim2.fromOffset(INNER, 44), Max = 16, TextWrapped = true, Text = "", Parent = panel.face })

		return function(state: any)
			local planted = Semences.crop(Config, state, plot)
			for crop, entry in crops do
				local open = Semences.open(Config, state, crop)
				entry.name.Text = ctx.tr("item_" .. crop)
				entry.count.Text = if open then "× " .. Travail.seedCount(state, crop) else ctx.tr("ui_needLevel", { ctx.tr("name_field"), Config.Crops[crop].level })
				dye(entry, if crop == planted then "sel" elseif open then "card" else "off")
			end
			local stock, sown = Semences.stock(state, planted), Travail.seedRarity(state, planted)
			for rarity, entry in seeds do
				entry.count.Text = "× " .. stock[rarity]
				dye(entry, if rarity == sown then Config.Rarities[rarity].tone elseif stock[rarity] > 0 then "card" else "off")
			end
			note.Text = ctx.tr(if sown then "crop_growing" else "hint_noSeed")
		end
	end, true)
	ctx.onEvent("cropSign", function(p: number)
		plot = p
		ctx.fenetres.openHere(window, Config.PromptReach / 2)
	end)
end

return PanneauxGraines
