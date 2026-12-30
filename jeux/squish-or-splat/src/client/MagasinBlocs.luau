-- La boutique de blocs sur la carte : les blocs à débloquer sur leurs socles, avec leur nom et leur prix, l'enseigne et le
-- bloc géant du toit, qui tournent. Le bloc choisi par le joueur saute sur son socle : client/Comptoir permet de l'acheter.
-- Marcher sur la plaque devant le comptoir ouvre la fenêtre (client/Plaques).
-- Le bâtiment et les socles sont construits par le serveur (Decor/Attractions).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Blocs = require(ReplicatedStorage.Shared.Blocs)
local Carte = require(ReplicatedStorage.Shared.Carte)
local Config = require(ReplicatedStorage.Shared.Config)
local Comptoir = require(script.Parent.Comptoir)
local UI = require(script.Parent.Composants)
local Effets = require(script.Parent.Effets)
local ModeleBloc = require(script.Parent.ModeleBloc)

local MagasinBlocs = {}

local SEEN = 95 -- distance au-delà de laquelle les blocs des socles disparaissent et plus rien ne tourne
local SCALE, ROOF_SCALE = 0.72, 1.9

function MagasinBlocs.start(ctx: any)
	local base = Carte.blockShop()
	local folder = Instance.new("Folder")
	folder.Name = "MagasinBlocs"
	folder.Parent = workspace
	local display = Instance.new("Folder")
	display.Name = "Socles"
	display.Parent = folder

	local function anchor(at: CFrame, parent: Instance): Part
		local host = Instance.new("Part")
		host.Anchored = true
		host.CanCollide = false
		host.CanQuery = false
		host.CanTouch = false
		host.Transparency = 1
		host.Size = Vector3.one
		host.CFrame = at
		host.Parent = parent
		return host
	end

	-- Enseigne, écrite sur la façade
	local plate = anchor(base * CFrame.new(Config.BlockShop.sign[1], Config.BlockShop.sign[2], Config.BlockShop.sign[3]), folder)
	plate.Name = "Enseigne"
	plate.Size = Vector3.new(11, 2.6, 0.1)
	local face = UI.make("SurfaceGui", { Face = Enum.NormalId.Front, SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud, PixelsPerStud = 40, LightInfluence = 0, MaxDistance = 170, Parent = plate })
	local title = UI.text({ Size = UDim2.fromScale(1, 1), Max = 90, Parent = face })

	local roof = ModeleBloc.build("prism", 1)
	roof.model.Parent = folder

	local stands: { any } = {}
	for i = 1, Config.BlockShop.count do
		local at = Carte.blockStand(i)
		local host = anchor(at * CFrame.new(0, 5.5, 0), display)
		local gui = UI.make("BillboardGui", { Size = UDim2.fromScale(5, 1.9), LightInfluence = 0, MaxDistance = 70, Parent = host })
		stands[i] = {
			at = at,
			host = host,
			kind = "",
			name = UI.text({ Size = UDim2.fromScale(1, 0.55), Parent = gui }),
			price = UI.text({ Position = UDim2.fromScale(0, 0.55), Size = UDim2.fromScale(1, 0.45), Parent = gui }),
		}
	end

	-- Les blocs qui se débloquent, puis les blocs surprise s'il reste des socles
	local function kinds(): { string }
		local list = {}
		for _, kind in Config.BlockOrder do
			local info = Config.Blocks[kind]
			if info.unlock or (info.pass and (ctx.canBuy(info.pass) or Blocs.owns(Config, ctx.state, kind, ctx.state.passes))) then
				table.insert(list, kind)
			end
		end
		for _, kind in Config.SpecialOrder do
			table.insert(list, kind)
		end
		return list
	end

	local function refresh()
		local state = ctx.state
		if not state or not state.passes then
			return
		end
		title.Text = ctx.tr("ui_blocks")
		local list = kinds()
		for i, stand in stands do
			local kind = list[i]
			local info = Config.Blocks[kind]
			if stand.kind ~= kind then
				stand.kind = kind
				if stand.pate then
					stand.pate:destroy()
				end
				stand.pate = ModeleBloc.build(kind, (i - 1) % 5 + 1)
				stand.pate:pose(stand.at, SCALE, 1, 1, 1)
				stand.pate.model.Parent = display
			end
			stand.name.Text = ctx.tr("block_" .. kind)
			local color = UI.Colors.cash
			if info.special then
				stand.price.Text = "★"
			elseif Blocs.owns(Config, state, kind, if state.restricted then {} else state.passes) then
				stand.price.Text = "✓"
				color = Color3.fromHex("9dff7a")
			elseif info.pass then
				stand.price.Text = ctx.price(info.pass)
			elseif Blocs.price(Config, state, kind) then
				stand.price.Text = ctx.money(info.unlock.cost)
			else
				stand.price.Text = ctx.tr("lock_rebirth", { info.unlock.rebirths })
				color = Color3.fromHex("ffc4cc")
			end
			UI.paint(stand.price, color)
		end
	end
	ctx.onState(refresh)
	ctx.onLanguage(refresh)
	ctx.onPrices(refresh)

	local chosen = Comptoir.start(ctx, stands)
	ctx.onEvent("blockUnlocked", function(kind: string)
		for _, stand in stands do
			if stand.kind == kind then
				Effets.confetti((stand.at * CFrame.new(0, 3, 0)).Position, 30)
			end
		end
	end)

	local raised: any = nil -- socle dont le bloc saute
	local spin = Config.BlockShop.roof
	roof:pose(base * CFrame.new(0, spin, 1), ROOF_SCALE, 1, 1, 1)
	RunService.Heartbeat:Connect(function()
		local camera = workspace.CurrentCamera
		local near = camera ~= nil and (camera.CFrame.Position - base.Position).Magnitude < SEEN
		if (display.Parent ~= nil) ~= near then
			display.Parent = if near then folder else nil
		end
		if near then
			local clock = os.clock()
			roof:pose(base * CFrame.new(0, spin + math.sin(clock * 1.4) * 0.35, 1) * CFrame.Angles(0, math.sin(clock * 0.6) * 0.7, 0), ROOF_SCALE, 1, 1, 1)
			local index = chosen()
			local stand = if index then stands[index] else nil
			if raised and raised ~= stand and raised.pate then
				raised.pate:pose(raised.at, SCALE, 1, 1, 1)
			end
			raised = stand
			if stand and stand.pate then
				local jump = math.abs(math.sin(clock * 3.2))
				local squash = 1 + 0.1 * (1 - jump)
				stand.pate:pose(stand.at * CFrame.new(0, jump * 0.6, 0) * CFrame.Angles(0, math.sin(clock * 1.6) * 0.35, 0), SCALE * 1.12, squash, 1 / squash, squash)
			end
		end
	end)
end

return MagasinBlocs
