-- Les poses des personnages qui marchent, employés et villageois : l'angle de chaque articulation pour un geste, puis le repère de
-- chacune. Angles en degrés, positifs vers l'avant pour un bras ou une cuisse ; "bend" penche le buste en avant, "drop" monte
-- ou descend le bassin, en studs. phase : où en est le geste, de 0 à 1 ; clock : secondes, pour ce qui respire.
local ModeleFermier = require(script.Parent.ModeleFermier)

local Poses = {}

local rad = math.rad
local TOUR = math.pi * 2

local function smooth(t: number): number
	return t * t * (3 - 2 * t)
end

local function mix(a: number, b: number, t: number): number
	return a + (b - a) * t
end

-- Monte lentement puis retombe vite : 0 (levé) → 1 (frappé)
local function strike(phase: number): number
	if phase < 0.6 then
		return 1 - smooth(phase / 0.6)
	elseif phase < 0.8 then
		return smooth((phase - 0.6) / 0.2)
	end
	return 1
end

----------------------------------------------------------------------------------------------------
-- Au village

-- Un pas : cuisses et genoux, le corps qui monte et descend. reach : ampleur ; lift : genou plié
local function step(p: any, phase: number, reach: number, lift: number)
	local swing, back = math.sin(phase * TOUR), math.cos(phase * TOUR)
	p.thighL, p.thighR = swing * reach, -swing * reach
	p.shinL, p.shinR = -math.max(0, -back) * lift, -math.max(0, back) * lift
end

