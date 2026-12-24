-- La pluie : de temps en temps, ou quand un joueur l'offre, elle arrose gratuitement tous les champs du serveur. Le serveur
-- décide et arrose ; chaque appareil dessine la pluie et le ciel gris (attribut « Pluie » de workspace, voir client/Meteo).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Travail = require(ReplicatedStorage.Shared.Travail)
local BienfaitService = require(script.Parent.BienfaitService)
local FieldService = require(script.Parent.FieldService)
local PlotService = require(script.Parent.PlotService)
local Session = require(script.Parent.Session)

local WeatherService = {}

local function water()
	local now = workspace:GetServerTimeNow()
	for player, data in Session.all() do
		local farm = PlotService.get(player)
		if farm then
			local watered = Travail.rain(Config, data, now)
			for _, plot in watered do
				FieldService.repaint(farm, data, plot.p, plot.cells)
			end
			if #watered > 0 then
				Session.changed(player)
			end
		end
	end
end

-- Une averse, prolongée tant qu'un joueur offre la pluie. seconds : sa durée si personne ne l'offre
local function rain(seconds: number)
	workspace:SetAttribute("Pluie", true)
	local left = seconds
	while left > 0 or BienfaitService.raining() do
		left -= task.wait(Config.Rain.interval)
		water()
	end
	workspace:SetAttribute("Pluie", false)
end

function WeatherService.init()
	workspace:SetAttribute("Pluie", false)
	task.spawn(function()
		local dry = Config.Rain.first -- secondes avant la prochaine averse du ciel
		while true do
			dry -= task.wait(1)
			if BienfaitService.raining() then
				rain(0)
			elseif dry <= 0 then
				for player in Session.all() do
					Session.notify(player, "msg_rain", nil, "good")
				end
				rain(Config.Rain.seconds)
				dry = math.random(Config.Rain.pause[1], Config.Rain.pause[2])
			end
		end
	end)
end

return WeatherService
