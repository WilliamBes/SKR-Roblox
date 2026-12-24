-- Le conducteur à sa place : assis sur le siège ou debout sur le plancher, les mains au guidon et les pieds sur leurs
-- appuis. Aucun angle n'est écrit à la main : ils se déduisent des mesures du personnage et de Config.Vehicles[…].rider, si
-- bien que toutes les tailles d'avatar tombent juste. Sert aux joueurs (articulations R15) et au livreur (client/Fermiers).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Posture = require(ReplicatedStorage.Shared.Posture)

local Conducteur = {}

local rad = math.rad
local V, CF = Vector3.new, CFrame.new

local PELVIS = 0.45 -- part du buste penché que prend le bassin ; le dos fait le reste
local GAZE = 0.9 -- part du braquage que suit le regard
local LOOSE = 0.96 -- part de sa longueur qu'un bras tendu ne dépasse pas
local STOOP = 26 -- degrés de plus, au maximum, dont un petit conducteur se penche pour atteindre le guidon
local BEND = 0.1 -- genoux souples de qui se tient debout, en studs

-- Une articulation : CFrame de l'attache dans la pièce qui porte (from) et dans la pièce portée (to)
export type Joint = { from: CFrame, to: CFrame }
type Limb = {
	side: number, -- -1 à gauche, 1 à droite
	name: string,
	at: CFrame, -- l'épaule ou la hanche, dans la pièce qui la porte
	upper: CFrame, -- de l'épaule au coude, de la hanche au genou
	lower: CFrame, -- du coude au poignet, du genou à la cheville
	tip: CFrame, -- du poignet au creux de la main ; de la semelle à la cheville
}
export type Corps = {
	root: Joint,
	waist: Joint,
	hips: Vector3, -- entre les deux hanches, dans le bassin
	arms: { Limb },
	legs: { Limb },
	thigh: number, -- demi-épaisseur d'une cuisse
	lean: { [string]: number }, -- buste penché pour chaque véhicule, calculé une fois
}

-- Mesure un personnage. joints : ses articulations par nom R15 ; feet : hauteur de l'articulation de la cheville au-dessus
-- de la semelle, par pied ; thigh : demi-épaisseur d'une cuisse
function Conducteur.mesurer(joints: { [string]: Joint }, palm: CFrame, soles: { [string]: CFrame }, thigh: number): Corps?
	local arms: { Limb }, legs: { Limb } = {}, {}
	for name, side in { Left = -1, Right = 1 } do
		local shoulder, elbow, wrist = joints[name .. "Shoulder"], joints[name .. "Elbow"], joints[name .. "Wrist"]
		local hip, knee, ankle = joints[name .. "Hip"], joints[name .. "Knee"], joints[name .. "Ankle"]
		if not (shoulder and elbow and wrist and hip and knee and ankle and soles[name]) then
			return nil
		end
		table.insert(arms, { side = side, name = name, at = shoulder.from, upper = shoulder.to:Inverse() * elbow.from, lower = elbow.to:Inverse() * wrist.from, tip = wrist.to:Inverse() * palm })
		table.insert(legs, { side = side, name = name, at = hip.from, upper = hip.to:Inverse() * knee.from, lower = knee.to:Inverse() * ankle.from, tip = soles[name] * ankle.to })
	end
	if not joints.Root or not joints.Waist then
		return nil
	end
	return {
		root = joints.Root,
		waist = joints.Waist,
		hips = (legs[1].at.Position + legs[2].at.Position) / 2,
		arms = arms,
		legs = legs,
		thigh = thigh,
		lean = {},
	}
end

