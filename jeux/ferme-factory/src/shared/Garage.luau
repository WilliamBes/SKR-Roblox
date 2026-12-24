-- Les véhicules du joueur : ceux qu'il a achetés au magasin du village, et qui conduit lequel. Module pur : config = Config,
-- data = sauvegarde.
--
-- data.vehicles[sorte] = true : acheté. Le gyropode, premier de Config.VehicleOrder, est à tout le monde.
-- data.garage : deux places, "player" (ce que conduit le joueur) et "courier" (ce que conduit le livreur ; "" : son vélo de
-- service). now : le véhicule en service, want : celui choisi. Ils diffèrent tant que l'ancien n'est pas rentré et vide
-- (voir settle). swap : la place qui a demandé le dernier échange, et ce qu'elle a laissé à l'autre.
local Progression = require("./Progression")

local Garage = {}

local OTHER = { player = "courier", courier = "player" }

-- Les deux places d'une ferme neuve
function Garage.new(config: any): any
	local first = config.VehicleOrder[1]
	return { now = { player = first, courier = "" }, want = { player = first, courier = "" } }
end

local function rank(config: any, kind: string): number
	return table.find(config.VehicleOrder, kind) or 0
end

function Garage.owns(config: any, data: any, kind: string): boolean
	return kind == config.VehicleOrder[1] or data.vehicles[kind] == true
end

-- Combien de véhicules sont au joueur, et combien il en existe
function Garage.count(config: any, data: any): (number, number)
	local owned = 0
	for _, kind in config.VehicleOrder do
		if Garage.owns(config, data, kind) then
			owned += 1
		end
	end
	return owned, #config.VehicleOrder
end

-- Ce véhicule convient-il à cette place ? Il faut des porte-caisses au livreur.
function Garage.fits(config: any, place: string, kind: string): boolean
	return place ~= "courier" or kind == "" or not config.Vehicles[kind].arms
end

-- Ce que conduit le joueur ("player") ou le livreur ("courier")
function Garage.driven(config: any, data: any, place: string): string
	local kind = data.garage.now[place]
	return if kind == "" then config.Workers.courier.service else kind
end

-- Le meilleur véhicule du joueur, sauf celui-là
local function best(config: any, data: any, except: string): string
	for i = #config.VehicleOrder, 2, -1 do
		local kind = config.VehicleOrder[i]
		if kind ~= except and Garage.owns(config, data, kind) then
			return kind
		end
	end
	return config.VehicleOrder[1]
end

----------------------------------------------------------------------------------------------------
-- Choisir qui conduit quoi

-- Choisit le véhicule d'une place ; kind "" : le livreur reprend son vélo de service. Un véhicule ne sert pas aux deux à la
-- fois : pris à l'autre place, les deux s'échangent. Faux s'il n'est pas au joueur ou ne convient pas.
function Garage.assign(config: any, data: any, place: any, kind: any): boolean
	local other = OTHER[place]
	if not other or type(kind) ~= "string" then
		return false
	end
	local service = kind == "" and place == "courier"
	if not service and not (config.Vehicles[kind] and Garage.owns(config, data, kind) and Garage.fits(config, place, kind)) then
		return false
	end
	local garage = data.garage
	local now, want, swap = garage.now, garage.want, garage.swap
	-- Changer d'avis avant qu'un échange soit fait l'annule : l'autre retrouve son véhicule
	if swap and swap.place == place and (now[place] ~= want[place] or now[other] ~= want[other]) then
		want[place], want[other] = swap.left, want[place]
	end
	garage.swap = nil
	local left = want[place]
	want[place] = kind
	if not service and want[other] == kind then
		garage.swap = { place = place, left = left }
		if other == "player" then
			want.player = if left == "" then best(config, data, kind) else left
		else
			want.courier = if Garage.fits(config, "courier", left) then left else ""
		end
	end
	return true
end

-- Rien sur le véhicule du joueur ? Sans porte-caisses, la caisse est dans ses bras : elle ne compte pas.
function Garage.empty(config: any, data: any): boolean
	local riding = config.Vehicles[data.vehicle]
	return #data.cargo == 0 and (not riding or riding.arms == true or #data.carried == 0)
end

-- Met en service le véhicule choisi pour cette place. À appeler quand l'ancien est rentré et vide. Si l'autre conduit encore
-- celui qu'il faut, le joueur garde le sien et le livreur prend son vélo de service en attendant. Vrai si ça a changé.
function Garage.settle(data: any, place: string): boolean
	local now, kind = data.garage.now, data.garage.want[place]
	if kind ~= "" and now[OTHER[place]] == kind then
		if place == "player" then
			return false
		end
		kind = ""
	end
	if now[place] == kind then
		return false
	end
	now[place] = kind
	return true
end

----------------------------------------------------------------------------------------------------
-- Acheter

-- Ce qui empêche d'acheter ce véhicule : nil si rien, sinon "unknown", "owned", "level" (avec le niveau du personnage
-- demandé) ou "money" (avec le prix)
function Garage.block(config: any, data: any, kind: string): (string?, number?)
	local vehicle = config.Vehicles[kind]
	if not vehicle then
		return "unknown", nil
	elseif Garage.owns(config, data, kind) then
		return "owned", nil
	elseif not Progression.hasLevel(config, data, "player", vehicle.level) then
		return "level", vehicle.level
	elseif data.money < vehicle.price then
		return "money", vehicle.price
	end
	return nil, nil
end

-- Achète un véhicule. Meilleur que celui du joueur, il devient le sien ; l'ancien reste au garage, libre pour le livreur.
function Garage.buy(config: any, data: any, kind: string): boolean
	if Garage.block(config, data, kind) then
		return false
	end
	data.money -= config.Vehicles[kind].price
	data.vehicles[kind] = true
	if rank(config, kind) > rank(config, data.garage.want.player) then
		Garage.assign(config, data, "player", kind)
	end
	return true
end

-- Le meilleur véhicule du joueur que personne ne conduit et qui vaut mieux que celui du livreur ; nil s'il n'y en a pas
function Garage.spare(config: any, data: any): string?
	local want = data.garage.want
	local kind = best(config, data, want.player)
	local mine = if want.courier == "" then config.Workers.courier.service else want.courier
	return if Garage.fits(config, "courier", kind) and rank(config, kind) > rank(config, mine) then kind else nil
end

-- Véhicules que le magasin accepte de vendre en arrivant à ce niveau du personnage
function Garage.unlocked(config: any, data: any, level: number): { string }
	local list = {}
	for _, kind in config.VehicleOrder do
		if config.Vehicles[kind].level == level and not Garage.owns(config, data, kind) then
			table.insert(list, kind)
		end
	end
	return list
end

----------------------------------------------------------------------------------------------------
-- Anciennes sauvegardes

-- Les véhicules se débloquaient un par un dans l'arbre du personnage : tous ceux déjà obtenus restent acquis, le joueur
-- garde le dernier, et le livreur celui d'avant
function Garage.migrate(config: any, data: any)
	local ranks = data.upgrades.player
	local old = ranks and ranks.vehicle
	if old then
		ranks.vehicle = nil
		local last = math.clamp(old + 1, 1, #config.VehicleOrder)
		for i = 2, last do
			data.vehicles[config.VehicleOrder[i]] = true
		end
		Garage.assign(config, data, "player", config.VehicleOrder[last])
		Garage.assign(config, data, "courier", if last > 2 then config.VehicleOrder[last - 1] else "")
		data.garage.now = table.clone(data.garage.want)
	end
end

return Garage
