-- Ce que voit la caméra, à peu près : ce qui est hors du champ n'a pas besoin de bouger à chaque image. L'écran est pris pour un
-- cône qui passe par ses quatre coins, et chaque objet pour une boule : dans le doute, on le voit. Quand la caméra tourne, le
-- cône s'ouvre de ce qu'elle découvrira d'ici là : rien n'entre dans l'écran avant d'avoir repris son mouvement.
local RunService = game:GetService("RunService")

local Regard = {}

Regard.REPOS = 6 -- hors du champ, une image sur six suffit à ce qui doit garder le fil

local eye, ahead, cosine = Vector3.zero, -Vector3.zAxis, 0
local before, turned = ahead, 0 -- où regardait la caméra à l'image d'avant, et de combien elle a tourné, en radians

RunService.Heartbeat:Connect(function()
	local look = workspace.CurrentCamera.CFrame.LookVector
	before, turned = look, math.acos(math.clamp(look:Dot(before), -1, 1))
end)

-- À appeler au début de chaque image, avant Regard.voit. Renvoie la place de l'œil
function Regard.suivre(): Vector3
	local camera = workspace.CurrentCamera
	local cf, screen = camera.CFrame, camera.ViewportSize
	eye, ahead = cf.Position, cf.LookVector
	local corner = math.atan(math.tan(math.rad(camera.FieldOfView / 2)) * math.sqrt(1 + (screen.X / screen.Y) ^ 2))
	cosine = math.cos(math.min(math.pi, corner + turned * Regard.REPOS))
	return eye
end

-- Cette boule est-elle dans le champ ? La grossir de la longueur de son ombre
function Regard.voit(at: Vector3, radius: number): boolean
	local gap = at - eye
	return gap:Dot(ahead) + radius > gap.Magnitude * cosine
end

return Regard
