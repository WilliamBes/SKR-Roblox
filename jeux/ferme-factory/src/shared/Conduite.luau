-- La conduite d'un véhicule : ce que le moteur, les freins et le guidon font de la direction voulue
-- par le joueur. Module pur, commun à tous les véhicules : car = leurs réglages (Config.Vehicles).
-- speed : vitesse vers l'avant (négative en marche arrière). angle : de l'avant du véhicule vers la
-- direction voulue, en radians, positif à gauche. push : force du joystick, de 0 à 1.
local Conduite = {}

local DEAD = 0.1 -- joystick au repos

-- Ramène un angle entre -pi et pi
function Conduite.angle(angle: number): number
	return (angle + math.pi) % (2 * math.pi) - math.pi
end

-- Renvoie l'accélération (studs/s²), la vitesse de rotation (rad/s, positive à gauche) et la place du guidon (de -1 à 1,
-- positive à gauche)
function Conduite.step(car: any, speed: number, angle: number, push: number): (number, number, number)
	-- Joystick lâché : le véhicule continue sur son élan et s'arrête tout seul
	if push < DEAD then
		return math.clamp(-speed * 3, -car.drag, car.drag), 0, 0
	end
	-- À l'arrêt on tourne mal ; lancé, on prend des virages plus larges
	local authority = math.clamp(math.abs(speed) / car.turnSpeed, car.pivot, 1)
	local most = math.min(car.turn, car.cornering / math.max(1, math.abs(speed)))
	local function steer(toward: number): (number, number)
		local wheel = math.clamp(toward * 4 / most, -1, 1)
		return wheel * most * authority, wheel
	end
	-- Joystick vers l'arrière : on freine, puis on recule au pas, les roues braquées de l'autre côté
	if math.abs(angle) > car.behind then
		if speed > 1 then
			return -car.brake, 0, 0
		end
		local accel = math.clamp((-car.reverse * push - speed) * 4, -car.accel, car.accel)
		local rotation, wheel = steer(Conduite.angle(angle - math.pi))
		return accel, rotation, -wheel
	end
	local target = car.speed * push * (1 - car.cornerSlow * math.min(1, math.abs(angle) / (math.pi / 2)))
	-- Qui tourne sur place se met d'abord dans la bonne direction
	if car.spin then
		target *= math.max(0, math.cos(angle))
	end
	local gap = target - speed
	local accel = if gap >= 0 then math.min(car.accel, gap * 4) else math.max(-car.brake, gap * 2)
	local rotation, wheel = steer(angle)
	return accel, rotation, wheel
end

-- Conduite au guidon : throttle, les pédales (de -1, freiner puis reculer, à 1) ; turn, le guidon (de -1 à 1,
-- positif à gauche). Comme un vrai vélo, il ne tourne qu'en roulant, sauf car.spin, qui tourne aussi sur place
-- et toujours du côté demandé. Mêmes valeurs renvoyées que step.
function Conduite.steer(car: any, speed: number, throttle: number, turn: number): (number, number, number)
	local wheel = math.clamp(turn, -1, 1)
	local authority = if car.spin then 1 else math.min(1, math.abs(speed) / car.turnSpeed)
	local most = math.min(car.turn * car.handlebar, car.cornering / math.max(1, math.abs(speed)))
	local rotation = wheel * most * authority * (if speed < 0 and not car.spin then -1 else 1)
	if math.abs(throttle) < DEAD then
		return math.clamp(-speed * 3, -car.drag, car.drag), rotation, wheel
	elseif throttle < 0 then
		if speed > 1 then
			return -car.brake * math.min(1, -throttle), rotation, wheel
		end
		return math.clamp((car.reverse * math.max(-1, throttle) - speed) * 4, -car.accel, car.accel), rotation, wheel
	end
	local target = car.speed * math.min(1, throttle) * (1 - car.cornerSlow * math.abs(wheel))
	local gap = target - speed
	return if gap >= 0 then math.min(car.accel, gap * 4) else math.max(-car.brake, gap * 2), rotation, wheel
end

-- Les réglages d'un véhicule dont le moteur est poussé par boost, sans dépasser top (studs/s). Pour rester aussi facile à
-- conduire, il s'arrête sur la même distance, s'élance et tourne à peine plus large.
local TUNED = { speed = 1, accel = 2, brake = 2, drag = 2, cornering = 2 }
function Conduite.tune(car: any, boost: number, top: number): any
	local gain = math.max(1, math.min(boost, top / car.speed))
	local tuned = table.clone(car)
	for key, power in TUNED do
		tuned[key] = car[key] * gain ^ power
	end
	return tuned
end

-- Angle des roues avant (radians, positif à gauche) quand le guidon est à la place wheel. Lancé, on braque moins.
function Conduite.lock(car: any, speed: number, wheel: number): number
	return wheel * car.lock * (1 - 0.4 * math.min(1, math.abs(speed) / car.speed))
end

-- Le même angle, pour qui on ne voit que rouler : celui qui ferait prendre ce virage. bend : rotation par stud parcouru
-- (radians, négative à droite, et inversée en marche arrière)
function Conduite.guess(car: any, bend: number): number
	return math.clamp(math.atan((car.wheels[1] + car.wheels[2]) * bend), -car.lock, car.lock)
end

-- La caméra rattrape en douceur la rotation du véhicule, sans à-coup ni dépassement. behind : ce qui lui reste à
-- tourner ; pace : sa vitesse de rotation ; quick : vivacité. Renvoie l'angle à tourner maintenant et sa vitesse.
function Conduite.follow(behind: number, pace: number, quick: number, dt: number): (number, number)
	pace += (quick * quick * behind - 2 * quick * pace) * dt
	return pace * dt, pace
end

-- Inclinaison dans le virage, en radians, positive à gauche
function Conduite.lean(car: any, speed: number, turn: number, gravity: number): number
	return math.clamp(math.atan(speed * turn / gravity), -car.lean, car.lean)
end

return Conduite
