-- Le véhicule du joueur (le dernier débloqué dans l'arbre du personnage). Il attend là où le joueur en est
-- descendu, et d'abord à sa place près de l'entrée ; le bouton de l'écran le fait venir sous le joueur.
-- data.vehicle dit ce qu'il conduit ("" : à pied), data.cargo les caisses restées dessus quand il est garé.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Progression = require(ReplicatedStorage.Shared.Progression)
local Travail = require(ReplicatedStorage.Shared.Travail)
local Modeles = script.Parent.Parent.Modeles
local Bloc = require(Modeles.Bloc)
local Caisse = require(Modeles.Caisse)
local Vehicules = require(Modeles.Vehicules)
local CarryService = require(script.Parent.CarryService)
local PlotService = require(script.Parent.PlotService)
local Session = require(script.Parent.Session)

local VehicleService = {}

local COOLDOWN = 0.5 -- secondes entre deux montées ou descentes
local DROP = 60 -- studs : le sol est cherché jusque-là sous le joueur qui descend

type Parked = { model: Model, look: string }

local parked: { [number]: Parked } = {} -- véhicule garé de chaque ferme, et ce qu'il montre
local places: { [number]: CFrame } = {} -- où il attend, au sol ; absent : à sa place près de l'entrée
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

local function weld(main: BasePart, part: BasePart): Weld
	local joint = Instance.new("Weld")
	joint.Name = "Attache"
	joint.Part0 = main
	joint.Part1 = part
	joint.C0 = main.CFrame:ToObjectSpace(part.CFrame)
	joint.Parent = part
	return joint
end

-- Accroche à main les pièces d'un modèle. Un sous-modèle (roue, pédalier, remorque) tient à sa pièce
-- principale, qui peut alors tourner ; « Repos » : la place de celle-ci quand rien ne tourne.
local function fix(main: BasePart, model: Instance)
	for _, child in model:GetChildren() do
		if child:IsA("BasePart") and child ~= main then
			weld(main, child)
		elseif child:IsA("Model") then
			local hub = child.PrimaryPart :: BasePart
			local joint = weld(main, hub)
			joint:SetAttribute("Repos", joint.C0)
			fix(hub, child)
		end
	end
end

-- Accroche le véhicule sous le personnage
local function attach(kind: string, character: Model, humanoid: Humanoid, root: BasePart)
	local ground = -(humanoid.HipHeight + root.Size.Y / 2 + (Config.Vehicles[kind].lift or 0))
	local model = Vehicules.build(kind, nil, root.CFrame * CFrame.new(0, ground, 0))
	fix(root, model)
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

-- Où est le véhicule garé, au sol, avant vers -Z
function VehicleService.parkedCFrame(farm: PlotService.Farm): CFrame
	if places[farm.index] then
		return places[farm.index]
	end
	-- Les plus larges s'écartent de la barre en bois
	local data = farm.owner and Session.data(farm.owner)
	local kind = if data then Progression.bestVehicle(Config, data) else Config.VehicleOrder[1]
	return PlotService.at(farm, Config.Farm.vehicleSpot, 0.3) * CFrame.new(0, 0, Config.Vehicles[kind].park or 0) * CFrame.Angles(0, math.rad(-90), 0)
end

local function showParked(farm: PlotService.Farm, data: any)
	local current = parked[farm.index]
	local look = ""
	if data and data.vehicle == "" then
		look = Progression.bestVehicle(Config, data)
		for _, crate in data.cargo do
			look ..= ` {crate.item}.{crate.rarity}.{crate.n}`
		end
		look ..= tostring(VehicleService.parkedCFrame(farm))
	end
	if (if current then current.look else "") == look then
		return
	end
	if current then
		current.model:Destroy()
		parked[farm.index] = nil
	end
	if look == "" then
		return
	end
	local kind = Progression.bestVehicle(Config, data)
	local base = VehicleService.parkedCFrame(farm)
	local model = Vehicules.build(kind, farm.folder, base)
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
			VehicleService.ride(player, base)
		end
	end)
	parked[farm.index] = { model = model, look = look }
end

local function walk(humanoid: Humanoid, data: any)
	humanoid.WalkSpeed = Progression.walkSpeed(Config, data)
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
	if not Travail.load(Config, data) then
		Session.hint(player, "hint_tooLoaded")
		return false
	end
	local kind = Progression.bestVehicle(Config, data)
	data.vehicle = kind
	humanoid.Sit = false
	local height = humanoid.HipHeight + root.Size.Y / 2
	local look = root.CFrame.LookVector
	local feet = CFrame.new(root.Position - Vector3.new(0, height, 0)) * CFrame.Angles(0, math.atan2(-look.X, -look.Z), 0)
	root.CFrame = (place or clearing(kind, character, feet)) * CFrame.new(0, height + (Config.Vehicles[kind].lift or 0), 0)
	attach(kind, character, humanoid, root)
	changed(player, data)
	return true
end

-- Fait descendre le joueur : le véhicule reste là, avec ses caisses.
-- Renvoie true s'il est à pied en sortant.
function VehicleService.dismount(player: Player): boolean
	local data = Session.data(player)
	if not data or data.vehicle == "" then
		return true
	end
	local car = Config.Vehicles[data.vehicle]
	Travail.unload(Config, data)
	data.vehicle = ""
	local character, humanoid, root = body(player)
	local farm = PlotService.get(player)
	if character and humanoid and root then
		if farm then
			local filter = RaycastParams.new()
			filter.FilterDescendantsInstances = { character }
			filter.RespectCanCollide = true
			local hit = workspace:Raycast(root.Position, Vector3.new(0, -DROP, 0), filter)
			local feet = humanoid.HipHeight + root.Size.Y / 2 + (car.lift or 0)
			local height = if hit then hit.Position.Y else root.Position.Y - feet
			local look = root.CFrame.LookVector
			places[farm.index] = CFrame.new(root.Position.X, height, root.Position.Z) * CFrame.Angles(0, math.atan2(-look.X, -look.Z), 0)
		end
		detach(character)
		walk(humanoid, data)
	end
	changed(player, data)
	return true
end

-- La ferme a changé : nouveau véhicule débloqué (aussitôt sous le joueur s'il conduisait), ou marche plus rapide
local function refresh(farm: PlotService.Farm, data: any)
	local player = farm.owner
	if not data or not player then
		places[farm.index] = nil
	else
		local character, humanoid, root = body(player)
		local best = Progression.bestVehicle(Config, data)
		if character and humanoid and root then
			if data.vehicle ~= "" and data.vehicle ~= best then
				detach(character)
				data.vehicle = best
				attach(best, character, humanoid, root)
				CarryService.show(player)
			end
			walk(humanoid, data)
		end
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
	Session.onJoin(function(player, data)
		-- On arrive toujours à pied, et un nouveau personnage aussi. S'il conduisait, le véhicule rentre à sa place.
		local function onFoot(character: Model?)
			local farm = PlotService.get(player)
			Travail.unload(Config, data)
			if data.vehicle ~= "" then
				data.vehicle = ""
				if farm then
					places[farm.index] = nil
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
			places[farm.index] = nil
			showParked(farm, data)
		end
	end)
end

return VehicleService