local VILLAGE: { [string]: (any, number, number) -> () } = {}
VILLAGE = {
	-- Se promène, bras ballants, en regardant autour de lui
	stroll = function(p, phase, clock)
		step(p, phase, 31, 42)
		local swing = math.sin(phase * TOUR)
		p.armL, p.armR = 4 - swing * 26, 4 + swing * 26
		p.foreL, p.foreR = 16, 16
		p.bend, p.drop = 4, 0.08 - math.abs(math.cos(phase * TOUR)) * 0.12
		p.headYaw = math.sin(clock * 0.6) * 16
	end,
	run = function(p, phase)
		step(p, phase, 50, 84)
		local swing = math.sin(phase * TOUR)
		p.armL, p.armR = 6 - swing * 58, 6 + swing * 58
		p.foreL, p.foreR = 78, 78
		p.bend, p.drop, p.headPitch = 13, math.abs(swing) * 0.24 - 0.06, -6
	end,
	-- Assis sur un banc, les jambes trop courtes pour toucher terre
	sit = function(p, _phase, clock)
		p.thighL, p.thighR = 84, 84
		p.shinL, p.shinR = -78 + math.sin(clock * 2.1) * 9, -78 - math.sin(clock * 2.1) * 9
		p.armL, p.armR, p.foreL, p.foreR, p.rollL, p.rollR = 30, 30, 34, 34, 4, -4
		p.bend = -3 + math.sin(clock * 1.7)
		p.headYaw, p.headPitch = math.sin(clock * 0.5) * 26, 3
	end,
	-- Assis, il bavarde avec son voisin : il parle, puis il écoute
	chat = function(p, phase, clock)
		VILLAGE.sit(p, phase, clock)
		local said = smooth(math.clamp(math.sin(clock * 0.62) * 2 + 0.5, 0, 1))
		p.armR, p.foreR = mix(p.armR, 30 + math.sin(clock * 4.6) * 9, said), mix(p.foreR, 74 + math.sin(clock * 5.7) * 13, said)
		p.headYaw = math.sin(clock * 0.31) * 8
		p.headPitch = said * math.sin(clock * 3.6) * 5 + (1 - said) * math.max(0, math.sin(clock * 2.4)) * 7
	end,
	-- Regarde quelque chose, les mains dans le dos
	look = function(p, _phase, clock)
		p.bend = 2 + math.sin(clock * 1.8) * 1.2
		p.armL, p.armR, p.foreL, p.foreR, p.rollL, p.rollR = -26, -26, 30, 30, 10, -10
		p.headYaw, p.headPitch = math.sin(clock * 0.7) * 20, 6 + math.sin(clock * 0.43) * 8
	end,
	-- Bavarde : une main puis l'autre, la tête qui ponctue
	talk = function(p, _phase, clock)
		local said = math.max(0, math.sin(clock * 0.9))
		p.bend, p.turn = 3, math.sin(clock * 0.8) * 6
		p.armR, p.foreR, p.rollR = 16 + said * 26 + math.sin(clock * 5.2) * 7 * said, 40 + said * 34, 6
		p.armL, p.foreL = 8 + (1 - said) * 10, 26
		p.headPitch, p.headYaw = math.sin(clock * 3.4) * 5, math.sin(clock * 0.8) * 9
	end,
	-- Joue de la guitare : la main gauche sur le manche, la droite sur les cordes, un pied qui bat la mesure
	guitar = function(p, _phase, clock)
		p.armL, p.foreL, p.rollL = 40, 78 + math.sin(clock * 1.3) * 7, -28
		p.armR, p.foreR, p.rollR = 27, 66 + math.sin(clock * 11) * 11, -26
		p.turn, p.bend = math.sin(clock * 1.6) * 6, 3 + math.sin(clock * 3.2) * 1.5
		p.headYaw, p.headPitch = math.sin(clock * 0.8) * 16, 5 + math.sin(clock * 3.2) * 5
		p.thighR, p.shinR = math.max(0, math.sin(clock * 6.4)) * 9, -math.max(0, math.sin(clock * 6.4)) * 4
	end,
	-- Verse son arrosoir devant lui
	pour = function(p, _phase, clock)
		local sway = math.sin(clock * 2.6)
		p.armR, p.foreR, p.rollR = 88 + sway * 4, 24, -8 + sway * 7
		p.armL, p.foreL, p.rollL = 12, 26, -16
		p.bend, p.headPitch, p.turn = 17, 14, sway * 6
		p.thighL, p.shinL, p.thighR = 12, -14, -8
	end,
	-- Glisse une lettre dans la boîte : la main plonge, puis revient à la sacoche
	post = function(p, phase)
		local t = smooth(math.clamp(math.min(phase, 1 - phase) * 4, 0, 1))
		p.armR, p.foreR, p.rollR = mix(-20, 70, t), mix(60, 12, t), mix(26, -4, t)
		p.armL, p.foreL = 14, 30
		p.bend, p.headPitch, p.turn = mix(3, 14, t), mix(18, 10, t), mix(-12, 6, t)
	end,
	-- Saute sur place, les bras en l'air
	jump = function(p, phase)
		local t = phase < 0.3 and phase / 0.3 or 0
		if phase < 0.3 then
			-- Il plie les genoux
			local crouch = math.sin(t * math.pi)
			p.drop, p.bend = -crouch * 0.34, crouch * 18
			p.thighL, p.thighR, p.shinL, p.shinR = crouch * 34, crouch * 34, -crouch * 66, -crouch * 66
			p.armL, p.armR = -crouch * 34, -crouch * 34
		else
			local fly = math.sin((phase - 0.3) / 0.7 * math.pi)
			p.drop = fly * 1.5
			p.thighL, p.thighR, p.shinL, p.shinR = fly * 26, fly * 12, -fly * 50, -fly * 40
			p.armL, p.armR, p.rollL, p.rollR = fly * 158, fly * 158, -fly * 16, fly * 16
			p.headPitch = -fly * 14
		end
	end,
	-- Lève les bras comme un champion
	cheer = function(p, _phase, clock)
		local beat = math.abs(math.sin(clock * 5))
		p.armL, p.armR = 160, 160
		p.rollL, p.rollR = -22 - beat * 10, 22 + beat * 10
		p.foreL, p.foreR = 14 + beat * 24, 14 + beat * 24
		p.drop, p.headPitch, p.bend = beat * 0.22, -12, -4
		p.headYaw = math.sin(clock * 1.4) * 24
	end,
}

