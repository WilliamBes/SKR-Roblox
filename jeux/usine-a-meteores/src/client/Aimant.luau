-- Cercle lumineux au sol autour du joueur (juste le contour, pas un disque plein) : montre la portée de l'aimant,
-- par exemple après une amélioration. Purement visuel : le ramassage reste calculé par le serveur (MeteorService).
-- Le cercle est un contour d'interface (UIStroke) dessiné sur le dessus d'une pièce plate invisible.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Aimant = {}

local COLOR = Color3.fromRGB(90, 200, 255)
local THICKNESS = 0.3 -- épaisseur de la pièce plate, en studs
local LINE = 0.5 -- épaisseur du trait, en studs
local PIXELS_PER_STUD = 16
local TRANSPARENCY = 0.1 -- transparence du trait une fois affiché

local current: Part? = nil
local token = 0 -- change à chaque affichage : les anciens délais et suivis s'arrêtent

-- Affiche le cercle de rayon radius (studs) pendant seconds secondes, puis le fait disparaître
function Aimant.show(radius: number, seconds: number)
	if current then
		current:Destroy()
	end
	token += 1
	local mine = token

	local disc = Instance.new("Part")
	disc.Name = "PorteeAimant"
	disc.Size = Vector3.new(radius * 2, THICKNESS, radius * 2)
	disc.Anchored = true
	disc.CanCollide = false
	disc.CanQuery = false
	disc.CanTouch = false
	disc.CastShadow = false
	disc.Transparency = 1
	disc.Parent = workspace
	current = disc

	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Top
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = PIXELS_PER_STUD
	gui.LightInfluence = 0
	gui.Brightness = 2
	gui.Parent = disc
	-- Le trait se dessine hors du cadre : le cadre est rentré d'un trait pour que le bord extérieur soit à radius
	local line = LINE * PIXELS_PER_STUD
	local ring = Instance.new("Frame")
	ring.AnchorPoint = Vector2.new(0.5, 0.5)
	ring.Position = UDim2.fromScale(0.5, 0.5)
	ring.Size = UDim2.new(1, -line * 2, 1, -line * 2)
	ring.BackgroundTransparency = 1
	ring.Parent = gui
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0.5, 0)
	corner.Parent = ring
	local stroke = Instance.new("UIStroke")
	stroke.Color = COLOR
	stroke.Thickness = line
	stroke.Transparency = 1
	stroke.Parent = ring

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
			local floorY = root.Position.Y - humanoid.HipHeight - root.Size.Y / 2 + THICKNESS
			disc.CFrame = CFrame.new(root.Position.X, floorY, root.Position.Z)
		end
	end)

	TweenService:Create(stroke, TweenInfo.new(0.3), { Transparency = TRANSPARENCY }):Play()
	task.delay(math.max(0.3, seconds - 0.6), function()
		if mine == token and disc.Parent then
			TweenService:Create(stroke, TweenInfo.new(0.6), { Transparency = 1 }):Play()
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
