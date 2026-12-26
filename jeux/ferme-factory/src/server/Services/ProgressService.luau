-- La progression sur chaque ferme : niveaux des bâtiments, panneaux d'amélioration et boutons
-- d'achat au sol. Les textes sont écrits par chaque appareil (voir client/Reperes).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Comptes = require(ReplicatedStorage.Shared.Comptes)
local Config = require(ReplicatedStorage.Shared.Config)
local Palette = require(ReplicatedStorage.Shared.Palette)
local Progression = require(ReplicatedStorage.Shared.Progression)
local Travail = require(ReplicatedStorage.Shared.Travail)
local Bloc = require(script.Parent.Parent.Modeles.Bloc)
local PlotService = require(script.Parent.PlotService)
local Session = require(script.Parent.Session)
local StatsService = require(script.Parent.StatsService)

local ProgressService = {}

local C = Palette.couleurs
local UPGRADE = C.jaune
local READY = C.feuille
local LOCKED = C.acier
local SOON = C.orange

type Site = {
	folder: Folder,
	pads: { [string]: BasePart }, -- panneaux d'amélioration, par bâtiment
	anchors: { [string]: BasePart }, -- points d'où s'affichent les niveaux
	buttons: { [string]: BasePart }, -- boutons d'achat visibles
}

local sites: { [number]: Site } = {}
local levels: { [Player]: { [string]: number } } = {} -- niveaux déjà annoncés
local standing: { [Player]: string? } = {} -- bouton sur lequel se tient le joueur
local picked: { [Player]: number } = {} -- quand il a changé de rang pour la dernière fois

-- Pastille au sol à douze pans : un socle foncé, une bordure de lattes et un dessus lumineux.
-- s : taille, 1 pour 8 studs de large. Renvoie le repère de la pastille (invisible) et son dessus.
-- Le repère n'est pas tourné : le texte flottant d'une pièce couchée s'affiche à côté d'elle.
local function disc(parent: Instance, name: string, cf: CFrame, color: Color3, s: number): (BasePart, BasePart)
	local model = Bloc.model(parent, name)
	Bloc.cylinder(model, 0.5, 8 * s, cf * CFrame.new(0, 0.25, 0), C.boisSombre, Enum.Material.Wood)
	for i = 1, 12 do
		local at = cf * CFrame.Angles(0, i * math.pi / 6, 0) * CFrame.new(0, 0.58, -3.5 * s)
		Bloc.ghost(Bloc.part(model, Vector3.new(1.92 * s, 0.22, 0.68 * s), at, if i % 2 == 0 then C.bois else C.boisClair, Enum.Material.Wood))
	end
	local top = Bloc.cylinder(model, 0.3, 6.4 * s, cf * CFrame.new(0, 0.6, 0), color, Enum.Material.Neon)
	top.Name = "Dessus"
	top:AddTag("Eclat") -- moins vif la nuit (voir client/Lumieres)
	local anchor = Bloc.ghost(Bloc.part(model, Vector3.one, CFrame.new((cf * CFrame.new(0, 0.6, 0)).Position), color))
	anchor.Name = "Repere_" .. name
	anchor.Transparency = 1
	return anchor, top
end

local function upgradePad(farm: PlotService.Farm, key: string): BasePart
	local spot = if key == "player" then Config.Farm.character else Config.Farm.buildings[key].panel
	local pad = disc(sites[farm.index].folder, "Amelioration_" .. key, PlotService.at(farm, spot), UPGRADE, 1)
	pad:SetAttribute("Building", key)
	pad:SetAttribute("Owner", (farm.owner :: Player).UserId)
	pad:SetAttribute("SignReach", Config.Pads.labelReach)
	-- Le panneau dit quel bâtiment on améliore
	pad:SetAttribute("SignName", "name_" .. key)
	Bloc.sign(pad, "sign_upgrades", 3.5, Config.BuildingIcons[key])
	-- Rouvre l'arbre après l'avoir fermé, sans avoir à quitter le panneau
	local again = Bloc.prompt(pad, "prompt_upgrade", "Action")
	again:SetAttribute("FarmOnly", true)
	again.MaxActivationDistance = Config.Pads.again
	pad:AddTag("PanneauArbre")
	return pad
