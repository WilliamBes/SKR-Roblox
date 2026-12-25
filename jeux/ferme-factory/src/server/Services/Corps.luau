-- Le corps d'un joueur dans le monde, à pied ou sur son véhicule : la place qu'il prend, et où le poser sans toucher un mur.
-- Le décor et les bâtiments arrivent pendant qu'il se promène (voir Chantier) : degager évite qu'il reste pris dedans.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Session = require(script.Parent.Session)

local Corps = {}

Corps.BODY = Vector3.new(1.8, 4, 1.8) -- la place qu'il lui faut à pied
local CLEAR = 0.6 -- studs laissés sous lui : une marche ou un trottoir ne compte pas
local ASIDE = { 3, 6, 10, 15, 21, 28, 36, 46, 58 } -- studs : où le mettre, de plus en plus loin

function Corps.body(player: Player): (Model?, Humanoid?, BasePart?)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not character or not humanoid or humanoid.Health <= 0 or not root or not root:IsA("BasePart") then
		return nil, nil, nil
	end
	return character, humanoid, root
end

-- Hauteur du personnage au-dessus du sol, sur ce véhicule ("" : à pied)
function Corps.heightOn(kind: string, humanoid: Humanoid, root: BasePart): number
	local car = Config.Vehicles[kind]
	return humanoid.HipHeight + root.Size.Y / 2 + (if car then car.lift or 0 else 0)
end

-- Le sol sous le personnage, tourné comme lui
function Corps.under(kind: string, humanoid: Humanoid, root: BasePart): CFrame
	local look = root.CFrame.LookVector
	return CFrame.new(root.Position - Vector3.new(0, Corps.heightOn(kind, humanoid, root), 0)) * CFrame.Angles(0, math.atan2(-look.X, -look.Z), 0)
end

-- Ce qu'il touche, posé là : la carrosserie de son véhicule, ou son corps à pied
local function touched(kind: string, feet: CFrame, filter: OverlapParams): boolean
	local car = Config.Vehicles[kind]
	local size, middle = Corps.BODY, feet * CFrame.new(0, CLEAR + Corps.BODY.Y / 2, 0)
	if car and car.body then
		local front, back = car.wheels[1], car.wheels[2]
		size = Vector3.new(car.body[1], car.body[2], front + back + 1.3)
		middle = feet * CFrame.new(0, car.step + 0.3 + size.Y / 2, (back - front) / 2)
	end
	return #workspace:GetPartBoundsInBox(middle, size, filter) > 0
end

-- Où le poser : là, sinon tourné, puis décalé de chacune de ces distances, pour ne toucher aucun mur. Rien de libre : là quand même
function Corps.clearing(kind: string, character: Model, feet: CFrame, distances: { number }): CFrame
	local filter = OverlapParams.new()
	filter.FilterDescendantsInstances = { character }
	filter.RespectCanCollide = true
	local away = { 0, table.unpack(distances) }
	for _, distance in away do
		for turn = 0, 7 do
			local angle = turn * math.pi / 4
			local at = feet * (if distance == 0 then CFrame.Angles(0, angle, 0) else CFrame.new(math.sin(angle) * distance, 0, math.cos(angle) * distance))
			if not touched(kind, at, filter) then
				return at
			end
		end
	end
	return feet
end

-- Ces objets viennent d'apparaître : le joueur qui se trouvait là où il y a maintenant un mur se retrouve juste à côté
function Corps.degager(objets: { Instance })
	local filter = OverlapParams.new()
	filter.FilterType = Enum.RaycastFilterType.Include
	filter.FilterDescendantsInstances = objets
	filter.RespectCanCollide = true
	for player, data in Session.all() do
		local character, humanoid, root = Corps.body(player)
		if character and humanoid and root then
			local kind = data.vehicle
			local feet = Corps.under(kind, humanoid, root)
			if touched(kind, feet, filter) then
				root.CFrame = Corps.clearing(kind, character, feet, ASIDE) * CFrame.new(0, Corps.heightOn(kind, humanoid, root), 0)
			end
		end
	end
end

return Corps
