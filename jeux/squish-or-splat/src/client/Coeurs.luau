-- Les cœurs des stands : un grand cœur avec le total à côté du nom, le bouton pour en mettre un chez les autres,
-- et la couronne du stand le plus aimé, au-dessus de la presse et sur la tête de son propriétaire.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Format = require(ReplicatedStorage.Commun.Format)
local Carte = require(ReplicatedStorage.Shared.Carte)
local Config = require(ReplicatedStorage.Shared.Config)
local UI = require(script.Parent.Composants)
local Effets = require(script.Parent.Effets)
local Fenetres = require(script.Parent.Fenetres)
local ModelePresse = require(script.Parent.ModelePresse)
local Pate = require(script.Parent.Pate)

local Coeurs = {}

local PINK = Color3.fromHex("ff2f68")
local SEEN = 160 -- distance au-delà de laquelle rien ne bouge
local HEAD_SCALE = 0.38

-- Un cœur rond et brillant, centré, tourné vers -Z
local function heart(lite: boolean?): any
	local o = Pate.new("Coeur", lite)
	for _, side in { -1, 1 } do
		o:ball(side * 0.6, 0, 0, 1.75, 2.9, 1.3, "ff2f68", 0, 0, side * -40)
		o:ball(side * 0.85, 0.32, -0.12, 1.25, 1.7, 1.2, "ff5f8d", 0, 0, side * -40)
	end
	o.minor = true
	o:ball(-1.05, 0.85, -0.6, 0.55, 0.3, 0.25, "ffd9e6", 0, 0, 35)
	o:ball(-1.42, 0.45, -0.5, 0.2, 0.22, 0.2, "ffd9e6")
	return o
end

-- Couronne dorée, un cœur rose sur le devant
local function crown(lite: boolean?): any
	local o = Pate.new("Couronne", lite)
	o:ring(0, 0.1, 0, 1.85, 0.4, "d18a00", 0, 0, 0, "F", 12)
	o:ring(0, 0.45, 0, 1.8, 0.55, "ffd43b", 0, 0, 0, "F", 12)
	o:ring(0, 0.8, 0, 1.85, 0.25, "fff08a", 0, 0, 0, "F", 12)
	for i = 0, 5 do
		local angle = i / 6 * 2 * math.pi
		local x, z = math.sin(angle) * 1.8, -math.cos(angle) * 1.8
		o:cone(x, 0.8, z, 0.95, 1.5, "ffd43b", 0, 0, 0, "F", 4)
		o:ball(x, 2.4, z, 0.5, 0.5, 0.5, "ff5fb0", 0, 0, 0, "N")
	end
	for _, side in { -1, 1 } do
		o:ball(side * 0.2, 0.62, -1.95, 0.5, 0.82, 0.36, "ff2f68", 0, 0, side * -40)
	end
	o.minor = true
	for i = 1, 11 do
		local angle = i / 12 * 2 * math.pi + math.pi
		o:ball(math.sin(angle) * 1.95, 0.45, math.cos(angle) * 1.95, 0.22, 0.22, 0.22, if i % 2 == 0 then "38d8ff" else "ffffff", 0, 0, 0, "N")
	end
	return o
end

