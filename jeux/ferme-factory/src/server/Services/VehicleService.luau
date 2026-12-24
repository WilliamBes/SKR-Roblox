-- Le véhicule du joueur (voir shared/Garage). Il attend à la première place du garage, ou là où le joueur en est descendu.
-- Descendu au garage ou dans sa cour, il se range tout seul ; oublié hors de la ferme, il y revient. Le bouton de l'écran
-- le fait venir sous le joueur.
-- data.vehicle dit ce qu'il conduit ("" : à pied), data.cargo les caisses restées dessus quand il est garé.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Garage = require(ReplicatedStorage.Shared.Garage)
local Plan = require(ReplicatedStorage.Shared.Plan)
local Progression = require(ReplicatedStorage.Shared.Progression)
local Travail = require(ReplicatedStorage.Shared.Travail)
local Modeles = script.Parent.Parent.Modeles
local Bloc = require(Modeles.Bloc)
local Caisse = require(Modeles.Caisse)
local Vehicules = require(Modeles.Vehicules)
local BancService = require(script.Parent.BancService)
local CarryService = require(script.Parent.CarryService)
local PlotService = require(script.Parent.PlotService)
local Session = require(script.Parent.Session)

local VehicleService = {}

local COOLDOWN = 0.5 -- secondes entre deux montées ou descentes
local DROP = 60 -- studs : le sol est cherché jusque-là sous le joueur qui descend
local ASIDE = 1.5 -- studs entre le véhicule et le joueur qui vient d'en descendre
local BODY = Vector3.new(1.8, 4, 1.8) -- la place qu'il lui faut
local FORGOTTEN = 130 -- studs : laissé hors de la ferme et le joueur plus loin que ça, le véhicule rentre au garage

type Parked = { model: Model, look: string }

local parked: { [number]: Parked } = {} -- véhicule garé de chaque ferme, et ce qu'il montre
local places: { [number]: CFrame } = {} -- où il attend, au sol ; absent : au garage
local inward: { [number]: boolean } = {} -- rangé au garage le nez vers le fond
local arriving: { [number]: CFrame } = {} -- d'où il vient de rentrer, pour qu'on le voie se ranger
local last: { [Player]: number } = {}

local function body(player: Player): (Model?, Humanoid?, BasePart?)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not character or not humanoid or humanoid.Health <= 0 or not root or not root:IsA("BasePart") then
		return nil, nil, nil
	end
	return character, humanoid, root
end

local function mine(data: any): string
	return Garage.driven(Config, data, "player")
end

-- Hauteur du personnage au-dessus du sol, sur ce véhicule ("" : à pied)
local function heightOn(kind: string, humanoid: Humanoid, root: BasePart): number
	local car = Config.Vehicles[kind]
	return humanoid.HipHeight + root.Size.Y / 2 + (if car then car.lift or 0 else 0)
end

-- Le sol sous le personnage, tourné comme lui
local function under(kind: string, humanoid: Humanoid, root: BasePart): CFrame
	local look = root.CFrame.LookVector
	return CFrame.new(root.Position - Vector3.new(0, heightOn(kind, humanoid, root), 0)) * CFrame.Angles(0, math.atan2(-look.X, -look.Z), 0)
end

-- Met le personnage sur un véhicule neuf, posé à base (au sol, avant vers -Z)
local function mount(kind: string, character: Model, humanoid: Humanoid, root: BasePart, base: CFrame)
	root.CFrame = base * CFrame.new(0, heightOn(kind, humanoid, root), 0)
	local model = Vehicules.build(kind, nil, base)
	Vehicules.fix(root, model)
	for _, part in model:GetDescendants() do
		if part:IsA("BasePart") then
			part.Massless = true
			part.Anchored = false
		end
	end
	model.Parent = character
end

local function detach(character: Model)
	local model = character:FindFirstChild("Vehicule")
	if model then
		model:Destroy()
	end
end

-- Sa place au garage, au sol, avant vers -Z. back : le nez vers le fond, au lieu de la sortie
local function bay(farm: PlotService.Farm, kind: string, back: boolean?): CFrame
	return PlotService.at(farm, Plan.garee(Config, "player", kind, back), Config.Ground.road) * CFrame.Angles(0, if back then math.pi else 0, 0)
end

