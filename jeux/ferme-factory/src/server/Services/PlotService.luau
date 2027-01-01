-- Les fermes : une par joueur. Attribue, construit selon la sauvegarde, libère au départ.
-- Une ferme se construit par morceaux, chacun dès que ses formes sont prêtes (voir shared/Formes) : d'abord ce qui entoure le
-- joueur à son arrivée, qu'il attend devant son écran de chargement ; puis le reste, de plus en plus loin, pendant qu'il joue.
-- Un morceau qui change garde son ancienne allure en attendant les formes de la nouvelle.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Formes = require(ReplicatedStorage.Shared.Formes)
local Palette = require(ReplicatedStorage.Shared.Palette)
local Plan = require(ReplicatedStorage.Shared.Plan)
local Progression = require(ReplicatedStorage.Shared.Progression)
local T = require(ReplicatedStorage.Shared.T)
local Usine = require(ReplicatedStorage.Shared.Usine)
local Modeles = script.Parent.Parent.Modeles
local Allee = require(Modeles.Allee)
local Batiments = require(Modeles.Batiments)
local Bloc = require(Modeles.Bloc)
local Etals = require(Modeles.Etals)
local Garage = require(Modeles.Garage)
local Jardin = require(Modeles.Jardin)
local TableauUsine = require(Modeles.TableauUsine)
local Terre = require(Modeles.Terre)
local Verger = require(Modeles.Verger)
local Voirie = require(Modeles.Voirie)
local BancService = require(script.Parent.BancService)
local Corps = require(script.Parent.Corps)
local Session = require(script.Parent.Session)
local WorldService = require(script.Parent.WorldService)

local PlotService = {}

local C = Palette.couleurs
local STAND = 0.15 -- secondes pour se relever d'un banc
local TICK = 0.05 -- secondes entre deux morceaux d'une ferme
local PASSAGE = 0.003 -- secondes de recherche par passage, au plus : chaque nouveau morceau se construit une fois à blanc
local LIBRE = "🌿 🌿 🌿" -- sur le portail d'une ferme sans propriétaire

-- data : la sauvegarde qu'elle montre, nil pour une ferme libre ; board : la planche de son portail ; ouverte : elle se construit ;
-- reste : il y a peut-être un morceau à faire
export type Farm = {
	index: number,
	cf: CFrame,
	folder: Folder,
	owner: Player?,
	data: any,
	board: Instance?,
	spawn: SpawnLocation,
	builds: { [string]: { signature: string, model: Instance? } },
	ouverte: boolean,
	reste: boolean,
}

-- Un morceau de ferme. dossier : où il va ; aspect : ce qui distingue ce qu'il montre pour cette sauvegarde, nil s'il n'y a rien à
-- voir ; batir : le construit d'un bloc, et le renvoie ; varie : ses formes changent d'une ferme à l'autre ; fixe : il ne se refait
-- jamais ; proche : le joueur l'attend pour entrer
type Morceau = {
	cle: string,
	dossier: string,
	aspect: (any) -> string?,
	batir: (Instance, CFrame, number, any) -> Instance?,
	varie: boolean?,
	fixe: boolean?,
	proche: boolean,
}

local farms: { Farm } = {}
local owners: { [Player]: Farm } = {}
local refreshHandlers: { (Farm, any) -> () } = {}
local releaseHandlers: { (Farm) -> () } = {}

function PlotService.get(player: Player): Farm?
	return owners[player]
end

function PlotService.farms(): { Farm }
	return farms
end

-- Point de la ferme dans le monde, orienté comme elle. spot = { x, z } de Config.Farm.
function PlotService.at(farm: Farm, spot: { number }, height: number?): CFrame
	return farm.cf * CFrame.new(spot[1], height or 0, spot[2])
end

-- La zone où un bâtiment pose ses caisses, le fond (côté étagères) vers +Z
function PlotService.outputCFrame(farm: Farm, key: string): CFrame
	local building = Config.Farm.buildings[key]
	return PlotService.at(farm, building.output) * CFrame.Angles(0, math.rad(building.outputTurn or 0), 0)
