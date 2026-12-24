-- Ce qui s'allume le soir, l'un après l'autre : lampes (étiquette « Lampe » ; avec l'attribut « Toujours », elles restent
-- allumées le jour), fenêtres (« Fenetre ») et phares des véhicules montés. Seules les lampes les plus proches éclairent
-- vraiment autour d'elles : les autres brillent, sans plus, pour que les téléphones suivent. Ce qui brille au sol le jour
-- (« Eclat ») s'adoucit la nuit.
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Config = require(ReplicatedStorage.Shared.Config)
local UI = require(script.Parent.Composants)

local Lumieres = {}

local LOOK = Config.NightLights
local HALO = LOOK.halo
local SEARCH = 0.4 -- secondes entre deux recherches des lampes les plus proches

-- turn : la nuit à partir de laquelle elle s'allume. day : son aspect d'origine, celui d'une fenêtre le jour et d'une lampe
-- allumée
type Lampe = { part: BasePart, window: boolean, turn: number, on: boolean, day: { [string]: any } }
type Halo = { light: PointLight, spot: Attachment, lamp: Lampe?, power: number }

local lampes: { [Instance]: Lampe } = {}
local phares: { [SpotLight]: boolean } = {}
local eclats: { [BasePart]: boolean } = {}
local night = 0

local function put(part: Instance, props: { [string]: any })
	for key, value in props do
		(part :: any)[key] = value
	end
end

-- Chaque lampe a son heure, toujours la même : tirée de sa place
local function hash(at: Vector3): number
	return (math.sin(at.X * 12.9898 + at.Z * 78.233 + at.Y * 3.7) * 43758.5453) % 1
end

local LIT = { Material = Enum.Material.Neon, Color = UI.rgb(LOOK.window), Transparency = 0, Reflectance = 0 }
local OFF = { Material = Enum.Material.SmoothPlastic, Color = UI.rgb(LOOK.off) }

local function set(lamp: Lampe, on: boolean)
	lamp.on = on
	if lamp.window then
		put(lamp.part, if on then LIT else lamp.day)
	elseif not lamp.part:GetAttribute("Toujours") then
		put(lamp.part, if on then lamp.day else OFF)
	end
end

local function track(part: Instance, window: boolean)
	if not part:IsA("BasePart") or lampes[part] then
		return
	end
	local day: { [string]: any } = {}
	for key in LIT do
		day[key] = (part :: any)[key]
	end
	local lamp = { part = part, window = window, turn = 0.08 + 0.8 * hash(part.Position), on = false, day = day }
	lampes[part] = lamp
	set(lamp, night > lamp.turn)
	part.Destroying:Once(function()
		lampes[part] = nil
	end)
end

local function soften(part: Instance)
	if part:IsA("BasePart") and not eclats[part] then
		eclats[part] = true
		part.LocalTransparencyModifier = night * LOOK.dim
		part.Destroying:Once(function()
			eclats[part] = nil
		end)
	end
end

-- Le phare d'un véhicule monté. main : la pièce qui le porte, dont le pivot est au sol, sous lui
function Lumieres.phare(main: BasePart, kind: string)
	local look = LOOK.headlight
	local at = look.places[kind]
	if main:FindFirstChild("Phare") or not at then
		return
	end
	local spot = Instance.new("Attachment")
	spot.Name = "Phare"
	spot.CFrame = main.PivotOffset * CFrame.new(0, at[1], -at[2]) * CFrame.Angles(math.rad(-look.tilt), 0, 0)
	local light = Instance.new("SpotLight")
	light.Face = Enum.NormalId.Front
	light.Range, light.Angle, light.Brightness = look.range, look.angle, look.brightness
	light.Color = UI.rgb(look.color)
	light.Shadows = false
	light.Enabled = night > 0.5
	light.Parent = spot
	spot.Parent = main
	phares[light] = true
	light.Destroying:Once(function()
		phares[light] = nil
	end)
end

