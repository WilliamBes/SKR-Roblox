-- Les bras du joueur qui porte une caisse à pied : levés devant lui, les mains sous la caisse.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Velo = require(script.Parent.Velo)

local Portage = {}

local rad = math.rad
local RAISE = 8 -- vivacité du geste

type Bearer = { character: Model, joints: { [string]: Instance }, lift: number }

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
			local carrying = character:FindFirstChild("Caisses") ~= nil and not character:FindFirstChild("Velo")
			local bearer = bearers[player]
			if not bearer or bearer.character ~= character then
				if not carrying then
					continue
				end
				bearer = { character = character, joints = Velo.joints(character), lift = 0 }
				bearers[player] = bearer
			end
			bearer.lift += ((if carrying then 1 else 0) - bearer.lift) * math.min(1, dt * RAISE)
			if bearer.lift < 0.02 and not carrying then
				bearers[player] = nil
				continue
			end
			for _, side in { { "Left", -1 }, { "Right", 1 } } do
				local name, sign = side[1] :: string, side[2] :: number
				for joint, pose in {
					Shoulder = CFrame.Angles(rad(52), 0, rad(sign * -4)),
					Elbow = CFrame.Angles(rad(34), 0, 0),
					Wrist = CFrame.identity,
				} do
					local found: any = bearer.joints[name .. joint]
					if found then
						found.Transform = found.Transform:Lerp(pose, bearer.lift)
					end
				end
			end
		end
	end)
end

return Portage