end

-- Arrivée sur la ferme : place vaut { x, z, degrés }, voir Config.Farm
local function arrivee(cf: CFrame, place: { number }, height: number): CFrame
	return cf * CFrame.new(place[1], height, place[2]) * CFrame.Angles(0, math.rad(place[3]), 0)
end

-- fn(ferme, sauvegarde) après chaque reconstruction ; la sauvegarde est nil pour une ferme libre
function PlotService.onRefresh(fn: (Farm, any) -> ())
	table.insert(refreshHandlers, fn)
end

function PlotService.onRelease(fn: (Farm) -> ())
	table.insert(releaseHandlers, fn)
end

-- Du plus proche de l'arrivée au plus loin. Garage : sans ses deux stations (voir GarageService)
local MORCEAUX: { Morceau } = {}
do
	local places: { [Morceau]: number } = {}
	-- at : { x, z } depuis le centre de la ferme ; nil : il commence dès l'entrée
	local function morceau(cle: string, dossier: string, at: { number }?, aspect: (any) -> string?, batir: (Instance, CFrame, number, any) -> Instance?, options: { varie: boolean?, fixe: boolean? }?)
		local spawn = Config.Farm.spawn
		local loin = if at then math.sqrt((at[1] - spawn[1]) ^ 2 + (at[2] - spawn[2]) ^ 2) else 0
		local o = options or {}
		local un: Morceau = { cle = cle, dossier = dossier, aspect = aspect, batir = batir, varie = o.varie, fixe = o.fixe, proche = loin <= Config.Loading.near }
		places[un] = loin + #MORCEAUX / 1000 -- à égalité, dans l'ordre d'ici
		table.insert(MORCEAUX, un)
	end
	local function pareil(): string
		return ""
	end
	local function vers(cf: CFrame, spot: { number }): CFrame
		return cf * CFrame.new(spot[1], 0, spot[2])
	end

	-- Pelouse, clôture, haies, fleurs, objets de l'entrée et portail
	morceau("jardin", "Decor", nil, pareil, function(parent, cf, index)
		local jardin = Jardin.build(parent, cf, index, Config.Farm.gate)
		local board = jardin:FindFirstChild("Planche") :: Part
		for _, face in { Enum.NormalId.Front, Enum.NormalId.Back } do
			Bloc.paint(board, LIBRE, face, C.encre)
		end
		return jardin
	end, { varie = true, fixe = true })
	-- Allées de terre entre les rangées et petits chemins
	morceau("chemins", "Decor", nil, pareil, function(parent, cf)
		local chemins = Bloc.folder(parent, "Chemins")
		Terre.poser(chemins, cf, Plan.chemins(Config), false)
		for _, slab in Config.Farm.slabs do
			Voirie.dalles(chemins, vers(cf, slab.from).Position, vers(cf, slab.to).Position, slab.width)
		end
		return chemins
	end, { fixe = true })
	-- L'allée principale et la route du garage
	morceau("allee", "Decor", nil, function(data)
		return if Progression.lanePaved(Config, data) then "goudron" else "terre"
	end, function(parent, cf, _, data)
		return Allee.build(parent, cf, -Config.Map.farmDepth / 2, Config.Farm.laneEnd, Progression.lanePaved(Config, data))
	end)
	morceau("garage", "Decor", Config.Farm.garage.at, pareil, function(parent, cf)
		return Garage.build(parent, vers(cf, Config.Farm.garage.at))
	end)
	morceau("verger", "Decor", Config.Farm.rest.trees[1], pareil, function(parent, cf, index)
		return Verger.build(parent, cf, index)
	end, { varie = true, fixe = true })
	local stall = Config.Farm.stall
	morceau("etal", "Batiments", stall.at, function(data)
		return if data and data.owned.stall == true then "etal" else nil
	end, function(parent, cf)
		return Etals.ferme(parent, vers(cf, stall.at) * CFrame.Angles(0, math.rad(stall.turn), 0))
	end)
	-- Le panneau d'affichage de l'usine et le voyant de chaque bâtiment (voir UsineService)
	local factory = Config.Farm.factory
	morceau("tableau", "Batiments", factory.at, function(data)
		return if data and Usine.ouverte(Config, data) then "tableau" else nil
	end, function(parent, cf)
		return TableauUsine.build(parent, vers(cf, factory.at) * CFrame.Angles(0, math.rad(factory.turn), 0))
	end)
	for key, spot in Config.Farm.lights do
		morceau("voyant" .. key, "Batiments", spot, function(data)
			return if data and data.owned[key] == true and Usine.ouverte(Config, data) then "voyant" else nil
		end, function(parent, cf)
			return TableauUsine.voyant(parent, vers(cf, spot))
		end)
	end
	for _, key in Config.BuildingOrder do
		local building = Config.Farm.buildings[key]
		morceau(key, "Batiments", building.at, function(data)
			return Batiments.signature(key, data)
		end, function(parent, cf, _, data)
			return Batiments.build(parent, key, vers(cf, building.at) * CFrame.Angles(0, math.rad(building.turn), 0), data)
		end)
	end
	-- La terre est battue devant les bâtiments qui servent
	for key, yard in Config.Farm.yards do
		morceau("cour" .. key, "Decor", yard, function(data)
			return if data and data.owned[key] == true then "cour" else nil
		end, function(parent, cf)
			local cour = Bloc.model(parent, "Cour")
			Terre.cour(cour, vers(cf, yard), yard[3], yard[4])
			return cour
		end)
	end
	-- Les parcelles à acheter, en friche
	for i, spot in Config.Farm.parcels do
		morceau("friche" .. i, "Batiments", spot, function(data)
			return if i > (if data then Progression.value(Config, data, "field", "plots") else 0) then "friche" else nil
		end, function(parent, cf, index)
			return Batiments.fallow(parent, vers(cf, spot), index * 5 + i)
		end, { varie = true })
	end
	table.sort(MORCEAUX, function(a, b)
		return places[a] < places[b]
	end)
