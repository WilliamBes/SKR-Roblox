-- Tests de Connues (luau tests/Connues.test.luau) : une forme enregistrée se retrouve malgré les arrondis, et plus du tout dès
-- qu'elle a changé.
local Connues = require("../src/shared/Connues")

-- Une forme quelconque de count points, chacun déplacé de bruit(i)
local function forme(count: number, bruit: ((number) -> number)?): any
	local trace = { points = {}, tones = {}, normals = {}, toneOf = {}, normalOf = {}, corners = {} }
	for i = 1, 5 do
		trace.tones[i] = { R = i / 7, G = i / 9, B = i / 11 }
	end
	for i, s in { -1, 1 } do
		trace.normals[i] = { X = s, Y = 0, Z = 0 }
	end
	for i = 1, count do
		local b = if bruit then bruit(i) else 0
		trace.points[i] = { X = math.sin(i) * 3 + b, Y = math.cos(i * 2) * 2 + b, Z = math.sin(i * 3) + b }
		trace.toneOf[i], trace.normalOf[i] = i % 5 + 1, i % 2 + 1
		trace.corners[i] = i
	end
	return trace
end

local registre: Connues.Registre = {}
assert(Connues.trouver(registre, forme(24)) == nil, "un registre vide ne connaît rien")
Connues.ajouter(registre, 101, forme(24))
Connues.ajouter(registre, 102, forme(3000))
assert(Connues.trouver(registre, forme(24)) == 101 and Connues.trouver(registre, forme(3000)) == 102, "chacune a son numéro")

-- Une autre machine arrondit autrement, ou décale tout d'un rien
for _, count in { 24, 3000 } do
	local autre = forme(count, function(i)
		return if i % 3 == 0 then 6e-7 else -4e-7
	end)
	assert(Connues.trouver(registre, autre) ~= nil, "les arrondis ne comptent pas")
	local decalee = forme(count, function()
		return 8e-6
	end)
	assert(Connues.trouver(registre, decalee) ~= nil, "un même décalage non plus")
end

-- Un modèle a changé
local function refusee(pourquoi: string, changer: (any) -> ())
	for _, count in { 24, 3000 } do
		local trace = forme(count)
		changer(trace)
		assert(Connues.trouver(registre, trace) == nil, pourquoi)
	end
end
refusee("quatre points déplacés d'un centième", function(trace)
	for i = 9, 12 do
		trace.points[i].Y += 0.01
	end
end)
refusee("un détail glissé de biais", function(trace)
	for i = 5, 20 do
		local point = trace.points[i]
		point.X, point.Y, point.Z = point.X + 0.1, point.Y + 0.1, point.Z - 0.1
	end
end)
refusee("la même forme retournée", function(trace)
	for _, point in trace.points do
		point.X = -point.X
	end
end)
refusee("une nuance à peine changée", function(trace)
	trace.tones[2].G += 1 / 255
end)
refusee("une autre couleur, aussi claire", function(trace)
	for _, tone in trace.tones do
		tone.R, tone.G = tone.R + 0.2, tone.G - 0.1
	end
end)
refusee("des arêtes adoucies", function(trace)
	trace.normals[1] = { X = -0.9, Y = 0.435, Z = 0 }
end)
refusee("un triangle de moins", function(trace)
	for _ = 1, 3 do
		table.remove(trace.corners)
	end
end)

-- Deux formes voisines ne se confondent pas
local voisine = forme(24, function(i)
	return if i == 5 then 0.002 else 0
end)
Connues.ajouter(registre, 103, voisine)
assert(Connues.trouver(registre, voisine) == 103 and Connues.trouver(registre, forme(24)) == 101, "chacune garde le sien")

print("Connues : OK")