-- Salue d'une main, "L" ou "R". amount : de 0, le bras le long du corps, à 1
function Poses.wave(p: any, side: string, clock: number, amount: number)
	local out = if side == "L" then -1 else 1
	p["arm" .. side] = mix(p["arm" .. side], 158, amount)
	p["fore" .. side] = mix(p["fore" .. side], 20, amount)
	p["roll" .. side] = mix(p["roll" .. side], out * (20 + math.sin(clock * 9) * 17), amount)
end

----------------------------------------------------------------------------------------------------
-- À la ferme

function Poses.pose(action: string, phase: number, clock: number): any
	local p: any = { bend = 0, turn = 0, drop = 0, headPitch = 0, headYaw = 0, armL = 4, armR = 4, foreL = 8, foreR = 8, rollL = -4, rollR = 4, thighL = 0, thighR = 0, shinL = 0, shinR = 0, tool = 0 }
	if action == "walk" then
		local swing = math.sin(phase * math.pi * 2)
		p.thighL, p.thighR = swing * 36, -swing * 36
		p.shinL, p.shinR = -math.max(0, -math.cos(phase * math.pi * 2)) * 48, -math.max(0, math.cos(phase * math.pi * 2)) * 48
		p.armL, p.armR = -swing * 30, swing * 14 + 28
		p.foreL, p.foreR = 22, 30
		p.bend = 7
		p.drop = -math.abs(math.cos(phase * math.pi * 2)) * 0.14 + 0.1
		p.tool = 52 -- outil sur l'épaule
	elseif action == "hoe" then
		local t = strike(phase)
		p.armR, p.armL = mix(125, 42, t), mix(118, 36, t)
		p.foreR, p.foreL = mix(28, 8, t), mix(30, 12, t)
		p.rollL, p.rollR = 20, -14
		p.bend = mix(-4, 36, t)
		p.thighL, p.shinL = mix(8, 24, t), mix(-6, -22, t)
		p.thighR, p.shinR = -10, mix(0, -8, t)
		p.drop = -t * 0.2
		p.headPitch = mix(-6, 12, t)
		p.tool = mix(25, -84, t)
	elseif action == "plant" then
		-- La main droite puise dans le sac tenu à gauche, puis sème devant
		local t = 0.5 - 0.5 * math.cos(phase * math.pi * 2)
		p.armL, p.foreL, p.rollL = 34, 58, 6
		p.armR, p.foreR, p.rollR = mix(28, 66, t), mix(70, 6, t), mix(-34, 22, t)
		p.bend = mix(14, 30, t)
		p.thighL, p.shinL, p.drop = 22, -34, -0.24
		p.thighR, p.shinR = -14, -26
		p.headPitch, p.turn = 18, mix(-12, 10, t)
	elseif action == "water" then
		local sway = math.sin(phase * math.pi * 2)
		p.armR, p.foreR, p.rollR = 62 + sway * 5, 22, -12 + sway * 10
		p.armL, p.foreL, p.rollL = 40, 34, 16
		p.bend, p.headPitch, p.turn = 18, 14, sway * 8
		p.thighL, p.shinL, p.thighR = 14, -16, -8
		p.tool = -52 + sway * 8
	elseif action == "take" then
		-- Accroupi, les deux mains en avant : il prend ou ramasse
		local t = 0.5 - 0.5 * math.cos(phase * math.pi * 2)
		p.bend, p.drop = 26 + t * 14, -0.3 - t * 0.2
		p.thighL, p.shinL = 42, -64
		p.thighR, p.shinR = 14, -62
		p.armL, p.armR = mix(46, 66, t), mix(46, 66, t)
		p.foreL, p.foreR = 28, 28
		p.headPitch = 16
	elseif action == "harvest" then
		-- Accroupi : la faucille balaie de droite à gauche, l'autre main tient les tiges
		local t = strike(phase)
		p.bend, p.drop = 40, -0.55
		p.thighL, p.shinL = 52, -72
		p.thighR, p.shinR = 8, -70
		p.armL, p.foreL, p.rollL = 62, 14, 14
		p.armR, p.foreR, p.rollR = 64, mix(46, 22, t), mix(42, -40, t)
		p.turn = mix(26, -26, t)
		p.headPitch = 14
		p.tool = -74
	elseif VILLAGE[action] then
		VILLAGE[action](p, phase, clock)
	else
		-- Au repos, appuyé sur sa houe ; de temps en temps il s'essuie le front
		local breathe = math.sin(clock * 2)
		p.bend = 3 + breathe * 1.2
		p.armR, p.foreR, p.rollR = 24, 44, 8
		p.armL, p.foreL = 4 + breathe * 2, 10
		p.headYaw = math.sin(clock * 0.45) * 32
		p.tool = 35
		local wipe = (clock % 7) - 5
		if wipe > 0 then
			local t = smooth(math.clamp(math.min(wipe, 2 - wipe) * 2.5, 0, 1))
			p.armL, p.foreL, p.rollL = mix(p.armL, 92, t), mix(10, 118, t), mix(-4, 26 + math.sin(clock * 9) * 8, t)
			p.headPitch, p.headYaw = -8 * t, p.headYaw * (1 - t)
		end
	end
	return p
