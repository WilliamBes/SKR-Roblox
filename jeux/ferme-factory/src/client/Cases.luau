-- Les cases de culture de la carte et leur place, rangées par ferme. Les outils et le tutoriel cherchent la plus proche
-- plusieurs fois par seconde : relire à chaque fois toutes les cases des quatre fermes se sentait sur téléphone.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")

local Cases = {}

type Places = { [BasePart]: Vector3 }
local fields: { [Instance]: Places } = {} -- par ferme
local homes: { [Instance]: Places } = {} -- où chaque case est rangée
local NONE: Places = {}

local function add(tile: Instance)
	local parcel = tile.Parent
	local folder = parcel and parcel.Parent
	local farm = folder and folder.Parent
	if farm and tile:IsA("BasePart") and not homes[tile] then
		local field = fields[farm] or {}
		fields[farm], homes[tile] = field, field
		field[tile] = tile.Position
	end
end

local function remove(tile: Instance)
	local field = homes[tile]
	if field then
		field[tile :: BasePart] = nil
		homes[tile] = nil
	end
end

-- Les cases du joueur, avec la place de chacune ; vide tant qu'il n'a pas de ferme
function Cases.miennes(): Places
	for farm, field in fields do
		if farm:GetAttribute("Owner") == Players.LocalPlayer.UserId then
			return field
		end
	end
	return NONE
end

function Cases.start()
	CollectionService:GetInstanceAddedSignal("Case"):Connect(add)
	CollectionService:GetInstanceRemovedSignal("Case"):Connect(remove)
	for _, tile in CollectionService:GetTagged("Case") do
		add(tile)
	end
end

return Cases
