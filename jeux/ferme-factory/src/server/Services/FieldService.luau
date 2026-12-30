-- Le champ travaillé à la main : cases de chaque ferme, seau au réservoir, caisses à la sortie.
-- Les plants sont dessinés par chaque appareil d'après les attributs des cases (voir client/Cultures).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Caisses = require(ReplicatedStorage.Shared.Caisses)
local Champ = require(ReplicatedStorage.Shared.Champ)
local Config = require(ReplicatedStorage.Shared.Config)
local Marche = require(ReplicatedStorage.Shared.Marche)
local Palette = require(ReplicatedStorage.Shared.Palette)
local Plan = require(ReplicatedStorage.Shared.Plan)
local Progression = require(ReplicatedStorage.Shared.Progression)
local Semences = require(ReplicatedStorage.Shared.Semences)
local Travail = require(ReplicatedStorage.Shared.Travail)
local Modeles = script.Parent.Parent.Modeles
local Bloc = require(Modeles.Bloc)
local Decor = require(Modeles.Decor)
local Marquage = require(Modeles.Marquage)
local PanneauGraine = require(Modeles.PanneauGraine)
local Rayonnage = require(Modeles.Rayonnage)
local Appui = require(script.Parent.Appui)
local CarryService = require(script.Parent.CarryService)
local PlotService = require(script.Parent.PlotService)
local Session = require(script.Parent.Session)
local StatsService = require(script.Parent.StatsService)
local VehicleService = require(script.Parent.VehicleService)

local FieldService = {}

local C = Palette.couleurs

type Field = {
	folder: Folder,
	tiles: { [number]: { Part } },
	signs: { [number]: Part }, -- le panneau de graine de chaque parcelle
	fill: Part,
	bucket: ProximityPrompt, -- celle du seau, au réservoir
	store: Rayonnage.Rayonnage,
}

local fields: { [number]: Field } = {}
local random = Random.new()

local function chance(): number
	return random:NextNumber()
end

local function paint(part: Part, cell: any)
	part:SetAttribute("S", cell.s)
	part:SetAttribute("C", cell.c) -- sa culture, rien pour du blé
	part:SetAttribute("R", cell.r or 0)
	part:SetAttribute("T", cell.t or 0)
	part:SetAttribute("W", cell.w == true)
	part:SetAttribute("G", cell.g or Config.Field.growSeconds)
	part.Color = if cell.s == Champ.DIRT then Palette.sols.brute elseif cell.w then Palette.sols.mouillee else Palette.sols.seche
end

-- Le joueur appuie devant le panneau d'une parcelle : la fenêtre où changer sa graine s'ouvre (voir client/PanneauxGraines)
local function buildSign(farm: PlotService.Farm, model: Model, p: number): Part
	local look = Config.Farm.seedSign
	local board = PanneauGraine.build(model, PlotService.at(farm, Plan.panneauGraine(Config, p)) * CFrame.Angles(0, math.rad(look[3]), 0))
	local press = Bloc.prompt(board, "prompt_crop", "Graine")
	press.MaxActivationDistance = look.reach
	press:SetAttribute("FarmOnly", true)
	press.Triggered:Connect(function(player)
		if farm.owner == player and Session.near(player, board.Position, Config.PromptReach) then
			Session.send(player, "cropSign", p)
		end
	end)
	return board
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
	field.signs[p] = buildSign(farm, model, p)
	for index = 1, size * size do
		local x = (index - 1) % size
		local z = (index - 1) // size
		local at = { spot[1] + (x - (size - 1) / 2) * side, spot[2] + (z - (size - 1) / 2) * side }
		local tile = Bloc.part(model, Vector3.new(side - 0.35, 0.3, side - 0.35), PlotService.at(farm, at, 0.15), Palette.sols.brute, Enum.Material.Ground)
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
		list = Caisses.list(Travail.stock(data, "field"), Config.ItemOrder, Progression.crateSize(Config, data, "field"), Rayonnage.room(field.store, data))
	end
	Rayonnage.show(field.store, data, list)
	if data then
		local stock = Travail.stock(data, "field")
		local held = {}
		for _, crop in Config.CropOrder do
			local n = math.floor(Caisses.count(stock, crop))
			-- Les autres cultures seulement quand il y en a
			if crop == Semences.FIRST or n >= 1 then
				table.insert(held, { icon = Config.Items[crop].icon, n = 1, text = tostring(n), rarities = Caisses.rarities(stock, crop) })
			end
		end
		Rayonnage.count(field.store, held, Caisses.crates(stock, Progression.crateSize(Config, data, "field")), Progression.value(Config, data, "field", "output"))
		field.store.prompt:SetAttribute("TextKey", "prompt_" .. Travail.offer(Config, data, "field", Config.CropOrder))
		Appui.proposer(field.store.prompt, if Travail.returnable(Config, data, "field", Config.CropOrder) then "prompt_putback" else nil)
	else
		Bloc.signItems(field.store.pad, {})
		Appui.proposer(field.store.prompt, nil)
	end
