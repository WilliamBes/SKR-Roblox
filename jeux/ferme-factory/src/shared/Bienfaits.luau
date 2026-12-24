-- Les boosts de serveur : un joueur paie, tout le serveur en profite. Module pur : config = Config, data = sauvegarde de
-- l'acheteur, by = son numéro.
--
-- Le temps payé reste dans la sauvegarde de l'acheteur (data.serverBoosts) et n'y diminue que pendant qu'il en profite : si
-- le serveur ferme avant la fin, il retrouve le reste et peut le relancer. Parti avant, le boost continue pour les autres.
local Bienfaits = {}

type Share = { by: number, name: string, left: number }
-- running[sorte] : la file des parts en cours sur ce serveur, seule la première s'écoule. used[acheteur][sorte] : ce que les
-- autres ont utilisé en son absence, décompté s'il revient ici
export type Server = { running: { [string]: { Share } }, used: { [number]: { [string]: number } } }

function Bienfaits.new(): Server
	return { running = {}, used = {} }
end

-- Retire des secondes à la réserve de l'acheteur ; moins d'une seconde ne vaut plus rien
local function spend(data: any, kind: string, seconds: number)
	local left = (data.serverBoosts[kind] or 0) - seconds
	data.serverBoosts[kind] = if left >= 1 then left else nil
end

local function shareOf(server: Server, kind: string, by: number): Share?
	local queue: { Share } = server.running[kind] or {}
	for _, share in queue do
		if share.by == by then
			return share
		end
	end
	return nil
end

-- Range un boost payé dans la sauvegarde de l'acheteur, et le compte pour son titre. Le premier met ce titre en avant, si le
-- joueur n'en montre aucun.
function Bienfaits.buy(config: any, data: any, kind: string)
	data.serverBoosts[kind] = (data.serverBoosts[kind] or 0) + config.ServerBoosts[kind].seconds
	data.given += 1
	if data.given == 1 and data.title == "" then
		data.title = config.GiverTitle
	end
end

-- L'acheteur arrive : ce que ce serveur a utilisé sans lui est décompté
function Bienfaits.back(server: Server, data: any, by: number)
	local used: { [string]: number } = server.used[by] or {}
	for kind, seconds in used do
		spend(data, kind, seconds)
	end
	server.used[by] = nil
end

-- Le temps qu'il a payé et peut lancer ici
function Bienfaits.waiting(server: Server, data: any, kind: string, by: number): number
	return if shareOf(server, kind, by) then 0 else data.serverBoosts[kind] or 0
end

-- Lance tout le temps qu'il a payé, à la suite de ce qui est déjà en cours. Renvoie faux s'il n'a rien.
function Bienfaits.launch(server: Server, data: any, kind: string, by: number, name: string): boolean
	local left = data.serverBoosts[kind] or 0
	if left <= 0 then
		return false
	end
	local share = shareOf(server, kind, by)
	if share then
		share.left = math.max(share.left, left) -- un nouvel achat s'ajoute à ce qui lui restait
	else
		server.running[kind] = server.running[kind] or {}
		table.insert(server.running[kind], { by = by, name = name, left = left })
	end
	return true
end

-- Le temps passe. buyer(numéro) : la sauvegarde de l'acheteur s'il est là. Renvoie vrai si un boost vient de finir.
function Bienfaits.tick(server: Server, seconds: number, buyer: (number) -> any): boolean
	local ended = false
	for kind, queue in server.running do
		local rest = seconds
		while rest > 0 and queue[1] do
			local share = queue[1]
			local spent = math.min(rest, share.left)
			share.left -= spent
			rest -= spent
			local data = buyer(share.by)
			if data then
				spend(data, kind, spent)
			else
				local used = server.used[share.by] or {}
				used[kind] = (used[kind] or 0) + spent
				server.used[share.by] = used
			end
			if share.left <= 0 then
				table.remove(queue, 1)
			end
		end
		if #queue == 0 then
			server.running[kind] = nil
			ended = true
		end
	end
	return ended
end

-- Ce que les boosts en cours multiplient : { [effet] = multiplicateur }. Deux boosts sur le même effet s'ajoutent.
function Bienfaits.effects(config: any, server: Server): { [string]: number }
	local total = {}
	for kind in server.running do
		for effect, factor in config.ServerBoosts[kind].effects do
			total[effect] = (total[effect] or 1) + factor - 1
		end
	end
	return total
end

-- Pour l'écran : les boosts en cours, avec le temps qui reste et ceux qui les offrent
function Bienfaits.list(config: any, server: Server): { { kind: string, left: number, names: { string } } }
	local list = {}
	for _, kind in config.ServerBoostOrder do
		local queue = server.running[kind]
		if queue then
			local left, names = 0, {}
			for _, share in queue do
				left += share.left
				table.insert(names, share.name)
			end
			table.insert(list, { kind = kind, left = left, names = names })
		end
	end
	return list
end

return Bienfaits
