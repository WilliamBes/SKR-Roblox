-- Réglages choisis par le joueur : volumes (de 0 à 1), langue et conduite. Module pur : config = Config.
local Reglages = {}

-- language "" : celle du compte Roblox
function Reglages.new(config: any): any
	local settings = { language = "", steering = config.Steerings[1] }
	for _, channel in config.AudioChannels do
		settings[channel] = 1
	end
	return settings
end

-- Change un réglage demandé par le joueur. Renvoie false si la valeur n'est pas permise.
function Reglages.set(config: any, settings: any, key: any, value: any): boolean
	if table.find(config.AudioChannels, key) then
		if type(value) ~= "number" or value ~= value then
			return false
		end
		settings[key] = math.clamp(value, 0, 1)
		return true
	elseif key == "steering" then
		if not table.find(config.Steerings, value) then
			return false
		end
		settings.steering = value
		return true
	elseif key == "language" then
		for _, language in config.Languages do
			if language.code == value then
				settings.language = value
				return true
			end
		end
	end
	return false
end

return Reglages