-- Plie un membre pour que son bout atteigne cible, vue de son attache. pole : le côté où part le coude ou le genou ; sens :
-- 1 pour un bras, -1 pour une jambe. Renvoie la rotation de l'attache, puis celle du coude ou du genou.
local function limb(upper: Vector3, lower: Vector3, cible: Vector3, pole: Vector3, sens: number): (CFrame, CFrame)
	local bent = CFrame.Angles(Posture.bend(upper, lower, cible.Magnitude, sens), 0, 0)
	local reach = upper + bent * lower
	-- Un repère : le long du membre, et l'axe autour duquel il plie
	local function frame(along: Vector3, hinge: Vector3): CFrame
		local y = along.Unit
		local x = hinge - y * hinge:Dot(y)
		if x.Magnitude < 1e-4 then
			x = y:Cross(if math.abs(y.Z) < 0.9 then Vector3.zAxis else Vector3.xAxis)
		end
		x = x.Unit
		return CFrame.fromMatrix(Vector3.zero, x, y, x:Cross(y))
	end
	return frame(cible, sens * pole:Cross(cible)) * frame(reach, Vector3.xAxis):Inverse(), bent
end

-- Le guidon, le volant ou la barre, tourné de steer radians. Vu du sol sous le conducteur ; son axe est l'axe Y
function Conducteur.guidon(rider: any, steer: number): CFrame
	return CF(0, rider.steer[1], rider.steer[2]) * CFrame.Angles(rad(rider.steer[3]), 0, 0) * CFrame.Angles(0, steer * (rider.ratio or 1), 0)
end

-- Bassin et buste, dans le repère du personnage, pour un buste penché de lean radians
local function trunk(corps: Corps, rider: any, base: CFrame, lean: number): (CFrame, CFrame, CFrame)
	local hips
	if rider.seat then
		hips = base * V(0, rider.seat[1] + corps.thigh * (rider.seat[3] or 1), rider.seat[2])
	else
		hips = corps.root.from * corps.root.to:Inverse() * corps.hips - V(0, BEND, 0)
	end
	local pelvis = CF(hips) * CFrame.Angles(-lean * PELVIS, 0, 0) * CF(-corps.hips)
	local waist = CFrame.Angles(-lean * (1 - PELVIS), 0, 0)
	return pelvis, waist, pelvis * corps.waist.from * waist * corps.waist.to:Inverse()
end

-- Où est chaque main : les poignées tournent avec le guidon
local function grips(rider: any, base: CFrame, steer: number): (CFrame, CFrame)
	return base * Conducteur.guidon(rider, steer), Conducteur.guidon(rider, 0):Inverse()
end

-- Se penche juste assez pour que les deux mains atteignent leur poignée
local function leanFor(corps: Corps, kind: string, rider: any, base: CFrame): number
	local known = corps.lean[kind]
	if known then
		return known
	end
	local held, still = grips(rider, base, 0)
	local lean = rad(rider.lean)
	for more = 0, STOOP, 2 do
		lean = rad(rider.lean + more)
		local _, _, chest = trunk(corps, rider, base, lean)
		local far = false
		for _, arm in corps.arms do
			local grip = held * still * V(arm.side * rider.grip[1], rider.grip[2], rider.grip[3])
			local palm = (arm.lower * arm.tip).Position
			far = far or (grip - (chest * arm.at).Position).Magnitude > Posture.reach(arm.upper.Position, palm) * LOOSE
		end
		if not far then
			break
		end
	end
	corps.lean[kind] = lean
	return lean
end