-- Une pièce réunit parfois les lampes de tout un bâtiment : sa lumière part alors du bas, et va un peu plus loin
local function hang(halo: Halo, part: BasePart)
	local size = part.Size
	halo.spot.WorldPosition = part.Position - Vector3.yAxis * math.max(0, size.Y / 2 - HALO.low)
	halo.light.Range = math.min(HALO.range + size.Magnitude / 2, HALO.far)
end

-- Les vraies lumières passent d'une lampe à l'autre quand le joueur avance : la plus loin s'éteint, la plus proche s'allume
local function halos(count: number)
	local anchor = Instance.new("Part")
	anchor.Name = "Halos"
	anchor.Anchored = true
	anchor.CanCollide, anchor.CanQuery, anchor.CanTouch, anchor.CastShadow = false, false, false, false
	anchor.Transparency = 1
	anchor.Size = Vector3.one
	anchor.CFrame = CFrame.identity
	local list: { Halo } = {}
	for i = 1, count do
		local spot = Instance.new("Attachment")
		local light = Instance.new("PointLight")
		light.Brightness, light.Color, light.Shadows = 0, UI.rgb(HALO.color), false
		light.Enabled = false
		light.Parent = spot
		spot.Parent = anchor
		list[i] = { light = light, spot = spot, lamp = nil, power = 0 }
	end
	anchor.Parent = workspace

	-- Les lampes à éclairer, et la force de chacune, de 0 à 1
	local waited, wanted = SEARCH, {} :: { [Lampe]: number }
	RunService.Heartbeat:Connect(function(dt)
		if night == 0 and next(wanted) == nil and list[1].power == 0 then
			return
		end
		waited += dt
		if waited >= SEARCH then
			waited = 0
			local focus = workspace.CurrentCamera.Focus.Position
			local near: { { lamp: Lampe, far: number } } = {}
			for _, lamp in lampes do
				if lamp.on and not lamp.window then
					local far = (lamp.part.Position - focus).Magnitude
					if far < HALO.view then
						table.insert(near, { lamp = lamp, far = far })
					end
				end
			end
			table.sort(near, function(a, b)
				return a.far < b.far
			end)
			-- Plus elle est près de la première lampe sans lumière, plus elle est faible : rien ne s'allume d'un coup
			local edge = if near[count + 1] then near[count + 1].far else HALO.view
			wanted = {}
			for i = 1, math.min(count, #near) do
				wanted[near[i].lamp] = math.clamp((edge - near[i].far) / HALO.soft, 0, 1)
			end
		end
		-- Chaque halo garde sa lampe tant qu'elle est voulue ; libre, il prend la première sans halo
		local held: { [Lampe]: boolean } = {}
		for _, halo in list do
			if halo.lamp and wanted[halo.lamp] then
				held[halo.lamp] = true
			end
		end
		for _, halo in list do
			local aim = if halo.lamp then wanted[halo.lamp] else nil
			halo.power += math.clamp((aim or 0) - halo.power, -dt / HALO.fade, dt / HALO.fade)
			if halo.power == 0 and not aim then
				halo.lamp = nil
				for lamp in wanted do
					if not held[lamp] then
						held[lamp] = true
						halo.lamp = lamp
						hang(halo, lamp.part)
						break
					end
				end
			end
			halo.light.Brightness = HALO.brightness * halo.power
			halo.light.Enabled = halo.power > 0
		end
	end)
end

function Lumieres.start(ctx: any)
	for tag, window in { Lampe = false, Fenetre = true } do
		CollectionService:GetInstanceAddedSignal(tag):Connect(function(part)
			track(part, window)
		end)
		for _, part in CollectionService:GetTagged(tag) do
			track(part, window)
		end
	end
	CollectionService:GetInstanceAddedSignal("Eclat"):Connect(soften)
	for _, part in CollectionService:GetTagged("Eclat") do
		soften(part)
	end
	local phone = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
	halos(if phone then HALO.phone else HALO.count)
	ctx.onNight(function(level)
		night = level
		for _, lamp in lampes do
			if (level > lamp.turn) ~= lamp.on then
				set(lamp, not lamp.on)
			end
		end
		for light in phares do
			light.Enabled = level > 0.5
		end
		for part in eclats do
			part.LocalTransparencyModifier = level * LOOK.dim
		end
	end)
end

return Lumieres
