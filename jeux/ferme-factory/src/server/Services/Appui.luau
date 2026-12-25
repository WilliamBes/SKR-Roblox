-- Invites à deux actions : un appui bref fait la première, garder la touche fait la seconde. La seconde n'est proposée qu'au
-- moment où elle sert ; le reste du temps, l'invite répond dès qu'on la presse. Dessinée par client/Invites.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)

local Appui = {}

-- Propose la seconde action : la clé de son texte, et ce qui s'écrit après (un prix). Sans clé, elle disparaît
function Appui.proposer(prompt: ProximityPrompt, key: string?, value: string?)
	prompt:SetAttribute("HoldKey", key)
	prompt:SetAttribute("HoldValue", value)
	prompt.HoldDuration = if key then Config.Press.hold else 0
end

-- short(joueur) : appui bref, ou invite à une seule action ; long(joueur) : touche gardée jusqu'au bout
function Appui.ecouter(prompt: ProximityPrompt, short: (Player) -> (), long: (Player) -> ())
	-- Depuis quand chaque joueur appuie. Rien ici : l'invite n'avait qu'une action quand il l'a pressée
	local since: { [Player]: number } = setmetatable({}, { __mode = "k" }) :: any
	prompt.PromptButtonHoldBegan:Connect(function(player)
		since[player] = os.clock()
	end)
	prompt.Triggered:Connect(function(player)
		local began = since[player]
		since[player] = nil
		if began and os.clock() - began < Config.Press.hold * 3 then
			long(player)
		else
			short(player)
		end
	end)
	prompt.PromptButtonHoldEnded:Connect(function(player)
		local began = since[player]
		if not began then
			return
		end
		local held = os.clock() - began
		-- Roblox annonce la fin d'un appui complet juste avant son déclenchement : on lui laisse un instant
		task.delay(Config.Press.settle, function()
			if since[player] == began then
				since[player] = nil
				-- Lâchée en chemin : c'était un appui bref, même un peu lent
				if held < Config.Press.hold then
					short(player)
				end
			end
		end)
	end)
end

return Appui
