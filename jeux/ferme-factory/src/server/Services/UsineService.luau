-- Le panneau d'affichage de l'usine et le voyant de chaque bâtiment, que PlotService construit : ici, on regarde ce qui tourne, on
-- mesure la production par minute, et on l'écrit dessus (voir shared/Usine ; l'écran est dessiné par client/PanneauUsine).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Progression = require(ReplicatedStorage.Shared.Progression)
local Usine = require(ReplicatedStorage.Shared.Usine)
local Bloc = require(script.Parent.Parent.Modeles.Bloc)
local FarmerService = require(script.Parent.FarmerService)
local PlotService = require(script.Parent.PlotService)
local Session = require(script.Parent.Session)

local UsineService = {}

local COLORS: { [string]: Color3 } = {}
for state, color in Config.Factory.lights do
	COLORS[state] = Bloc.rgb(color)
end

-- shown : l'état montré de chaque bâtiment ; stopped : depuis quand il est arrêté ; ouverte : le panneau est déjà là
type Suivi = { releves: { any }, shown: { [string]: Usine.Arret }, stopped: { [string]: number }, ouverte: boolean }

local suivis: { [Player]: Suivi } = {}

local function poser(instance: Instance, name: string, value: any)
	if instance:GetAttribute(name) ~= value then
		instance:SetAttribute(name, value)
	end
end

local function allumer(model: Instance?, state: string)
	local globe = model and model:FindFirstChild("Ampoule")
	if globe and globe:IsA("BasePart") and globe.Color ~= COLORS[state] then
		globe.Color = COLORS[state]
	end
end

local function modele(farm: PlotService.Farm, key: string): Instance?
	local built = farm.builds[key]
	return if built then built.model else nil
end

-- L'état de chaque bâtiment. Une petite pause entre deux fournées ne se montre pas ; une reprise, tout de suite
local function regarder(farm: PlotService.Farm, data: any, suivi: Suivi, now: number): { [string]: Usine.Arret }
	local fermier = FarmerService.blocage(farm)
	local shown = {}
	for _, key in Usine.batiments(Config, data) do
		local arret = Usine.arret(Config, data, key, fermier)
		local before = suivi.shown[key]
		if arret.state == "run" then
			suivi.stopped[key] = nil
		else
			local since = suivi.stopped[key] or now
			suivi.stopped[key] = since
			if before and before.state == "run" and now - since < Config.Factory.patience then
				arret = before
			end
		end
		shown[key] = arret
	end
	suivi.shown = shown
	return shown
end

local function ecrire(farm: PlotService.Farm, data: any, suivi: Suivi, now: number)
	local arrets = regarder(farm, data, suivi, now)
	local rates = Usine.cadence(Config, suivi.releves, data.made, now)
	local lines, total, worst = {}, 0, "run"
	for _, key in Usine.batiments(Config, data) do
		local arret = arrets[key]
		allumer(modele(farm, "voyant" .. key), arret.state)
		if arret.state == "full" or worst == "run" then
			worst = arret.state
		end
		if key == "barn" then
			-- Elle ne produit rien : ses caisses, et combien elle en tient
			table.insert(lines, `barn;{arret.state};;{#data.barn} / {Progression.value(Config, data, "barn", "capacity")}`)
			continue
		end
		local rate = if rates then rates[key] or 0 else -1
		total += math.max(rate, 0)
		table.insert(lines, `{key};{arret.state};{arret.lack or ""};{rate}`)
	end
	local board = modele(farm, "tableau")
	local screen = board and board:FindFirstChild("Ecran")
	if not screen then
		return
	end
	allumer(board, worst)
	local tip = Usine.conseil(Config, data, arrets)
	poser(screen, "Lignes", table.concat(lines, "|"))
	poser(screen, "Total", if rates then total else -1)
	poser(screen, "Conseil", table.concat({ tip.key, table.unpack(tip.args) }, ";"))
end

local function oublier(player: Player)
	suivis[player] = nil
end

function UsineService.init()
	Session.onLeave(oublier)
	Session.onReset(oublier)
	Session.onTick(Config.Factory.every, function()
		local now = os.clock()
		for player, data in Session.all() do
			local farm = PlotService.get(player)
			if not farm then
				continue
			end
			local ouverte = Usine.ouverte(Config, data)
			local suivi = suivis[player]
			if not suivi then
				-- À l'arrivée, un panneau déjà gagné ne s'annonce pas
				suivi = { releves = {}, shown = {}, stopped = {}, ouverte = ouverte }
				suivis[player] = suivi
			end
			if ouverte and not suivi.ouverte then
				Session.notify(player, "msg_factory", nil, "good")
			end
			suivi.ouverte = ouverte
			if ouverte then
				ecrire(farm, data, suivi, now)
			end
		end
	end)
end

return UsineService