function Coeurs.start(ctx: any)
	local folder = Instance.new("Folder")
	folder.Name = "Coeurs"
	folder.Parent = workspace
	local views: { [number]: any } = {}
	local heads: { [Player]: any } = {}

	local function remove(slot: number)
		local view = views[slot]
		if view then
			views[slot] = nil
			view.pate:destroy()
			view.host:Destroy()
			if view.crown then
				view.crown:destroy()
			end
		end
	end

	ctx.onEvent("stand", function(slot: number, fields: any)
		if fields.owner == 0 then
			remove(slot)
			return
		end
		local view = views[slot]
		if not view then
			if not fields.owner then
				return
			end
			local at = Carte.press(slot) * CFrame.new(-(ModelePresse.SIGN.X / 2 + 3.2), 18.9, -3.6)
			local host = Instance.new("Part")
			host.Name = "Total"
			host.Anchored = true
			host.CanCollide, host.CanTouch, host.CanQuery = false, false, false
			host.Transparency = 1
			host.Size = Vector3.one
			host.CFrame = at * CFrame.new(0, 0, -1.6)
			host.Parent = folder
			local gui = UI.make("BillboardGui", { Size = UDim2.fromScale(4, 1.7), LightInfluence = 0, MaxDistance = 150, Parent = host })
			local label = UI.text({ Size = UDim2.fromScale(1, 1), Text = "0", Parent = gui });
			(label:FindFirstChildOfClass("UIStroke") :: UIStroke).Enabled = true
			view = { owner = fields.owner, at = at, host = host, label = label, pate = heart(), beat = 0 }
			view.pate:pose(at, 1.35, 1, 1, 1)
			view.pate.model.Parent = folder
			views[slot] = view
		end
		if fields.hearts then
			view.label.Text = Format.number(fields.hearts)
		end
		if fields.loved ~= nil and fields.loved ~= (view.crown ~= nil) then
			if view.crown then
				view.crown:destroy()
				view.crown = nil
			else
				view.crown = crown()
				view.crown.model.Parent = folder
				Effets.sparkle((Carte.press(slot) * CFrame.new(0, 28, 0)).Position, UI.Colors.cash, 1.5)
			end
		end
	end)

	-- Un cœur vient d'être mis : ils s'envolent du joueur vers le panneau
	ctx.onEvent("heart", function(slot: number, userId: number)
		local view = views[slot]
		local giver = Players:GetPlayerByUserId(userId)
		local root = giver and giver.Character and giver.Character.PrimaryPart
		if not view then
			return
		end
		if userId == ctx.player.UserId or view.owner == ctx.player.UserId then
			ctx.sound("good", 1.2)
		end
		local from = if root then root.Position + Vector3.new(0, 2, 0) else view.at.Position - Vector3.new(0, 12, 0)
		local flying = {}
		for i = 1, 7 do
			local pate = heart(true)
			pate.model.Parent = folder
			flying[i] = { pate = pate, wait = i * 0.07, side = Vector3.new(math.random(-6, 6), math.random(2, 8), math.random(-6, 6)) }
		end
		local started = os.clock()
		local left = #flying
		while left > 0 do
			local clock = os.clock() - started
			for i, one in flying do
				local t = (clock - one.wait) / 0.9
				if t >= 1 then
					one.pate:destroy()
					flying[i] = nil
					left -= 1
					view.beat = 1
				else
					local k = math.max(0, t)
					local place = from:Lerp(view.at.Position, k * k) + one.side * math.sin(k * math.pi)
					one.pate:pose(CFrame.new(place) * view.at.Rotation * CFrame.Angles(0, 0, math.sin(clock * 9 + i) * 0.3), if t < 0 then 0.02 else 0.3 + 0.2 * k, 1, 1, 1)
				end
			end
			RunService.RenderStepped:Wait()
		end
		Effets.sparkle(view.at.Position, PINK, 1.2)
	end)

	-- Bouton chez les autres, au-dessus du vote quand il est là
	local near: number? = nil
	local give = Fenetres.action(ctx.gui, UDim2.new(0.5, -150, 1, -156), UDim2.fromOffset(300, 62), "pink", function()
		if near then
			ctx.send("heart", near)
		end
	end, 26)
	give.button.Name = "Aimer"
	give.button.Visible = false
	local vote = ctx.gui:WaitForChild("Vote") :: Frame
	local function closest(): number?
		local root = ctx.player.Character and ctx.player.Character.PrimaryPart
		local hearted = ctx.state and ctx.state.hearted
		if not root or not hearted or ctx.atBlockShop() then
			return nil
		end
		local best: number?, distance = nil, Config.Hearts.reach
		for slot, view in views do
			local d = (Carte.stand(slot).Position - root.Position).Magnitude
			if view.owner ~= ctx.player.UserId and d < distance and not hearted[tostring(view.owner)] then
				best, distance = slot, d
			end
		end
		return best
	end
	task.spawn(function()
		while true do
			task.wait(0.15)
			near = closest()
			give.set("❤ " .. ctx.tr("ui_heart"), "pink")
			give.button.Position = UDim2.new(0.5, -150, 1, if vote.Visible then -276 else -156)
			give.button.Visible = near ~= nil
		end
	end)

	Players.PlayerRemoving:Connect(function(player)
		if heads[player] then
			heads[player]:destroy()
			heads[player] = nil
		end
	end)
	RunService.RenderStepped:Connect(function(dt)
		local eye = workspace.CurrentCamera.CFrame.Position
		local clock = os.clock()
		for slot, view in views do
			if (view.at.Position - eye).Magnitude < SEEN then
				view.beat *= math.exp(-5 * dt)
				-- Deux battements rapprochés, puis une pause ; plus fort quand un cœur arrive
				local phase = clock % 1.3
				local pulse = math.exp(-((phase - 0.15) * 12) ^ 2) + 0.7 * math.exp(-((phase - 0.4) * 12) ^ 2)
				local size = 1 + pulse * 0.07 + view.beat * 0.35
				view.pate:pose(view.at, 1.35, size, size, size)
				if view.crown then
					view.crown:pose(Carte.press(slot) * CFrame.new(0, 28.6 + math.sin(clock * 1.6) * 0.35, 0) * CFrame.Angles(0, math.sin(clock * 0.7) * 0.5, 0), 1.7, 1, 1, 1)
				end
			end
		end
		-- Sur la tête du propriétaire, cachée quand il est en crêpe
		for _, player in Players:GetPlayers() do
			local character = player.Character
			local head = character and character:FindFirstChild("Head") :: BasePart?
			local on = player:GetAttribute("Loved") == true and head ~= nil and not (character :: Model):GetAttribute("Flat")
			local worn = heads[player]
			if on and not worn then
				worn = crown(true)
				worn.model.Parent = folder
				heads[player] = worn
			elseif worn and not on then
				worn:destroy()
				heads[player] = nil
				worn = nil
			end
			if worn and head then
				worn:pose(head.CFrame * CFrame.new(0, head.Size.Y / 2 + 0.1, 0), HEAD_SCALE, 1, 1, 1)
			end
		end
	end)
end

return Coeurs
