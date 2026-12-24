-- L'eau vive, que chaque appareil anime pour lui et seulement de près. Fontaine : des filets clairs descendent les rubans, et
-- des ronds s'élargissent où ils tombent (Config.Fountain). Paysage : des filets dévalent les cascades les plus proches, et
-- des rides suivent le courant de la rivière (Config.Waters).
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Config = require(ReplicatedStorage.Shared.Config)
local Palette = require(ReplicatedStorage.Shared.Palette)
local Relief = require(ReplicatedStorage.Shared.Relief)
local Regard = require(script.Parent.Regard)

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
		local eye = Regard.suivre()
		if (pivot.Position - eye).Magnitude > LOOK.view or not Regard.voit(pivot.Position, BASIN.radius + BOWLS[#BOWLS].height) then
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

----------------------------------------------------------------------------------------------------
-- Cascades et rivière

local WATERS = Config.Waters
local BLANC = Palette.couleurs.neige

-- Une cascade : ses bonds de haut en bas (sans les replats, où l'eau s'étale), la longueur tombée avant chacun, et ses filets
type Bond = { from: Vector3, to: Vector3, long: number, avant: number }
type Coulure = { part: BasePart, taille: Vector3 }
-- middle, reach : la boule qui la contient
type Cascade = { spot: BasePart, side: Vector3, large: number, bonds: { Bond }, total: number, middle: Vector3, reach: number, filets: { Coulure }?, folder: Folder? }

local function lire(spot: BasePart): Cascade
	local numbers = string.split(spot:GetAttribute("Trace") :: any, " ")
	local bonds: { Bond } = {}
	local total = 0
	local last: Vector3? = nil
	for i = 1, #numbers, 3 do
		local point = V(tonumber(numbers[i]), tonumber(numbers[i + 1]), tonumber(numbers[i + 2]))
		if last then
			local long = (point - last).Magnitude
			if last.Y - point.Y > long * 0.6 then
				table.insert(bonds, { from = last, to = point, long = long, avant = total })
				total += long
			end
		end
		last = point
	end
	local large = spot:GetAttribute("Large") :: any
	local top = if bonds[1] then bonds[1].from else spot.Position
	local foot = last or top
	return { spot = spot, side = spot.CFrame.RightVector, large = large, bonds = bonds, total = total, middle = (top + foot) / 2, reach = (top - foot).Magnitude / 2 + large }
end

local function placer(chute: Cascade, elapsed: number, parts: { BasePart }, places: { CFrame })
	local filets, total = chute.filets :: { Coulure }, chute.total
	for i, filet in filets do
		-- Chaque filet a sa place et son retard ; il repart d'en haut dès qu'il touche l'eau
		local seed = i * 0.618 % 1
		local at = (elapsed * WATERS.falls.speed * (0.85 + seed * 0.3) + i / #filets * total) % total
		local k = #chute.bonds
		while k > 1 and chute.bonds[k].avant > at do
			k -= 1
		end
		-- Il reste tout entier dans son bond et dans la largeur du ruban
		local bond = chute.bonds[k]
		local half = math.min(filet.taille.Z, bond.long) / 2
		local spot = bond.from:Lerp(bond.to, math.clamp(at - bond.avant, half, bond.long - half) / bond.long)
		local wide = chute.large * (0.6 + 0.25 * at / total) - filet.taille.Y
		spot += chute.side * (i * 0.381966 % 1 - 0.5) * wide
		table.insert(parts, filet.part)
		table.insert(places, CFrame.lookAt(spot, spot + (bond.to - bond.from), chute.side))
	end
end

local function paysage()
	local phone = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
	local root = Instance.new("Folder")
	root.Name = "EauxDuPaysage"
	root.Parent = workspace
	local chutes: { [Instance]: Cascade } = {}
	local function add(spot: Instance)
		local chute = lire(spot :: BasePart)
		if chute.total > 0 then
			chutes[spot] = chute
		end
	end
	CollectionService:GetInstanceAddedSignal("Cascade"):Connect(add)
	for _, spot in CollectionService:GetTagged("Cascade") do
		add(spot)
	end

	-- Rides de la rivière : une tous les PAS degrés, à une place toujours pareille ; chaque pièce sert à la plus proche
	local count = if phone then WATERS.river.phone else WATERS.river.ripples
	local rides: { BasePart } = {}
	local streams = Instance.new("Folder")
	streams.Name = "Rides"
	for i = 1, count do
		local seed = i * 0.618 % 1
		local part = drop(V(0.35 + seed * 0.4, 0.06, 3.5 + (i * 0.381966 % 1) * 5), streams)
		part.Transparency = 0.45
		rides[i] = part
	end

	local near: { Cascade } = {}
	local close = false -- près de la rivière
	local since = math.huge
	local elapsed, wait = 0, 0
	RunService.RenderStepped:Connect(function(dt)
		elapsed += dt
		wait += dt
		since += dt
		if wait < (if phone then 1 / 30 else 1 / 60) then
			return
		end
		wait = 0
		local eye = Regard.suivre()
		if since > 0.5 then
			-- Deux fois par seconde : quelles cascades animer
			since = 0
			local list = {}
			for _, chute in chutes do
				local away = (chute.spot.Position - eye).Magnitude
				if away < WATERS.falls.view then
					table.insert(list, { chute = chute, away = away })
				end
			end
			table.sort(list, function(a, b)
				return a.away < b.away
			end)
			local kept: { Cascade } = {}
			for i = 1, math.min(#list, WATERS.falls.most) do
				local chute: Cascade = list[i].chute
				kept[i] = chute
				if not chute.filets then
					local folder, filets: { Coulure } = Instance.new("Folder"), {}
					folder.Name = "Filets"
					for n = 1, (if phone then WATERS.falls.phone else WATERS.falls.streaks) do
						local seed = n * 0.618 % 1
						local part = drop(V(0.12, 0.5 + seed * 0.03 * chute.large + seed * 0.4, 6 + (n * 0.381966 % 1) * 7), folder)
						part.Color = BLANC
						part.Material = Enum.Material.Neon -- blancs aussi sur une falaise à l'ombre
						part.Transparency = 0.35
						filets[n] = { part = part, taille = part.Size }
					end
					chute.folder, chute.filets = folder, filets
				end
			end
			for _, chute in near do
				if not table.find(kept, chute) and chute.folder then
					chute.folder.Parent = nil
				end
			end
			for _, chute in kept do
				if chute.folder and chute.folder.Parent ~= root then
					chute.folder.Parent = root
				end
			end
			near = kept
			close = math.abs(Relief.terre(Config, eye.X, eye.Z)) < WATERS.river.view
			streams.Parent = if close then root else nil
		end
		local parts, places = {}, {}
		for _, chute in near do
			if Regard.voit(chute.middle, chute.reach) then
				placer(chute, elapsed, parts, places)
			end
		end
		if close then
			local pas = 2 * math.deg(WATERS.river.view / 560) / count
			local flow = math.deg(elapsed * WATERS.river.speed / 560)
			local first = math.floor((math.deg(math.atan2(eye.Z, eye.X)) - flow) / pas) - count // 2
			for i = 1, count do
				local slot = first + i
				local seed = slot * 0.618 % 1
				local angle = slot * pas + flow
				local from, to = Relief.rive(Config, angle) + 6, Relief.base(Config, angle) - 13
				local r = from + math.max(to - from, 1) * seed
				local a = math.rad(angle)
				table.insert(parts, rides[slot % count + 1])
				table.insert(places, CFrame.new(math.cos(a) * r, Config.Relief.eau + 0.08, math.sin(a) * r) * CFrame.Angles(0, -a, 0))
			end
		end
		if #parts > 0 then
			workspace:BulkMoveTo(parts, places, Enum.BulkMoveMode.FireCFrameChanged)
		end
	end)
end

function Eaux.start(_ctx: any)
	paysage()
	CollectionService:GetInstanceAddedSignal("Fontaine"):Connect(function(model)
		animate(model :: Model)
	end)
	for _, model in CollectionService:GetTagged("Fontaine") do
		animate(model :: Model)
	end
end

return Eaux
