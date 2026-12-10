-- Les caisses que chaque joueur porte, accrochées à son personnage.
local Modeles = script.Parent.Parent.Modeles
local Bloc = require(Modeles.Bloc)
local Caisse = require(Modeles.Caisse)
local Session = require(script.Parent.Session)

local CarryService = {}

-- Redessine les caisses dans les bras du joueur, d'après sa sauvegarde
function CarryService.show(player: Player)
	local data = Session.data(player)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not character or not root or not root:IsA("BasePart") then
		return
	end
	local old = character:FindFirstChild("Caisses")
	if old then
		old:Destroy()
	end
	if not data or #data.carried == 0 then
		return
	end
	local model = Bloc.model(nil, "Caisses")
	for i, crate in data.carried do
		local offset = CFrame.new(0, 0.2 + (i - 1) * (Caisse.SIZE.Y + 0.2), -(Caisse.SIZE.Z / 2 + 0.8))
		local built = Caisse.build(model, crate, root.CFrame * offset)
		for _, part in built:GetChildren() do
			if part:IsA("BasePart") then
				local weld = Instance.new("Weld")
				weld.Part0 = root
				weld.Part1 = part
				weld.C0 = root.CFrame:ToObjectSpace(part.CFrame)
				weld.Parent = part
				part.Massless = true
				part.Anchored = false
			end
		end
	end
	model.Parent = character
end

function CarryService.init()
	Session.onJoin(function(player)
		player.CharacterAdded:Connect(function(character)
			if character:WaitForChild("HumanoidRootPart", 10) then
				task.wait(0.2) -- laisse le personnage arriver sur sa ferme
				CarryService.show(player)
			end
		end)
		task.spawn(CarryService.show, player)
	end)
end

return CarryService
