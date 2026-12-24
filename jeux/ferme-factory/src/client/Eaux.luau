-- L'eau vive de la fontaine : des filets clairs descendent les rubans, et des ronds s'élargissent où ils tombent.
-- Chaque appareil les calcule pour lui, seulement de près. Mesures : Config.Fountain.
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Config = require(ReplicatedStorage.Shared.Config)
local Palette = require(ReplicatedStorage.Shared.Palette)

local Eaux = {}

local LOOK = Config.Fountain
local BASIN, BOWLS = LOOK.basin, LOOK.bowls
local FOAM = Palette.clair(Palette.couleurs.eau, 0.85)
local V, CF = Vector3.new, CFrame.new

type Filet = { part: BasePart, tier: number, turn: CFrame, side: number, start: number }
type Rond = { part: BasePart, start: number }

local function drop(size: Vector3, parent: Instance): Part
	local part = Instance.new("Part")
	part.Size = size
	part.Color = FOAM
	part.Material = Enum.Material.SmoothPlastic
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.Parent = parent
	return part
end

-- Distance au centre et hauteur sur un ruban, de 0 (la vasque) à 1 (l'eau du dessous) : la même courbe que Fontaine.chute
local function fall(tier: number, u: number): (number, number)
	local bowl = BOWLS[tier]
	local below = if tier == 1 then BASIN.water else BOWLS[tier - 1].water
	return bowl.radius + 0.3 + bowl.reach * u, bowl.height - (bowl.height - below) * u * u
end

local function animate(model: Model)
	local folder = Instance.new("Folder")
	folder.Name = "EauVive"
	folder.Parent = workspace
	local phone = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
	local count = if phone then LOOK.phone else LOOK.streaks
	local random = Random.new(5)
	local threads: { Filet } = {}
	local rings: { Rond } = {}
	local pivot = model:GetPivot() -- au sol, au milieu de la fontaine
	for tier, bowl in BOWLS do
		for k = 0, bowl.falls - 1 do
			local turn = CFrame.Angles(0, math.rad(k * 360 / bowl.falls), 0)
			for j = 1, count do
				local part = drop(V(0.05, random:NextNumber(0.7, 1.2) * (1 - tier * 0.16), random:NextNumber(0.12, 0.26)), folder)
				part.Transparency = 0.15
				table.insert(threads, { part = part, tier = tier, turn = turn, side = random:NextNumber(-0.5, 0.5) * (1.1 - tier * 0.2), start = j / count + random:NextNumber(0, 0.12) })
			end
			if tier == 1 then
				local ring = drop(V(0.03, 1, 1), folder)
				ring.Shape = Enum.PartType.Cylinder
				table.insert(rings, { part = ring, start = random:NextNumber() })
				local r = fall(1, 1)
				ring.CFrame = pivot * turn * CF(r, BASIN.water + 0.03, 0) * CFrame.Angles(0, 0, math.pi / 2)
			end
		end
	end

	local elapsed, wait = 0, 0
	local connection = RunService.RenderStepped:Connect(function(dt)
		elapsed += dt
		wait += dt
		if wait < (if phone then 1 / 30 else 1 / 60) then
			return
		end
		wait = 0
		if (pivot.Position - workspace.CurrentCamera.CFrame.Position).Magnitude > LOOK.view then
			return
		end
		local parts, places = table.create(#threads), table.create(#threads)
		for i, thread in threads do
			local u = (elapsed * LOOK.speed + thread.start) % 1
			local r, y = fall(thread.tier, u)
			local r2, y2 = fall(thread.tier, u + 0.02)
			-- L'axe Y du filet suit la chute
			local lean = math.atan2(r2 - r, y - y2)
			parts[i] = thread.part
			places[i] = pivot * thread.turn * CF(r + 0.04, y, thread.side * (1 + u * 0.3)) * CFrame.Angles(0, 0, lean)
		end
		workspace:BulkMoveTo(parts, places, Enum.BulkMoveMode.FireCFrameChanged)
		for _, ring in rings do
			local u = (elapsed * 0.9 + ring.start) % 1
			local wide = 0.8 + u * 2
			ring.part.Size = V(0.03, wide, wide)
			ring.part.Transparency = 0.45 + u * 0.55
		end
	end)
	model.Destroying:Connect(function()
		connection:Disconnect()
		folder:Destroy()
	end)
end

function Eaux.start(_ctx: any)
	CollectionService:GetInstanceAddedSignal("Fontaine"):Connect(function(model)
		animate(model :: Model)
	end)
	for _, model in CollectionService:GetTagged("Fontaine") do
		animate(model :: Model)
	end
end

return Eaux