-- La position de conduite : ce dont tourne chaque articulation, par nom R15. base : le sol sous le conducteur, vu du repère de
-- son personnage ; steer : angle des roues avant ; turn : angle du pédalier ; hands : faux quand les bras portent une caisse
function Conducteur.pose(corps: Corps, kind: string, base: CFrame, steer: number, turn: number, hands: boolean): { [string]: CFrame }
	local rider = Config.Vehicles[kind].rider
	local lean = leanFor(corps, kind, rider, base)
	local pelvis, waist, chest = trunk(corps, rider, base, lean)
	local result = {
		Root = corps.root.from:Inverse() * pelvis * corps.root.to,
		Waist = waist,
		Neck = CFrame.Angles(lean * 0.9, 0, 0) * CFrame.Angles(0, steer * GAZE, 0),
	}
	if hands then
		local held, still = grips(rider, base, steer)
		for _, arm in corps.arms do
			local shoulder = chest * arm.at
			local grip = held * still * V(arm.side * rider.grip[1], rider.grip[2], rider.grip[3])
			local pole = V(arm.side * 0.3, -1, 0.3)
			local upper, lower = limb(arm.upper.Position, (arm.lower * arm.tip).Position, shoulder:PointToObjectSpace(grip), shoulder:VectorToObjectSpace(pole), 1)
			result[arm.name .. "Shoulder"], result[arm.name .. "Elbow"], result[arm.name .. "Wrist"] = upper, lower, CFrame.identity
		end
	end
	for _, leg in corps.legs do
		-- La semelle à plat sur son appui, la pointe un peu vers l'extérieur
		local sole
		if rider.pedals then
			local angle = turn + (if leg.side > 0 then 0 else math.pi)
			local crank = rider.pedals[3]
			sole = CF(leg.side * rider.pedals[4], rider.pedals[1] + 0.07 + math.cos(angle) * crank, rider.pedals[2] - math.sin(angle) * crank) * CFrame.Angles(rad(-6 - 12 * math.sin(angle)), 0, 0)
		else
			sole = CF(leg.side * rider.foot[1], rider.foot[2], rider.foot[3]) * CFrame.Angles(0, rad(leg.side * -7), 0) * CFrame.Angles(rad(rider.foot[4] or 0), 0, 0)
		end
		local hip = pelvis * leg.at
		local ankle = base * sole * leg.tip
		local pole = V(leg.side * (rider.knees or 0.1), 0.25, -1)
		local upper, lower = limb(leg.upper.Position, leg.lower.Position, hip:PointToObjectSpace(ankle.Position), hip:VectorToObjectSpace(pole), -1)
		local reached = hip * upper * leg.upper * lower * leg.lower
		result[leg.name .. "Hip"], result[leg.name .. "Knee"], result[leg.name .. "Ankle"] = upper, lower, (reached:Inverse() * ankle).Rotation
	end
	return result
end

----------------------------------------------------------------------------------------------------
-- Personnages R15

type Rig = { corps: Corps, joints: { [string]: Instance } }

local NAMES = { "Root", "Waist", "Neck", "LeftShoulder", "LeftElbow", "LeftWrist", "RightShoulder", "RightElbow", "RightWrist", "LeftHip", "LeftKnee", "LeftAnkle", "RightHip", "RightKnee", "RightAnkle" }

-- Mesure un personnage R15 (articulations Motor6D ou AnimationConstraint selon l'avatar). nil tant qu'il n'est pas complet.
function Conducteur.personnage(character: Model, joints: { [string]: Instance }): Rig?
	local found: { [string]: Joint } = {}
	for _, name in NAMES do
		local joint = joints[name]
		if joint and joint:IsA("Motor6D") then
			found[name] = { from = joint.C0, to = joint.C1 }
		elseif joint and joint:IsA("AnimationConstraint") and joint.Attachment0 and joint.Attachment1 then
			found[name] = { from = joint.Attachment0.CFrame, to = joint.Attachment1.CFrame }
		end
	end
	local soles = {}
	for _, side in { "Left", "Right" } do
		local foot = character:FindFirstChild(side .. "Foot")
		if foot and foot:IsA("BasePart") then
			soles[side] = CF(0, foot.Size.Y / 2, 0)
		end
	end
	local thigh = character:FindFirstChild("RightUpperLeg")
	if not thigh or not thigh:IsA("BasePart") then
		return nil
	end
	local corps = Conducteur.mesurer(found, CFrame.identity, soles, math.min(thigh.Size.X, thigh.Size.Z) / 2)
	return corps and { corps = corps, joints = joints }
end

-- Met le personnage en position de conduite, après ses animations
function Conducteur.appliquer(rig: Rig, pose: { [string]: CFrame })
	for name, transform in pose do
		local joint: any = rig.joints[name]
		if joint then
			joint.Transform = transform
		end
	end
end

return Conducteur
