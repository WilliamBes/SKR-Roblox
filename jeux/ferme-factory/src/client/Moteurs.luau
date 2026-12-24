-- Le bruit d'un véhicule monté, plus fort et plus aigu quand il va vite (voir Config.Engines). Chacun entend aussi celui des autres.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)

local Moteurs = {}

local SET = Config.Engines
local RISE = 3.5 -- vivacité

type Engine = { sound: Sound, level: number }
local engines: { [BasePart]: Engine } = {}

local function start(ctx: any, main: BasePart, look: any): Engine
	local info = { id = look.id, volume = 0, pitch = look.pitch[1], span = look.span, near = SET.near, range = SET.range }
	local engine = { sound = ctx.near("Moteur", info, main, "effects"), level = 0 }
	engine.sound:Play()
	engines[main] = engine
	main.Destroying:Once(function()
		engines[main] = nil
	end)
	return engine
end

-- main : la pièce qui porte le véhicule, et qui disparaît avec lui ; speed : sa vitesse, en studs par seconde
function Moteurs.tourner(ctx: any, main: BasePart, kind: string, speed: number, dt: number)
	local look = SET.kinds[kind]
	local engine = engines[main] or start(ctx, main, look)
	local share = math.min(math.abs(speed) / Config.Vehicles[kind].speed, 1.3)
	engine.level += (share - engine.level) * math.min(1, dt * RISE)
	engine.sound.Volume = look.volume[1] + (look.volume[2] - look.volume[1]) * engine.level
	engine.sound.PlaybackSpeed = look.pitch[1] + (look.pitch[2] - look.pitch[1]) * engine.level
end

return Moteurs
