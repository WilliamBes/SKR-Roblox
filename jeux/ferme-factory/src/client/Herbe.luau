-- La prairie touffue : des touffes et des fleurs semées autour de la caméra, sur les seuls sols marqués
-- « Herbe » par le serveur. Chaque appareil dessine les siennes, par carrés, et moins sur téléphone.
-- Un carré revient toujours pareil : son tirage dépend de sa place. Ses pièces, elles, servent d'un carré à l'autre : en
-- véhicule, un carré pousse presque à chaque image, et fabriquer ses touffes à neuf se sentait.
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
local V, CF = Vector3.new, CFrame.new
local VARIANTS = 3
local BLADES = { Palette.sombre(C.herbe, 0.16), Palette.sombre(C.herbe, 0.07), Palette.clair(C.herbe, 0.07), Palette.sombre(C.feuille, 0.08) }
local PETALS = { C.creme, C.jaune, C.rose }
local STEM = 0.8 -- hauteur d'une fleur, étirée ensuite
local AWAY = CF(0, -400, 0) -- là où attendent les pièces qui ne servent pas
local HIDE = 60 -- pièces rangées par image

-- Une touffe ou une fleur : taille à l'échelle 1 ; sert : elle est dans un carré, pas en réserve
type Brin = { part: BasePart, sorte: string, taille: Vector3, sert: boolean }

-- Une fleur en une seule pièce : tige, deux feuilles, quatre pétales et leur cœur. kind : sa couleur
local function fleur(kind: number): BasePart?
	local color = PETALS[kind]
	local morceaux = Formes.moule("fleur:" .. kind, function(m)
		m.lisse:cylindre(STEM, 0.1, CF(0, STEM / 2, 0), C.feuille, 4, { ouvert = true })
		for i = 0, 1 do
			m.lisse:feuille(0.42, 0.18, 0.7, CF(0, 0.12 + i * 0.14, 0) * CFrame.Angles(0, i * 2.6, 0), Palette.clair(C.feuille, 0.12), { simple = true })
		end
		for i = 0, 3 do
			local turned = CF(0, STEM, 0) * CFrame.Angles(0, i * math.pi / 2, 0)
			m.lisse:pave(V(0.22, 0.1, 0.24), turned * CF(0, 0, -0.17) * CFrame.Angles(0.18, 0, 0), color, { force = 0.5 })
		end
		m.lisse:pave(V(0.18, 0.12, 0.18), CF(0, STEM + 0.05, 0), if color == C.jaune then C.orange else C.jaune, { uni = true })
	end)
	local first = morceaux[1]
	return if first and first.part:IsA("MeshPart") then first.part else nil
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
	elseif math.max(math.abs(x), math.abs(z)) < Config.Map.ring and not Plan.libreVillage(Config, x, z, 0.4, true) then
		return nil -- les plates-bandes, les haies et les jardins du village, tondus, que le rayon traverse aussi
	elseif not Relief.herbe(Config, x, z) then
		return nil -- la rivière et ses berges
	end
	return hit.Position
end

