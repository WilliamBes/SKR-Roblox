-- Les titres que montrent les joueurs, au-dessus de leur tête, avec leur nom dessous, et devant leur nom dans la discussion.
-- Le serveur dit seulement lequel (attributs « Titre » et « Offerts » du joueur) ; chaque appareil l'écrit dans sa langue.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TextChatService = game:GetService("TextChatService")

local Config = require(ReplicatedStorage.Shared.Config)
local Titres = require(ReplicatedStorage.Shared.Titres)
local DessinTitre = require(script.Parent.DessinTitre)
local Flottant = require(script.Parent.Flottant)
local UI = require(script.Parent.Composants)

local TitresJoueurs = {}

local LETTERS, NAME = 17, 14 -- hauteur des lettres du titre et du nom
local WIDTH, HEIGHT = 280, 52
local ABOVE = 0.9 -- studs entre le milieu de la tête et le bas du texte
local REACH = 75 -- distance d'apparition, en studs
local FULL = 22 -- vu de plus loin, le texte rétrécit avec le personnage
local TALL = 5 -- un véhicule plus haut que cela au-dessus de la tête (montgolfière) laisse le titre sur la tête
local STEP = 1 / 20 -- secondes entre deux changements de couleur

type Shown = { drawn: DessinTitre.Title, gui: BillboardGui }

local shown: { [Player]: Shown } = {}
local forget: { [Player]: () -> () } = {} -- ne plus suivre la langue pour un joueur parti

-- Son titre et ses boosts offerts, nil s'il n'en montre aucun
local function titleOf(player: Player): (any, number)
	local given: any = player:GetAttribute("Offerts")
	return Titres.find(Config, player:GetAttribute("Titre")), if type(given) == "number" then given else 0
end

-- Au-dessus du toit quand il conduit
local function lift(label: Flottant.Label, character: Model, head: BasePart)
	local vehicle = character:FindFirstChild("Vehicule")
	local above, through = ABOVE, false
	if vehicle and vehicle:IsA("Model") then
		local box, size = vehicle:GetBoundingBox()
		local roof = box.Position.Y + size.Y / 2 - head.Position.Y
		through = roof > TALL
		above = if through then ABOVE else math.max(ABOVE, roof + 0.3)
	end
	label.lift(above, through)
end

local function watch(ctx: any, player: Player)
	local label: Flottant.Label? = nil
	local own = player == ctx.player

	local function write()
		if label then
			(label.root.Parent :: Instance):Destroy()
			label = nil
			shown[player] = nil
		end
		local character = player.Character
		local head = character and character:FindFirstChild("Head")
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		if not character or not head or not head:IsA("BasePart") or not humanoid then
			return
		end
		local title, given = titleOf(player)
		-- Le nom écrit par Roblox passerait sous le titre : le jeu l'écrit à sa place. On ne voit pas le sien.
		if not own then
			humanoid.DisplayDistanceType = if title then Enum.HumanoidDisplayDistanceType.None else Enum.HumanoidDisplayDistanceType.Viewer
		end
		if not title then
			return
		end
		local new = Flottant.new(head, "Titre", WIDTH, HEIGHT, ABOVE, REACH, true, FULL)
		local drawn = DessinTitre.new(new.root, UDim2.new(0.5, 0, 1, if own then -16 else -30), LETTERS)
		DessinTitre.show(ctx, drawn, title, given)
		if not own then
			UI.text({ AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromScale(0.5, 1), Size = UDim2.new(1, 0, 0, NAME), Max = NAME, Text = player.DisplayName, Parent = new.root })
		end
		lift(new, character, head)
		label = new
		shown[player] = { drawn = drawn, gui = new.root.Parent :: BillboardGui }
	end

	local function arrive(character: Model)
		-- Un véhicule monté ou quitté change la hauteur du toit
		local function ride(child: Instance)
			if child.Name == "Vehicule" then
				task.wait() -- ses pièces arrivent avec lui, ou sont déjà parties
				local head = character:FindFirstChild("Head")
				if label and head and head:IsA("BasePart") then
					lift(label, character, head)
				end
			end
		end
		character.ChildAdded:Connect(ride)
		character.ChildRemoved:Connect(ride)
		if character:WaitForChild("Head", 20) and character:WaitForChild("Humanoid", 20) then
			write()
		end
	end
	player.CharacterAdded:Connect(arrive)
	player:GetAttributeChangedSignal("Titre"):Connect(write)
	player:GetAttributeChangedSignal("Offerts"):Connect(write)
	forget[player] = ctx.onLanguage(write)
	if player.Character then
		task.spawn(arrive, player.Character)
	end
end

function TitresJoueurs.start(ctx: any)
	Players.PlayerAdded:Connect(function(player)
		watch(ctx, player)
	end)
	Players.PlayerRemoving:Connect(function(player)
		if forget[player] then
			forget[player]()
		end
		shown[player], forget[player] = nil, nil
	end)
	for _, player in Players:GetPlayers() do
		watch(ctx, player)
	end
	local since = 0
	RunService.Heartbeat:Connect(function(dt)
		since += dt
		if since < STEP then
			return
		end
		since = 0
		for _, one in shown do
			if one.gui.Enabled then
				one.drawn.step(os.clock())
			end
		end
	end)

	-- Dans la discussion : « [Grand cœur ×7] Nom : », dans la couleur du titre
	TextChatService.OnIncomingMessage = function(message: TextChatMessage)
		local player = message.TextSource and Players:GetPlayerByUserId(message.TextSource.UserId)
		if not player then
			return nil
		end
		local title, given = titleOf(player)
		if not title then
			return nil
		end
		local colors = Titres.style(title, given).colors
		local properties = Instance.new("TextChatMessageProperties")
		properties.PrefixText = `<font color="#{UI.rgb(colors[math.min(2, #colors)]):ToHex()}">[{DessinTitre.text(ctx, title, given)}]</font> {message.PrefixText}`
		return properties
	end
end

return TitresJoueurs