end

-- Construit à blanc ce que montre une ferme pour cette sauvegarde : seulement l'entrée, ou tout
function PlotService.essai(parent: Instance, index: number, data: any, entree: boolean)
	for _, morceau in MORCEAUX do
		if (morceau.proche or not entree) and morceau.aspect(data) then
			morceau.batir(parent, CFrame.identity, index, data)
		end
	end
end

-- Le nom du propriétaire, des deux côtés de la planche du portail
local function nommer(farm: Farm)
	local parts: { Instance } = if farm.board then farm.board:GetDescendants() else {}
	for _, label in parts do
		if label:IsA("TextLabel") then
			label.Text = if farm.owner then "🌻 " .. farm.owner.DisplayName else LIBRE
		end
	end
end

local function poser(farm: Farm, morceau: Morceau, signature: string)
	local bin = Instance.new("Folder")
	local model = morceau.batir(bin, farm.cf, farm.index, farm.data)
	farm.builds[morceau.cle] = { signature = signature, model = model }
	if morceau.cle == "jardin" then
		farm.board = bin:FindFirstChild("Planche", true)
		nommer(farm)
	end
	local dossier = farm.folder:FindFirstChild(morceau.dossier) :: Folder
	if morceau.fixe then
		task.spawn(WorldService.verser, bin, dossier) -- de gros morceaux, que rien ne fera disparaître en route
	elseif model then
		model.Parent = dossier
		Corps.degager({ model })
	end
end

