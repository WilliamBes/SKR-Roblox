-- Les bras du joueur, à pied ou debout sur son véhicule, quand il porte quelque chose : une caisse (levés devant lui, les mains
-- sous la caisse) ou le seau (bras droit le long du corps, poing fermé sur la poignée).
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Vehicule = require(script.Parent.Vehicule)

local Portage = {}

local rad = math.rad
local RAISE = 8 -- vivacité du geste

-- Bras écarté juste assez pour que le seau ne rentre pas dans la jambe ; le poignet reprend
-- l'inclinaison du bras, pour que la main reste à plat et le seau bien droit
local BUCKET_SHOULDER = CFrame.Angles(rad(4), 0, rad(15))
local BUCKET_ELBOW = CFrame.Angles(rad(6), 0, 0)
local BUCKET_POSE = {
	RightShoulder = BUCKET_SHOULDER,
	RightElbow = BUCKET_ELBOW,
	RightWrist = (BUCKET_SHOULDER * BUCKET_ELBOW):Inverse(),
}

local CRATE_POSE: { [string]: CFrame } = {}
for _, side in { { "Left", -1 }, { "Right", 1 } } do
	local name, sign = side[1] :: string, side[2] :: number
	CRATE_POSE[name .. "Shoulder"] = CFrame.Angles(rad(52), 0, rad(sign * -4))
	CRATE_POSE[name .. "Elbow"] = CFrame.Angles(rad(34), 0, 0)
	CRATE_POSE[name .. "Wrist"] = CFrame.identity
end

type Bearer = { character: Model, joints: { [string]: Instance }, lift: number, hold: number }

local function blend(bearer: Bearer, pose: { [string]: CFrame }, weight: number)
	if weight < 0.02 then
		return
	end
	for name, target in pose do
		local joint: any = bearer.joints[name]
		if joint then
			joint.Transform = joint.Transform:Lerp(target, weight)
		end
	end
end

function Portage.start()
	local bearers: { [Player]: Bearer } = {}
	Players.PlayerRemoving:Connect(function(player)
		bearers[player] = nil
	end)
	-- Après les animations, comme la pose à vélo : seuls les bras changent, les jambes marchent toujours
	RunService.PreSimulation:Connect(function(dt)
		for _, player in Players:GetPlayers() do
			local character = player.Character
			if not character then
				bearers[player] = nil
				continue
			end
			local riding = character:FindFirstChild("Vehicule") ~= nil
			local carrying = Vehicule.armsFull(character)
			local tool = character:FindFirstChild("Outil")
			local bucket = not riding and tool ~= nil and tool:GetAttribute("Kind") == "can"
			local bearer = bearers[player]
			if not bearer or bearer.character ~= character then
				if not carrying and not bucket then
					continue
				end
				bearer = { character = character, joints = Vehicule.joints(character), lift = 0, hold = 0 }
				bearers[player] = bearer
			end
			local step = math.min(1, dt * RAISE)
			bearer.lift += ((if carrying then 1 else 0) - bearer.lift) * step
			-- Sur un véhicule, le bras va droit au guidon : pas de retour en douceur
			bearer.hold = if riding then 0 else bearer.hold + ((if bucket then 1 else 0) - bearer.hold) * step
			if not carrying and not bucket and bearer.lift < 0.02 and bearer.hold < 0.02 then
				bearers[player] = nil
				continue
			end
			blend(bearer, BUCKET_POSE, bearer.hold)
			blend(bearer, CRATE_POSE, bearer.lift)
		end
	end)
end

return Portage
