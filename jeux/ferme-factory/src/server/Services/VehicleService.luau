-- Le vélo du joueur : il attend à sa place près de l'entrée, ou le joueur roule dessus, caisses sur les porte-caisses.
-- data.vehicle dit ce qu'il conduit ("" : à pied). Les autres véhicules viendront s'ajouter ici.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Modeles = script.Parent.Parent.Modeles
local Bloc = require(Modeles.Bloc)
local Velo = require(Modeles.Velo)
local CarryService = require(script.Parent.CarryService)
local PlotService = require(script.Parent.PlotService)
local Session = require(script.Parent.Session)

local VehicleService = {}

local COOLDOWN = 0.5 -- secondes entre deux montées ou descentes

local parked: { [number]: Model } = {} -- vélo garé sur chaque ferme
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

local function weld(main: BasePart, part: BasePart)
	local joint = Instance.new("Weld")
	joint.Name = "Attache"
	joint.Part0 = main
	joint.Part1 = part
	joint.C0 = main.CFrame:ToObjectSpace(part.CFrame)
	joint.Parent = part
end

-- Accroche le vélo sous le personnage. Les roues et le pédalier tournent autour de leur moyeu.
local function attach(character: Model, humanoid: Humanoid, root: BasePart)
	local ground = -(humanoid.HipHeight + root.Size.Y / 2)
	local model = Velo.build(nil, root.CFrame * CFrame.new(0, ground, 0))
	for _, child in model:GetChildren() do
		if child:IsA("BasePart") then
			weld(root, child)
		elseif child:IsA("Model") then
			local hub = child.PrimaryPart :: BasePart
			for _, part in child:GetChildren() do
				if part:IsA("BasePart") and part ~= hub then
					weld(hub, part)
				end
			end
			weld(root, hub)
		end
	end
	for _, part in model:GetDescendants() do
		if part:IsA("BasePart") then
			part.Massless = true
			part.Anchored = false
		end
	end
	model.Parent = character
end

local function showParked(farm: PlotService.Farm, data: any)
	local wanted = data ~= nil and data.owned.bike == true and data.vehicle == ""
	local model = parked[farm.index]
	if not wanted then
		if model then
			model:Destroy()
			parked[farm.index] = nil
		end
		return
	end
	if model then
		return
	end
	-- Nez vers l'allée, prêt à partir
	local base = PlotService.at(farm, Config.Farm.bikeSpot, 0.3) * CFrame.Angles(0, math.rad(-90), 0)
	local built = Velo.build(farm.folder, base)
	local seat = built.PrimaryPart :: BasePart
	seat.CanQuery = true -- l'invite se vise sur la selle
	local press = Bloc.prompt(seat, "prompt_ride", "Action")
	press:SetAttribute("FarmOnly", true)
	press.Triggered:Connect(function(player)
		if farm.owner == player and Session.near(player, seat.Position, Config.PromptReach) then
			VehicleService.ride(player)
		end
	end)
	parked[farm.index] = built
end

-- Après une montée ou une descente : vélo du garage, caisses et état du joueur
local function changed(player: Player, data: any)
	local farm = PlotService.get(player)
	if farm then
		showParked(farm, data)
	end
	CarryService.show(player)
	Session.changed(player)
end

function VehicleService.ride(player: Player): boolean
	local data = Session.data(player)
	local character, humanoid, root = body(player)
	if not data or not data.owned.bike or data.vehicle ~= "" or not character or not humanoid or not root then
		return false
	end
	data.vehicle = "bike"
	humanoid.Sit = false
	humanoid.WalkSpeed = Config.Vehicles.bike.speed
	attach(character, humanoid, root)
	changed(player, data)
	return true
end

-- Fait descendre le joueur. Refusé s'il porte plus de caisses que ses bras n'en tiennent.
-- Renvoie true s'il est à pied en sortant.
function VehicleService.dismount(player: Player): boolean
	local data = Session.data(player)
	if not data or data.vehicle == "" then
		return true
	end
	if #data.carried > Config.HandSlots then
		Session.hint(player, "hint_tooLoaded")
		return false
	end
	data.vehicle = ""
	local character, humanoid = body(player)
	if character and humanoid then
		humanoid.WalkSpeed = Config.WalkSpeed
		local model = character:FindFirstChild("Velo")
		if model then
			model:Destroy()
		end
	end
	changed(player, data)
	return true
end

-- À brancher avant CarryService : la sauvegarde doit dire « à pied » avant que les caisses s'affichent
function VehicleService.init()
	PlotService.onRefresh(showParked)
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
		-- On arrive toujours à pied, et un nouveau personnage aussi
		local function onFoot()
			data.vehicle = ""
			local farm = PlotService.get(player)
			if farm then
				showParked(farm, data)
			end
			Session.changed(player)
		end
		player.CharacterAdded:Connect(onFoot)
		onFoot()
	end)
	Session.onLeave(function(player, data)
		data.vehicle = ""
		last[player] = nil
	end)
end

return VehicleService
