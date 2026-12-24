-- Un véhicule laissé au garage ou dans sa cour roule jusqu'à sa place (étiquette « Rentre », voir server/Services/VehicleService).
-- Pour le serveur il y est déjà ; chaque appareil le montre qui part d'où il était (attribut « Depuis ») et s'y range, nez en
-- avant ou en marche arrière, roues comprises.
local CollectionService = game:GetService("CollectionService")
local RunService = game:GetService("RunService")

local Manoeuvre = {}

local SPEED = 17 -- studs par seconde
local LEAST, MOST = 0.5, 1.6 -- durée, en secondes
local NEAR = 0.6 -- studs : à cette distance de sa place, il y est déjà
local LATE = 3 -- secondes : arrivé il y a plus longtemps, on ne le montre plus se ranger

-- final : sa place ; hub : le moyeu qu'elle suit et son pas, pour une pièce de roue
type Piece = { part: BasePart, final: CFrame, hub: CFrame?, roll: number, solid: boolean }

-- Point d'une courbe entre a et d, tirée par b et c ; et sa direction
local function curve(a: Vector3, b: Vector3, c: Vector3, d: Vector3, t: number): (Vector3, Vector3)
	local u = 1 - t
	return a * u ^ 3 + b * 3 * u * u * t + c * 3 * u * t * t + d * t ^ 3, (b - a) * u * u + (c - b) * 2 * u * t + (d - c) * t * t
end

local function park(model: Model)
	local from, final = model:GetAttribute("Depuis"), model:GetPivot()
	if typeof(from) ~= "CFrame" then
		return
	end
	local distance = (from.Position - final.Position).Magnitude
	if distance < NEAR then
		return
	end
	-- Nez vers le fond : il entre en avançant. Nez vers la sortie : en marche arrière.
	local way = if (final.Position - from.Position):Dot(final.LookVector) > 0 then 1 else -1
	local pull = distance * 0.42
	local b, c = from.Position + from.LookVector * way * pull, final.Position - final.LookVector * way * pull
	local back = final:Inverse()

	local pieces: { Piece } = {}
	local function add(part: Instance)
		if not part:IsA("BasePart") then
			return
		end
		local group = part:FindFirstAncestorWhichIsA("Model")
		local roll = if group and group ~= model then group:GetAttribute("Tour") or 0 else 0
		local hub = if roll ~= 0 and group then group.PrimaryPart else nil
		table.insert(pieces, { part = part, final = part.CFrame, hub = if hub then hub.CFrame else nil, roll = roll, solid = part.CanCollide })
		part.CanCollide = false -- il ne bouscule personne
	end
	for _, part in model:GetDescendants() do
		add(part)
	end
	-- Le véhicule arrive du serveur en plusieurs morceaux
	local added = model.DescendantAdded:Connect(add)

	local length = math.clamp(distance / SPEED, LEAST, MOST)
	local clock, travelled, last = 0, 0, from.Position
	while clock < length and model.Parent do
		local t = clock / length
		local position, toward = curve(from.Position, b, c, final.Position, t * t * (3 - 2 * t))
		travelled += (position - last).Magnitude * way
		last = position
		local flat = Vector3.new(toward.X, 0, toward.Z) * way
		local pose = if flat.Magnitude > 1e-3 then CFrame.lookAlong(position, flat) else from
		local shift = pose * back
		for _, piece in pieces do
			local hub = piece.hub
			piece.part.CFrame = shift * (if hub then hub * CFrame.Angles(-travelled * piece.roll, 0, 0) * hub:Inverse() * piece.final else piece.final)
		end
		clock += RunService.PreRender:Wait()
	end
	added:Disconnect()
	for _, piece in pieces do
		piece.part.CFrame, piece.part.CanCollide = piece.final, piece.solid
	end
end

function Manoeuvre.start()
	local began = os.clock()
	CollectionService:GetInstanceAddedSignal("Rentre"):Connect(function(model)
		-- À l'arrivée dans le jeu, tout ce qui est déjà garé reste en place
		if model:IsA("Model") and os.clock() - began > LATE then
			park(model)
		end
	end)
end

return Manoeuvre