end

-- Avec le forage, le panneau du réservoir montre l'eau gratuite disponible, et garder la touche achète celle qui manque
local function showTank(farm: PlotService.Farm, data: any)
	local field = fields[farm.index]
	local fill = field.fill
	local missing = if data then Travail.waterMissing(Config, data) else 0
	Appui.proposer(field.bucket, if missing > 0 then "prompt_fillAll" else nil, if missing > 0 then Marche.money(missing) else nil)
	if data and Progression.value(Config, data, "tank", "drill") > 0 then
		fill:SetAttribute("SignValue", math.floor(data.tankWater) .. " / " .. Progression.value(Config, data, "tank", "capacity"))
	else
		fill:SetAttribute("SignValue", nil)
	end
end

-- Les asperseurs de la parcelle p, ou nil si aucun tuyau n'y va
local function sprinklers(farm: PlotService.Farm, p: number): Instance?
	local tank = farm.builds.tank
	return if tank and tank.model then tank.model:FindFirstChild("Arrosage" .. p) else nil
end

-- L'eau jaillit des asperseurs de la parcelle p : chaque appareil la dessine jusqu'à cette heure-là (voir client/Arrosage)
function FieldService.sprinkle(farm: PlotService.Farm, p: number)
	local ring = sprinklers(farm, p)
	local now = workspace:GetServerTimeNow()
	-- Un arrosage qui commence à peine n'est pas relancé à chaque graine
	if ring and (ring:GetAttribute("Until") or 0) - now < Config.Irrigation.seconds / 2 then
		ring:SetAttribute("Until", now + Config.Irrigation.seconds)
	end
end

