-- Les sillons et les plants, dessinés sur chaque appareil d'après les attributs des cases :
-- la pousse se voit sans que le serveur envoie quoi que ce soit.
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Champ = require(ReplicatedStorage.Shared.Champ)
local Config = require(ReplicatedStorage.Shared.Config)
local Palette = require(ReplicatedStorage.Shared.Palette)
local Plants = require(script.Parent.Plants)
local UI = require(script.Parent.Composants)

local Cultures = {}

local INTERVAL = 0.2 -- secondes entre deux mises à jour du dessin
local BUILDS_PER_PASS = 40 -- étale la construction quand on arrive sur un grand champ

type Tile = { look: string, model: Model? }

-- Aspect voulu d'une case : "terre", ou le stade du plant (0 : sillons), la rareté de la graine et si c'est arrosé
local function lookOf(tile: Instance, now: number): string
	local state = tile:GetAttribute("S")
	local wet = if tile:GetAttribute("W") then "w" else "s"
	if state == Champ.TILLED then
		return "0:1:" .. wet
	elseif state ~= Champ.PLANTED then
		return "terre"
	end
	local left = ((tile:GetAttribute("T") :: number?) or 0) - now
	local stages = Config.Field.stages
	local stage = if left <= 0 then 4 elseif left <= stages[2] then 3 elseif left <= stages[1] then 2 else 1
	return stage .. ":" .. tostring(tile:GetAttribute("R")) .. ":" .. wet
end

local function build(parent: Instance, tile: BasePart, look: string): Model
	local top = tile.CFrame * CFrame.new(0, tile.Size.Y / 2, 0)
	local near = string.sub(look, -1) == "+"
	local parts = string.split(if near then string.sub(look, 1, -2) else look, ":")
	local seed = (tile:GetAttribute("Index") :: number?) or 0
	return Plants.build(parent, top, tonumber(parts[1]), tonumber(parts[2]) or 1, near, parts[3] == "w", seed)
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
	local color = if rarity > 1 then UI.rgb(Config.Rarities[rarity].color) else Palette.couleurs.creme
	UI.text({ Size = UDim2.fromScale(0.6, 1), Text = "+1", TextColor3 = color, Parent = gui })
	UI.emoji(gui, Config.Items.wheat.icon, UDim2.fromScale(0.78, 0.5), 32)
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
			local distance = (tile.Position - eye).Magnitude
			local look = if distance < Config.Field.drawDistance then lookOf(tile, now) else ""
			-- De près, le dessin détaillé ; la terre brute n'est habillée que là
			if look ~= "" and distance < Config.Field.detailDistance then
				look ..= "+"
			elseif look == "terre" then
				look = ""
			end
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
