-- La boutique de blocs : débloquer un bloc avec l'argent du jeu, couper ou rallumer les siens. Règles dans shared/Blocs.
-- Les blocs vendus en Robux passent par ShopService, comme tous les passes.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Blocs = require(ReplicatedStorage.Shared.Blocs)
local Config = require(ReplicatedStorage.Shared.Config)
local BonusService = require(script.Parent.BonusService)
local Session = require(script.Parent.Session)
local StatsService = require(script.Parent.StatsService)

local BlockService = {}

function BlockService.init()
	Session.onAction("blockUnlock", function(player, data, kind)
		local price = Blocs.unlock(Config, data, kind)
		if price then
			StatsService.spend(player, price, data.money, "block_" .. kind)
			Session.send(player, "blockUnlocked", kind)
			Session.changed(player)
		end
	end)
	Session.onAction("blockToggle", function(player, data, kind)
		if Blocs.toggle(Config, data, kind, BonusService.blocks(player)) then
			Session.changed(player)
		end
	end)
end

return BlockService
