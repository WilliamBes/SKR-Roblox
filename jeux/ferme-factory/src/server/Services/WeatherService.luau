-- La météo du serveur, la même pour tous. La pluie, de temps en temps ou quand un joueur l'offre, arrose gratuitement tous les
-- champs. Le grand soleil, en plein jour, fait pousser plus vite tout ce qui est planté. Le serveur décide et prévient ;
-- chaque appareil dessine le ciel, les gouttes et la lumière d'après les attributs de workspace : « Pluie », vrai tant qu'il
-- pleut ; « Averse » et « Soleil », l'heure où finissent l'averse du ciel et le grand soleil (0 : il n'y en a pas eu).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Champ = require(ReplicatedStorage.Shared.Champ)
local Config = require(ReplicatedStorage.Shared.Config)
local Journee = require(ReplicatedStorage.Shared.Journee)
local Travail = require(ReplicatedStorage.Shared.Travail)
local BienfaitService = require(script.Parent.BienfaitService)
local FieldService = require(script.Parent.FieldService)
local PlotService = require(script.Parent.PlotService)
local Session = require(script.Parent.Session)

local WeatherService = {}

-- change(sauvegarde, heure) touche les champs d'un joueur et renvoie { { p, cells } } : ces cases sont redessinées
local function everywhere(change: (any, number) -> { any })
	local now = workspace:GetServerTimeNow()
	for player, data in Session.all() do
		local farm = PlotService.get(player)
		if farm then
			local touched = change(data, now)
			for _, plot in touched do
				FieldService.repaint(farm, data, plot.p, plot.cells)
			end
			if #touched > 0 then
				Session.changed(player)
			end
		end
	end
end

-- Une averse, prolongée tant qu'un joueur offre la pluie. seconds : sa durée si personne ne l'offre
local function rain(seconds: number)
	workspace:SetAttribute("Averse", if seconds > 0 then workspace:GetServerTimeNow() + seconds else 0)
	workspace:SetAttribute("Pluie", true)
	local left = seconds
	while left > 0 or BienfaitService.raining() do
		left -= task.wait(Config.Rain.interval)
		everywhere(function(data, now)
			return Travail.rain(Config, data, now)
		end)
	end
	workspace:SetAttribute("Pluie", false)
end

-- Le grand soleil se lève. Son heure de fin est connue d'avance : chaque plant reçoit une seule fois sa nouvelle heure de
-- récolte, au lieu d'être poussé un peu à chaque instant
local function shine()
	local now = workspace:GetServerTimeNow()
	local till = now + Config.Sun.seconds
	Champ.sun = { from = now, till = till, pace = Config.Sun.pace }
	workspace:SetAttribute("Soleil", till)
	everywhere(Travail.sunrise)
end

function WeatherService.init()
	workspace:SetAttribute("Pluie", false)
	workspace:SetAttribute("Averse", 0)
	workspace:SetAttribute("Soleil", 0)
	local at = Journee.new(Config)
	-- Fera-t-il plein jour pendant tout le grand soleil ?
	local function daylight(): boolean
		local opened = workspace:GetServerTimeNow() - (workspace:GetAttribute("Ouverture") :: number? or 0)
		local _, first = at(opened)
		local _, last = at(opened + Config.Sun.seconds)
		return first.lamps == 0 and last.lamps == 0
	end
	task.spawn(function()
		local dry, grey = Config.Rain.first, Config.Sun.first -- secondes avant la prochaine averse, avant le prochain soleil
		while true do
			local seconds = task.wait(1)
			dry -= seconds
			grey -= seconds
			if BienfaitService.raining() then
				rain(0)
				grey = math.max(grey, Config.WeatherGap)
			elseif dry <= 0 then
				Session.broadcast("weather", "rain")
				rain(Config.Rain.seconds)
				dry = math.random(Config.Rain.pause[1], Config.Rain.pause[2])
				grey = math.max(grey, Config.WeatherGap)
			elseif grey <= 0 and daylight() then
				Session.broadcast("weather", "sun")
				shine()
				grey = Config.Sun.seconds + math.random(Config.Sun.pause[1], Config.Sun.pause[2])
				dry = math.max(dry, Config.Sun.seconds + Config.WeatherGap)
			end
		end
	end)
end

return WeatherService
