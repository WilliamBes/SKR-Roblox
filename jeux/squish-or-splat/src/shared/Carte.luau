-- Où se trouve chaque chose sur la carte. Repère d'un stand : le joueur arrive côté -Z (vers la place) et regarde +Z.
local Config = require(script.Parent.Config)

local Carte = {}

Carte.FLOOR = 1 -- hauteur du sol des stands

-- Centre du stand, tourné vers la place (LookVector vers le centre)
function Carte.stand(slot: number): CFrame
	local angle = (slot - 0.5) / Config.MaxPlayers * 2 * math.pi
	local position = Vector3.new(math.sin(angle), 0, math.cos(angle)) * Config.Map.standDistance
	return CFrame.lookAt(position, Vector3.zero) + Vector3.new(0, Carte.FLOOR, 0)
end

-- Milieu du plateau de la presse
function Carte.press(slot: number): CFrame
	return Carte.stand(slot) * CFrame.new(0, 0, 4)
end

-- Emplacement du bloc n (1 à 3), devant la presse
function Carte.block(slot: number, index: number): CFrame
	return Carte.stand(slot) * CFrame.new((2 - index) * 6.5, 1.1, -7)
end

-- Le joueur naît à côté de ses blocs, sans les cacher, et regarde sa presse
function Carte.spawn(slot: number): CFrame
	local at = (Carte.stand(slot) * CFrame.new(-12.5, 3.2, -8)).Position
	local press = Carte.press(slot).Position
	return CFrame.lookAt(at, Vector3.new(press.X, at.Y, press.Z))
end

-- Place n (1 à 50) sur les deux étagères, de chaque côté de la presse : 5 rangées de 5 par étagère.
-- Les premières places sont les plus proches de la presse, à hauteur des yeux.
Carte.SHELF_STEP = 4 -- hauteur entre deux planches
local ROWS = { 2, 1, 3, 4, 5 }
Carte.SHELF_ROWS = #ROWS
function Carte.shelf(slot: number, index: number): CFrame
	local i = index - 1
	local side = if i % 2 == 0 then 1 else -1
	local pair = i // 2
	local column = pair % 5
	local row = ROWS[pair // 5 + 1]
	return Carte.wing(slot, side) * CFrame.new((column - 2) * 3.1 * side, 0.55 + (row - 1) * Carte.SHELF_STEP, (row - 1) * 1.1)
end

-- Milieu d'une étagère, tournée vers le joueur et posée sur son socle
function Carte.wing(slot: number, side: number): CFrame
	return Carte.stand(slot) * CFrame.new(side * 17, 0.7, 6) * CFrame.Angles(0, math.rad(side * 24), 0)
end

function Carte.crush(): CFrame
	return CFrame.new(Config.Map.crush[1], Carte.FLOOR + 0.6, Config.Map.crush[3])
end

function Carte.giant(): CFrame
	return CFrame.new(Config.Map.giant[1], Carte.FLOOR, Config.Map.giant[3])
end

-- Machine à capsules, tournée vers la place
function Carte.capsules(): CFrame
	return CFrame.lookAt(Vector3.new(0, Carte.FLOOR, -Config.Map.capsules), Vector3.new(0, Carte.FLOOR, 0))
end

-- Socle du jouet de la semaine, sur la place, tourné vers son centre
function Carte.week(): CFrame
	local a = math.rad(Config.Map.week[1])
	local at = Vector3.new(math.sin(a), 0, math.cos(a)) * Config.Map.week[2]
	return CFrame.lookAt(at, Vector3.zero) + Vector3.new(0, Carte.FLOOR, 0)
end

-- Écran n (1 à 3) des classements, tourné vers la place
function Carte.ranking(index: number): CFrame
	local angle = math.rad((index - 2) * 11)
	local at = Vector3.new(math.sin(angle), 0, math.cos(angle)) * Config.Map.rankings
	return CFrame.lookAt(at, Vector3.zero) + Vector3.new(0, Carte.FLOOR, 0)
end

-- Plaque d'achat n de la place, sur son bord
function Carte.pad(angle: number): CFrame
	local a = math.rad(angle)
	local at = Vector3.new(math.sin(a), 0, math.cos(a)) * Config.Map.pads
	return CFrame.lookAt(at, Vector3.zero) + Vector3.new(0, Carte.FLOOR, 0)
end

-- Boutique de blocs, tournée vers la place : elle occupe une des trouées entre les stands
function Carte.blockShop(): CFrame
	local a = math.rad(Config.BlockShop.angle)
	return CFrame.lookAt(Vector3.new(math.sin(a), 0, math.cos(a)) * Config.BlockShop.distance, Vector3.zero)
end

-- Dessus du socle n, en arc de chaque côté du comptoir
function Carte.blockStand(index: number): CFrame
	local shop = Config.BlockShop
	local side = if index % 2 == 1 then -1 else 1
	local row = (index - 1) // 2
	local a = math.rad(shop.first + row * shop.step) * side
	return Carte.blockShop() * CFrame.new(math.sin(a) * shop.arc, shop.height + row * shop.rise, -math.cos(a) * shop.arc)
end

-- Bouton au sol qui ajoute une place à l'étagère
function Carte.upgrade(slot: number): CFrame
	return Carte.stand(slot) * CFrame.new(Config.Pads.upgrade[1], 0, Config.Pads.upgrade[2])
end

return Carte
