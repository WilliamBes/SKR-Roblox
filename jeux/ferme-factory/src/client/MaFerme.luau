-- Le repère « Ma ferme » : une maison dans une bulle verte au-dessus du portail de sa ferme, visible de partout, même derrière
-- un bâtiment. Il se montre dès que le joueur est sorti de chez lui (au village, chez un autre) et s'efface quand il y rentre.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Plan = require(ReplicatedStorage.Shared.Plan)
local Flottant = require(script.Parent.Flottant)
local UI = require(script.Parent.Composants)

local MaFerme = {}

local CHECK = 0.25 -- secondes entre deux regards
local WIDTH, HEIGHT = 170, 82
local FACE = 44 -- côté de la bulle
local ABOVE = 19 -- studs au-dessus du sol : juste au-dessus du toit du portail
local MARGIN = 6 -- studs : passé le portail, on est chez soi

-- Le terrain de la ferme du joueur ; nil tant qu'il n'en a pas
local function terrain(player: Player): BasePart?
	for i = 1, Config.MaxPlayers do
		local farm = workspace:FindFirstChild("Ferme" .. i)
		if farm and farm:GetAttribute("Owner") == player.UserId then
			local decor = farm:FindFirstChild("Decor")
			return decor and decor:FindFirstChild("Pelouse") :: BasePart?
		end
	end
	return nil
end

local function draw(ctx: any, anchor: BasePart): Flottant.Label
	local label = Flottant.new(anchor, "MaFerme", WIDTH, HEIGHT, 0, math.huge)
	local name = UI.text({ Size = UDim2.new(1, 0, 0, 22), Max = 18, Text = ctx.tr("ui_home"), Parent = label.root })
	ctx.onLanguage(function()
		name.Text = ctx.tr("ui_home")
	end)
	UI.make("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, 0, 1, -10),
		Size = UDim2.fromOffset(13, 13),
		Rotation = 45,
		BackgroundColor3 = UI.Colors.cream,
		Parent = label.root,
	}, { UI.stroke(UI.Tones.go[3], 3) })
	local face = UI.make("Frame", {
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -10),
		Size = UDim2.fromOffset(FACE, FACE),
		BackgroundColor3 = UI.Colors.cream,
		ZIndex = 2,
		Parent = label.root,
	}, { UI.corner(FACE / 2), UI.stroke(UI.Tones.go[3], 3) })
	UI.emoji(face, "🏠", UDim2.fromScale(0.5, 0.48), 31)
	return label
end

function MaFerme.start(ctx: any)
	task.spawn(function()
		local ground = terrain(ctx.player)
		while not ground do
			task.wait(CHECK)
			ground = terrain(ctx.player)
		end
		local home = (ground :: BasePart).CFrame * CFrame.new(-Plan.milieu(Config), 0, 0)
		local anchor = Instance.new("Part")
		anchor.Name = "MaFerme"
		anchor.Anchored = true
		anchor.CanCollide, anchor.CanQuery, anchor.CanTouch = false, false, false
		anchor.Transparency = 1
		anchor.Size = Vector3.one
		anchor.CFrame = home * CFrame.new(0, ABOVE, -Config.Map.farmDepth / 2)
		anchor.Parent = workspace
		local label = draw(ctx, anchor)
		while true do
			local character = ctx.player.Character
			local body = character and character:FindFirstChild("HumanoidRootPart")
			if body and body:IsA("BasePart") then
				local at = home:PointToObjectSpace(body.Position)
				label.hide(Plan.cloture(Config, at.X, at.Z) and math.abs(at.Z) < Config.Map.farmDepth / 2 - MARGIN)
			end
			task.wait(CHECK)
		end
	end)
end

return MaFerme
