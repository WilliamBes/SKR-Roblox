-- Zone de chargement ou de déchargement : une estrade basse en planches, dont les quatre coins sont
-- marqués en jaune.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Palette = require(ReplicatedStorage.Shared.Palette)
local Bloc = require(script.Parent.Bloc)

local Marquage = {}

local C = Palette.couleurs
local V, CF = Vector3.new, CFrame.new

local CORNER = 1.6 -- longueur d'une branche de coin
local LINE = 0.45 -- largeur d'une branche de coin

-- cf : au sol, au centre de la zone. Renvoie une pièce invisible qui porte le panneau et les invites.
function Marquage.build(parent: Instance, cf: CFrame, width: number, depth: number): Part
	local model = Bloc.model(parent, "Marquage")
	Bloc.moule(model, `estrade:{width}x{depth}`, cf, function(m)
		-- Planches voisines, de teintes différentes et un peu décalées, sur un cadre sombre ; deux clous à chaque bout
		m.bois:pave(V(width - 0.5, 0.12, depth - 0.5), CF(0, 0.06, 0), C.boisSombre, { uni = true })
		local count = math.clamp(math.round(width / 1.8), 3, 10)
		local plank = width / count
		for i = 1, count do
			local x = -width / 2 + (i - 0.5) * plank
			local long = depth - (i * 7 % 3) * 0.12
			m.bois:pave(V(plank - 0.09, 0.16, long), CF(x, 0.12, 0), C.boisClair:Lerp(C.bois, (i * 5 % 4) / 3), { force = 0.4 })
			for _, s in { -1, 1 } do
				for _, side in { -1, 1 } do
					m.lisse:pave(V(0.11, 0.03, 0.11), CF(x + side * plank * 0.28, 0.21, s * (long / 2 - 0.75)), C.fer, { uni = true })
				end
			end
		end
		-- Les quatre coins, marqués en jaune
		for _, sideX in { -1, 1 } do
			for _, sideZ in { -1, 1 } do
				local x, z = sideX * width / 2, sideZ * depth / 2
				m.lisse:pave(V(CORNER, 0.14, LINE), CF(x - sideX * CORNER / 2, 0.19, z - sideZ * LINE / 2), C.jaune, { arete = 0.04, uni = true })
				m.lisse:pave(V(LINE, 0.14, CORNER - LINE), CF(x - sideX * LINE / 2, 0.19, z - sideZ * (CORNER + LINE) / 2), C.jaune, { arete = 0.04, uni = true })
			end
		end
	end, { ombre = false })
	local pad = Bloc.ghost(Bloc.part(model, V(width, 0.2, depth), cf * CF(0, 0.2, 0), C.jaune))
	pad.Transparency = 1
	return pad
end

-- Zone marquée avec son panneau et son invite, réservée au propriétaire de la ferme. De loin, le panneau
-- n'est qu'un dessin (voir client/Panneaux). size : { largeur, profondeur }
function Marquage.zone(parent: Instance, cf: CFrame, size: { number }, sign: string, icon: string, prompt: string): (Part, ProximityPrompt)
	local pad = Marquage.build(parent, cf, size[1], size[2])
	pad:SetAttribute("SignReach", Config.Storage.hint)
	pad:SetAttribute("SignNear", Config.Storage.detail)
	Bloc.sign(pad, sign, 5.5, icon)
	local press = Bloc.prompt(pad, prompt, "Action")
	press.MaxActivationDistance = 10
	press:SetAttribute("FarmOnly", true)
	return pad, press
end

return Marquage
