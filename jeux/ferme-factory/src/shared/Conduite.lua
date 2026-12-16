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

-- Renvoie l'accélération (studs/s²) et la vitesse de rotation (rad/s, positive à gauche)
function Conduite.step(car: any, speed: number, angle: number, push: number): (number, number)
	-- Joystick lâché : le véhicule continue sur son élan et s'arrête tout seul
	if push < DEAD then
		return math.clamp(-speed * 3, -car.drag, car.drag), 0
	end
	-- À l'arrêt on tourne mal ; lancé, on prend des virages plus larges
	local authority = math.clamp(math.abs(speed) / car.turnSpeed, car.pivot, 1)
	local most = math.min(car.turn, car.cornering / math.max(1, math.abs(speed)))
	local function steer(toward: number): number
		return math.clamp(toward * 4, -most, most) * authority
	end
	-- Joystick vers l'arrière : on freine, puis on recule au pas
	if math.abs(angle) > car.behind then
		if speed > 1 then
			return -car.brake, 0
		end
		local accel = math.clamp((-car.reverse * push - speed) * 4, -car.accel, car.accel)
		return accel, steer(Conduite.angle(angle - math.pi))
	end
	local target = car.speed * push * (1 - car.cornerSlow * math.min(1, math.abs(angle) / (math.pi / 2)))
	local gap = target - speed
	local accel = if gap >= 0 then math.min(car.accel, gap * 4) else math.max(-car.brake, gap * 2)
	return accel, steer(angle)
end

-- Inclinaison dans le virage, en radians, positive à gauche
function Conduite.lean(car: any, speed: number, turn: number, gravity: number): number
	return math.clamp(math.atan(speed * turn / gravity), -car.lean, car.lean)
end

return Conduite