end

local function levelAnchor(farm: PlotService.Farm, key: string): BasePart
	local anchor = Bloc.ghost(Bloc.part(sites[farm.index].folder, Vector3.one, farm.cf, UPGRADE))
	anchor.Name = "Niveau_" .. key
	anchor.Transparency = 1
	anchor:SetAttribute("Building", key)
	-- D'où se mesure si le joueur est assez près pour lire son niveau : ses zones sont autour de son panneau. Le champ, lui, n'a
	-- pas de façade : c'est la parcelle où l'on travaille
	if key ~= "field" then
		anchor:SetAttribute("Approach", PlotService.at(farm, Config.Farm.buildings[key].panel).Position)
	end
	return anchor
end

-- Le niveau suit le toit, qui monte avec les améliorations. Sans toit (le champ), sa hauteur est dans Config.
local function placeLevel(farm: PlotService.Farm, key: string, anchor: BasePart)
	local spot = Config.Farm.buildings[key].label
	local built = farm.builds[key]
	local model = if built then built.model else nil
	local height = spot[3]
	if not height and model and model:IsA("Model") then
		local cf, size = model:GetBoundingBox()
		height = math.min(cf.Y + size.Y / 2 - farm.cf.Y + Config.Pads.levelAbove, Config.Pads.levelTop)
	end
	anchor.CFrame = PlotService.at(farm, spot, height)
end

-- Met la ferme à jour d'après la sauvegarde ; data est nil pour une ferme libre
local function update(farm: PlotService.Farm, data: any)
	local site = sites[farm.index]
	for _, key in Config.TreeOrder do
		local owned = data ~= nil and data.owned[key] == true
		if owned and not site.pads[key] then
			site.pads[key] = upgradePad(farm, key)
			if Config.Farm.buildings[key] then
				site.anchors[key] = levelAnchor(farm, key)
			end
		elseif not owned and site.pads[key] then
			(site.pads[key].Parent :: Instance):Destroy()
			site.pads[key] = nil
			if site.anchors[key] then
				site.anchors[key]:Destroy()
				site.anchors[key] = nil
			end
		end
		local anchor = site.anchors[key]
		if owned and anchor then
			local level, xp, needed = Progression.level(data.xp[key] or 0, Config.Levels[key])
			anchor:SetAttribute("Level", level)
			anchor:SetAttribute("Progress", math.floor(xp / needed * 100) / 100)
			anchor:AddTag("Niveau")
		end
	end

	for _, button in Config.Buttons do
		local key = button.key
		local spot = Config.Farm.buttons[key]
		if not spot then
			continue
		end
		local state, building, level = "hidden", nil, nil
		if data then
			state, building, level = Progression.buttonState(Config, data, button)
		end
		local pad = site.buttons[key]
		if state == "ready" or state == "locked" then
			if not pad then
				pad = disc(site.folder, "Achat_" .. key, PlotService.at(farm, spot), READY, Config.Pads.buttonSize)
				pad:SetAttribute("Key", key)
				pad:SetAttribute("Price", button.price)
				site.buttons[key] = pad
			end
			local part = pad :: BasePart
			local soon = Config.Soon.buttons[key] == true
			local top = (part.Parent :: Instance):FindFirstChild("Dessus") :: BasePart
			top.Color = if soon then SOON elseif state == "locked" then LOCKED else READY
			part:SetAttribute("Soon", soon)
			part:SetAttribute("NeedBuilding", building)
			part:SetAttribute("NeedLevel", level)
			part:AddTag("BoutonAchat")
		elseif pad then
			(pad.Parent :: Instance):Destroy()
			site.buttons[key] = nil
		end
	end
end

-- Le bouton d'achat sur lequel se tient le joueur
local function buttonUnder(player: Player, site: Site): string?
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not root or not root:IsA("BasePart") then
		return nil
	end
	for key, pad in site.buttons do
		local offset = root.Position - pad.Position
		if Vector2.new(offset.X, offset.Z).Magnitude <= Config.Pads.radius and math.abs(offset.Y) <= Config.Pads.height then
			return key
		end
	end
	return nil
end