-- Où est le véhicule garé, au sol, avant vers -Z
function VehicleService.parkedCFrame(farm: PlotService.Farm): CFrame
	local data = farm.owner and Session.data(farm.owner)
	return places[farm.index] or bay(farm, if data then mine(data) else Config.VehicleOrder[1], inward[farm.index])
end

-- Le renvoie au garage
local function store(farm: PlotService.Farm)
	places[farm.index] = nil
	inward[farm.index] = nil
	arriving[farm.index] = nil
end

local function showParked(farm: PlotService.Farm, data: any)
	local current = parked[farm.index]
	local look = ""
	if data and data.vehicle == "" then
		look = mine(data)
		for _, crate in data.cargo do
			look ..= ` {crate.item}.{crate.rarity}.{crate.n}`
		end
		look ..= tostring(VehicleService.parkedCFrame(farm))
	end
	if (if current then current.look else "") == look or (look ~= "" and not Vehicules.prete(mine(data))) then
		return
	end
	if current then
		current.model:Destroy()
		parked[farm.index] = nil
	end
	if look == "" then
		return
	end
	local kind = mine(data)
	local base = VehicleService.parkedCFrame(farm)
	local model = Vehicules.build(kind, farm.folder, base)
	-- Les appareils le font rouler jusqu'à sa place (voir client/Manoeuvre)
	if arriving[farm.index] then
		model:SetAttribute("Depuis", arriving[farm.index])
		model:SetAttribute("Vers", base)
		model:AddTag("Rentre")
		arriving[farm.index] = nil
	end
	local racks = Vehicules.racks(kind, Caisse.SIZE.Y / 2)
	for i, crate in data.cargo do
		if racks[i] then
			Caisse.loaded(model, crate, base * racks[i], i)
		end
	end
	local main = model.PrimaryPart :: BasePart
	main.CanQuery = true -- l'invite s'y vise
	local press = Bloc.prompt(main, "prompt_ride", "Action")
	press:SetAttribute("FarmOnly", true)
	press:SetAttribute("Icon", Config.Vehicles[kind].icon)
	press.Triggered:Connect(function(player)
		if farm.owner == player and Session.near(player, main.Position, Config.PromptReach) then
			-- On sort du garage en marche avant, même s'il y est entré le nez vers le fond
			VehicleService.ride(player, if places[farm.index] then base else bay(farm, kind))
		end
	end)
	parked[farm.index] = { model = model, look = look }
end

local function walk(humanoid: Humanoid, data: any)
	humanoid.WalkSpeed = Progression.walkSpeed(Config, data)
end

-- La vitesse de marche du joueur a changé : amélioration achetée, ou boost de serveur
function VehicleService.stride(player: Player, data: any)
	local _, humanoid = body(player)
	if humanoid then
		walk(humanoid, data)
	end
end

-- Après une montée ou une descente : véhicule garé, caisses et état du joueur
local function changed(player: Player, data: any)
	local farm = PlotService.get(player)
	if farm then
		showParked(farm, data)
	end
	CarryService.show(player)
	Session.changed(player)
end

-- Où faire apparaître le véhicule sous le joueur : là, sinon tourné ou décalé pour ne toucher aucun mur
local function clearing(kind: string, character: Model, feet: CFrame): CFrame
	local car = Config.Vehicles[kind]
	if not car.body then
		return feet
	end
	local front, back = car.wheels[1], car.wheels[2]
	local size = Vector3.new(car.body[1], car.body[2], front + back + 1.3)
	local filter = OverlapParams.new()
	filter.FilterDescendantsInstances = { character }
	filter.RespectCanCollide = true
	for _, away in { 0, 5, 10 } do
		for turn = 0, 7 do
			local angle = turn * math.pi / 4
			local at = feet * (if away == 0 then CFrame.Angles(0, angle, 0) else CFrame.new(math.sin(angle) * away, 0, math.cos(angle) * away))
			local middle = at * CFrame.new(0, car.step + 0.3 + size.Y / 2, (back - front) / 2)
			if #workspace:GetPartBoundsInBox(middle, size, filter) == 0 then
				return at
			end
		end
	end
	return feet
end

