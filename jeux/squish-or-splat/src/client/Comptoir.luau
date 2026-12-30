-- Le comptoir de la boutique de blocs : dès que le joueur est dans la boutique, un bouton ouvre la fenêtre de tous les
-- blocs. Devant un socle, ou en touchant son bloc, une barre dit ce que fait ce bloc et permet de l'acheter tout de suite.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Blocs = require(ReplicatedStorage.Shared.Blocs)
local Carte = require(ReplicatedStorage.Shared.Carte)
local Config = require(ReplicatedStorage.Shared.Config)
local AchatBloc = require(script.Parent.AchatBloc)
local UI = require(script.Parent.Composants)
local Fenetres = require(script.Parent.Fenetres)

local Comptoir = {}

local WIDTH, HEIGHT = 620, 88
local BOTTOM = -122 -- au-dessus de « Ma presse » et du bouton de slime
local TICK = 0.1

local function flat(a: Vector3, b: Vector3): number
	return Vector3.new(a.X - b.X, 0, a.Z - b.Z).Magnitude
end

-- stands : socles de MagasinBlocs ({ at, kind }). Renvoie une fonction qui dit lequel est choisi.
function Comptoir.start(ctx: any, stands: { any }): () -> number?
	local shop = Config.BlockShop
	local center = Carte.blockShop().Position
	local chosen: number? = nil
	local picked: { index: number, from: Vector3 }? = nil -- bloc touché du doigt, jusqu'à ce que le joueur s'éloigne
	local inside = false
	local offer: AchatBloc.Offer? = nil

	local all = Fenetres.action(ctx.gui, UDim2.new(0.5, -150, 1, BOTTOM - 62), UDim2.fromOffset(300, 62), "mint", function()
		ctx.openBlocks()
	end, 26)
	all.button.Name = "TousLesBlocs"
	all.button.Visible = false

	local bar = UI.make("Frame", { Name = "Comptoir", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, BOTTOM), Size = UDim2.fromOffset(WIDTH, HEIGHT), BackgroundTransparency = 1, Visible = false, Parent = ctx.gui })
	local face = UI.surface(bar, "card", 18)
	local name = UI.text({ Position = UDim2.fromOffset(16, 6), Size = UDim2.fromOffset(232, 28), Max = 25, TextColor3 = UI.Colors.ink, TextXAlignment = Enum.TextXAlignment.Left, Parent = face })
	local note = UI.note({ Position = UDim2.fromOffset(16, 35), Size = UDim2.fromOffset(232, 40), Max = 16, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, TextColor3 = UI.Colors.ink, Parent = face })
	local buy = Fenetres.action(face, UDim2.fromOffset(256, 12), UDim2.fromOffset(164, 58), "go", function()
		if offer then
			offer.act()
		end
	end, 27)
	buy.button.Name = "AcheterBloc"
	local odds = Fenetres.action(face, UDim2.fromOffset(428, 12), UDim2.fromOffset(106, 58), "info", function()
		local stand = chosen and stands[chosen]
		if stand then
			ctx.openOdds(stand.kind)
		end
	end, 20)
	odds.button.Name = "ChancesBloc"
	local _, moreFace = UI.bubbleButton({ Name = "VoirTout", Position = UDim2.fromOffset(542, 12), Size = UDim2.fromOffset(62, 58), ZIndex = 3, Parent = face }, "mint", 14, function()
		ctx.openBlocks()
	end)
	UI.icon(moreFace, "question", UDim2.fromScale(0.5, 0.5), 40)

	-- Toucher un bloc le choisit aussi, même de loin
	for i, stand in stands do
		local hit = Instance.new("Part")
		hit.Name = "Toucher"
		hit.Anchored = true
		hit.CanCollide, hit.CanTouch = false, false
		hit.Transparency = 1
		hit.Size = Vector3.new(4.4, 5, 4.4)
		hit.CFrame = stand.at * CFrame.new(0, 2, 0)
		local click = Instance.new("ClickDetector")
		click.MaxActivationDistance = shop.touch
		click.Parent = hit
		click.MouseClick:Connect(function()
			local root = ctx.player.Character and ctx.player.Character.PrimaryPart
			if root and stand.kind ~= "" then
				picked = { index = i, from = root.Position }
				ctx.sound("select")
			end
		end)
		hit.Parent = stand.host
	end

	local places = {}
	for i, stand in stands do
		places[i] = { x = stand.at.Position.X, z = stand.at.Position.Z }
	end
	local function find(root: BasePart): number?
		local position = root.Position
		if picked then
			if flat(position, picked.from) < shop.leave then
				return picked.index
			end
			picked = nil
		end
		local look = root.CFrame.LookVector
		local index = Blocs.facing(places, position.X, position.Z, { x = look.X, z = look.Z }, shop.near, shop.turn)
		return if index and stands[index].kind ~= "" then index else nil
	end

	local function update()
		local root = ctx.player.Character and ctx.player.Character.PrimaryPart
		local state = ctx.state
		local open = root ~= nil and state ~= nil and state.passes ~= nil and state.tutorial == 0
		inside = open and flat(root.Position, center) < shop.reach
		chosen = if open then find(root) else nil
		local free = not ctx.fenetres.any()
		local stand = chosen and stands[chosen]
		bar.Visible = free and stand ~= nil
		all.button.Visible = free and inside and stand == nil
		all.set(ctx.tr("ui_allBlocks"), "mint")
		if not stand then
			return
		end
		offer = AchatBloc.offer(ctx, stand.kind)
		name.Text = ctx.tr("block_" .. stand.kind)
		note.Text = ctx.tr("block_" .. stand.kind .. "_info")
		odds.set(ctx.tr("ui_odds"), "info")
		buy.button.Visible = offer ~= nil
		if offer then
			buy.set(offer.text, offer.tone)
		end
	end
	task.spawn(function()
		while true do
			update()
			task.wait(TICK)
		end
	end)

	-- Dans la boutique, les boutons des stands voisins laissent la place
	function ctx.atBlockShop(): boolean
		return inside or chosen ~= nil
	end
	return function()
		return chosen
	end
end

return Comptoir