function Herbe.prechauffer()
	for variant = 1, VARIANTS do
		Formes.touffe(variant)
	end
	for kind in PETALS do
		fleur(kind)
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

	-- Carrés semés, par numéro ; ceux qui manquent, le plus proche en dernier
	local cells: { [number]: { Brin } } = {}
	local missing: { { key: number, x: number, z: number, distance: number } } = {}
	local count = 0 -- touffes par carré

	-- Pièces libres, par sorte ; celles qui se voient encore à leur ancienne place attendent dans leaving
	local free: { [string]: { Brin } } = {}
	local leaving: { Brin } = {}
	-- Ce qui bouge à cette image
	local parts: { BasePart } = {}
	local places: { CFrame } = {}

	-- Une pièce de cette sorte, à cette taille : une de celles qui ne servent plus, sinon une neuve
	local function take(sorte: string, make: () -> BasePart?): Brin?
		local list = free[sorte]
		if not list then
			list = {}
			free[sorte] = list
		end
		local brin = table.remove(list)
		if not brin then
			local part = make()
			if not part or not part:IsA("MeshPart") then
				return nil
			end
			part.Anchored = true
			part.CanCollide = false
			part.CanQuery = false
			part.CanTouch = false
			part.CastShadow = false
			part.Material = Enum.Material.SmoothPlastic
			part.Color = Color3.new(1, 1, 1)
			part:SetAttribute("Loin", nil) -- elle change de place : pas de version allégée posée à côté (voir Lointain)
			brin = { part = part, sorte = sorte, taille = part.Size, sert = true }
		end
		brin.sert = true
		return brin
	end
	-- Pose la pièce sur le sol, à cette échelle
	local function put(cell: { Brin }, brin: Brin, at: Vector3, scale: Vector3, turn: number)
		local part, size = brin.part, brin.taille * scale
		local place = CF(at + V(0, size.Y / 2, 0)) * CFrame.Angles(0, turn, 0)
		part.Size = size
		if part.Parent then
			table.insert(parts, part)
			table.insert(places, place)
		else
			part.CFrame = place
			part.Parent = root
		end
		table.insert(cell, brin)
	end
	local function release(key: number)
		for _, brin in cells[key] do
			brin.sert = false
			table.insert(free[brin.sorte], brin)
			table.insert(leaving, brin)
		end
		cells[key] = nil
	end

	local function sow(ix: number, iz: number): { Brin }
		local random = Random.new(ix * 7919 + iz * 104729)
		local cell: { Brin } = {}
		local function spot(): Vector3?
			return lawn((ix + random:NextNumber()) * grass.cell, (iz + random:NextNumber()) * grass.cell, params)
		end
		for _ = 1, count do
			local at = spot()
			local variant = random:NextInteger(1, VARIANTS)
			local height = random:NextNumber(grass.height[1], grass.height[2])
			local turn = random:NextNumber(0, 6.28)
			local color = BLADES[random:NextInteger(1, #BLADES)]
			local brin = at and take("touffe" .. variant, function()
				return Formes.touffe(variant)
			end)
			if at and brin then
				brin.part.Color = color
				put(cell, brin, at, V(height, height, height), turn)
			end
		end
		if random:NextNumber() < grass.flowers then
			local kind = random:NextInteger(1, #PETALS)
			local center = spot()
			for _ = 1, 3 do
				local offset = Vector3.new(random:NextNumber(-1.4, 1.4), 0, random:NextNumber(-1.4, 1.4))
				local height = random:NextNumber(0.6, 1)
				local at = center and lawn(center.X + offset.X, center.Z + offset.Z, params)
				local brin = at and take("fleur" .. kind, function()
					return fleur(kind)
				end)
				if at and brin then
					put(cell, brin, at, V(1, height / STEM, 1), offset.X * 3)
				end
			end
		end
		return cell
	end

	local last: Vector3? = nil -- où regardait la caméra au dernier relevé ; nil : à refaire
	local finger = false -- appareil tactile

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
			last = nil
			for key in cells do
				release(key)
			end
		end
	end)

	-- Libère les carrés trop loin et note ceux qui manquent
	local function survey()
		local touch = UserInputService.PreferredInput == Enum.PreferredInput.Touch
		local focus = workspace.CurrentCamera.Focus.Position
		if last and touch == finger and (focus - last).Magnitude < 1 then
			return
		end
		last, finger = focus, touch
		local radius = if touch then grass.touchRadius else grass.radius
		count = if touch then grass.touchTufts else grass.tufts
		local cx, cz = focus.X / grass.cell, focus.Z / grass.cell
		local reach = math.ceil(radius / grass.cell)
		local wanted: { [number]: boolean } = {}
		table.clear(missing)
		for ix = math.floor(cx) - reach, math.floor(cx) + reach do
			for iz = math.floor(cz) - reach, math.floor(cz) + reach do
				local distance = Vector2.new(ix + 0.5 - cx, iz + 0.5 - cz).Magnitude * grass.cell
				if distance <= radius then
					local key = ix * 10000 + iz
					wanted[key] = true
					if not cells[key] then
						table.insert(missing, { key = key, x = ix, z = iz, distance = distance })
					end
				end
			end
		end
		for key in cells do
			if not wanted[key] then
				release(key)
			end
		end
		table.sort(missing, function(a, b)
			return a.distance > b.distance
		end)
	end

	local since = 0
	RunService.Heartbeat:Connect(function(dt)
		since += dt
		if since >= grass.interval then
			since = 0
			survey()
		end
		-- Un carré par image : la prairie pousse sans à-coup
		local bare = table.remove(missing)
		if bare and not cells[bare.key] then
			cells[bare.key] = sow(bare.x, bare.z)
		end
		-- Celles que personne n'a reprises disparaissent peu à peu, loin derrière
		for _ = 1, math.min(#leaving, HIDE) do
			local brin = table.remove(leaving) :: Brin
			if not brin.sert then
				table.insert(parts, brin.part)
				table.insert(places, AWAY)
			end
		end
		if #parts > 0 then
			workspace:BulkMoveTo(parts, places, Enum.BulkMoveMode.FireCFrameChanged)
			table.clear(parts)
			table.clear(places)
		end
	end)
end

return Herbe
