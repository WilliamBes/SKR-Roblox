-- La prairie touffue : des touffes et des fleurs semées autour de la caméra, sur les seuls sols marqués
-- « Herbe » par le serveur. Chaque appareil dessine les siennes, par carrés, et moins sur téléphone.
-- Un carré revient toujours pareil : son tirage dépend de sa place.
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Config = require(ReplicatedStorage.Shared.Config)
local Formes = require(ReplicatedStorage.Shared.Formes)
local Palette = require(ReplicatedStorage.Shared.Palette)
local Plan = require(ReplicatedStorage.Shared.Plan)
local Prairie = require(ReplicatedStorage.Shared.Prairie)
local Relief = require(ReplicatedStorage.Shared.Relief)

local Herbe = {}

local C = Palette.couleurs
local VARIANTS = 3
local BLADES = { Palette.sombre(C.herbe, 0.16), Palette.sombre(C.herbe, 0.07), Palette.clair(C.herbe, 0.07), Palette.sombre(C.feuille, 0.08) }
local PETALS = { C.creme, C.jaune, C.rose }

local function ghost(part: BasePart, color: Color3, parent: Instance)
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.Material = Enum.Material.SmoothPlastic
	part.Color = color
	part.Parent = parent
end

local function piece(size: Vector3, cf: CFrame, color: Color3, parent: Instance)
	local part = Instance.new("Part")
	part.Size = size
	part.CFrame = cf
	ghost(part, color, parent)
end

-- Le point du sol sous (x, z), s'il est en herbe. Sur une ferme (le sol touché en donne le centre),
-- les bords d'allée et les zones au sol, que le rayon traverse, sont écartés d'après le plan.
local function lawn(x: number, z: number, params: RaycastParams): Vector3?
	local hit = workspace:Raycast(Vector3.new(x, 40, z), Vector3.new(0, -50, 0), params)
	if not hit or not CollectionService:HasTag(hit.Instance, "Herbe") then
		return nil
	end
	local ground = hit.Instance :: BasePart
	if ground.Name == "Pelouse" then
		local spot = ground.CFrame:PointToObjectSpace(hit.Position)
		if not Prairie.free(Config, spot.X, spot.Z, 0.5) then
			return nil
		end
	elseif math.max(math.abs(x), math.abs(z)) < Config.Map.ring and Plan.pave(Config, x, z, 0.4) then
		return nil -- les chemins du village ont des bords fleuris, plus larges que ce qui porte le joueur
	elseif not Relief.herbe(Config, x, z) then
		return nil -- la rivière et ses berges
	end
	return hit.Position
end

local function sow(ix: number, iz: number, count: number, params: RaycastParams, parent: Instance): Folder
	local grass = Config.Grass
	local random = Random.new(ix * 7919 + iz * 104729)
	local folder = Instance.new("Folder")
	folder.Name = "Carre"
	local function spot(): Vector3?
		return lawn((ix + random:NextNumber()) * grass.cell, (iz + random:NextNumber()) * grass.cell, params)
	end
	for _ = 1, count do
		local at = spot()
		local variant = random:NextInteger(1, VARIANTS)
		local height = random:NextNumber(grass.height[1], grass.height[2])
		local turn = random:NextNumber(0, 6.28)
		local color = BLADES[random:NextInteger(1, #BLADES)]
		local part = at and Formes.touffe(variant)
		if at and part and part:IsA("MeshPart") then
			part.Size *= Vector3.new(height, height, height)
			part.CFrame = CFrame.new(at + Vector3.new(0, part.Size.Y / 2, 0)) * CFrame.Angles(0, turn, 0)
			ghost(part, color, folder)
		end
	end
	if random:NextNumber() < grass.flowers then
		local color = PETALS[random:NextInteger(1, #PETALS)]
		local heart = if color == C.jaune then C.orange else C.jaune
		local center = spot()
		for _ = 1, 3 do
			local offset = Vector3.new(random:NextNumber(-1.4, 1.4), 0, random:NextNumber(-1.4, 1.4))
			local height = random:NextNumber(0.6, 1)
			local at = center and lawn(center.X + offset.X, center.Z + offset.Z, params)
			if at then
				local head = CFrame.new(at + Vector3.new(0, height, 0)) * CFrame.Angles(0, offset.X * 3, 0)
				piece(Vector3.new(0.5, 0.14, 0.5), head, color, folder)
				piece(Vector3.new(0.2, 0.12, 0.2), head * CFrame.new(0, 0.12, 0), heart, folder)
				piece(Vector3.new(0.1, height, 0.1), head * CFrame.new(0, -height / 2, 0), C.feuille, folder)
			end
		end
	end
	folder.Parent = parent
	return folder
end

function Herbe.prechauffer()
	for variant = 1, VARIANTS do
		Formes.touffe(variant)
	end
end

function Herbe.start(ctx: any)
	local grass = Config.Grass
	local root = Instance.new("Folder")
	root.Name = "Prairie"
	root.Parent = workspace
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { root }

	local cells: { [string]: Folder } = {}

	-- Un bâtiment ou une parcelle de plus : tout est resemé autour
	local built = ""
	ctx.onState(function(state)
		local keys = {}
		for key in state.owned or {} do
			table.insert(keys, key)
		end
		table.sort(keys)
		local plots = state.upgrades and state.upgrades.field and state.upgrades.field.plots
		local now = table.concat(keys, ",") .. tostring(plots)
		if now ~= built then
			built = now
			for key, folder in cells do
				folder:Destroy()
				cells[key] = nil
			end
		end
	end)

	local since = 0
	RunService.Heartbeat:Connect(function(dt)
		since += dt
		if since < grass.interval then
			return
		end
		since = 0
		local touch = UserInputService.PreferredInput == Enum.PreferredInput.Touch
		local radius = if touch then grass.touchRadius else grass.radius
		local count = if touch then grass.touchTufts else grass.tufts
		local focus = workspace.CurrentCamera.Focus.Position
		local cx, cz = focus.X / grass.cell, focus.Z / grass.cell
		local reach = math.ceil(radius / grass.cell)
		local wanted: { [string]: boolean } = {}
		local missing = {}
		for ix = math.floor(cx) - reach, math.floor(cx) + reach do
			for iz = math.floor(cz) - reach, math.floor(cz) + reach do
				local distance = Vector2.new(ix + 0.5 - cx, iz + 0.5 - cz).Magnitude * grass.cell
				if distance <= radius then
					local key = ix .. ":" .. iz
					wanted[key] = true
					if not cells[key] then
						table.insert(missing, { key = key, x = ix, z = iz, distance = distance })
					end
				end
			end
		end
		for key, folder in cells do
			if not wanted[key] then
				folder:Destroy()
				cells[key] = nil
			end
		end
		-- Les plus proches d'abord, quelques carrés à la fois
		table.sort(missing, function(a, b)
			return a.distance < b.distance
		end)
		for i = 1, math.min(grass.batch, #missing) do
			local cell = missing[i]
			cells[cell.key] = sow(cell.x, cell.z, count, params, root)
		end
	end)
end

return Herbe
