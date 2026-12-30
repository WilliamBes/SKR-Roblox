-- Les blocs ordinaires d'un joueur : ceux du départ, ceux qu'il débloque dans la boutique de blocs (rebirths et argent du
-- jeu) et ceux qui viennent d'un pass. Module pur. Il peut en couper, tant qu'il en garde Config.BlockMin.
-- data.myBlocks = { owned = { [genre] = true }, off = { [genre] = true } }
-- passes : passes qui agissent (vide pour un joueur que Roblox restreint, car un bloc contient un tirage)
local Blocs = {}

type Passes = { [string]: boolean }?

function Blocs.owns(config: any, data: any, kind: string, passes: Passes): boolean
	local info = config.Blocks[kind]
	if info.pass then
		return passes ~= nil and passes[info.pass] == true
	end
	return info.unlock == nil or data.myBlocks.owned[kind] == true
end

-- Genres allumés, dans l'ordre de Config.BlockOrder. Un pass disparu peut en laisser trop peu : ceux du départ reviennent.
function Blocs.pool(config: any, data: any, passes: Passes): { string }
	local list = {}
	for _, kind in config.BlockOrder do
		if Blocs.owns(config, data, kind, passes) and not data.myBlocks.off[kind] then
			table.insert(list, kind)
		end
	end
	for _, kind in config.BlockOrder do
		if #list >= config.BlockMin then
			break
		end
		if not table.find(list, kind) and Blocs.owns(config, data, kind, passes) then
			table.insert(list, kind)
		end
	end
	return list
end

function Blocs.isOn(config: any, data: any, kind: string, passes: Passes): boolean
	return table.find(Blocs.pool(config, data, passes), kind) ~= nil
end

-- Coupe ou rallume un bloc. Renvoie false s'il n'est pas à lui, ou s'il en resterait trop peu.
function Blocs.toggle(config: any, data: any, kind: any, passes: Passes): boolean
	if type(kind) ~= "string" or not table.find(config.BlockOrder, kind) or not Blocs.owns(config, data, kind, passes) then
		return false
	end
	if not Blocs.isOn(config, data, kind, passes) then
		data.myBlocks.off[kind] = nil
		return true
	end
	if #Blocs.pool(config, data, passes) <= config.BlockMin then
		return false
	end
	data.myBlocks.off[kind] = true
	return true
end

-- Prix en argent du jeu d'un bloc que le joueur peut débloquer maintenant ; nil s'il l'a déjà, s'il se vend autrement
-- ou s'il manque des rebirths
function Blocs.price(config: any, data: any, kind: any): number?
	local info = if type(kind) == "string" then config.Blocks[kind] else nil
	if not info or not info.unlock or data.myBlocks.owned[kind] or data.rebirths < info.unlock.rebirths then
		return nil
	end
	return info.unlock.cost
end

-- Débloque un bloc pour toujours et le sert au prochain tour. Renvoie son prix, nil si c'est refusé.
function Blocs.unlock(config: any, data: any, kind: any): number?
	local price = Blocs.price(config, data, kind)
	if not price or data.money < price then
		return nil
	end
	data.money -= price
	data.myBlocks.owned[kind] = true
	data.myBlocks.off[kind] = nil
	table.insert(data.gifts, 1, kind)
	return price
end

-- Un bloc est-il à portée tout de suite ?
function Blocs.affordable(config: any, data: any): boolean
	for _, kind in config.BlockOrder do
		local price = Blocs.price(config, data, kind)
		if price and data.money >= price then
			return true
		end
	end
	return false
end

-- Le socle devant lequel se tient le joueur : parmi ceux à portée (near), le plus proche, en préférant celui qu'il regarde.
-- places : { x, z } de chaque socle ; look : direction du joueur, au sol ; turn : studs ajoutés à un socle dans son dos
function Blocs.facing(places: { { x: number, z: number } }, x: number, z: number, look: { x: number, z: number }, near: number, turn: number): number?
	local best: number?, score = nil, math.huge
	for i, place in places do
		local dx, dz = place.x - x, place.z - z
		local distance = math.sqrt(dx * dx + dz * dz)
		if distance < near then
			local ahead = if distance > 0.01 then (dx * look.x + dz * look.z) / distance else 1
			local value = distance + turn * (1 - ahead) / 2
			if value < score then
				best, score = i, value
			end
		end
	end
	return best
end

return Blocs
