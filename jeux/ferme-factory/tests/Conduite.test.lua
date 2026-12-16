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

local _, slow = Conduite.step(bike, 8, math.pi / 2, 1)
local _, fast = Conduite.step(bike, bike.speed, math.pi / 2, 1)
assert(fast < slow, "virage plus large à pleine vitesse")

assert(Conduite.lean(bike, 20, 2, 196) > 0 and Conduite.lean(bike, 20, -2, 196) < 0, "penche dans le virage")
assert(Conduite.lean(bike, 0, 2, 196) == 0, "droit à l'arrêt")
assert(Conduite.lean(bike, 1000, 3, 196) == bike.lean, "inclinaison bornée")

print("Conduite OK")
