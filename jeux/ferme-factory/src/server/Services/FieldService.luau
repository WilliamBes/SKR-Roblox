-- Le champ travaillé à la main : cases de chaque ferme, seau au réservoir, caisses à la sortie.
-- Les plants sont dessinés par chaque appareil d'après les attributs des cases (voir client/Cultures).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Caisses = require(ReplicatedStorage.Shared.Caisses)
local Champ = require(ReplicatedStorage.Shared.Champ)
local Config = require(ReplicatedStorage.Shared.Config)
local Marche = require(ReplicatedStorage.Shared.Marche)
local Palette = require(ReplicatedStorage.Shared.Palette)
local Progression = require(ReplicatedStorage.Shared.Progression)
local Travail = require(ReplicatedStorage.Shared.Travail)
local Modeles = script.Parent.Parent.Modeles
local Bloc = require(Modeles.Bloc)
local Caisse = require(Modeles.Caisse)
local Decor = require(Modeles.Decor)
local Marquage = require(Modeles.Marquage)
local CarryService = require(script.Parent.CarryService)
local PlotService = require(script.Parent.PlotService)
local Session = require(script.Parent.Session)

local FieldService = {}

local C = Palette.couleurs

-- La matière Ground assombrit : couleur éclaircie d'autant, comme le fait Bloc. Les cases sont
-- repeintes après leur création, d'où ce calcul ici.
local function soilColor(color: Color3): Color3
	return Color3.new(math.min(1, color.R * 1.7), math.min(1, color.G * 1.7), math.min(1, color.B * 1.7))
end

local DIRT = soilColor(C.terre:Lerp(C.chemin, 0.4))
local TILLED = soilColor(C.terre)
local WET = soilColor(Palette.sombre(C.terre, 0.35))

type Field = {
	folder: Folder,
	tiles: { [number]: { Part } },
	fill: Part,
	output: Part,
	take: ProximityPrompt,
	crates: { [number]: { key: string, model: Model } },
}

local fields: { [number]: Field } = {}
local random = Random.new()

local function chance(): number
	return random:NextNumber()
end

local function paint(part: Part, cell: any)
	part:SetAttribute("S", cell.s)
	part:SetAttribute("R", cell.r or 0)
	part:SetAttribute("T", cell.t or 0)
	part:SetAttribute("W", cell.w == true)
	part.Color = if cell.s == Champ.DIRT then DIRT elseif cell.w then WET else TILLED
end

local function buildParcel(farm: PlotService.Farm, field: Field, p: number): { Part }
	local model = Bloc.model(field.folder, "Parcelle" .. p)
	local size = Config.Field.size
	local side = Config.Farm.tile
	local spot = Config.Farm.parcels[p]
	local tiles = {}
	local width = size * side + 2
	local soil = Bloc.part(model, Vector3.new(width, 0.12, width), PlotService.at(farm, spot, 0.07), Palette.sombre(C.terre, 0.1), Enum.Material.Ground)
	soil.Name = "Terre"
	soil.CastShadow = false
	Decor.fieldBorder(model, PlotService.at(farm, spot), width)
	for index = 1, size * size do
		local x = (index - 1) % size
		local z = (index - 1) // size
		local at = { spot[1] + (x - (size - 1) / 2) * side, spot[2] + (z - (size - 1) / 2) * side }
		local tile = Bloc.part(model, Vector3.new(side - 0.35, 0.3, side - 0.35), PlotService.at(farm, at, 0.15), DIRT, Enum.Material.Ground)
		tile.Name = "Case" .. index
		tile.CastShadow = false
		tile:SetAttribute("Parcel", p)
		tile:SetAttribute("Index", index)
		tile:AddTag("Case")
		tiles[index] = tile
	end
	return tiles
end

