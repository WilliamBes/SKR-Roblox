-- Petits mouvements du décor, calculés sur chaque appareil : ailes du moulin, rouages, balancier de la pompe poules
-- qui picorent et vaches qui broutent.
local CollectionService = game:GetService("CollectionService")
local RunService = game:GetService("RunService")

local Regard = require(script.Parent.Regard)

local Animations = {}

-- Au-delà, on ne les anime pas : un petit objet s'arrête à SEEN fois sa taille, le plus grand à MAX_DISTANCE
local SEEN, MAX_DISTANCE = 30, 220
local SURVEY = 0.25 -- secondes entre deux choix de ceux qui bougent

-- base : sa place d'origine, connue quand sa pièce principale est là ; reach : d'où on le voit bouger ; size : sa taille, avec
-- son ombre ; parts, offsets : ses pièces et leur place par rapport à base ; bird : rang de la poule ou de la vache, nil pour ce
-- qui tourne ; cow : c'est la tête d'une vache
type Mobile = { model: Model, bird: number?, cow: boolean, base: CFrame?, reach: number, size: number, speed: number, swing: number?, parts: { BasePart }, offsets: { CFrame } }

function Animations.start(_ctx: any)
	local mobiles: { [Instance]: Mobile } = {}
	local awake: { Mobile } = {} -- ceux qui bougent en ce moment
	local birds = 0

	-- Un modèle arrive parfois en plusieurs fois du serveur : chaque pièce garde sa propre place d'origine
	local function piece(mobile: Mobile, part: Instance)
		if mobile.base and part:IsA("BasePart") then
			table.insert(mobile.parts, part)
			table.insert(mobile.offsets, mobile.base:ToObjectSpace(part.CFrame))
		end
	end
	local function track(model: Instance, bird: boolean, cow: boolean)
		if mobiles[model] or not model:IsA("Model") then
			return
		end
		birds += if bird then 1 else 0
		local mobile: Mobile = { model = model, bird = if bird then birds else nil, cow = cow, base = nil, reach = 0, size = 0, speed = 0, swing = nil, parts = {}, offsets = {} }
		mobiles[model] = mobile
		model.DescendantAdded:Connect(function(part)
			piece(mobile, part)
		end)
		model.DescendantRemoving:Connect(function(part)
			local i = table.find(mobile.parts, part :: BasePart)
			if i then
				table.remove(mobile.parts, i)
				table.remove(mobile.offsets, i)
			end
		end)
	end
	local function forget(model: Instance)
		local i = table.find(awake, mobiles[model])
		if i then
			table.remove(awake, i)
		end
		mobiles[model] = nil
	end
	for _, tag in { "Helice", "Poule", "Vache" } do
		local function add(model: Instance)
			track(model, tag ~= "Helice", tag == "Vache")
		end
		CollectionService:GetInstanceAddedSignal(tag):Connect(add)
		CollectionService:GetInstanceRemovedSignal(tag):Connect(forget)
		for _, model in CollectionService:GetTagged(tag) do
			add(model)
		end
	end

	-- Relève sa place et ses pièces ; faux tant que la principale n'est pas arrivée
	local function ready(mobile: Mobile): boolean
		if not mobile.base then
			local model = mobile.model
			local primary = model.PrimaryPart
			if not primary then
				return false
			end
			mobile.base = model:GetPivot()
			mobile.reach = math.min(MAX_DISTANCE, primary.Size.Magnitude * SEEN)
			mobile.size = primary.Size.Magnitude * 2
			mobile.speed = (model:GetAttribute("Speed") :: number?) or 0.5
			-- Balance : l'objet oscille d'autant de radians autour de son axe X, au lieu de tourner
			mobile.swing = model:GetAttribute("Balance") :: number?
			for _, part in model:GetDescendants() do
				piece(mobile, part)
			end
		end
		return true
	end

	local parts: { BasePart } = {}
	local places: { CFrame } = {}
	local elapsed, since = 0, SURVEY
	RunService.RenderStepped:Connect(function(dt)
		elapsed += dt
		since += dt
		local eye = Regard.suivre()
		if since >= SURVEY then
			since = 0
			table.clear(awake)
			for _, mobile in mobiles do
				if ready(mobile) and ((mobile.base :: CFrame).Position - eye).Magnitude < mobile.reach then
					table.insert(awake, mobile)
				end
			end
		end
		table.clear(parts)
		table.clear(places)
		for _, mobile in awake do
			local to = mobile.base :: CFrame
			if not Regard.voit(to.Position, mobile.size) then
				continue
			end
			local rank = mobile.bird
			if rank and mobile.cow then
				-- Elle regarde autour d'elle, puis baisse la tête et mâche
				local phase = (elapsed * 0.085 + rank * 0.37) % 1
				local low = math.clamp(math.min(phase - 0.5, 0.94 - phase) * 12, 0, 1)
				low = low * low * (3 - 2 * low)
				local chew = math.sin(elapsed * 5 + rank) * 0.045 * low
				to *= CFrame.Angles(-low * 0.62 + chew, math.sin(elapsed * 0.45 + rank * 2) * 0.26 * (1 - low), 0)
			elseif rank then
				-- Un coup de bec de temps en temps
				local phase = (elapsed * 0.7 + rank * 0.37) % 2
				local dip = if phase < 0.35 then math.sin(phase / 0.35 * math.pi) * 0.5 else 0
				to *= CFrame.new(math.sin(elapsed * 0.5 + rank) * 0.4, 0, 0) * CFrame.Angles(-dip, 0, 0)
			elseif mobile.swing then
				to *= CFrame.Angles(mobile.swing * math.sin(elapsed * mobile.speed), 0, 0)
			else
				to *= CFrame.Angles(0, 0, elapsed * mobile.speed)
			end
			for i, part in mobile.parts do
				table.insert(parts, part)
				table.insert(places, to * mobile.offsets[i])
			end
		end
		if #parts > 0 then
			workspace:BulkMoveTo(parts, places, Enum.BulkMoveMode.FireCFrameChanged)
		end
	end)
end

return Animations
