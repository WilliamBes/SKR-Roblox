-- Ce qui avance sur les convoyeurs (tag « Convoyeur ») : de petites caisses de l'article porté, dessinées sur chaque
-- appareil et seulement de près. Le serveur dit si le tapis tourne (attribut Active).
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config)
local Palette = require(ReplicatedStorage.Shared.Palette)
local ModeleFermier = require(script.Parent.ModeleFermier)

local Convoyeurs = {}

local C = Palette.couleurs
local AWAY = CFrame.new(0, -500, 0) -- là où attendent les caisses qui ne servent pas

type Belt = {
	folder: Folder,
	base: CFrame,
	points: { Vector3 },
	starts: { number }, -- distance du départ au début de chaque tronçon
	length: number,
	trays: { BasePart },
	heaps: { BasePart },
	shown: boolean,
	offset: number,
}

-- Point du tapis à cette distance du départ, tourné vers l'avant
local function along(belt: Belt, distance: number): CFrame
	local i = #belt.starts
	while i > 1 and belt.starts[i] > distance do
		i -= 1
	end
	local from, to = belt.points[i], belt.points[i + 1]
	return belt.base * CFrame.lookAt(from + (to - from).Unit * (distance - belt.starts[i]), to)
end

function Convoyeurs.start(_ctx: any)
	local look = Config.BeltLook
	local camera = workspace.CurrentCamera
	local root = Instance.new("Folder")
	root.Name = "SurConvoyeurs"
	root.Parent = workspace
	local belts: { [Instance]: Belt } = {}

	local function track(model: Instance)
		local key = model:GetAttribute("Key") :: string?
		local settings = key and Config.Belts[key]
		if not settings or belts[model] then
			return
		end
		local points, starts, length = {}, {}, 0
		for i, spot in settings.path do
			points[i] = Vector3.new(spot[1], look.height, spot[2])
			if i > 1 then
				starts[i - 1] = length
				length += (points[i] - points[i - 1]).Magnitude
			end
		end
		local folder = Instance.new("Folder")
		folder.Name = key :: string
		folder.Parent = root
		local color = Config.Items[settings.item].color
		local trays, heaps = {}, {}
		for i = 1, math.floor(length / look.gap) do
			trays[i] = ModeleFermier.part(folder, Vector3.new(1.5, 0.6, 1.8), AWAY, C.boisClair, Enum.Material.Wood)
			heaps[i] = ModeleFermier.part(folder, Vector3.new(1.2, 0.5, 1.5), AWAY, Color3.fromRGB(color[1], color[2], color[3]))
		end
		belts[model] = { folder = folder, base = model:GetAttribute("Base") :: CFrame, points = points, starts = starts, length = length, trays = trays, heaps = heaps, shown = false, offset = 0 }
	end
	local function forget(model: Instance)
		if belts[model] then
			belts[model].folder:Destroy()
			belts[model] = nil
		end
	end
	CollectionService:GetInstanceAddedSignal("Convoyeur"):Connect(track)
	CollectionService:GetInstanceRemovedSignal("Convoyeur"):Connect(forget)
	for _, model in CollectionService:GetTagged("Convoyeur") do
		track(model)
	end

	local parts: { BasePart } = {}
	local frames: { CFrame } = {}
	RunService.Heartbeat:Connect(function(dt)
		table.clear(parts)
		table.clear(frames)
		local eye = camera.CFrame.Position
		for model, belt in belts do
			local near = (along(belt, belt.length / 2).Position - eye).Magnitude < look.drawDistance
			local wanted = near and model:GetAttribute("Active") == true
			if not wanted and not belt.shown then
				continue
			end
			belt.shown = wanted
			belt.offset = (belt.offset + dt * look.speed) % look.gap
			for i, tray in belt.trays do
				local cf = if wanted then along(belt, (i - 1) * look.gap + belt.offset) else AWAY
				table.insert(parts, tray)
				table.insert(frames, cf * CFrame.new(0, 0.32, 0))
				table.insert(parts, belt.heaps[i])
				table.insert(frames, cf * CFrame.new(0, 0.55, 0))
			end
		end
		if #parts > 0 then
			workspace:BulkMoveTo(parts, frames, Enum.BulkMoveMode.FireCFrameChanged)
		end
	end)
end

return Convoyeurs
