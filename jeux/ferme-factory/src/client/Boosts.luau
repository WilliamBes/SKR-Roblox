-- Les boosts en cours, sous l'argent, en petites étiquettes avec le temps qui reste : la météo du serveur d'abord, puis ceux
-- du joueur en violet, et ceux du serveur en or, avec un merci à ceux qui les offrent. Toucher la météo redit ce qu'elle fait ;
-- toucher un boost de serveur ouvre la boutique sur eux.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Format = require(ReplicatedStorage.Commun.Format)
local UI = require(script.Parent.Composants)

local Boosts = {}

local LEFT, TOP = 16, 71
local WIDE, TALL, GAP = 90, 28, 6
local COLUMNS = 3
local NAMES = 3 -- noms écrits dans le merci
-- La météo : l'attribut de workspace qui donne l'heure de sa fin, et son annonce (voir Messages)
local SKIES = {
	{ till = "Soleil", kind = "sun", icon = "soleil", tone = "orange" },
	{ till = "Averse", kind = "rain", icon = "🌧️", tone = "info" },
}

function Boosts.start(ctx: any)
	type Entry = { icon: string, tone: string, left: number, server: boolean?, sky: string? }
	type Slot = { button: TextButton, pill: UI.Pill, icon: Frame }
	local pills: { Slot } = {}
	-- La place i, dessinée la première fois qu'un boost l'occupe
	local function slot(i: number): Slot
		if pills[i] then
			return pills[i]
		end
		local column, line = (i - 1) % COLUMNS, (i - 1) // COLUMNS
		local button = UI.make("TextButton", {
			Name = "Boost" .. i,
			Position = UDim2.fromOffset(LEFT + column * (WIDE + GAP), TOP + line * (TALL + GAP)),
			Size = UDim2.fromOffset(WIDE, TALL),
			BackgroundTransparency = 1,
			Text = "",
			Visible = false,
			ZIndex = 5,
			Parent = ctx.gui,
		})
		button.Activated:Connect(function()
			if button:GetAttribute("Meteo") then
				ctx.showWeather(button:GetAttribute("Meteo"))
			elseif button:GetAttribute("Serveur") then
				ctx.openShop("server")
			end
		end)
		local pill = UI.pill({ Size = UDim2.fromScale(1, 1), Max = 17, Parent = button }, "", "purple")
		pill.label.Position, pill.label.Size = UDim2.new(0, 28, 0.1, 0), UDim2.new(1, -35, 0.8, 0)
		pills[i] = { button = button, pill = pill, icon = UI.emoji(pill.frame, "⭐", UDim2.new(0, 16, 0.5, 0), 22) }
		return pills[i]
	end
	local thanks = UI.make("Frame", { Name = "Merci", Size = UDim2.fromOffset(COLUMNS * (WIDE + GAP), 20), BackgroundTransparency = 1, Visible = false, ZIndex = 5, Parent = ctx.gui })
	UI.emoji(thanks, "❤️", UDim2.new(0, 11, 0.5, 0), 17)
	local names = UI.note({ Position = UDim2.fromOffset(24, 0), Size = UDim2.new(1, -24, 1, 0), Max = 14, TextColor3 = Color3.new(1, 1, 1), Outline = UI.Colors.outline, TextXAlignment = Enum.TextXAlignment.Left, Parent = thanks })

	local function write()
		local state = ctx.state
		if not state then
			return
		end
		local since = os.clock() - ctx.stateAt
		local list: { Entry } = {}
		for _, sky in SKIES do
			table.insert(list, { icon = sky.icon, tone = sky.tone, left = (workspace:GetAttribute(sky.till) or 0) - workspace:GetServerTimeNow(), sky = sky.kind })
		end
		for _, kind in Config.BoostOrder do
			table.insert(list, { icon = Config.Products[kind].icon, tone = "purple", left = (state.boosts[kind] or 0) - since })
		end
		local givers: { string } = {}
		for _, one in state.running do
			table.insert(list, { icon = Config.ServerBoosts[one.kind].icon, tone = "sel", left = one.left - since, server = true })
			if one.left > since then
				for _, name in one.names do
					if not table.find(givers, name) then
						table.insert(givers, name)
					end
				end
			end
		end
		local shown = 0
		for _, entry in list do
			if entry.left > 0 then
				shown += 1
				local place = slot(shown)
				place.pill.set(Format.time(math.ceil(entry.left)), entry.tone)
				UI.setEmoji(place.icon, entry.icon)
				place.button:SetAttribute("Serveur", entry.server)
				place.button:SetAttribute("Meteo", entry.sky)
			end
		end
		for i, place in pills do
			place.button.Visible = i <= shown
		end
		thanks.Visible = #givers > 0
		if #givers > 0 then
			local more = #givers - NAMES
			names.Text = ctx.tr("server_thanks", { table.concat(givers, ", ", 1, math.min(NAMES, #givers)) .. (if more > 0 then " +" .. more else "") })
			thanks.Position = UDim2.fromOffset(LEFT, TOP + math.ceil(shown / COLUMNS) * (TALL + GAP))
		end
	end
	ctx.onState(write)
	task.spawn(function()
		while true do
			task.wait(0.5)
			write()
		end
	end)
end

return Boosts
