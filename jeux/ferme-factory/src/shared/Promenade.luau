-- L'emploi du temps des villageois (voir Config.Villagers) : où chacun se trouve et ce qu'il fait à une seconde donnée du jour.
-- Tout se déduit de l'heure du serveur : chaque appareil voit les mêmes promeneurs au même endroit, sans un message.
-- Calcul pur, testé dans tests/Promenade.test.luau ; affiché par client/Villageois.
local Plan = require("./Plan")

local Promenade = {}

local STEP = 0.5 -- studs entre deux relevés de la hauteur du sol

-- Un moment : de from à to, en secondes depuis le début de sa boucle, il va tout droit d'un point à l'autre, ou reste où il est.
-- yaw : son cap, en radians ; seat : le banc où il s'assoit (voir Config.Map.benches), et side, sa place dessus
export type Moment = {
	from: number,
	to: number,
	x0: number,
	z0: number,
	x1: number,
	z1: number,
	y: number,
	yaw: number,
	act: string,
	moving: boolean,
	seat: number?,
	side: number?,
}
export type Emploi = { moments: { Moment }, start: number, loop: number, times: number, cycle: number }

local function cap(dx: number, dz: number): number
	return math.atan2(-dx, -dz)
end

-- Place d'un banc de la place, et le cap de qui s'y assoit : il regarde la fontaine. along : studs depuis son milieu ; ahead :
-- tant de studs devant lui
function Promenade.banc(config: any, number: number, along: number, ahead: number): (number, number, number)
	local bench = config.Map.benches[number]
	local angle, reach = math.rad(bench[1]), bench[2] - ahead
	local x, z = math.sin(angle) * reach + math.cos(angle) * along, -math.cos(angle) * reach + math.sin(angle) * along
	return x, z, cap(-math.sin(angle), math.cos(angle))
end

-- La journée d'un villageois. cycle : durée du jour et de la nuit, en secondes
function Promenade.new(config: any, person: any, cycle: number): Emploi
	local settings = config.Villagers
	local moments: { Moment } = {}
	local clock = 0
	local house = Plan.maison(config, person.home)
	local door, gate = house.path[1], house.path[2]
	-- Il sort de derrière sa porte, et y rentre
	local inside = { door[1] - house.front[1] * settings.inside, door[2] - house.front[2] * settings.inside }
	local x, z = inside[1], inside[2]
	local yaw = cap(house.front[1], house.front[2])

	local function add(to: number, nx: number, nz: number, y: number, act: string, moving: boolean): Moment
		local moment: Moment = { from = clock, to = to, x0 = x, z0 = z, x1 = nx, z1 = nz, y = y, yaw = yaw, act = act, moving = moving }
		table.insert(moments, moment)
		clock, x, z = to, nx, nz
		return moment
	end

	-- Marche tout droit jusqu'à (tx, tz) : un moment par hauteur de sol, pour monter sur les trottoirs et en descendre
	local function walk(tx: number, tz: number, run: boolean?)
		local dx, dz = tx - x, tz - z
		local length = math.sqrt(dx * dx + dz * dz)
		if length < 0.05 then
			return
		end
		local pace = (if run then settings.run else settings.walk) * (person.pace or 1)
		yaw = cap(dx, dz)
		local ox, oz, done = x, z, 0
		local ground = Plan.solVillage(config, x, z)
		for i = 1, math.ceil(length / STEP) do
			local reach = math.min(length, i * STEP)
			local here = Plan.solVillage(config, ox + dx / length * reach, oz + dz / length * reach)
			if here ~= ground or reach == length then
				add(clock + (reach - done) / pace, ox + dx / length * reach, oz + dz / length * reach, ground, if run then "run" else "stroll", true)
				ground, done = here, reach
			end
		end
	end

	walk(door[1], door[2])
	walk(gate[1], gate[2])
	for _, step in person.steps do
		for _, point in step.by or {} do
			walk(point[1], point[2], step.run)
		end
		if step.act then
			local seat, side = step.bench, step.side or 1
			local sx, sz = x, z
			if seat then
				local along = side * (person.aside or settings.bench.aside)
				local fx, fz = Promenade.banc(config, seat, along, settings.bench.front)
				walk(fx, fz)
				sx, sz, yaw = Promenade.banc(config, seat, along, 0)
			elseif step.look then
				yaw = cap(step.look[1] - x, step.look[2] - z)
			end
			local ground = Plan.solVillage(config, x, z)
			local ox, oz = x, z
			x, z = sx, sz
			local moment = add(step.till or clock + step.seconds, sx, sz, ground, step.act, false)
			moment.seat, moment.side = seat, if seat then side else nil
			x, z = ox, oz
		end
	end
	walk(gate[1], gate[2])
	walk(door[1], door[2])
	walk(inside[1], inside[2])
	return { moments = moments, start = person.from or settings.from, loop = settings.loop, times = person.times or settings.times, cycle = cycle }
end

-- Le moment en cours à tant de secondes de la journée, et où il en est ; rien quand il est chez lui
function Promenade.at(day: Emploi, seconds: number): (Moment?, number, number)
	local since = (seconds - day.start) % day.cycle
	if since >= day.loop * day.times then
		return nil, 0, 0
	end
	since %= day.loop
	local moments = day.moments
	local low, high = 1, #moments
	if since >= moments[high].to then
		return nil, 0, 0
	end
	while low < high do
		local middle = (low + high) // 2
		if since < moments[middle].to then
			high = middle
		else
			low = middle + 1
		end
	end
	local moment = moments[low]
	local t = (since - moment.from) / (moment.to - moment.from)
	return moment, moment.x0 + (moment.x1 - moment.x0) * t, moment.z0 + (moment.z1 - moment.z0) * t
end

return Promenade