-- Fait un morceau de la ferme parmi ceux qui ont changé et dont les formes sont prêtes, le plus proche de l'arrivée. entree : son
-- joueur attend devant son écran de chargement, ceux qui l'entourent viennent d'un coup. Renvoie s'il a changé quelque chose
local function construire(farm: Farm, entree: boolean?): boolean
	local data = farm.data
	local change = false
	local debut = os.clock()
	farm.reste = false
	for _, morceau in MORCEAUX do
		local wanted = morceau.aspect(data)
		local current = farm.builds[morceau.cle]
		if (if current then current.signature else nil) == wanted then
			continue
		elseif not (entree and morceau.proche) and (change or os.clock() - debut > PASSAGE) then
			farm.reste = true -- la suite au prochain passage
			break
		end
		if wanted then
			local aspect = `ferme.{morceau.cle}.{wanted}{if morceau.varie then "." .. farm.index else ""}`
			local prete = Formes.prete(aspect, function(bin)
				morceau.batir(bin, CFrame.identity, farm.index, data)
			end, farm.owner ~= nil)
			if not prete then
				continue
			end
		end
		if current then
			if current.model then
				current.model:Destroy()
			end
			farm.builds[morceau.cle] = nil
		end
		if wanted then
			poser(farm, morceau, wanted)
		end
		change = true
	end
	return change
end

local function prevenir(farm: Farm)
	for _, handler in refreshHandlers do
		handler(farm, farm.data)
	end
end

-- Reconstruit ce qui a changé sur la ferme : un morceau tout de suite, les autres aux passages suivants (voir PlotService.init)
function PlotService.refresh(farm: Farm, data: any)
	farm.data = data
	if farm.ouverte then
		construire(farm)
	end
	prevenir(farm)
end

-- Commence à construire cette ferme (voir Chantier)
function PlotService.ouvrir(farm: Farm)
	farm.ouverte, farm.reste = true, true
end

-- Construit la ferme de ce joueur pendant son écran de chargement, morceau par morceau. Renvoie si ce qui l'entoure est debout,
-- puis si toute la ferme l'est
function PlotService.entree(player: Player): (boolean, boolean)
	local farm = owners[player]
	if not farm then
		return true, true
	end
	construire(farm, true)
	local proche, entiere = true, true
	for _, morceau in MORCEAUX do
		local current = farm.builds[morceau.cle]
		if (if current then current.signature else nil) ~= morceau.aspect(farm.data) then
			proche, entiere = proche and not morceau.proche, false
		end
	end
	return proche, entiere
end

local function buildFarm(index: number): Farm
	local cf = WorldService.farmCFrame(index)
	local folder = Bloc.folder(workspace, "Ferme" .. index)
	local decor = Bloc.folder(folder, "Decor")
	Bloc.folder(folder, "Batiments")
	-- Le sol qui porte et où pousse la prairie ; la pelouse qu'on voit est posée par Jardin
	local width = Config.Map.farmSides[2] - Config.Map.farmSides[1]
	local ground = Bloc.mur(decor, Vector3.new(width, 0.1, Config.Map.farmDepth), cf * CFrame.new(Plan.milieu(Config), Config.Ground.lawn - 0.05, 0))
	ground.Name = "Pelouse"
	ground:AddTag("Herbe")
	-- Point d'apparition du propriétaire : il naît sur sa ferme, sans passer par le village
	local spawn = Instance.new("SpawnLocation")
	spawn.Name = "Arrivee"
	spawn.Anchored = true
	spawn.Neutral = true
	spawn.Duration = 0
	spawn.Size = Vector3.new(4, 1, 4)
	spawn.CFrame = arrivee(cf, Config.Farm.spawn, 0.5)
	spawn.Transparency = 1
	spawn.CanCollide = false
	spawn.CanQuery = false
	spawn.CanTouch = false
	spawn.Parent = folder
	return { index = index, cf = cf, folder = folder, owner = nil, data = nil, board = nil, spawn = spawn, builds = {}, ouverte = false, reste = false }
end

local function assign(player: Player, data: any): Farm?
	for _, farm in farms do
		if not farm.owner then
			farm.owner, farm.data = player, data
			owners[player] = farm
			farm.folder:SetAttribute("Owner", player.UserId)
			nommer(farm)
			return farm
		end
	end
	return nil
end