-- La pile de caisses à la sortie du champ, le compteur et le texte de l'invite
local function showOutput(farm: PlotService.Farm, data: any)
	local field = fields[farm.index]
	local list = {}
	if data then
		list = Caisses.list(Travail.stock(data, "field"), Config.ItemOrder, Progression.crateSize(Config, data, "field"), Config.ShownCrates)
	end
	for i = 1, Config.ShownCrates do
		local crate = list[i]
		local shown = field.crates[i]
		if shown and (not crate or Caisse.key(crate) ~= shown.key) then
			shown.model:Destroy()
			field.crates[i] = nil
			shown = nil
		end
		if crate and shown then
			Caisse.update(shown.model, crate)
		elseif crate then
			local column, row = (i - 1) % 3, (i - 1) // 3
			local cf = field.output.CFrame * CFrame.new((column - 1) * 2.7, Caisse.SIZE.Y / 2 + 0.1, row * 2.3 - 1.1)
			field.crates[i] = { key = Caisse.key(crate), model = Caisse.build(field.folder, crate, cf) }
		end
	end
	if data then
		local count = math.floor(Caisses.count(Travail.stock(data, "field")))
		field.output:SetAttribute("SignValue", count .. " / " .. Progression.value(Config, data, "field", "output"))
		local full = #data.carried >= Progression.carrySlots(Config, data)
		field.take:SetAttribute("TextKey", if full then "prompt_putback" else "prompt_take")
	else
		field.output:SetAttribute("SignValue", nil)
	end
end

-- Avec le forage, le panneau du réservoir montre l'eau gratuite disponible
local function showTank(farm: PlotService.Farm, data: any)
	local fill = fields[farm.index].fill
	if data and Progression.value(Config, data, "tank", "drill") > 0 then
		fill:SetAttribute("SignValue", math.floor(data.tankWater) .. " / " .. Progression.value(Config, data, "tank", "capacity"))
	else
		fill:SetAttribute("SignValue", nil)
	end
end

