-- Le panneau d'affichage de l'usine, dans chaque ferme (tag « PanneauUsine ») : une ligne par bâtiment, avec son voyant, ce qu'il
-- produit par minute et ce qui l'arrête ; en bas, ce qui freine l'usine et quoi faire. Le serveur donne les nombres (voir
-- server/Services/UsineService), l'appareil les écrit dans la langue du joueur.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Format = require(ReplicatedStorage.Commun.Format)
local Panneaux = require(script.Parent.Panneaux)
local UI = require(script.Parent.Composants)

local PanneauUsine = {}

local PIXELS = 37 -- pixels par stud sur l'écran
local TITLE, TIP = 46, 70 -- hauteur du titre, puis du conseil
local GAP = 4
local TALLEST = 46 -- une ligne, quand il y a peu de bâtiments
local TONES = { run = "go", wait = "orange", full = "red" }

type Ligne = { lamp: Frame, name: TextLabel, rate: UI.Pill, state: TextLabel }

local function build(ctx: any, screen: BasePart)
	local back, gui = UI.screen(screen, "Usine", PIXELS, 24)
	local title = UI.text({ Position = UDim2.fromOffset(16, 7), Size = UDim2.new(0.56, -16, 0, 34), Max = 32, TextXAlignment = Enum.TextXAlignment.Left, Text = "", Parent = gui })
	local total = UI.pill({ AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -12, 0, 8), Size = UDim2.new(0.42, 0, 0, 32), Max = 24, Parent = gui }, "", "sel")
	local space = screen.Size.Y * PIXELS - TITLE - TIP
	local foot = UI.make("Frame", { Position = UDim2.new(0, 10, 1, -TIP + 4), Size = UDim2.new(1, -20, 0, TIP - 12), BackgroundColor3 = UI.Colors.cream, Parent = back }, { UI.corner(14) })
	local rim = UI.stroke(UI.Tones.go[2], 3)
	rim.Parent = foot
	local tip = UI.text({ Position = UDim2.new(0, 22, 1, -TIP + 7), Size = UDim2.new(1, -44, 0, TIP - 18), Max = 23, TextWrapped = true, TextColor3 = UI.Colors.ink, Text = "", Parent = gui })

	local lines: { [string]: Ligne } = {}
	local drawn = ""
	local holders: { Instance } = {}
	-- Une ligne par bâtiment ; elles se resserrent quand l'usine grandit
	local function rows(keys: { string })
		for _, holder in holders do
			holder:Destroy()
		end
		table.clear(holders)
		table.clear(lines)
		local height = math.min(TALLEST, space / #keys - GAP)
		for i, key in keys do
			local place = { Position = UDim2.fromOffset(10, TITLE + (i - 1) * (height + GAP)), Size = UDim2.new(1, -20, 0, height) }
			local plate = UI.make("Frame", { Position = place.Position, Size = place.Size, BackgroundColor3 = UI.Colors.cream, Parent = back }, { UI.corner(10) })
			local lamp = UI.make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0, 20, 0.5, 0), Size = UDim2.fromOffset(20, 20), ZIndex = 2, Parent = plate }, { UI.corner(10), UI.stroke(UI.Colors.outline, 2) })
			local row = UI.make("Frame", { Position = place.Position, Size = place.Size, BackgroundTransparency = 1, Parent = gui })
			UI.emoji(row, Config.BuildingLogos[key], UDim2.new(0, 52, 0.5, 0), height - 4)
			local text = math.min(24, height - 8)
			local name = UI.text({ AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 76, 0.5, 0), Size = UDim2.fromOffset(136, text + 2), Max = text, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = UI.Colors.ink, Text = "", Parent = row })
			local rate = UI.pill({ AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 218, 0.5, 0), Size = UDim2.fromOffset(104, height - 6), Max = text - 2, Parent = row }, "", "dark", UI.Colors.cash)
			local state = UI.text({ AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 330, 0.5, 0), Size = UDim2.new(1, -338, 0, text), Max = text - 3, TextXAlignment = Enum.TextXAlignment.Left, Text = "", Parent = row })
			lines[key] = { lamp = lamp, name = name, rate = rate, state = state }
			table.insert(holders, plate)
			table.insert(holders, row)
		end
	end

	local function thing(key: string): string
		return ctx.tr(if Config.Items[key] then "item_" .. key else "factory_" .. key)
	end

	local function write()
		title.Text = ctx.tr("factory_title")
		local sum = (screen:GetAttribute("Total") :: number?) or -1
		total.set(if sum < 0 then "..." else ctx.tr("factory_total", { Format.number(sum) }))
		local text = (screen:GetAttribute("Lignes") :: string?) or ""
		local entries, keys = {}, {}
		for entry in string.gmatch(text, "[^|]+") do
			local parts = string.split(entry, ";")
			table.insert(entries, parts)
			table.insert(keys, parts[1])
		end
		local wanted = table.concat(keys, ";")
		if wanted ~= drawn then
			drawn = wanted
			rows(keys)
		end
		for _, parts in entries do
			local line, state, barn = lines[parts[1]], parts[2], parts[1] == "barn"
			local tone = UI.Tones[TONES[state]]
			line.lamp.BackgroundColor3 = tone[2]
			line.name.Text = ctx.tr("name_" .. parts[1])
			local rate = tonumber(parts[4]) or -1
			line.rate.set(if barn then parts[4] elseif rate < 0 then "..." else ctx.tr("factory_rate", { Format.number(rate) }))
			line.state.Text = if state == "wait" then ctx.tr("factory_needs", { thing(parts[3]) }) elseif barn and state == "run" then "" else ctx.tr("factory_" .. state)
			UI.paint(line.state, tone[4])
		end
		local words = string.split((screen:GetAttribute("Conseil") :: string?) or "", ";")
		local key = table.remove(words, 1)
		if key and key ~= "" then
			local args = {}
			for i, word in words do
				args[i] = ctx.tr(word)
			end
			tip.Text = ctx.tr(key, args)
			rim.Color = UI.Tones[if key == "factory_next" or key == "factory_ok" then "go" else "orange"][2]
		end
	end
	write()
	for _, attribute in { "Lignes", "Total", "Conseil" } do
		screen:GetAttributeChangedSignal(attribute):Connect(write)
	end
	screen.Destroying:Once(ctx.onLanguage(write))
end

function PanneauUsine.start(ctx: any)
	Panneaux.watch("PanneauUsine", function(screen)
		if screen:IsA("BasePart") then
			build(ctx, screen)
		end
	end)
end

return PanneauUsine