local function release(farm: Farm)
	for _, handler in releaseHandlers do
		handler(farm)
	end
	farm.owner = nil
	farm.folder:SetAttribute("Owner", nil)
	nommer(farm)
	PlotService.refresh(farm, nil)
end

-- Amène le personnage sur sa ferme
function PlotService.home(player: Player)
	local farm = owners[player]
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if farm and character and humanoid and humanoid.Health > 0 then
		if BancService.lever(humanoid) then
			task.wait(STAND)
			if owners[player] ~= farm or player.Character ~= character then
				return
			end
		end
		local data = Session.data(player)
		local driving = data ~= nil and data.vehicle ~= ""
		character:PivotTo(arrivee(farm.cf, if driving then Config.Farm.park else Config.Farm.spawn, 3.5))
	end
end

local function leave(player: Player)
	local farm = owners[player]
	if farm then
		owners[player] = nil
		release(farm)
	end
end

function PlotService.init()
	for i = 1, Config.MaxPlayers do
		farms[i] = buildFarm(i)
	end
	-- Dès que sa sauvegarde est lue, le joueur a sa ferme, et son personnage naît dessus : elle se construit autour de lui derrière
	-- l'écran de chargement (voir Chantier)
	Session.onPrepare(function(player, data)
		local farm = assign(player, data)
		if not farm then
			player:Kick(T:get(player.LocaleId, "kick_full"))
			return
		end
		-- Il naît directement sur sa ferme (RespawnLocation) : pas de saut depuis le village
		player.RespawnLocation = farm.spawn
		local function place(character: Model)
			local root = character:WaitForChild("HumanoidRootPart", 10)
			if root and farm.owner == player and (root :: BasePart).Position.Y > -50 then
				local wanted, here = arrivee(farm.cf, Config.Farm.spawn, 3.5), (root :: BasePart).CFrame
				if (here.Position - wanted.Position).Magnitude > 20 or here.LookVector:Dot(wanted.LookVector) < 0.9 then
					task.wait() -- laisse Roblox finir de placer le personnage
					character:PivotTo(wanted)
				end
			end
			local humanoid = character:FindFirstChildOfClass("Humanoid")
			if humanoid then
				humanoid.Died:Once(function()
					task.wait(Players.RespawnTime)
					if farm.owner == player and player.Parent then
						player:LoadCharacter()
					end
				end)
			end
		end
		player.CharacterAdded:Connect(place)
		task.spawn(player.LoadCharacter, player)
		PlotService.ouvrir(farm)
	end)
	Session.onJoin(function(player, data)
		local farm = owners[player]
		if farm then
			PlotService.refresh(farm, data)
		end
	end)
	Session.onLeave(leave)
	-- Reparti pendant son écran de chargement : pour les autres services, il n'était pas encore arrivé
	Players.PlayerRemoving:Connect(function(player)
		if not Session.data(player) then
			leave(player)
		end
	end)
	-- Progression remise à zéro : tout ce que la ferme montrait s'oublie, puis elle se refait d'après la sauvegarde neuve
	Session.onReset(function(player, data)
		local farm = owners[player]
		if farm then
			farm.data = nil
			prevenir(farm)
			PlotService.refresh(farm, data)
		end
	end)
	-- Morceau après morceau, dès que leurs formes sont prêtes. Une ferme qui attend son joueur suit PlotService.entree
	Session.onTick(TICK, function()
		local nouvelles = Formes.arrivees()
		for _, farm in farms do
			local owner = farm.owner
			if not farm.ouverte or not (nouvelles or farm.reste) or (owner and not Session.data(owner)) then
				continue
			end
			if construire(farm) or nouvelles then
				prevenir(farm)
			end
			if owner and nouvelles then
				Session.changed(owner)
			end
		end
	end)
	-- Le repère de sa ferme, pour guider le joueur (voir client/GuideTutoriel)
	Session.onState(function(player, _, state)
		local farm = owners[player]
		state.farm = if farm then farm.cf else nil
	end)
	Session.onAction("home", function(player)
		PlotService.home(player)
	end)
end

return PlotService
