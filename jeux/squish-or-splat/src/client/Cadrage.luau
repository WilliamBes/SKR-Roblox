-- Place la caméra d'une petite vitrine pour que tout le modèle tienne dedans, sans rien couper.
local Cadrage = {}

-- from : d'où on regarde ; margin : air autour du modèle (1 = au ras du bord)
function Cadrage.fit(camera: Camera, model: Model, from: Vector3, fov: number, margin: number)
	camera.FieldOfView = fov
	local box = model:GetBoundingBox()
	local view = CFrame.lookAt(box.Position + from.Unit, box.Position)
	local slope = math.tan(math.rad(fov / 2)) / margin
	-- Chaque coin doit tomber dans le cône de vue : on cherche le sommet le plus proche des cônes de gauche, droite, haut et bas
	local left, right, bottom, top = -math.huge, -math.huge, -math.huge, -math.huge
	for _, part in model:GetDescendants() do
		if part:IsA("BasePart") and part.Transparency < 1 then
			local half = part.Size / 2
			for i = 0, 7 do
				local corner = Vector3.new(if i % 2 == 0 then half.X else -half.X, if i // 2 % 2 == 0 then half.Y else -half.Y, if i // 4 == 0 then half.Z else -half.Z)
				local p = view:PointToObjectSpace(part.CFrame:PointToWorldSpace(corner))
				left = math.max(left, -p.X + p.Z * slope)
				right = math.max(right, p.X + p.Z * slope)
				bottom = math.max(bottom, -p.Y + p.Z * slope)
				top = math.max(top, p.Y + p.Z * slope)
			end
		end
	end
	local back = math.max(left + right, bottom + top) / 2 / slope
	camera.CFrame = view * CFrame.new((right - left) / 2, (top - bottom) / 2, back)
end

return Cadrage
