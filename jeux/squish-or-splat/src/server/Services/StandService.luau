-- Attribue un stand à chaque joueur et raconte à tous ce qui s'y passe. Les clients dessinent (client/Stands).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Carte = require(ReplicatedStorage.Shared.Carte)
local Economie = require(ReplicatedStorage.Shared.Economie)
local BonusService = require(script.Parent.BonusService)
local Session = require(script.Parent.Session)

local StandService = {}

local owners: { [number]: Player } = {}
local slots: { [Player]: number } = {}
local views: { [number]: any } = {} -- dernier état public de chaque stand, pour ceux qui arrivent

function StandService.slot(player: Player): number?
	return slots[player]
end

function StandService.owner(slot: number): Player?
	return owners[slot]
end

function StandService.near(player: Player, slot: number, reach: number): boolean
	return Session.near(player, Carte.stand(slot).Position, reach)
end

-- Publie des champs du stand : étagère, blocs, presse, jouet en cours. nil laisse le champ tel quel, false l'efface.
function StandService.publish(player: Player, fields: { [string]: any })
	local slot = slots[player]
	if not slot then
		return
	end
	for key, value in fields do
		views[slot][key] = value
	end
	Session.broadcast("stand", slot, fields)
end

-- Ce qui s'anime une fois : pression, éclatement, rangement
function StandService.animate(player: Player, kind: string, info: any)
	local slot = slots[player]
	if slot then
		Session.broadcast("anim", slot, kind, info)
	end
end

-- Republie ce qui dépend des passes, des amis et des améliorations, s'il a changé
function StandService.refresh(player: Player)
	local slot, data = slots[player], Session.data(player)
	if not slot or not data then
		return
	end
	local bonus = BonusService.get(player)
	local now = {
		vip = BonusService.has(player, "vip"),
		mult = Economie.multiplier(Config, data, bonus), -- pour l'étiquette de gain sous chaque jouet
		slots = Economie.slots(Config, data, bonus), -- places ouvertes de l'étagère
	}
	for key, value in now :: { [string]: any } do
		if views[slot][key] ~= value then
			StandService.publish(player, { [key] = value })
		end
	end
end

local function spawnAt(player: Player, character: Model)
	local slot = slots[player]
	if slot then
		character:PivotTo(Carte.spawn(slot))
	end
end

function StandService.home(player: Player)
	if player.Character then
		spawnAt(player, player.Character)
	end
end

function StandService.init()
	Session.onJoin(function(player, data)
		for slot = 1, Config.MaxPlayers do
			if not owners[slot] then
				owners[slot] = player
				slots[player] = slot
				break
			end
		end
		local slot = slots[player]
		if not slot then
			return
		end
		player:SetAttribute("Stand", slot)
		-- Les stands déjà là. Envoyés d'ici et non à la demande de l'écran : elle arrivait avant la fin du chargement
		-- de la sauvegarde, et le nouveau venu ne voyait jamais les blocs ni les jouets des autres.
		for other, view in views do
			Session.send(player, "stand", other, view)
		end
		views[slot] = {}
		StandService.publish(player, {
			owner = player.UserId,
			name = player.DisplayName,
			shelf = data.shelf,
			rebirths = data.rebirths,
			vip = false,
			slots = Economie.slots(Config, data, BonusService.get(player)),
		})
		player.CharacterAdded:Connect(function(character)
			character:WaitForChild("HumanoidRootPart", 10)
			task.wait()
			spawnAt(player, character)
		end)
	end)
	Session.onLeave(function(player)
		local slot = slots[player]
		if slot then
			slots[player] = nil
			owners[slot] = nil
			views[slot] = nil
			Session.broadcast("stand", slot, { owner = 0 })
		end
	end)
	Session.onAction("home", function(player)
		StandService.home(player)
	end)
	Session.onTick(2, function()
		for player in slots do
			StandService.refresh(player)
		end
	end)
	Players.CharacterAutoLoads = false
end

return StandService