local function draw(farm: PlotService.Farm, data: any)
	local field = fields[farm.index]
	local count = 0
	if data then
		Travail.ensurePlots(Config, data)
		count = math.min(Progression.value(Config, data, "field", "plots"), #Config.Farm.parcels)
	end
	for p = 1, #Config.Farm.parcels do
		local tiles = field.tiles[p]
		if p <= count then
			if not tiles then
				tiles = buildParcel(farm, field, p)
				field.tiles[p] = tiles
			end
			for index, tile in tiles do
				paint(tile, data.plots[p][index])
			end
		elseif tiles then
			(tiles[1].Parent :: Instance):Destroy()
			field.tiles[p] = nil
		end
	end
	showOutput(farm, data)
	showTank(farm, data)
end

-- La sauvegarde du joueur s'il est chez lui, devant l'invite
local function atOwnPrompt(player: Player, farm: PlotService.Farm, prompt: ProximityPrompt): any
	local part = prompt.Parent
	if farm.owner ~= player or not part or not part:IsA("BasePart") or not Session.near(player, part.Position, Config.PromptReach) then
		return nil
	end
	return Session.data(player)
end

-- Zone marquée au sol, avec son panneau et son invite, réservée au propriétaire de la ferme
local function zone(parent: Instance, farm: PlotService.Farm, spot: { number }, sign: string, icon: string, prompt: string): (Part, ProximityPrompt)
	local pad = Marquage.build(parent, PlotService.at(farm, spot), Config.Farm.zone[1], Config.Farm.zone[2])
	Bloc.sign(pad, sign, 5.5, icon)
	local press = Bloc.prompt(pad, prompt, "Action")
	press.MaxActivationDistance = 10
	press:SetAttribute("FarmOnly", true)
	return pad, press
end

local function build(farm: PlotService.Farm)
	local folder = Bloc.folder(farm.folder, "Parcelles")
	local zones = Bloc.folder(farm.folder, "Zones")
	local buildings = Config.Farm.buildings
	local water, fill = zone(zones, farm, buildings.tank.fill, "sign_water", "💧", "prompt_fill")
	local output, take = zone(zones, farm, buildings.field.output, "sign_harvest", "🌾", "prompt_take")
	fields[farm.index] = { folder = folder, tiles = {}, fill = water, output = output, take = take, crates = {} }

	fill.Triggered:Connect(function(player)
		local data = atOwnPrompt(player, farm, fill)
		if not data then
			return
		end
		local units, paid, reason = Travail.fillCan(Config, data)
		if units == 0 then
			Session.hint(player, if reason == "full" then "hint_canFull" else "hint_noMoney")
			return
		end
		if paid > 0 then
			Session.notify(player, "msg_filled", { Marche.money(paid) }, "good")
		else
			Session.notify(player, "msg_filled_free", nil, "good")
		end
		showTank(farm, data)
		Session.changed(player)
	end)

	take.Triggered:Connect(function(player)
		local data = atOwnPrompt(player, farm, take)
		if not data then
			return
		end
		if #data.carried >= Progression.carrySlots(Config, data) then
			if not Travail.putBack(Config, data, "field", "wheat") then
				Session.hint(player, "hint_full")
				return
			end
		elseif not Travail.takeCrate(Config, data, "field") then
			Session.hint(player, "hint_empty")
			return
		end
		showOutput(farm, data)
		CarryService.show(player)
		Session.changed(player)
	end)
end

local function work(player: Player, data: any, tool: any, p: any, index: any)
	local farm = PlotService.get(player)
	if not farm or type(tool) ~= "string" or type(p) ~= "number" or type(index) ~= "number" then
		return
	end
	local field = fields[farm.index]
	local tiles = field.tiles[p]
	local tile = tiles and tiles[index]
	if not tile then
		return
	end
	if not Session.near(player, tile.Position, Config.Field.reach) then
		Session.hint(player, "hint_far")
		return
	end
	local result = Travail.work(Config, data, tool, p, index, workspace:GetServerTimeNow(), chance)
	if result.reason then
		Session.hint(player, "hint_" .. result.reason)
	end
	if #result.cells == 0 then
		return
	end
	for _, i in result.cells :: { number } do
		paint(tiles[i], data.plots[p][i])
	end
	if result.harvested then
		showOutput(farm, data)
		Session.send(player, "harvest", tile.Position, result.harvested)
	end
	Session.changed(player)
end

-- La case index de la parcelle p, si elle est construite
function FieldService.tile(farm: PlotService.Farm, p: number, index: number): Part?
	local tiles = fields[farm.index].tiles[p]
	return tiles and tiles[index]
end

-- Redessine des cases modifiées par un employé
function FieldService.repaint(farm: PlotService.Farm, data: any, p: number, cells: { number })
	local tiles = fields[farm.index].tiles[p]
	if tiles then
		for _, i in cells do
			paint(tiles[i], data.plots[p][i])
		end
	end
end

-- À appeler quand les bras du joueur changent loin de son champ (vente) : l'invite à la sortie
-- propose de nouveau de prendre une caisse
function FieldService.refreshOutput(player: Player)
	local farm = PlotService.get(player)
	local data = Session.data(player)
	if farm and data then
		showOutput(farm, data)
	end
end

function FieldService.init()
	for _, farm in PlotService.farms() do
		build(farm)
	end
	PlotService.onRefresh(draw)
	Session.onJoin(function(player, data)
		if Travail.starterBag(Config, data, chance) then
			Session.notify(player, "msg_starter", { Config.StartSeeds }, "good")
		end
	end)
	Session.onTick(1, function(seconds)
		for player, data in Session.all() do
			local farm = PlotService.get(player)
			if farm then
				Travail.pump(Config, data, seconds)
				showTank(farm, data)
			end
		end
	end)
	Session.onAction("work", work)
	Session.onAction("seed", function(player, data, rarity)
		if type(rarity) == "number" and Travail.chooseSeed(data, rarity) then
			Session.changed(player)
		end
	end)
end

return FieldService
