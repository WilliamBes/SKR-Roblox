local Conduite = require("../src/shared/Conduite")
local Config = require("../src/shared/Config")

local bike = Config.Vehicles.bike
local DT = 1 / 60

local speed, yaw = 0, 0
-- Roule pendant seconds en visant la direction wish (radians), joystick poussé à push
local function ride(seconds: number, wish: number, push: number)
	for _ = 1, math.floor(seconds / DT) do
		local accel, turn = Conduite.step(bike, speed, Conduite.angle(wish - yaw), push)
		speed += accel * DT
		yaw += turn * DT
	end
end

ride(0.5, 0, 1)
assert(speed > 4 and speed < bike.speed, "le vélo prend son élan petit à petit")
ride(4, 0, 1)
assert(math.abs(speed - bike.speed) < 0.5 and yaw == 0, "puis atteint sa vitesse, tout droit")

ride(0.5, 0, 0)
assert(speed > bike.speed / 2, "joystick lâché : il continue sur son élan")
ride(8, 0, 0)
assert(math.abs(speed) < 0.1, "et finit par s'arrêter")

ride(4, 0, 1)
ride(0.3, math.pi, 1)
assert(speed < bike.speed * 0.6 and speed > 0, "joystick arrière : il freine")
ride(3, math.pi, 1)
assert(speed < -bike.reverse + 0.5, "puis recule au pas")

speed, yaw = 0, 0
ride(0.1, math.pi / 2, 1)
assert(yaw > 0 and yaw < 0.3, "à l'arrêt il ne pivote pas d'un coup")
ride(4, math.pi / 2, 1)
assert(math.abs(Conduite.angle(yaw - math.pi / 2)) < 0.02, "il prend la direction voulue")

-- Au guidon : gauche et droite tournent, l'avant accélère, l'arrière freine puis recule
speed, yaw = 0, 0
local function handle(seconds: number, throttle: number, wheel: number)
	for _ = 1, math.floor(seconds / DT) do
		local accel, turn = Conduite.steer(bike, speed, throttle, wheel)
		speed += accel * DT
		yaw += turn * DT
	end
end
handle(2, 0, 1)
assert(speed == 0 and yaw == 0, "à l'arrêt, le guidon seul ne fait pas bouger")
handle(4, 1, 0)
assert(math.abs(speed - bike.speed) < 0.5 and yaw == 0, "tout droit, à fond")
handle(1, 1, 1)
assert(yaw > 0.8 and speed < bike.speed, "à gauche, en ralentissant un peu")
handle(3, -1, 0)
assert(speed < -bike.reverse + 0.5, "freine puis recule")
yaw = 0
handle(1, -1, 1)
assert(yaw < 0, "en reculant, le cap tourne dans l'autre sens")

-- Le gyropode tourne sur place, et du côté demandé même en reculant
local gyro = Config.Vehicles.gyro
local push, spin = Conduite.steer(gyro, 0, 0, 1)
assert(push == 0 and spin > 1.5, "au guidon, il tourne sur place sans avancer")
assert(select(2, Conduite.steer(gyro, -gyro.reverse, -1, 1)) > 0, "en reculant, gauche reste à gauche")
push, spin = Conduite.step(gyro, 0, math.pi / 2, 1)
assert(math.abs(push) < 1e-6 and spin > 1.5, "selon la caméra, il se tourne avant de partir")

-- La caméra rattrape le véhicule en douceur, sans dépasser
local behind, pace, quickest = 1, 0, 0
for _ = 1, 240 do
	local moved
	moved, pace = Conduite.follow(behind, pace, Config.VehicleCamera, DT)
	behind -= moved
	quickest = math.max(quickest, pace)
	assert(behind > -0.01, "la caméra ne dépasse pas")
end
assert(behind < 0.01 and quickest < 1.5, "elle finit derrière, sans brusquer")

local _, slow = Conduite.step(bike, 8, math.pi / 2, 1)
local _, fast = Conduite.step(bike, bike.speed, math.pi / 2, 1)
assert(fast < slow, "virage plus large à pleine vitesse")

assert(Conduite.lean(bike, 20, 2, 196) > 0 and Conduite.lean(bike, 20, -2, 196) < 0, "penche dans le virage")
assert(Conduite.lean(bike, 0, 2, 196) == 0, "droit à l'arrêt")
assert(Conduite.lean(bike, 1000, 3, 196) == bike.lean, "inclinaison bornée")

-- Les roues avant : du côté du guidon, de l'autre quand on recule vers une direction, et moins braquées à pleine vitesse
local _, _, ahead = Conduite.step(bike, 8, 1, 1)
local _, _, back = Conduite.step(bike, -3, math.pi - 0.3, 1)
local _, _, held = Conduite.steer(bike, 0, 0, -0.5)
assert(ahead == 1 and back > 0 and held == -0.5, "le guidon va où l'on veut aller")
assert(select(3, Conduite.step(bike, 8, 1, 0)) == 0, "joystick lâché, il revient droit")
for kind, car in Config.Vehicles do
	assert(Conduite.lock(car, 0, 1) == car.lock and Conduite.lock(car, 0, -1) == -car.lock, kind .. " : braquage à fond à l'arrêt")
	assert(Conduite.lock(car, car.speed, 1) < car.lock * 0.7, kind .. " : moins à pleine vitesse")
	assert(Conduite.guess(car, 0) == 0 and Conduite.guess(car, 0.02) > 0 and Conduite.guess(car, -9) == -car.lock, kind .. " : braquage deviné, borné")
end

print("Conduite OK")
