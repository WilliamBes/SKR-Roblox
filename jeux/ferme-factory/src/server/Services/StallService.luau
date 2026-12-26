-- L'étal de chaque ferme : il vend un peu de ce qui est au stockage, tant que son joueur est là. PlotService le construit ; ici, on
-- vend, et on note sur l'étal ce qui vient de partir (voir client/Etal).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Etal = require(ReplicatedStorage.Shared.Etal)
local PlotService = require(script.Parent.PlotService)
local Session = require(script.Parent.Session)
local StatsService = require(script.Parent.StatsService)

local StallService = {}

function StallService.init()
	Session.onTick(Config.Stall.every, function()
		for player, data in Session.all() do
			local farm = PlotService.get(player)
			if not farm or not data.owned.stall then
				continue
			end
			local before = data.money
			local amount = Etal.sell(Config, data)
			local builds = farm.folder:FindFirstChild("Batiments")
			local model = builds and builds:FindFirstChild("Etal")
			local top = model and model:FindFirstChild("Haut")
			if top then
				top:SetAttribute("Gain", amount)
				top:SetAttribute("Vente", workspace:GetServerTimeNow())
				top:AddTag("Etal")
			end
			if amount > 0 then
				StatsService.sale(player, data, before, "StallSale")
				Session.changed(player)
			end
		end
	end)
end

return StallService
