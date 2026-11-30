-- Hauteur du terrain en cratère autour des usines. Logique pure, testée hors Studio.
export type Settings = {
	inner: number, -- distance au centre où la falaise commence
	rim: number, -- distance de la crête
	outer: number, -- fin du terrain
	height: number, -- hauteur de la crête
	roughness: number, -- irrégularité de la crête en studs
	step: number, -- hauteur d'une terrasse
	spurInner: number, -- début des éperons rocheux entre deux usines
	spurWidth: number,
	spurHeight: number,
	seed: number,
}

local Relief = {}

-- Hauteur en (x, z). 0 sur toute la zone de jeu. plotCount : les éperons passent entre les usines.
function Relief.height(x: number, z: number, settings: Settings, plotCount: number): number
	local radius = math.sqrt(x * x + z * z)
	if radius > settings.outer then
		return 0
	end
	local height = 0
	if radius >= settings.inner then
		local t = math.min(1, (radius - settings.inner) / (settings.rim - settings.inner))
		local noise = math.noise(x / 45, z / 45, settings.seed * 0.37)
		local raw = settings.height * t + noise * settings.roughness * 2 * math.min(1, t * 2)
		-- Terrasses, avec au moins une marche pour que la falaise soit nette
		height = math.max(1, math.floor(raw / settings.step + 0.5)) * settings.step
	end
	if radius >= settings.spurInner and radius < settings.rim then
		local sector = math.pi * 2 / plotCount
		local offset = math.atan2(z, x) % sector - sector / 2
		local lateral = math.abs(radius * math.sin(offset))
		if lateral < settings.spurWidth then
			local rise = math.min(1, (radius - settings.spurInner) / (settings.inner - settings.spurInner))
			height = math.max(height, settings.spurHeight * rise * (1 - (lateral / settings.spurWidth) ^ 2))
		end
	end
	return height
end

return Relief