-- Fait monter le joueur sur son véhicule, avec les caisses restées dessus. place : où le véhicule est garé, pour
-- y monter là où il est ; sans elle, il arrive sous le joueur, où que celui-ci soit.
function VehicleService.ride(player: Player, place: CFrame?): boolean
	local data = Session.data(player)
	local character, humanoid, root = body(player)
	if not data or data.vehicle ~= "" or not character or not humanoid or not root then
		return false
	end
	local kind = mine(data)
	if not Vehicules.prete(kind) then
		return false -- tout juste acheté ou arrivé : ses formes seront là dans un instant
	elseif not Travail.load(Config, data) then
		Session.hint(player, "hint_tooLoaded")
		return false
	end
	data.vehicle = kind
	BancService.lever(humanoid)
	mount(kind, character, humanoid, root, place or clearing(kind, character, under("", humanoid, root)))
	changed(player, data)
	return true
end

-- Où poser le joueur qui descend : à côté de son véhicule, à gauche si la place est libre, sinon à droite, derrière ou devant.
-- base : le véhicule, au sol
local function beside(kind: string, character: Model, base: CFrame, stand: number): CFrame?
	local car = Config.Vehicles[kind]
	local half = (if car.body then car.body[1] else 1.6) / 2 + ASIDE
	local filter = OverlapParams.new()
	filter.FilterDescendantsInstances = { character }
	filter.RespectCanCollide = true
	local down = RaycastParams.new()
	down.FilterDescendantsInstances = { character }
	down.RespectCanCollide = true
	for _, spot in { Vector3.new(-half, 0, 0), Vector3.new(half, 0, 0), Vector3.new(0, 0, car.wheels[2] + 2 + ASIDE), Vector3.new(0, 0, -car.wheels[1] - 2 - ASIDE) } do
		local at = base * CFrame.new(spot)
		local hit = workspace:Raycast(at.Position + Vector3.new(0, 3, 0), Vector3.new(0, -8, 0), down)
		if hit then
			local feet = CFrame.new(0, hit.Position.Y - at.Position.Y, 0) * at
			if #workspace:GetPartBoundsInBox(feet * CFrame.new(0, 0.6 + BODY.Y / 2, 0), BODY, filter) == 0 then
				return feet * CFrame.new(0, stand, 0)
			end
		end
	end
	return nil
end

-- Le véhicule posé à base recouvre-t-il ce point ?
local function covers(kind: string, base: CFrame, position: Vector3): boolean
	local width, ahead, behind = table.unpack(Config.Vehicles[kind].size)
	local spot = base:PointToObjectSpace(position)
	return math.abs(spot.X) < width / 2 + 1 and spot.Z > -ahead - 1 and spot.Z < behind + 1
end

-- Fait descendre le joueur : le véhicule reste là, avec ses caisses, et le joueur se retrouve à côté. Au garage ou dans sa
-- cour, le véhicule va se ranger à sa place. Renvoie true s'il est à pied en sortant.
function VehicleService.dismount(player: Player): boolean
	local data = Session.data(player)
	if not data or data.vehicle == "" then
		return true
	end
	local kind = data.vehicle
	Travail.unload(Config, data)
	data.vehicle = ""
	local character, humanoid, root = body(player)
	local farm = PlotService.get(player)
	if character and humanoid and root then
		local filter = RaycastParams.new()
		filter.FilterDescendantsInstances = { character }
		filter.RespectCanCollide = true
		local hit = workspace:Raycast(root.Position, Vector3.new(0, -DROP, 0), filter)
		local stand = heightOn("", humanoid, root)
		local base = under(kind, humanoid, root)
		if hit then
			base += Vector3.new(0, hit.Position.Y - base.Position.Y, 0)
		end
		detach(character)
		walk(humanoid, data)
		local spot = beside(kind, character, base, stand)
		if farm then
			store(farm)
			local here, ahead = farm.cf:PointToObjectSpace(base.Position), farm.cf:VectorToObjectSpace(base.LookVector)
			if Plan.auGarage(Config, here.X, here.Z) then
				inward[farm.index] = ahead.Z > 0
				arriving[farm.index] = base
				-- Il ne passe pas sur le joueur
				local final = bay(farm, kind, ahead.Z > 0)
				if spot and covers(kind, final, spot.Position) then
					spot = beside(kind, character, final, stand)
				end
			else
				places[farm.index] = base
			end
		end
		if spot then
			root.CFrame = spot
		end
	end
	changed(player, data)
	return true
