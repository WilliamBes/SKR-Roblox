-- La pluie : de temps en temps, elle arrose gratuitement tous les champs du serveur. Le serveur décide et arrose ;
-- chaque appareil dessine la pluie et le ciel gris (attribut « Pluie » de workspace, voir client/Meteo).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Travail = require(ReplicatedStorage.Shared.Travail)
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

local function rain()
	workspace:SetAttribute("Pluie", true)
	for player in Session.all() do
		Session.notify(player, "msg_rain", nil, "good")
	end
	local left = Config.Rain.seconds
	while left > 0 do
		task.wait(Config.Rain.interval)
		left -= Config.Rain.interval
		water()
	end
	workspace:SetAttribute("Pluie", false)
end

function WeatherService.init()
	workspace:SetAttribute("Pluie", false)
	task.spawn(function()
		task.wait(Config.Rain.first)
		while true do
			rain()
			task.wait(math.random(Config.Rain.pause[1], Config.Rain.pause[2]))
		end
	end)
end

return WeatherService