-- Au repos depuis un moment, les asperseurs rafraîchissent les plants qui poussent
local function refreshPlants(farm: PlotService.Farm, data: any, now: number)
	for p = 1, math.min(Travail.piped(Config, data), #data.plots) do
		local ring = sprinklers(farm, p)
		if ring and now - (ring:GetAttribute("Until") or 0) > Config.Irrigation.rest and Travail.growing(data, p, now) then
			FieldService.sprinkle(farm, p)
		end
	end
end

-- Ce que dit le panneau de chaque parcelle : la culture, la qualité qui sera semée et combien il reste de graines de celle-ci
local function showSigns(farm: PlotService.Farm, data: any)
	for p, board in fields[farm.index].signs do
		local crop = Semences.crop(Config, data, p)
		local rarity = Travail.seedRarity(data, crop) or 0
		PanneauGraine.montrer(board, crop, rarity, Semences.stock(data, crop)[rarity] or 0)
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
			field.signs[p] = nil
		end
	end
	if data then
		showSigns(farm, data)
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

local function build(farm: PlotService.Farm)
	local folder = Bloc.folder(farm.folder, "Parcelles")
	local zones = Bloc.folder(farm.folder, "Zones")
	local buildings = Config.Farm.buildings
	local water, fill = Marquage.zone(zones, PlotService.at(farm, buildings.tank.fill), Config.Farm.zone, "sign_water", "prompt_fill")
	local store = Rayonnage.zone(zones, PlotService.outputCFrame(farm, "field"), "field", "sign_harvest")
	local take = store.prompt
	fields[farm.index] = { folder = folder, tiles = {}, signs = {}, fill = water, bucket = fill, store = store }

	-- whole : en achetant l'eau gratuite qui manque
	local function draught(player: Player, whole: boolean)
		local data = atOwnPrompt(player, farm, fill)
		if not data then
			return
		end
		local before = data.money
		local units, paid, reason = Travail.fillCan(Config, data, whole)
		if units > 0 then
			Session.send(player, "gesture", "can")
		end
		if units == 0 then
			Session.hint(player, if reason == "full" then "hint_canFull" else "hint_noMoney")
			return
		end
		if paid > 0 then
			StatsService.shop(player, data, before, "Water")
			Session.notify(player, "msg_filled", { Marche.money(paid) }, "good")
		else
			Session.notify(player, "msg_filled_free", nil, "good")
		end
		showTank(farm, data)
		Session.changed(player)
	end
	Appui.ecouter(fill, function(player)
		draught(player, false)
	end, function(player)
		draught(player, true)
	end)

	local function done(player: Player, data: any)
		showOutput(farm, data)
		CarryService.show(player)
		Session.changed(player)
	end
	Appui.ecouter(take, function(player)
		local data = atOwnPrompt(player, farm, take)
		if not data then
			return
		end
		local wanted, slot = Rayonnage.nearest(store, player)
		local did, why = Travail.answer(Config, data, "field", Config.CropOrder, wanted)
		if not did then
			Session.hint(player, if why == "hands" then "hint_handsFull" elseif why == "full" then "hint_storageFull" else "hint_empty")
			return
		elseif did == "take" then
			Rayonnage.free(store, slot)
		end
		done(player, data)
	end, function(player)
		local data = atOwnPrompt(player, farm, take)
		if not data then
			return
		elseif Travail.putAll(Config, data, "field", Config.CropOrder) then
			done(player, data)
		else
			Session.hint(player, "hint_storageFull")
		end
	end)
end

-- L'eau du seau tombe sur ces cases : chaque goutte est dessinée par l'appareil du joueur (voir client/Arrosage)
local function pour(player: Player, tiles: { Part }, cells: { number })
	local low, high = tiles[cells[1]].Position, tiles[cells[1]].Position
	for _, i in cells do
		low, high = low:Min(tiles[i].Position), high:Max(tiles[i].Position)
	end
	Session.send(player, "pour", (low + high) / 2, high - low, #cells)
end

-- Montre au joueur ce qu'un geste a récolté sur la parcelle p : un « +1 » (ou « +2 ») par case, ou un seul total par culture et par rareté, au milieu,
-- pour une grande zone. golden : le total d'une récolte dorée. row : sa ligne, les totaux se lisant en colonne, le plus rare en haut. Chaque appareil le dessine
-- (voir client/Cultures). byHand : récolté par le joueur lui-même, et non par son fermier (voir client/Sons)
function FieldService.reaped(player: Player, farm: PlotService.Farm, p: number, harvests: { any }, byHand: boolean?, golden: number?)
	local tiles = fields[farm.index].tiles[p]
	if not tiles then
		return
	end
	local labels = {}
	if #harvests <= Config.Field.labels then
		for _, harvest in harvests do
			table.insert(labels, { at = tiles[harvest.index].Position, item = harvest.item, rarity = harvest.rarity, n = harvest.n, row = 0 })
		end
	else
		local low, high = tiles[harvests[1].index].Position, tiles[harvests[1].index].Position
		local counts: { [string]: { number } } = {}
		for _, harvest in harvests do
			local at = tiles[harvest.index].Position
			low, high = low:Min(at), high:Max(at)
			local got = counts[harvest.item] or {}
			counts[harvest.item] = got
			got[harvest.rarity] = (got[harvest.rarity] or 0) + harvest.n
		end
		for rarity = #Config.Rarities, 1, -1 do
			for _, crop in Config.CropOrder do
				local n = counts[crop] and counts[crop][rarity]
				if n then
					table.insert(labels, { at = (low + high) / 2, item = crop, rarity = rarity, n = n, row = #labels })
				end
			end
		end
	end
	Session.send(player, "harvest", labels, byHand, golden)
end

local function work(player: Player, data: any, tool: any, p: any, index: any)
	local farm = PlotService.get(player)
	if not farm or type(tool) ~= "string" or type(p) ~= "number" or type(index) ~= "number" then
		return
	end
	-- On ne travaille pas le champ depuis le vélo : on en descend
	if data.vehicle ~= "" and not VehicleService.dismount(player) then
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
	if result.piped then
		FieldService.sprinkle(farm, p)
	end
	if #result.harvests == 0 then
		Session.send(player, "gesture", tool) -- le bruit du geste (voir client/Sons)
		if tool == "can" then
			pour(player, tiles, result.cells)
		end
	else
		showOutput(farm, data)
		FieldService.reaped(player, farm, p, result.harvests, true, result.golden)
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

-- Appelée quand ce que porte le joueur change : l'invite à la sortie dit « prendre » ou « reposer »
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
	CarryService.onShow(FieldService.refreshOutput)
	Session.onJoin(function(player, data)
		if Travail.starterBag(Config, data, chance) then
			Session.notify(player, "msg_starter", { Config.StartSeeds }, "good")
		end
	end)
	-- Un nouveau départ redonne le sac de bienvenue
	Session.onReset(function(player, data)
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
				showSigns(farm, data)
			end
		end
	end)
	-- Les tuyaux arrosent ce qui est resté sec faute d'eau dans le réservoir
	Session.onTick(Config.Pipes.interval, function()
		local now = workspace:GetServerTimeNow()
		for player, data in Session.all() do
			local farm = PlotService.get(player)
			if farm then
				local watered = Travail.irrigate(Config, data, now)
				for _, plot in watered do
					FieldService.repaint(farm, data, plot.p, plot.cells)
					FieldService.sprinkle(farm, plot.p)
				end
				refreshPlants(farm, data, now)
				if #watered > 0 then
					showTank(farm, data)
					Session.changed(player)
				end
			end
		end
	end)
	Session.onAction("work", work)
	local function chosen(player: Player, data: any)
		local farm = PlotService.get(player)
		if farm then
			showSigns(farm, data)
		end
		Session.changed(player)
	end
	-- Le joueur choisit la rareté à planter, puis la culture d'une parcelle
	Session.onAction("seed", function(player, data, rarity, crop)
		if type(rarity) == "number" and Semences.open(Config, data, crop) and Travail.chooseSeed(data, rarity, crop) then
			chosen(player, data)
		end
	end)
	Session.onAction("crop", function(player, data, p, crop)
		if Semences.choose(Config, data, p, crop) then
			chosen(player, data)
		end
	end)
end

return FieldService