end

-- Met en service le véhicule que le joueur a choisi, dès que l'ancien est vide : sous lui s'il conduisait, sinon au garage
local function swap(player: Player, farm: PlotService.Farm, data: any)
	-- Sans livreur, son véhicule est libre tout de suite
	if not data.owned.courier then
		Garage.settle(data, "courier")
	end
	if not Garage.empty(Config, data) or not Vehicules.prete(data.garage.want.player) or not Garage.settle(data, "player") then
		return
	end
	if data.vehicle == "" then
		store(farm)
	else
		local old, kind = data.vehicle, mine(data)
		data.vehicle = kind
		local character, humanoid, root = body(player)
		if character and humanoid and root then
			local feet = under(old, humanoid, root)
			detach(character)
			mount(kind, character, humanoid, root, clearing(kind, character, feet))
		end
		CarryService.show(player)
	end
	Session.changed(player)
end

-- La ferme a changé : nouveau véhicule, ou marche plus rapide
local function refresh(farm: PlotService.Farm, data: any)
	local player = farm.owner
	if not data or not player then
		store(farm)
	else
		swap(player, farm, data)
		VehicleService.stride(player, data)
	end
	showParked(farm, data)
end

-- À brancher avant CarryService : la sauvegarde doit dire « à pied » avant que les caisses s'affichent
function VehicleService.init()
	PlotService.onRefresh(refresh)
	Session.onAction("ride", function(player, data)
		local now = os.clock()
		if now - (last[player] or 0) < COOLDOWN then
			return
		end
		last[player] = now
		if data.vehicle == "" then
			VehicleService.ride(player)
		else
			VehicleService.dismount(player)
		end
	end)
	-- « Ranger » : le véhicule laissé ailleurs rentre au garage
	Session.onAction("storeVehicle", function(player, data)
		local farm = PlotService.get(player)
		if farm and data.vehicle == "" and places[farm.index] then
			store(farm)
			changed(player, data)
		end
	end)
	Session.onState(function(player, _, state)
		local farm = PlotService.get(player)
		state.vehicleAway = farm ~= nil and places[farm.index] ~= nil
	end)
	-- Un véhicule choisi attend que l'ancien soit vide (et rendu par le livreur) ; oublié hors de la ferme, il rentre
	Session.onTick(0.5, function()
		for player, data in Session.all() do
			local farm = PlotService.get(player)
			if not farm then
				continue
			end
			if data.garage.want.player ~= data.garage.now.player then
				swap(player, farm, data)
				showParked(farm, data)
			end
			local left = places[farm.index]
			local _, _, root = body(player)
			if left and root and data.vehicle == "" and (root.Position - left.Position).Magnitude > FORGOTTEN then
				local here = farm.cf:PointToObjectSpace(left.Position)
				if math.abs(here.X) > Config.Map.farmWidth / 2 or math.abs(here.Z) > Config.Map.farmDepth / 2 then
					store(farm)
					changed(player, data)
				end
			end
		end
	end)
	Session.onJoin(function(player, data)
		-- On arrive toujours à pied, et un nouveau personnage aussi. S'il conduisait, le véhicule rentre à sa place.
		local function onFoot(character: Model?)
			local farm = PlotService.get(player)
			Travail.unload(Config, data)
			if data.vehicle ~= "" then
				data.vehicle = ""
				if farm then
					store(farm)
				end
			end
			if farm then
				showParked(farm, data)
			end
			Session.changed(player)
			local humanoid = character and character:WaitForChild("Humanoid", 10)
			if humanoid and humanoid:IsA("Humanoid") then
				walk(humanoid, data)
			end
		end
		player.CharacterAdded:Connect(onFoot)
		task.spawn(onFoot, player.Character)
	end)
	Session.onLeave(function(player, data)
		Travail.unload(Config, data)
		data.vehicle = ""
		last[player] = nil
	end)
	-- Le véhicule garé disparaît avec le reste ; le personnage est remplacé par Session (il n'a plus de véhicule)
	Session.onReset(function(player, data)
		local farm = PlotService.get(player)
		last[player] = nil
		if farm then
			store(farm)
			showParked(farm, data)
		end
	end)
end

return VehicleService
