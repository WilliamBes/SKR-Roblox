-- Le panneau devant chaque parcelle du champ : sur ses planches, le logo de ce qu'on y plante et, à côté, une ardoise où chaque
-- appareil écrit le nom, la qualité et le nombre de graines (tag « PanneauGraine », voir client/PanneauxGraines). À son pied, un sac
-- des mêmes graines. Repère : au sol, au milieu, face vers -Z.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Palette = require(ReplicatedStorage.Shared.Palette)
local Semences = require(ReplicatedStorage.Shared.Semences)
local Annexes = require(script.Parent.Annexes)
local Batir = require(script.Parent.Batir)
local Bloc = require(script.Parent.Bloc)
local Logos = require(script.Parent.Logos)
local Roues = require(script.Parent.Roues)
local Voirie = require(script.Parent.Voirie)

local PanneauGraine = {}

local C = Palette.couleurs
local V, CF = Vector3.new, CFrame.new
local clair, sombre = Palette.clair, Palette.sombre
local tourne = Roues.tourne

local LARGE, HAUT = 5.1, 2.5 -- des planches
local MILIEU = 3.2 -- leur hauteur au-dessus du sol
local LOGO = CF(1.5, MILIEU, -0.22) -- à gauche de qui le regarde
local ARDOISE = V(2.75, 2, 0.1)
local PLACE = CF(-1, MILIEU, -0.2)

local function cadre(m: any)
	for _, s in { -1, 1 } do
		local x = s * (LARGE / 2 + 0.22)
		m.pierre:pave(V(1, 0.5, 1), CF(x, 0.2, 0), if s > 0 then C.pierre else clair(C.pierre, 0.1), { arete = 0.12, uni = true })
		m.bois:pave(V(0.46, 4.7, 0.46), CF(x, 2.6, 0), C.boisSombre, { axe = 2, arete = 0.07, uni = true })
		for _, y in { 0.72, MILIEU - HAUT / 2 - 0.28 } do
			m.metal:pave(V(0.56, 0.16, 0.56), CF(x, y, 0), C.fer, { uni = true })
		end
		-- Jambe de force sous le petit toit, et ferrures des planches
		m.bois:pave(V(0.2, 1.05, 0.2), CF(x, 4.5, -0.5) * tourne(-48, 0, 0), C.bois, { uni = true })
		for _, y in { -0.85, 0.85 } do
			m.metal:pave(V(0.72, 0.24, 0.3), CF(s * (LARGE / 2 - 0.12), MILIEU + y, 0), C.fer, { uni = true })
			m.lisse:losange(V(0.16, 0.16, 0.08), CF(s * (LARGE / 2 - 0.3), MILIEU + y, -0.17), C.acier, { uni = true })
		end
	end
	-- Quatre planches qui ne se valent pas, entre deux lisses
	for i = 0, 3 do
		local y = MILIEU - HAUT / 2 + (i + 0.5) * HAUT / 4
		m.bois:pave(V(LARGE - (i * 5 % 3) * 0.07, HAUT / 4 - 0.05, 0.2), CF((i % 2 - 0.5) * 0.05, y, 0), C.boisClair:Lerp(C.bois, (i * 3 % 4) * 0.16), { axe = 1, arete = 0.04, uni = true })
	end
	for _, s in { -1, 1 } do
		m.bois:pave(V(LARGE + 0.9, 0.22, 0.36), CF(0, MILIEU + s * (HAUT / 2 + 0.1), 0), C.boisSombre, { axe = 1, arete = 0.05, uni = true })
	end
	-- L'ardoise et sa baguette, une craie sur le rebord
	m.lisse:pave(ARDOISE + V(0.2, 0.2, 0), PLACE * CF(0, 0, 0.06), C.boisSombre, { arete = 0.03, uni = true })
	m.lisse:pave(ARDOISE, PLACE, sombre(C.sapin, 0.5), { uni = true })
	m.bois:pave(V(ARDOISE.X + 0.3, 0.1, 0.26), PLACE * CF(0, -ARDOISE.Y / 2 - 0.1, -0.1), C.bois, { uni = true })
	m.lisse:cylindre(0.4, 0.1, PLACE * CF(-0.7, -ARDOISE.Y / 2, -0.12) * Roues.COUCHE, C.creme, 5, { uni = true })
	-- Petit toit de tuiles, des deux côtés
	Batir.toit(m, LARGE + 1.7, { { 0, 0.72 }, { 1.05, 0 } }, CF(0, 4.92, 0), C.bleu, { couche = m.lisse, rangs = 2, large = 0.95, rive = 0.3 })
	-- L'herbe reprend au pied
	for i, spot in { { -2.5, 0.65 }, { 2.35, 0.6 }, { 2.95, -0.6 }, { -0.6, 0.25 } } do
		Voirie.touffe(m.lisse, V(spot[1], 0, spot[2]), 0.5 + (i % 2) * 0.12, i)
	end
end

-- Ce qui dépend de la culture : son logo des deux côtés, et le sac ouvert à son pied
local function culture(crop: string): (any) -> ()
	return function(m: any)
		Logos.pastille(m, crop, LOGO, 1.95)
		Logos.pastille(m, crop, CF(0, MILIEU, 0.12) * tourne(0, 180, 0), 2.1)
		local info = Config.Items[crop].color
		Annexes.sac(m, CF(2.05, 0, -0.95) * tourne(0, 24, 0), V(1.05, 1.15, 0.95), C.paille, nil, Color3.fromRGB(info[1], info[2], info[3]))
	end
end

-- Pose le panneau. Renvoie son ardoise, qui porte l'invite et les nombres à écrire
function PanneauGraine.build(parent: Instance, cf: CFrame): Part
	local model = Bloc.model(parent, "PanneauGraine")
	Bloc.moule(model, "panneau-graine", cf, cadre, { fondre = { "metal", "pierre" } })
	Bloc.mur(model, V(LARGE + 0.9, 5, 0.7), cf * CF(0, 2.5, 0), Enum.Material.Wood)
	local board = Bloc.ghost(Bloc.part(model, V(ARDOISE.X, ARDOISE.Y, 0.05), cf * PLACE * CF(0, 0, -0.05), C.sapin))
	board.Name = "Ardoise"
	board.Transparency = 1
	board:SetAttribute("Crop", "")
	board:AddTag("PanneauGraine")
	return board
end

-- Accorde le panneau à ce qu'on plante. rarity : la qualité semée, 0 sans graine ; count : combien il en reste de cette qualité
function PanneauGraine.montrer(board: Part, crop: string, rarity: number, count: number)
	if board:GetAttribute("Crop") ~= crop then
		local model = board.Parent :: Model
		local old = model:FindFirstChild("Culture")
		if old then
			old:Destroy()
		end
		local cf = board.CFrame * (PLACE * CF(0, 0, -0.05)):Inverse()
		Bloc.moule(Bloc.model(model, "Culture"), "panneau-graine:" .. crop, cf, culture(crop))
		board:SetAttribute("Crop", crop)
	end
	board:SetAttribute("Rarity", rarity)
	board:SetAttribute("Count", count)
end

-- Fabriqué d'avance, pour la première parcelle comme pour un changement de culture
function PanneauGraine.essai(bin: Instance)
	local board = PanneauGraine.build(bin, CFrame.identity)
	PanneauGraine.montrer(board, Semences.FIRST, 0, 0)
	for _, crop in Config.CropOrder do
		PanneauGraine.montrer(board, crop, 0, 0)
	end
end

return PanneauGraine
