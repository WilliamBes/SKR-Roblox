-- S'asseoir sur les bancs, à plusieurs : l'invite d'un banc (voir Mobilier.assise) assoit le joueur à la place libre la plus
-- proche de lui. Il se relève en sautant, ou en montant sur son véhicule.
local CollectionService = game:GetService("CollectionService")

local Session = require(script.Parent.Session)

local BancService = {}

local TAG = "Banc"

-- Relève tout de suite un personnage. Renvoie s'il était assis : déplacé dans le même instant, il resterait au banc
function BancService.lever(humanoid: Humanoid): boolean
	local seat = humanoid.SeatPart
	local weld = seat and seat:FindFirstChild("SeatWeld")
	if weld then
		weld:Destroy()
	end
	humanoid.Sit = false
	return seat ~= nil
end

local function sit(player: Player, bench: Instance)
	local data = Session.data(player)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not data or data.vehicle ~= "" or not humanoid or humanoid.Health <= 0 or humanoid.SeatPart or not root or not root:IsA("BasePart") then
		return
	end
	local best: Seat?, least = nil, 9
	for _, seat in bench:GetChildren() do
		if seat:IsA("Seat") and not seat.Occupant then
			local far = (seat.Position - root.Position).Magnitude
			if far < least then
				best, least = seat, far
			end
		end
	end
	if best then
		best:Sit(humanoid)
	end
end

function BancService.init()
	local function add(bench: Instance)
		for _, part in bench:GetDescendants() do
			if part:IsA("ProximityPrompt") then
				part.Triggered:Connect(function(player)
					sit(player, bench)
				end)
			end
		end
	end
	for _, bench in CollectionService:GetTagged(TAG) do
		add(bench)
	end
	CollectionService:GetInstanceAddedSignal(TAG):Connect(add)
end

return BancService
