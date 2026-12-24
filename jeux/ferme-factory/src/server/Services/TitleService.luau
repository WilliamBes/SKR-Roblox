-- Les titres au-dessus des personnages. Le serveur garde le choix de chacun et le montre à tous par deux attributs du joueur :
-- « Titre » (sa clé, "" pour aucun) et « Offerts » (ses boosts de serveur). Chaque appareil les dessine (voir client/Titres).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Titres = require(ReplicatedStorage.Shared.Titres)
local Session = require(script.Parent.Session)

local TitleService = {}

-- À appeler quand le titre ou le nombre de boosts offerts change
function TitleService.show(player: Player, data: any)
	player:SetAttribute("Titre", data.title)
	player:SetAttribute("Offerts", data.given)
end

function TitleService.init()
	Session.onJoin(TitleService.show)
	Session.onReset(TitleService.show)
	Session.onAction("title", function(player, data, key)
		if Titres.choose(Config, data, key) then
			TitleService.show(player, data)
			Session.changed(player)
		end
	end)
end

return TitleService
