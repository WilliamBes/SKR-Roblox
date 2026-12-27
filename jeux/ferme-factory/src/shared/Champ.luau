-- Cases d'une parcelle. Module pur : l'heure est toujours donnée par l'appelant.
-- Une case : { s = état, r = rareté de la graine, t = heure de maturité, w = arrosée, g = secondes de sa pousse entière, arrosée,
-- c = sa culture, rien pour du blé }.
local Champ = {}

Champ.DIRT = 0
Champ.TILLED = 1
Champ.PLANTED = 2

-- Le grand soleil : de l'heure from à l'heure till, tout pousse pace fois plus vite. Il brille pour tout le serveur : le
-- service de la météo le pose ici, et chaque appareil fait de même pour dessiner les plants. nil : un temps ordinaire.
Champ.sun = nil :: { from: number, till: number, pace: number }?

-- Secondes de pousse ordinaire qui restent, à l'heure now, à un plant mûr à l'heure ripe
function Champ.left(ripe: number, now: number): number
	local sun = Champ.sun
	local sunny = if sun then math.max(0, math.min(ripe, sun.till) - math.max(now, sun.from)) else 0
	return ripe - now + (if sun then sunny * (sun.pace - 1) else 0)
end

-- L'heure à laquelle un plant aura poussé pendant growth secondes ordinaires à partir de now
function Champ.ripeAt(growth: number, now: number): number
	local sun = Champ.sun
	if not sun or now >= sun.till or now + growth <= sun.from then
		return now + growth
	end
	local start = math.max(now, sun.from)
	local rest = growth - (start - now)
	local gained = (sun.till - start) * sun.pace
	return if rest <= gained then start + rest / sun.pace else sun.till + rest - gained
end

function Champ.newPlot(size: number): { any }
	local cells = {}
	for i = 1, size * size do
		cells[i] = { s = Champ.DIRT }
	end
	return cells
end

