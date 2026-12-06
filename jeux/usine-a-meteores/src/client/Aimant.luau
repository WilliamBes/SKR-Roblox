-- Disque lumineux au sol autour du joueur : montre la portée de l'aimant, par exemple après une amélioration.
-- Purement visuel : le ramassage reste calculé par le serveur (MeteorService).
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Aimant = {}

local COLOR = Color3.fromRGB(90, 200, 255)
local THICKNESS = 0.3
local TRANSPARENCY = 0.6

local current: Part? = nil
local token = 0 -- change à chaque affichage : les anciens délais et suivis s'arrêtent

-- Affiche le disque de rayon radius (studs) pendant seconds secondes, puis le fait disparaître
function Aimant.show(radius: number, seconds: number)
	if current then
		current:Destroy()
	end
	token += 1
	local mine = token

	local disc = Instance.new("Part")
	disc.Name = "PorteeAimant"
	disc.Shape = Enum.PartType.Cylinder
	disc.Size = Vector3.new(THICKNESS, radius * 2, radius * 2)
	disc.Anchored = true
	disc.CanCollide = false
	disc.CanQuery = false
	disc.CanTouch = false
	disc.CastShadow = false
	disc.Material = Enum.Material.Neon
	disc.Color = COLOR
	disc.Transparency = 1
	disc.Parent = workspace
	current = disc

	local follow
	follow = RunService.Heartbeat:Connect(function()
		if mine ~= token or not disc.Parent then
			follow:Disconnect()
			return
		end
		local character = Players.LocalPlayer.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		if root and humanoid and root:IsA("BasePart") then
			-- Le cylindre est couché sur l'axe X : on le redresse pour qu'il soit à plat
			local floorY = root.Position.Y - humanoid.HipHeight - root.Size.Y / 2 + THICKNESS
			disc.CFrame = CFrame.new(root.Position.X, floorY, root.Position.Z) * CFrame.Angles(0, 0, math.pi / 2)
		end
	end)

	TweenService:Create(disc, TweenInfo.new(0.3), { Transparency = TRANSPARENCY }):Play()
	task.delay(math.max(0.3, seconds - 0.6), function()
		if mine == token and disc.Parent then
			TweenService:Create(disc, TweenInfo.new(0.6), { Transparency = 1 }):Play()
		end
	end)
	task.delay(seconds, function()
		if mine == token then
			current = nil
		end
		disc:Destroy()
	end)
end

return Aimant
