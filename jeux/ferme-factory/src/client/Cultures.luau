-- Les sillons et les plants, dessinés sur chaque appareil d'après les attributs des cases :
-- la pousse se voit sans que le serveur envoie quoi que ce soit.
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Champ = require(ReplicatedStorage.Shared.Champ)
local Config = require(ReplicatedStorage.Shared.Config)
local UI = require(script.Parent.Composants)

local Cultures = {}

local INTERVAL = 0.2 -- secondes entre deux mises à jour du dessin
local BUILDS_PER_PASS = 80 -- étale la construction quand on arrive sur un grand champ

local FURROW = Color3.fromRGB(96, 62, 40)
local SPROUT = Color3.fromRGB(120, 200, 70)
local LEAF = Color3.fromRGB(90, 170, 60)
local UNRIPE = Color3.fromRGB(185, 205, 85)
local GOLD_STALK = Color3.fromRGB(222, 178, 62)
local GOLD_HEAD = Color3.fromRGB(255, 208, 75)

-- Places des tiges dans une case, en studs depuis son centre
local SPOTS = { { -1.1, -1.1 }, { 1.1, -0.7 }, { -0.7, 1.1 }, { 1.2, 1.2 } }

type Tile = { look: string, model: Model? }

local function piece(parent: Instance, size: Vector3, cf: CFrame, color: Color3, material: Enum.Material?)
	local part = Instance.new("Part")
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false -- les touchers traversent le plant jusqu'à la case
	part.CanTouch = false
	part.CastShadow = false
	part.Size = size
	part.CFrame = cf
	part.Color = color
	part.Material = material or Enum.Material.SmoothPlastic
	part.Parent = parent
end

-- Aspect voulu d'une case : "" (terre), "sillons", ou le stade du plant et la rareté de la graine
local function lookOf(tile: Instance, now: number): string
	local state = tile:GetAttribute("S")
	if state == Champ.TILLED then
		return "sillons"
	elseif state ~= Champ.PLANTED then
		return ""
	end
	local left = ((tile:GetAttribute("T") :: number?) or 0) - now
	local stages = Config.Field.stages
	local stage = if left <= 0 then 4 elseif left <= stages[2] then 3 elseif left <= stages[1] then 2 else 1
	return stage .. ":" .. tostring(tile:GetAttribute("R"))
end

local function build(parent: Instance, tile: BasePart, look: string): Model
	local model = Instance.new("Model")
	local top = tile.CFrame * CFrame.new(0, tile.Size.Y / 2, 0)
	local stage = tonumber(string.sub(look, 1, 1))
	if stage ~= 4 then
		for i = -1, 1 do
			piece(model, Vector3.new(tile.Size.X - 0.5, 0.18, 0.7), top * CFrame.new(0, 0.08, i * 1.4), FURROW, Enum.Material.Ground)
		end
	end
	if stage then
		local height = ({ 0.55, 1.3, 1.9, 2.1 })[stage]
		local stalk = ({ SPROUT, LEAF, UNRIPE, GOLD_STALK })[stage]
		for i, spot in SPOTS do
			local lean = CFrame.Angles(0.08 * (i % 3 - 1), 0, 0.08 * (i % 2 * 2 - 1))
			local base = top * CFrame.new(spot[1], 0, spot[2]) * lean
			piece(model, Vector3.new(0.22, height, 0.22), base * CFrame.new(0, height / 2, 0), stalk, Enum.Material.Grass)
			if stage >= 3 then
				local head = if stage == 4 then GOLD_HEAD else UNRIPE
				piece(model, Vector3.new(0.5, 0.85, 0.5), base * CFrame.new(0, height + 0.3, 0), head, Enum.Material.Sand)
			end
		end
		-- Graine rare ou légendaire : un liseré lumineux de sa couleur au pied du plant
		local rarity = tonumber(string.sub(look, 3)) or 1
		if rarity > 1 then
			local color = UI.rgb(Config.Rarities[rarity].color)
			for _, z in { -2.1, 2.1 } do
				piece(model, Vector3.new(tile.Size.X - 0.2, 0.14, 0.22), top * CFrame.new(0, 0.1, z), color, Enum.Material.Neon)
				piece(model, Vector3.new(0.22, 0.14, tile.Size.X - 0.2), top * CFrame.new(z, 0.1, 0), color, Enum.Material.Neon)
			end
		end
	end
	model.Parent = parent
	return model
end

-- « +1 🌾 » qui s'envole d'une case récoltée
local function popHarvest(parent: Instance, position: Vector3, rarity: number)
	local anchor = Instance.new("Part")
	anchor.Anchored = true
	anchor.CanCollide = false
	anchor.CanQuery = false
	anchor.CanTouch = false
	anchor.Transparency = 1
	anchor.Size = Vector3.one
	anchor.Position = position + Vector3.new(0, 2.5, 0)
	anchor.Parent = parent
	local gui = UI.make("BillboardGui", { Size = UDim2.fromOffset(90, 34), AlwaysOnTop = true, Parent = anchor })
	local color = if rarity > 1 then UI.rgb(Config.Rarities[rarity].color) else Color3.new(1, 1, 1)
	UI.text({ Size = UDim2.fromScale(1, 1), Text = "+1 " .. Config.Items.wheat.icon, TextColor3 = color, Parent = gui })
	TweenService:Create(anchor, TweenInfo.new(0.8), { Position = anchor.Position + Vector3.new(0, 3, 0) }):Play()
	task.delay(0.8, anchor.Destroy, anchor)
end

function Cultures.start(ctx: any)
	local folder = Instance.new("Folder")
	folder.Name = "Cultures"
	folder.Parent = workspace
	local camera = workspace.CurrentCamera
	local tiles: { [BasePart]: Tile } = {}

	local function track(instance: Instance)
		if instance:IsA("BasePart") then
			tiles[instance] = { look = "", model = nil }
		end
	end
	local function forget(instance: Instance)
		local entry = tiles[instance :: BasePart]
		if entry then
			if entry.model then
				entry.model:Destroy()
			end
			tiles[instance :: BasePart] = nil
		end
	end
	CollectionService:GetInstanceAddedSignal("Case"):Connect(track)
	CollectionService:GetInstanceRemovedSignal("Case"):Connect(forget)
	for _, instance in CollectionService:GetTagged("Case") do
		track(instance)
	end

	local wait = 0
	RunService.Heartbeat:Connect(function(dt)
		wait += dt
		if wait < INTERVAL then
			return
		end
		wait = 0
		local now = workspace:GetServerTimeNow()
		local eye = camera.CFrame.Position
		local built = 0
		for tile, entry in tiles do
			local look = if (tile.Position - eye).Magnitude < Config.Field.drawDistance then lookOf(tile, now) else ""
			if look ~= entry.look and (look == "" or built < BUILDS_PER_PASS) then
				if entry.model then
					entry.model:Destroy()
					entry.model = nil
				end
				if look ~= "" then
					entry.model = build(folder, tile, look)
					built += 1
				end
				entry.look = look
			end
		end
	end)

	ctx.onEvent("harvest", function(position: Vector3, rarity: number)
		popHarvest(folder, position, rarity)
	end)
end

return Cultures