end

----------------------------------------------------------------------------------------------------

-- Le pivot de chaque articulation, depuis celui qui la porte
local DEPUIS: { [string]: CFrame } = {}
do
	local at: { [string]: Vector3 } = {}
	for _, joint in ModeleFermier.joints do
		at[joint.name] = joint.at
		DEPUIS[joint.name] = CFrame.new(if joint.parent then joint.at - at[joint.parent] else joint.at)
	end
end

-- Repère de chaque articulation pour une pose, à partir des pieds. seated : ce dont tourne chacune chez qui conduit ; scale : sa
-- taille (1 : un adulte)
function Poses.solve(base: CFrame, p: any, seated: { [string]: CFrame }?, scale: number?): { [string]: CFrame }
	local rotation: { [string]: CFrame } = {
		torso = CFrame.Angles(0, rad(p.turn), 0) * CFrame.Angles(rad(-p.bend), 0, 0),
		head = CFrame.Angles(0, rad(p.headYaw), 0) * CFrame.Angles(rad(-p.headPitch), 0, 0),
		thighL = CFrame.Angles(rad(p.thighL), 0, 0),
		thighR = CFrame.Angles(rad(p.thighR), 0, 0),
		shinL = CFrame.Angles(rad(p.shinL), 0, 0),
		shinR = CFrame.Angles(rad(p.shinR), 0, 0),
		armL = CFrame.Angles(rad(p.armL), 0, rad(p.rollL)),
		armR = CFrame.Angles(rad(p.armR), 0, rad(p.rollR)),
		foreL = CFrame.Angles(rad(p.foreL), 0, 0),
		foreR = CFrame.Angles(rad(p.foreR), 0, 0),
	}
	local joints: { [string]: CFrame } = {}
	for _, joint in ModeleFermier.joints do
		local name = joint.name
		local offset = DEPUIS[name]
		if scale then
			offset = CFrame.new(offset.Position * scale)
		end
		local from = if joint.parent then joints[joint.parent] * offset elseif seated then base * offset else base * CFrame.new(0, p.drop, 0) * offset
		local turned = if seated then seated[ModeleFermier.R15[name]] else rotation[name]
		joints[name] = if turned then from * turned else from
	end
	return joints
end

return Poses
