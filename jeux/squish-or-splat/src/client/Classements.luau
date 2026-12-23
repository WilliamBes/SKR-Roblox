-- Les trois écrans de la place : les dix meilleurs joueurs du jeu. Le serveur publie les noms (RankingService).
local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Format = require(ReplicatedStorage.Commun.Format)
local Config = require(ReplicatedStorage.Shared.Config)
local UI = require(script.Parent.Composants)

local Classements = {}

local W, H = 490, 700
local ROW = 54
local MEDALS = { "ffc928", "d5deee", "e8965a" }
local ICONS = { rebirths = "rebirth", toys = "teddy", splats = "power" }

local function screen(ctx: any, part: BasePart)
	local stat = part:GetAttribute("Stat") :: string
	local gui = UI.make("SurfaceGui", { Name = "Classement_" .. stat, Adornee = part, Face = Enum.NormalId.Front, CanvasSize = Vector2.new(W, H), LightInfluence = 0, MaxDistance = 140, ZIndexBehavior = Enum.ZIndexBehavior.Sibling, ResetOnSpawn = false, Parent = ctx.player:WaitForChild("PlayerGui") })
	UI.icon(gui, ICONS[stat], UDim2.fromOffset(60, 58), 84)
	local title = UI.text({ Position = UDim2.fromOffset(110, 18), Size = UDim2.fromOffset(W - 130, 44), Max = 42, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = UI.Colors.cash, Parent = gui })
	local note = UI.text({ Position = UDim2.fromOffset(110, 64), Size = UDim2.fromOffset(W - 130, 30), Max = 26, TextXAlignment = Enum.TextXAlignment.Left, Parent = gui })
	local rows = {}
	for i = 1, Config.Rankings.size do
		local color = Color3.fromHex(MEDALS[i] or "4a2f82")
		local row = UI.make("Frame", { Position = UDim2.fromOffset(18, 118 + (i - 1) * (ROW + 3)), Size = UDim2.fromOffset(W - 36, ROW), BackgroundColor3 = color, BackgroundTransparency = if i <= 3 then 0 else 0.35, Parent = gui }, { UI.corner(16) })
		UI.text({ Position = UDim2.fromOffset(8, 8), Size = UDim2.fromOffset(46, ROW - 16), Max = 32, Text = tostring(i), Parent = row })
		local name = UI.text({ Position = UDim2.fromOffset(62, 9), Size = UDim2.fromOffset(W - 220, ROW - 18), Max = 30, TextXAlignment = Enum.TextXAlignment.Left, Parent = row })
		local value = UI.text({ Position = UDim2.fromOffset(W - 154, 9), Size = UDim2.fromOffset(106, ROW - 18), Max = 32, TextXAlignment = Enum.TextXAlignment.Right, Parent = row })
		rows[i] = { name = name, value = value }
	end
	local function draw()
		title.Text = ctx.tr("top_" .. stat)
		note.Text = ctx.tr("top_note")
		local raw = workspace:GetAttribute("Top_" .. stat)
		local ok, list = pcall(function()
			return HttpService:JSONDecode(raw :: any)
		end)
		for i, row in rows do
			local entry = ok and type(list) == "table" and list[i]
			row.name.Text = if entry then entry.name else "---"
			row.value.Text = if entry then Format.number(entry.value) else ""
		end
	end
	workspace:GetAttributeChangedSignal("Top_" .. stat):Connect(draw)
	ctx.onLanguage(draw)
	draw()
end

function Classements.start(ctx: any)
	task.spawn(function()
		local place = workspace:WaitForChild("Place")
		for i = 1, 3 do
			local model = place:WaitForChild("Classement" .. i)
			screen(ctx, model:WaitForChild("Ecran") :: BasePart)
		end
	end)
end

return Classements
