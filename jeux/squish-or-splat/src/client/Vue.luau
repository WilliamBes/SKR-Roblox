-- La caméra devant la presse : rien ne cache les blocs ni le jouet. Elle s'installe à l'arrivée et dès que le joueur
-- touche un bloc ou la presse, et rend la main au premier pas.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Carte = require(ReplicatedStorage.Shared.Carte)
local Config = require(ReplicatedStorage.Shared.Config)

local Vue = {}

function Vue.start(ctx: any)
	local on = false
	local camera = workspace.CurrentCamera
	local current: CFrame? = nil

	local function release()
		if on then
			on = false
			current = nil
			camera.CameraType = Enum.CameraType.Custom
			ctx.zoom(false)
		end
	end
	-- La caméra est-elle posée devant la presse ? Sinon le joueur se promène.
	function ctx.atPress(): boolean
		return on
	end
	function ctx.pressView()
		if ctx.player:GetAttribute("Stand") then
			on = true
		end
	end
	local function arrived(character: Model)
		character:WaitForChild("HumanoidRootPart", 10)
		task.wait(0.2) -- le serveur pose le personnage devant sa presse
		ctx.pressView()
	end
	ctx.player.CharacterAdded:Connect(arrived)
	if ctx.player.Character then
		task.spawn(arrived, ctx.player.Character)
	end
	ctx.player:GetAttributeChangedSignal("Stand"):Connect(ctx.pressView)

	RunService:BindToRenderStep("VuePresse", Enum.RenderPriority.Camera.Value, function(dt)
		if not on then
			return
		end
		local slot = ctx.player:GetAttribute("Stand")
		local character = ctx.player.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		local root = character and character.PrimaryPart
		if not slot or not humanoid or not root or humanoid.MoveDirection.Magnitude > 0.1 then
			release()
			return
		end
		if (root.Position - Carte.stand(slot).Position).Magnitude > Config.Press.reach then
			release()
			return
		end
		-- Écran étroit (téléphone debout) : on recule pour garder les trois blocs
		local size = camera.ViewportSize
		local back = Config.Camera.back * math.max(1, Config.Camera.aspect / (size.X / math.max(1, size.Y)))
		local height = Config.Camera.height
		if ctx.state and ctx.state.step ~= "blocks" and not ctx.state.autoOn then
			back *= Config.Camera.near
			height *= Config.Camera.near
		end
		local stand = Carte.stand(slot)
		local goal = CFrame.lookAt((stand * CFrame.new(0, height, -back)).Position, (stand * CFrame.new(0, Config.Camera.look, 0)).Position)
		camera.CameraType = Enum.CameraType.Scriptable
		current = (current or camera.CFrame):Lerp(goal, 1 - math.exp(-6 * dt))
		camera.CFrame = current :: CFrame
	end)
end

return Vue
