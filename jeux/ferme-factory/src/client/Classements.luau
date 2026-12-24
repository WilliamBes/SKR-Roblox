-- Les classements du village. Sur chaque écran, une ligne par joueur : sa médaille, son portrait, son nom et son score,
-- rangés par le serveur dans l'attribut « Lignes » (voir Services/RankingService). Au-dessus du podium, le nom et le
-- score des trois premiers.
local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Panneaux = require(script.Parent.Panneaux)
local UI = require(script.Parent.Composants)

local Classements = {}

local PIXELS = 40 -- pixels par stud sur l'écran
local TITLE = 54
local GAP = 6
local MEDALS = { "sel", "off", "orange" } -- or, argent, bronze
-- Étiquette d'un vainqueur, en studs : juste au-dessus de sa tête, un peu moins large que sa marche. Elle rapetisse avec la
-- distance, comme un écriteau : de loin, deux voisines ne se couvrent jamais
local ABOVE = 6.4
local LABEL = Vector2.new(5.8, 2.3)
local REACH = 90

local function board(ctx: any, screen: BasePart)
	local back, gui = UI.screen(screen, "Classement", PIXELS, 22)
	local title = UI.text({ Position = UDim2.fromOffset(12, 9), Size = UDim2.new(1, -24, 0, 38), Max = 34, Parent = gui })
	local function name()
		title.Text = ctx.tr(`sign_top_{screen:GetAttribute("Stat")}`)
	end
	name()
	screen.Destroying:Once(ctx.onLanguage(name))

	local count = Config.Rankings.size
	local height = (screen.Size.Y * PIXELS - TITLE - GAP) / count - GAP
	local rows = {}
	for i = 1, count do
		local tone = MEDALS[i] or "card"
		local place = { Position = UDim2.fromOffset(14, TITLE + (i - 1) * (height + GAP)), Size = UDim2.new(1, -28, 0, height) }
		UI.make("Frame", { Position = place.Position, Size = place.Size, BackgroundColor3 = UI.Colors.cream, Parent = back }, { UI.corner(14) })
		local row = UI.make("Frame", { Position = place.Position, Size = place.Size, BackgroundTransparency = 1, Parent = gui }, { UI.corner(14), UI.stroke(UI.Colors.line, 2) })
		UI.pill({ Position = UDim2.new(0, 6, 0.5, -16), Size = UDim2.fromOffset(40, 32), Max = 22, Parent = row }, tostring(i), tone)
		local face = UI.make("ImageLabel", {
			Position = UDim2.new(0, 54, 0.5, -18),
			Size = UDim2.fromOffset(36, 36),
			BackgroundColor3 = UI.Colors.track,
			Image = "",
			ZIndex = 2,
			Parent = row,
		}, { UI.corner(18) })
		local label = UI.text({ Position = UDim2.new(0, 100, 0.5, -14), Size = UDim2.new(1, -262, 0, 28), Max = 22, TextColor3 = UI.Colors.ink, TextXAlignment = Enum.TextXAlignment.Left, Parent = row })
		local score = UI.pill({ Position = UDim2.new(1, -152, 0.5, -15), Size = UDim2.fromOffset(144, 30), Max = 20, Parent = row }, "", "dark", UI.Colors.cash)
		rows[i] = { face = face, name = label, score = score }
	end

	local function write()
		local text: any = screen:GetAttribute("Lignes") or "[]"
		local ok, lines = pcall(HttpService.JSONDecode, HttpService, text)
		for i, row in rows do
			local line = if ok then lines[i] else nil
			row.name.Text = if line then line.name else "———"
			row.score.frame.Visible = line ~= nil
			row.face.Visible = line ~= nil
			if line then
				row.score.set(line.text)
				row.face.Image = `rbxthumb://type=AvatarHeadShot&id={line.id}&w=48&h=48`
			end
		end
	end
	write()
	screen:GetAttributeChangedSignal("Lignes"):Connect(write)
end

-- Nom et score au-dessus d'une marche du podium
local function winner(step: BasePart)
	local tone = MEDALS[step:GetAttribute("Rang") :: any] or "card"
	local gui = UI.make("BillboardGui", {
		Name = "Vainqueur",
		Size = UDim2.fromScale(LABEL.X, LABEL.Y),
		StudsOffsetWorldSpace = Vector3.new(0, step.Size.Y / 2 + ABOVE + LABEL.Y / 2, 0),
		LightInfluence = 0,
		MaxDistance = REACH,
		ClipsDescendants = false,
		Parent = step,
	})
	local name = UI.text({ Size = UDim2.fromScale(1, 0.56), Parent = gui })
	local score = UI.pill({ Position = UDim2.fromScale(0.2, 0.6), Size = UDim2.fromScale(0.6, 0.4), Parent = gui }, "", tone)
	local function write()
		local text: any, amount: any = step:GetAttribute("Nom"), step:GetAttribute("Score")
		gui.Enabled = text ~= nil
		name.Text = text or ""
		score.set(amount or "")
	end
	write()
	step:GetAttributeChangedSignal("Nom"):Connect(write)
	step:GetAttributeChangedSignal("Score"):Connect(write)
end

function Classements.start(ctx: any)
	Panneaux.watch("Classement", function(screen)
		if screen:IsA("BasePart") then
			board(ctx, screen)
		end
	end)
	Panneaux.watch("Podium", function(step)
		if step:IsA("BasePart") then
			winner(step)
		end
	end)
end

return Classements
