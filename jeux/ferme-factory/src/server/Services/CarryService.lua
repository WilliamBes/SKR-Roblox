-- Ce que chaque joueur tient : ses caisses dans les bras, sinon l'outil choisi dans la main.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Travail = require(ReplicatedStorage.Shared.Travail)
local Modeles = script.Parent.Parent.Modeles
local Bloc = require(Modeles.Bloc)
local Caisse = require(Modeles.Caisse)
local Outils = require(Modeles.Outils)
local Velo = require(Modeles.Velo)
local Session = require(script.Parent.Session)

local CarryService = {}

local held: { [Player]: string } = {} -- outil choisi par chaque joueur
local showHandlers: { (Player) -> () } = {}

-- fn(joueur) après chaque changement de ce qu'il porte
function CarryService.onShow(fn: (Player) -> ())
	table.insert(showHandlers, fn)
end

-- Met l'outil choisi dans la main ; kind nil : les mains sont prises
local function showTool(character: Model, kind: string?)
	local current = character:FindFirstChild("Outil")
	if current then
		if current:GetAttribute("Kind") == kind then
			return
		end
		current:Destroy()
	end
	if kind then
		Outils.build(kind).Parent = character
	end
end

-- Redessine ce que le joueur tient, d'après sa sauvegarde et son outil choisi. À vélo, les caisses
-- vont sur les porte-caisses et les mains restent au guidon.
function CarryService.show(player: Player)
	local data = Session.data(player)
	for _, handler in showHandlers do
		handler(player)
	end
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not character or not humanoid or not root or not root:IsA("BasePart") then
		return
	end
	local old = character:FindFirstChild("Caisses")
	if old then
		old:Destroy()
	end
	local riding = data ~= nil and data.vehicle ~= ""
	local empty = not data or #data.carried == 0
	showTool(character, if data and empty and not riding then held[player] or Travail.TOOLS[1] else nil)
	if empty then
		return
	end
	local racks = Velo.racks(Caisse.SIZE.Y / 2)
	local ground = CFrame.new(0, -(humanoid.HipHeight + root.Size.Y / 2), 0)
	local model = Bloc.model(nil, "Caisses")
	for i, crate in data.carried do
		local offset = CFrame.new(0, 0.2 + (i - 1) * (Caisse.SIZE.Y + 0.2), -(Caisse.SIZE.Z / 2 + 0.8))
		if riding and racks[i] then
			offset = ground * racks[i]
		end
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
	Session.onAction("hold", function(player, _data, tool)
		if type(tool) == "string" and table.find(Travail.TOOLS, tool) then
			held[player] = tool
			CarryService.show(player)
		end
	end)
	Session.onLeave(function(player)
		held[player] = nil
	end)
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