local function buy(player: Player, data: any, farm: PlotService.Farm, key: string)
	local before = data.money
	if Config.Soon.buttons[key] then
		Session.hint(player, "hint_soon")
	elseif Progression.buttonState(Config, data, Progression.button(Config, key)) == "locked" then
		Session.hint(player, "hint_level")
	elseif not Progression.buy(Config, data, key) then
		Session.hint(player, "hint_noMoney")
	else
		StatsService.shop(player, data, before, key)
		PlotService.refresh(farm, data)
		Session.send(player, "bought", key)
		Session.changed(player)
	end
end

-- Prévient le joueur quand lui ou un de ses bâtiments monte de niveau
local function announce(player: Player, data: any)
	local known = levels[player]
	if not known then
		known = {}
		levels[player] = known
	end
	for _, key in Config.TreeOrder do
		if data.owned[key] then
			local level = Progression.buildingLevel(Config, data, key)
			if known[key] and level > known[key] then
				Session.send(player, "levelUp", key, level)
			end
			known[key] = level
		end
	end
end

-- Sa ferme, si cette branche existe et qu'il est près du panneau de ce bâtiment
local function reached(player: Player, building: any, key: any): PlotService.Farm?
	if type(building) ~= "string" or type(key) ~= "string" then
		return nil
	end
	local farm = PlotService.get(player)
	local pad = farm and sites[farm.index].pads[building]
	if not farm or not pad or not Progression.branch(Config, building, key) then
		return nil
	end
	if not Session.near(player, pad.Position, Config.PromptReach) then
		Session.hint(player, "hint_far")
		return nil
	end
	return farm
end

-- Un autre rang vient d'entrer en service : la ferme suit
local function applied(_player: Player, data: any, farm: PlotService.Farm, key: string)
	if key == "pipes" then
		Travail.irrigate(Config, data, workspace:GetServerTimeNow())
	end
	PlotService.refresh(farm, data)
end

-- Remet en service un rang déjà acheté
local function pick(player: Player, data: any, building: any, key: any, rank: any)
	if os.clock() - (picked[player] or 0) < Config.PickPause then
		return
	end
	local farm = reached(player, building, key)
	if not farm or not Progression.pick(data, building, key, rank) then
		return
	end
	picked[player] = os.clock()
	Travail.spill(Config, data)
	applied(player, data, farm, key)
	Session.changed(player)
end

local function upgrade(player: Player, data: any, building: any, key: any)
	local farm = reached(player, building, key)
	if not farm then
		return
	end
	if Progression.rankSoon(Config, building, key, Progression.rank(data, building, key) + 1) then
		Session.hint(player, "hint_soon")
		return
	end
	local before = data.money
	-- L'écran du joueur explique déjà pourquoi une case ne s'achète pas
	if not Progression.upgrade(Config, data, building, key) then
		return
	end
	StatsService.shop(player, data, before, Comptes.amelioration(building, key))
	applied(player, data, farm, key)
	Session.send(player, "upgraded", building, key)
	Session.changed(player)
end

function ProgressService.init()
	for _, farm in PlotService.farms() do
		sites[farm.index] = { folder = Bloc.folder(farm.folder, "Progression"), pads = {}, anchors = {}, buttons = {} }
	end
	PlotService.onRefresh(function(farm, data)
		update(farm, data)
		for key, anchor in sites[farm.index].anchors do
			placeLevel(farm, key, anchor)
		end
	end)
	Session.onAction("upgrade", upgrade)
	Session.onAction("pick", pick)
	Session.onLeave(function(player)
		levels[player] = nil
		standing[player] = nil
		picked[player] = nil
	end)
	Session.onReset(function(player)
		levels[player] = nil
		standing[player] = nil
	end)
	-- L'XP et les ventes changent sans arrêt : les boutons et les niveaux suivent
	Session.onTick(0.2, function()
		for player, data in Session.all() do
			local farm = PlotService.get(player)
			if farm then
				update(farm, data)
				announce(player, data)
				local key = buttonUnder(player, sites[farm.index])
				-- Un seul essai par passage : il faut quitter le bouton pour réessayer
				if key and key ~= standing[player] then
					buy(player, data, farm, key)
				end
				standing[player] = key
			end
		end
	end)
end

return ProgressService
