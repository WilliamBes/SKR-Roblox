-- Le podium du village : les trois premiers du classement y montent, avec leur propre apparence. Chaque marche (tag
-- « Podium », attribut Rang) porte aussi leur nom et leur score, que chaque appareil écrit au-dessus d'eux (voir
-- client/Classements). Sans joueur à montrer, la marche ne garde que sa coupe.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)

local Podium = {}

export type Line = { id: number, name: string, text: string }

local BACK = 0.5 -- studs : le vainqueur se tient un peu en retrait, sa coupe devant lui

local shown: { [number]: number } = {} -- rang → joueur demandé
local statues: { [number]: Model } = {}

-- Le personnage du joueur, figé debout sur la marche
local function statue(id: number, step: BasePart): Model?
	local ok, model = pcall(function()
		return (Players :: any):CreateHumanoidModelFromUserIdAsync(id)
	end)
	local humanoid = if ok then model:FindFirstChildOfClass("Humanoid") else nil
	local root = if ok then model:FindFirstChild("HumanoidRootPart") else nil
	if not humanoid or not root then
		return nil -- compte supprimé ou service indisponible : on réessaiera à la prochaine mise à jour
	end
	humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	humanoid.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
	humanoid.EvaluateStateMachine = false
	for _, part in model:GetDescendants() do
		if part:IsA("BasePart") then
			part.CanCollide = false
			part.CanTouch = false
			part.CanQuery = false
		end
	end
	root.Anchored = true
	local tall = humanoid.HipHeight + root.Size.Y / 2 + (if humanoid.RigType == Enum.HumanoidRigType.R6 then 2 else 0)
	model.Name = "Vainqueur"
	model.PrimaryPart = root
	model:PivotTo(step.CFrame * CFrame.new(0, step.Size.Y / 2 + tall, BACK))
	model.Parent = step
	if humanoid.RigType == Enum.HumanoidRigType.R15 then
		local animation = Instance.new("Animation")
		animation.AnimationId = "rbxassetid://" .. Config.Rankings.podium.pose
		pcall(function()
			local animator = humanoid:FindFirstChildOfClass("Animator") or Instance.new("Animator")
			animator.Parent = humanoid
			local track = animator:LoadAnimation(animation)
			track.Looped = true
			track:Play()
		end)
	end
	return model
end

-- lines : le classement, le premier d'abord
function Podium.show(lines: { Line })
	for _, step in CollectionService:GetTagged("Podium") do
		local rank = step:GetAttribute("Rang")
		local line = lines[rank]
		step:SetAttribute("Nom", if line then line.name else nil)
		step:SetAttribute("Score", if line then line.text else nil)
		local id = if line then line.id else 0
		if shown[rank] == id and (id == 0 or statues[rank]) then
			continue
		end
		shown[rank] = id
		if statues[rank] then
			statues[rank]:Destroy()
			statues[rank] = nil
		end
		if id > 0 then
			task.spawn(function()
				local model = statue(id, step)
				if model and shown[rank] == id and not statues[rank] then
					statues[rank] = model
				elseif model then
					model:Destroy() -- le classement a changé entre-temps
				end
			end)
		end
	end
end

return Podium