-- Parcelle d'une ancienne sauvegarde, d'une autre taille : chaque case garde sa place
function Champ.resize(plot: { any }, size: number): { any }
	local old = math.floor(math.sqrt(#plot) + 0.5)
	local cells = Champ.newPlot(size)
	for y = 0, math.min(old, size) - 1 do
		for x = 1, math.min(old, size) do
			cells[y * size + x] = plot[y * old + x]
		end
	end
	return cells
end

function Champ.hoe(cell: any): boolean
	if cell.s ~= Champ.DIRT then
		return false
	end
	cell.s = Champ.TILLED
	return true
end

-- Une graine plantée pousse au ralenti tant qu'elle n'est pas arrosée
function Champ.plant(cell: any, rarity: number, now: number, growSeconds: number, drySlowdown: number, crop: string?): boolean
	if cell.s ~= Champ.TILLED then
		return false
	end
	cell.s = Champ.PLANTED
	cell.r = rarity
	cell.c = crop
	cell.w = false
	cell.g = growSeconds
	cell.t = Champ.ripeAt(growSeconds * drySlowdown, now)
	return true
end

-- Part de sa pousse qu'un plant a déjà faite, de 0 (la graine) à 1 (mûr). grow : ses secondes de pousse entière, arrosé
function Champ.grown(ripe: number, wet: boolean, grow: number, drySlowdown: number, now: number): number
	local whole = if wet then grow else grow * drySlowdown
	return math.clamp(1 - Champ.left(ripe, now) / whole, 0, 1)
end

-- Où en est le dessin d'un plant : son stade (le dernier : mûr) et sa part de ce stade, de 0 à 1. stages : la part de la
-- pousse où chaque stade commence, à partir du deuxième
function Champ.stage(stages: { number }, grown: number): (number, number)
	if grown >= 1 then
		return #stages + 2, 1
	end
	local from = 0
	for i, limit in stages do
		if grown < limit then
			return i, (grown - from) / (limit - from)
		end
		from = limit
	end
	return #stages + 1, (grown - from) / (1 - from)
end

function Champ.isRipe(cell: any, now: number): boolean
	return cell.s == Champ.PLANTED and now >= cell.t
end

function Champ.needsWater(cell: any, now: number): boolean
	return cell.s == Champ.PLANTED and not cell.w and now < cell.t
end

-- Arroser divise la pousse qui reste
function Champ.water(cell: any, now: number, drySlowdown: number): boolean
	if not Champ.needsWater(cell, now) then
		return false
	end
	cell.w = true
	cell.t = Champ.ripeAt(Champ.left(cell.t, now) / drySlowdown, now)
	return true
end

-- Récolte une case mûre : elle redevient de la terre. Renvoie la rareté de la graine, ou nil.
function Champ.harvest(cell: any, now: number): number?
	if not Champ.isRipe(cell, now) then
		return nil
	end
	local rarity = cell.r
	cell.s = Champ.DIRT
	cell.r, cell.t, cell.w, cell.g, cell.c = nil, nil, nil, nil, nil
	return rarity
end

-- Geste que fait le joueur sur une case avec l'outil en main ("hoe", "seed" ou "can") :
-- "harvest", "hoe", "plant", "water", ou nil s'il n'y a rien à faire. Une case mûre se récolte
-- quel que soit l'outil.
function Champ.action(cell: any, tool: string, now: number): string?
	if Champ.isRipe(cell, now) then
		return "harvest"
	elseif tool == "hoe" and cell.s == Champ.DIRT then
		return "hoe"
	elseif tool == "seed" and cell.s == Champ.TILLED then
		return "plant"
	elseif tool == "can" and Champ.needsWater(cell, now) then
		return "water"
	end
	return nil
end

-- Cases d'un carré de côté width autour de la case index, gardé à l'intérieur de la parcelle
function Champ.area(index: number, size: number, width: number): { number }
	local x = (index - 1) % size
	local y = (index - 1) // size
	local startX = math.clamp(x - (width - 1) // 2, 0, size - width)
	local startY = math.clamp(y - (width - 1) // 2, 0, size - width)
	local cells = {}
	for dy = 0, width - 1 do
		for dx = 0, width - 1 do
			table.insert(cells, (startY + dy) * size + startX + dx + 1)
		end
	end
	return cells
end

-- Carrés de côté width qui pavent la parcelle : les cases de celui qui contient index. Le dernier de chaque
-- rangée recule pour rester dans la parcelle.
function Champ.block(index: number, size: number, width: number): { number }
	local x = math.min((index - 1) % size // width * width, size - width)
	local y = math.min((index - 1) // size // width * width, size - width)
	local cells = {}
	for dy = 0, width - 1 do
		for dx = 0, width - 1 do
			table.insert(cells, (y + dy) * size + x + dx + 1)
		end
	end
	return cells
end

-- Case à visiter en k-ième position quand on parcourt la parcelle en serpentin : un rang dans un sens,
-- le suivant dans l'autre, pour que deux cases à la suite soient toujours voisines
function Champ.serpentine(k: number, size: number): number
	local row = (k - 1) // size
	local column = (k - 1) % size
	if row % 2 == 1 then
		column = size - 1 - column
	end
	return row * size + column + 1
end

-- Cette case attend-elle ce geste : "harvest", "water", "plant" ou "hoe" ?
function Champ.wants(cell: any, action: string, now: number): boolean
	if action == "harvest" then
		return Champ.isRipe(cell, now)
	elseif action == "water" then
		return Champ.needsWater(cell, now)
	end
	return cell.s == (if action == "plant" then Champ.TILLED else Champ.DIRT)
end

-- Prochain travail du fermier : récolter, arroser, planter puis labourer.
-- can : { harvest, water, plant }, ce que la ferme permet en ce moment, et piped : parcelles que les tuyaux
-- arrosent, de la première à celle-ci (aucune par défaut). Il n'a rien à y arroser.
-- can.refuses(case, parcelle, geste) : ce qu'il ne peut pas faire là, bien qu'il le puisse ailleurs (aucun par défaut).
-- current : parcelle où il se trouve. Il y finit ce qu'il peut faire avant d'en changer.
-- last : son dernier geste { p, index, action }. Il le continue jusqu'au bout du rang avant d'en changer.
-- band : rangs travaillés ensemble, quand un geste couvre plusieurs cases (1 par défaut).
-- Renvoie la parcelle, la case et le geste, ou nil s'il n'y a rien à faire.
function Champ.nextTask(plots: { { any } }, now: number, can: any, current: number?, last: any, band: number?): (number?, number?, string?)
	local piped = can.piped or 0
	local tasks: { { name: string, allowed: boolean } } = {
		{ name = "harvest", allowed = can.harvest },
		{ name = "water", allowed = can.water },
		{ name = "plant", allowed = can.plant },
		{ name = "hoe", allowed = can.plant },
	}
	local function waits(cell: any, p: number, action: string): boolean
		return (action ~= "water" or p > piped) and Champ.wants(cell, action, now) and not (can.refuses and can.refuses(cell, p, action))
	end
	if last and plots[last.p] then
		for _, task in tasks do
			if task.name ~= last.action or not task.allowed then
				continue
			end
			local cells = plots[last.p]
			local size = math.floor(math.sqrt(#cells) + 0.5)
			local wide = (band or 1) * size
			local first = (last.index - 1) // wide * wide
			for k = first + 1, math.min(first + wide, #cells) do
				local i = Champ.serpentine(k, size)
				if waits(cells[i], last.p, task.name) then
					return last.p, i, task.name
				end
			end
		end
	end
	local order = {}
	if current and plots[current] then
		table.insert(order, { current })
	end
	local others = {}
	for p in plots do
		if p ~= current then
			table.insert(others, p)
		end
	end
	table.insert(order, others)
	for _, group in order do
		for _, task in tasks do
			if not task.allowed then
				continue
			end
			for _, p in group do
				local cells = plots[p]
				local size = math.floor(math.sqrt(#cells) + 0.5)
				for k = 1, #cells do
					local i = Champ.serpentine(k, size)
					if waits(cells[i], p, task.name) then
						return p, i, task.name
					end
				end
			end
		end
	end
	return nil, nil, nil
end

return Champ
