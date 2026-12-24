-- Les abris du garage (étiquette « Abri », voir server/Modeles/Stations) : dessous, le joueur ne verrait que leur toit, car la
-- caméra passe à travers. Celui où il se trouve s'efface donc, pour lui seul.
local CollectionService = game:GetService("CollectionService")
local RunService = game:GetService("RunService")

local Lointain = require(script.Parent.Lointain)

local Abris = {}

local EVERY = 0.15 -- secondes entre deux vérifications
local FADE = 9 -- vivacité de l'effacement

local shown: { [BasePart]: number } = {} -- transparence en cours

-- Le joueur est-il sous cette pièce ? Un peu au-delà des bords, pour ne pas hésiter
local function under(part: BasePart, position: Vector3): boolean
	local spot = part.CFrame:PointToObjectSpace(position)
	return math.abs(spot.X) < part.Size.X / 2 + 0.5 and math.abs(spot.Z) < part.Size.Z / 2 + 0.5 and spot.Y < part.Size.Y / 2
end

function Abris.start(ctx: any)
	local since = 0
	local near: { [BasePart]: boolean } = {}
	CollectionService:GetInstanceRemovedSignal("Abri"):Connect(function(part)
		shown[part] = nil
		near[part] = nil
	end)
	RunService.RenderStepped:Connect(function(dt)
		since += dt
		if since >= EVERY then
			since = 0
			local character = ctx.player.Character
			local root = character and character:FindFirstChild("HumanoidRootPart")
			table.clear(near)
			if root and root:IsA("BasePart") then
				for _, part in CollectionService:GetTagged("Abri") do
					if part:IsA("BasePart") and under(part, root.Position) then
						near[part] = true
						shown[part] = shown[part] or 0
					end
				end
			end
		end
		for part, now in shown do
			if Lointain.remplace(part) then
				shown[part] = nil
				continue
			end
			local goal = if near[part] then 1 else 0
			local value = now + (goal - now) * math.min(1, dt * FADE)
			if math.abs(goal - value) < 0.02 then
				value = goal
			end
			part.LocalTransparencyModifier = value
			shown[part] = if value == 0 and goal == 0 then nil else value
		end
	end)
end

return Abris
