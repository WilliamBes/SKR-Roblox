-- Ce que chaque joueur tient : ses caisses dans les bras, sinon l'outil choisi dans la main.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Travail = require(ReplicatedStorage.Shared.Travail)
local Modeles = script.Parent.Parent.Modeles
local Bloc = require(Modeles.Bloc)
local Caisse = require(Modeles.Caisse)
local Outils = require(Modeles.Outils)
local Vehicules = require(Modeles.Vehicules)
local Session = require(script.Parent.Session)

local CarryService = {}

-- Sur un véhicule, une boîte à œufs tourne le dos à la route : son couvercle ne cache plus les œufs au conducteur
local OPEN_BACK = CFrame.Angles(0, math.pi, 0)

type Shown = { key: string, model: Model, n: number }
type Load = { holder: BasePart, kind: string, crates: { Shown } }

local held: { [Player]: string } = {} -- outil choisi par chaque joueur
-- Ce que montre chaque modèle « Caisses » : sur quoi, et ses caisses dans l'ordre du chargement
local loads: { [Instance]: Load } = setmetatable({}, { __mode = "k" }) :: any
local levels: { [Instance]: number } = setmetatable({}, { __mode = "k" }) :: any -- cran d'eau montré par chaque seau tenu
local showHandlers: { (Player) -> () } = {}

-- fn(joueur) après chaque changement de ce qu'il porte
function CarryService.onShow(fn: (Player) -> ())
	table.insert(showHandlers, fn)
end

-- Met l'outil choisi dans la main, au rang en service ; kind nil : les mains sont prises. Le rang d'avant reste en main tant que les
-- formes du nouveau ne sont pas prêtes
local function showTool(character: Model, data: any, kind: string?)
	local rank = if kind then Outils.rang(kind, data) else nil
	local current = character:FindFirstChild("Outil")
	if current then
		local same = current:GetAttribute("Kind") == kind
		if same and (current:GetAttribute("Rank") == rank or not Outils.prete(kind :: string, rank :: number)) then
			return
		end
		current:Destroy()
	end
	if kind and rank then
		Outils.build(kind, rank).Parent = character
	end
end

-- Le niveau de l'eau suit ce qui reste dans le seau, par crans
local function showWater(character: Model, data: any)
	local tool = character:FindFirstChild("Outil")
	if not tool or tool:GetAttribute("Kind") ~= "can" then
		return
	end
	local steps = Config.CanSteps
	local level = math.ceil(data.can / Travail.tools(Config, data).can * steps - 1e-6)
	if levels[tool] ~= level then
		levels[tool] = level
		Outils.eau(tool, level / steps)
	end
end

-- Redessine ce que le joueur tient, d'après sa sauvegarde et son outil choisi. Sur un véhicule, les caisses
-- vont sur ses porte-caisses et les mains restent au guidon ; sans porte-caisses, le joueur garde la sienne.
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

	local riding = data ~= nil and data.vehicle ~= ""
	local empty = not data or #data.carried == 0
	showTool(character, data, if data and empty and not riding then held[player] or Travail.TOOLS[1] else nil)
	if data then
		showWater(character, data)
	end
	local old = character:FindFirstChild("Caisses")
	if empty then
		if old then
			old:Destroy()
		end
		return
	end
	local racks = if riding then Vehicules.racks(data.vehicle, Caisse.SIZE.Y / 2) else {}
	local ground = CFrame.new(0, -(humanoid.HipHeight + root.Size.Y / 2 + (if riding then Config.Vehicles[data.vehicle].lift or 0 else 0)), 0)
	-- Sur une remorque, les caisses tournent avec elle (voir VehicleService : l'attache garde sa place au repos)
	local vehicle = if riding then character:FindFirstChild("Vehicule") else nil
	local trailer = vehicle and vehicle:FindFirstChild("Remorque")
	local hub = if trailer and trailer:IsA("Model") then trailer.PrimaryPart else nil
	local holder: BasePart = hub or root
	local rest = if hub then (hub:FindFirstChild("Attache") :: Instance):GetAttribute("Repos") :: CFrame else CFrame.identity
	-- Seules les caisses qui changent sont refaites : un gros chargement en compte des dizaines
	local load = if old then loads[old] else nil
	if old and (not load or load.holder ~= holder or load.kind ~= data.vehicle) then
		old:Destroy()
		old, load = nil, nil
	end
	local model = old or Bloc.model(nil, "Caisses")
	local crates: { Shown } = if load then load.crates else {}
	loads[model] = { holder = holder, kind = data.vehicle, crates = crates }
	model:SetAttribute("Arms", racks[1] == nil) -- les bras portent (voir client/Portage)
	for i = #crates, #data.carried + 1, -1 do
		crates[i].model:Destroy()
		crates[i] = nil
	end
	for i, crate in data.carried do
		local key = Caisse.key(crate)
		local shown = crates[i]
		if shown and shown.key == key then
			if i <= Caisse.DETAILED and shown.n ~= crate.n then
				shown.n = crate.n
				Caisse.update(shown.model, crate)
			end
			continue
		elseif shown then
			shown.model:Destroy()
		end
		local offset = CFrame.new(0, 0.2 + (i - 1) * (Caisse.SIZE.Y + 0.2), -(Caisse.SIZE.Z / 2 + 0.8))
		if racks[i] then
			offset = ground * racks[i] * (if crate.item == "egg" then OPEN_BACK else CFrame.identity)
		end
		local built = Caisse.loaded(model, crate, root.CFrame * offset, i)
		crates[i] = { key = key, model = built, n = crate.n }
		for _, part in built:GetChildren() do
			if part:IsA("BasePart") then
				local weld = Instance.new("Weld")
				weld.Part0 = holder
				weld.Part1 = part
				weld.C0 = rest:Inverse() * root.CFrame:ToObjectSpace(part.CFrame)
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
	-- Un rang de plus se voit aussitôt dans la main, et l'eau baisse à chaque arrosage
	Session.onState(function(player, data)
		local character = player.Character
		local tool = character and character:FindFirstChild("Outil")
		if character and tool then
			showTool(character, data, tool:GetAttribute("Kind") :: string)
			showWater(character, data)
		end
	end)
	Session.onLeave(function(player)
		held[player] = nil
	end)
	Session.onReset(function(player)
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
