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
		views[slot] = {}
		StandService.publish(player, {
			owner = player.UserId,
			name = player.DisplayName,
			shelf = data.shelf,
			rebirths = data.rebirths,
			vip = false,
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
	-- Un joueur qui vient d'ouvrir son écran demande tous les stands
	Session.onAction("stands", function(player)
		for slot, view in views do
			Session.send(player, "stand", slot, view)
		end
	end)
	Session.onAction("home", function(player)
		StandService.home(player)
	end)
	Session.onTick(2, function()
		for player, slot in slots do
			local vip = BonusService.has(player, "vip")
			if views[slot].vip ~= vip then
				StandService.publish(player, { vip = vip })
			end
			-- Pour l'étiquette de gain sous chaque jouet
			local data = Session.data(player)
			local mult = if data then Economie.multiplier(Config, data, BonusService.get(player)) else 1
			if views[slot].mult ~= mult then
				StandService.publish(player, { mult = mult })
			end
		end
	end)
	Players.CharacterAutoLoads = false
end

return StandService
