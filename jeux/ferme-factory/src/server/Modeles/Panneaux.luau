-- Les grands panneaux du village : le tableau des prix, et le coin des classements avec son podium. Les écrans sont
-- dessinés par chaque appareil (tags « TableauPrix » et « Classement », voir client/TableauPrix et client/Classements) ;
-- les trois premiers du classement montent sur le podium (voir Services/RankingService).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Palette = require(ReplicatedStorage.Shared.Palette)
local Batir = require(script.Parent.Batir)
local Bloc = require(script.Parent.Bloc)
local Fresques = require(script.Parent.Fresques)
local Jardins = require(script.Parent.Jardins)
local Place = require(script.Parent.Place)

local Panneaux = {}

local C = Palette.couleurs
local V, CF = Vector3.new, CFrame.new
local clair, sombre = Palette.clair, Palette.sombre
local OR = C.jaune:Lerp(C.orange, 0.22)
local ARGENT = clair(C.acier, 0.35)
local BRONZE = C.brique:Lerp(C.jaune, 0.25)

local function tourne(x: number, y: number, z: number): CFrame
	return CFrame.Angles(math.rad(x), math.rad(y), math.rad(z))
end

local function P(x: number, y: number): Vector2
	return Vector2.new(x, y)
end

----------------------------------------------------------------------------------------------------
-- Cadre de bois autour d'un écran : poteaux sur dés de pierre, moulures, toit de bardeaux, lanternes et fronton sculpté

type Cadre = { width: number, height: number, y: number }

local function cadre(look: Cadre): (any) -> ()
	return function(m)
		local w, h, y = look.width / 2, look.height / 2, look.y
		local top = y + h
		for _, s in { -1, 1 } do
			local x = s * (w + 0.95)
			m.pierre:pave(V(2, 1.1, 2), CF(x, 0.55, 0.3), C.pierre, { arete = 0.18 })
			m.pierre:pave(V(1.6, 0.4, 1.6), CF(x, 1.25, 0.3), clair(C.pierre, 0.12), { arete = 0.12, uni = true })
			m.bois:pave(V(1, top + 0.9, 1), CF(x, (top + 0.9) / 2 + 0.6, 0.3), C.boisSombre, { axe = 2, arete = 0.16, force = 0.7 })
			for _, ring in { 1.9, top - 0.4 } do
				m.metal:pave(V(1.14, 0.3, 1.14), CF(x, ring, 0.3), C.fer, { arete = 0.06, uni = true })
			end
			-- Jambe de force sous le toit, lanterne sur le poteau
			m.bois:tube({ V(x, top - 0.9, 0.1), V(x, top + 1.1, -1.5) }, 0.42, C.bois, { pans = 4, uni = true, ouvert = true })
			Batir.lanterne(m, CF(x, y + h * 0.35, -0.22), 1.15)
		end
		-- Fond de planches, puis moulure à deux ressauts autour de l'écran
		Batir.planches(m.bois, look.width + 1, look.height + 0.8, CF(0, y - h - 0.4, 0.36), C.bois, { large = 1.3 })
		Batir.planches(m.bois, look.width + 1, look.height + 0.8, CF(0, y - h - 0.4, 0.5) * tourne(0, 180, 0), C.bois, { large = 1.3 })
		m.bois:pave(V(look.width + 0.8, look.height + 0.6, 0.06), CF(0, y, 0.43), sombre(C.bois, 0.35), { uni = true }) -- arrête la lumière entre les planches
		for _, s in { -1, 1 } do
			m.bois:pave(V(look.width + 1.5, 0.72, 0.8), CF(0, y + s * (h + 0.36), 0), C.boisClair, { axe = 1, arete = 0.14, force = 0.6 })
			m.bois:pave(V(look.width + 0.3, 0.2, 0.96), CF(0, y + s * (h + 0.12), 0), C.boisSombre, { axe = 1, arete = 0.05, uni = true })
			m.bois:pave(V(0.72, look.height + 0.1, 0.8), CF(s * (w + 0.36), y, 0), C.boisClair, { axe = 2, arete = 0.14, force = 0.6 })
			m.bois:pave(V(0.2, look.height + 0.1, 0.96), CF(s * (w + 0.12), y, 0), C.boisSombre, { axe = 2, arete = 0.05, uni = true })
			for _, t in { -1, 1 } do
				m.bois:pave(V(1.1, 1.1, 0.9), CF(s * (w + 0.36), y + t * (h + 0.36), -0.06), C.boisSombre, { arete = 0.2, uni = true })
				m.lisse:losange(V(0.6, 0.6, 0.3), CF(s * (w + 0.36), y + t * (h + 0.36), -0.55), OR, { uni = true })
			end
		end
		-- Petit toit en appentis des deux côtés, teinté à la pose
		Batir.toit(m, look.width + 5.4, { { 0, 1.9 }, { 2.4, 0.3 }, { 2.9, 0.14 } }, CF(0, top + 0.95, 0.2), Batir.BLANC, { rangs = 2 })
		m.bois:pave(V(look.width + 4.6, 0.4, 0.5), CF(0, top + 1.2, -1.5), C.bois, { axe = 1, arete = 0.08, uni = true })
		m.bois:pave(V(look.width + 4.6, 0.4, 0.5), CF(0, top + 1.2, 1.9), C.bois, { axe = 1, arete = 0.08, uni = true })
		-- Fronton, posé sur le toit
		m.bois:contour({ P(-3.6, 0), P(3.6, 0), P(3.3, 0.7), P(2.3, 1), P(1.5, 2.3), P(0.7, 2.9), P(-0.7, 2.9), P(-1.5, 2.3), P(-2.3, 1), P(-3.3, 0.7) }, 0.5, CF(0, top + 1.1, -2.55), C.bois, { arete = 0.1, uni = true })
	end
end

-- Le cadre et son fronton. Le dessin du fronton est une forme à part : deux panneaux de même taille partagent leur cadre
local dessins: { [string]: (any, CFrame) -> () }
local function dresser(parent: Instance, cf: CFrame, look: Cadre, crest: string, roof: Color3)
	Bloc.moule(parent, `panneau:{look.width}`, cf, cadre(look), { fondre = { "metal" }, teinte = { toit = roof } })
	Bloc.moule(parent, `panneau:fronton:{crest}`, cf * CF(0, look.y + look.height / 2 + 2.7, -2.86), function(m)
		dessins[crest](m, CFrame.identity)
	end)
end

-- Médaillon doré du fronton. cf : son centre, face vers -Z
local function medaillon(m: any, cf: CFrame, color: Color3)
	m.lisse:tour({ { 1.05, -0.1 }, { 1.05, 0.12 }, { 0.86, 0.2 }, { 0.8, 0.12 }, { 0, 0.12, color } }, cf * tourne(-90, 0, 0), OR, { pans = 14, uni = true })
end

dessins = {
	-- Trois pièces empilées et une courbe qui monte
	prix = function(m: any, cf: CFrame)
		medaillon(m, cf, C.sapin)
		for i, h in { 0.3, 0.55, 0.85 } do
			m.lisse:pave(V(0.3, h, 0.14), cf * CF(-0.46 + (i - 1) * 0.42, -0.5 + h / 2, -0.18), if i == 3 then C.jaune else C.creme, { uni = true })
		end
		m.lisse:tube({ cf * V(-0.58, 0.02, -0.22), cf * V(-0.1, 0.3, -0.22), cf * V(0.16, 0.2, -0.22), cf * V(0.56, 0.58, -0.22) }, 0.1, C.jaune, { pans = 4, uni = true })
	end,
	-- Une horloge
	playtime = function(m: any, cf: CFrame)
		medaillon(m, cf, C.creme)
		for k = 0, 11 do
			local a = k * math.pi / 6
			m.lisse:pave(V(0.08, if k % 3 == 0 then 0.2 else 0.1, 0.06), cf * CF(math.sin(a) * 0.64, math.cos(a) * 0.64, -0.14) * CFrame.Angles(0, 0, -a), C.encre, { uni = true })
		end
		m.lisse:pave(V(0.12, 0.5, 0.06), cf * CF(0, 0.2, -0.18), C.encre, { uni = true })
		m.lisse:pave(V(0.42, 0.11, 0.06), cf * CF(0.17, 0, -0.2), C.rouge, { uni = true })
		m.lisse:losange(V(0.2, 0.2, 0.16), cf * CF(0, 0, -0.2), OR, { uni = true })
	end,
	-- Un sac de pièces
	money = function(m: any, cf: CFrame)
		medaillon(m, cf, C.sapin)
		local bag = cf * CF(0, -0.62, -0.18)
		m.lisse:tour({ { 0.3, 0 }, { 0.5, 0.22 }, { 0.46, 0.56 }, { 0.2, 0.84 }, { 0.32, 1.06 }, { 0, 1.02 } }, bag, C.paille, { pans = 8, uni = true })
		m.lisse:anneau(0.22, 0.09, bag * CF(0, 0.86, 0), C.rouge, 7, 4, { uni = true })
		m.lisse:tour({ { 0.24, 0 }, { 0.24, 0.1 }, { 0, 0.1 } }, bag * CF(0, 0.42, -0.42) * tourne(-90, 0, 0), C.jaune, { pans = 9, uni = true })
	end,
}

-- Ce qui arrête le joueur : les deux dés, et l'écran avec ses planches et sa fresque
local function murs(parent: Instance, cf: CFrame, look: Cadre)
	for _, s in { -1, 1 } do
		Bloc.mur(parent, V(1.6, look.y + look.height / 2, 1.6), cf * CF(s * (look.width / 2 + 0.95), (look.y + look.height / 2) / 2, 0.3), Enum.Material.Wood)
	end
	Bloc.mur(parent, V(look.width + 1.5, look.height + 1.4, 2.2), cf * CF(0, look.y, 0.8), Enum.Material.Wood)
end

-- Au dos des planches : la vallée, à une heure du jour
local function fresque(parent: Instance, cf: CFrame, look: Cadre, heure: string)
	Fresques.poser(parent, cf * CF(0, look.y, 0.6) * tourne(0, 180, 0), look.width - 0.4, look.height - 0.2, heure)
end

local function ecran(parent: Instance, cf: CFrame, look: Cadre, color: Color3): Part
	local screen = Bloc.part(parent, V(look.width, look.height, 0.3), cf * CF(0, look.y, -0.05), color)
	Bloc.ghost(screen)
	return screen
end

----------------------------------------------------------------------------------------------------
-- Tableau des prix. base : au sol de la place, façade vers la fontaine

local PRIX: Cadre = { width = 16.4, height = 9.4, y = 7.2 }
function Panneaux.prix(parent: Instance, base: CFrame)
	local model = Bloc.model(parent, "TableauDesPrix")
	dresser(model, base, PRIX, "prix", C.rouge)
	fresque(model, base, PRIX, "matin")
	murs(model, base, PRIX)
	local screen = ecran(model, base, PRIX, sombre(C.bois, 0.4))
	screen.Name = "Ecran"
	screen:AddTag("TableauPrix")
	-- Au pied : une gerbe de blé et un bac fleuri de chaque côté
	for _, s in { -1, 1 } do
		Jardins.pots(model, base * CF(s * 5.6, 0, -1.6) * tourne(0, s * 12, 0))
	end
end

----------------------------------------------------------------------------------------------------
-- Coin des classements

local RANG: Cadre = { width = 12.8, height = 11.4, y = 8.2 }
-- Marches du podium : x, hauteur, métal. La première au milieu
Panneaux.MARCHES = { { 0, 3.4, OR }, { -4.7, 2.4, ARGENT }, { 4.7, 1.6, BRONZE } } :: { { any } }

-- Coupe à deux anses. cf : au pied
local function coupe(m: any, cf: CFrame, size: number, color: Color3)
	local s = size
	m.bois:pave(V(0.9, 0.3, 0.9) * s, cf * CF(0, 0.15 * s, 0), C.boisSombre, { arete = 0.05 * s, uni = true })
	m.metal:tour({ { 0.32 * s, 0.3 * s }, { 0.12 * s, 0.46 * s }, { 0.1 * s, 0.7 * s }, { 0.24 * s, 0.82 * s }, { 0.5 * s, 1.1 * s }, { 0.6 * s, 1.75 * s }, { 0.66 * s, 1.82 * s }, { 0.54 * s, 1.82 * s }, { 0.4 * s, 1.2 * s }, { 0, 1.1 * s } }, cf, color, { pans = 10 })
	for _, side in { -1, 1 } do
		m.metal:tube({ cf * (V(side * 0.56, 1.62, 0) * s), cf * (V(side * 0.95, 1.66, 0) * s), cf * (V(side * 0.92, 1.24, 0) * s), cf * (V(side * 0.44, 1.02, 0) * s) }, 0.12 * s, color, { pans = 5, uni = true })
	end
	m.lisse:losange(V(0.42, 0.42, 0.16) * s, cf * CF(0, 1.46 * s, -0.58 * s), C.creme, { uni = true })
end

-- Laurier : deux rameaux qui se rejoignent. cf : au centre, face vers -Z
local function laurier(m: any, cf: CFrame, radius: number, color: Color3)
	for _, s in { -1, 1 } do
		for k = 0, 5 do
			local a = math.rad(-78 + k * 27)
			m.lisse:losange(V(0.34, 0.62, 0.12) * radius, cf * CF(s * math.cos(a) * radius, math.sin(a) * radius, 0) * CFrame.Angles(0, 0, s * (a + math.rad(18))), if k % 2 == 0 then color else clair(color, 0.18), { uni = true })
		end
	end
end

-- Estrade, podium, tapis, arche et colonnes : tout ce qui ne bouge pas. Repère : au sol de l'esplanade, au milieu
local ESTRADE = 0.6
local function scene(m: any)
	local at = CF(0, 0, -5.4)
	-- Estrade de pierre à deux marches
	m.pierre:pave(V(18.4, 0.32, 9.6), at * CF(0, 0.16, 0), C.pierre, { arete = 0.1 })
	m.pierre:pave(V(17, 0.32, 8.4), at * CF(0, 0.44, 0), clair(C.pierre, 0.14), { arete = 0.1 })
	for i = 0, 7 do
		m.pierre:carreau(V(2, 0.2, 0.1), at * CF(-7.35 + i * 2.1, 0.46, -4.22), if i % 2 == 0 then C.pierre:Lerp(C.creme, 0.5) else C.brique, { arete = 0.03, uni = true })
	end
	-- Tapis rouge bordé d'or, de l'allée jusqu'à la première marche
	for _, piece in { { -7.4, 0.03, 13.2 }, { 1.2, ESTRADE + 0.02, 4.1 } } do
		local z, y, long = piece[1] - 1.2, piece[2], piece[3]
		if y > 0.1 then
			z = -5.4 - 4.2 + long / 2
		else
			z, long = -13.15, 6.3
		end
		m.lisse:face({ V(-1.7, y, z - long / 2), V(1.7, y, z - long / 2), V(1.7, y, z + long / 2), V(-1.7, y, z + long / 2) }, Vector3.yAxis, C.rouge)
		for _, s in { -1, 1 } do
			m.lisse:face({ V(s * 1.7, y, z - long / 2), V(s * 1.95, y, z - long / 2), V(s * 1.95, y, z + long / 2), V(s * 1.7, y, z + long / 2) }, Vector3.yAxis, OR)
		end
	end
	for _, step in { { 0.34, -10.22, 0.3 }, { ESTRADE + 0.02, -9.64, 0.3 } } do
		m.lisse:pave(V(3.9, step[1], 0.62), CF(0, step[1] / 2, step[2] + 0.28), C.rouge, { uni = true })
	end
	-- Marches du podium : pierre claire, tranche de métal, médaille et laurier
	for i, step in Panneaux.MARCHES do
		local x, height, metal = step[1], step[2], step[3]
		local block = at * CF(x, ESTRADE, 0.4)
		m.pierre:pave(V(4.5, height, 4.4), block * CF(0, height / 2, 0), C.pierre:Lerp(C.creme, 0.55), { arete = 0.12, force = 0.5 })
		m.pierre:pave(V(4.7, 0.4, 4.6), block * CF(0, 0.2, 0), C.pierre, { arete = 0.1, uni = true })
		m.metal:pave(V(4.7, 0.3, 4.6), block * CF(0, height - 0.05, 0), metal, { arete = 0.1, uni = true })
		m.lisse:carreau(V(3.7, 3.6, 0.1), block * CF(0, height + 0.12, 0) * tourne(90, 0, 0), C.rouge, { arete = 0.04, uni = true })
		local seal = block * CF(0, height * 0.5 + 0.06, -2.24)
		local r = math.min(0.86, height * 0.3)
		m.metal:tour({ { r, -0.04 }, { r, 0.1 }, { r * 0.8, 0.14 }, { 0, 0.14 } }, seal * tourne(-90, 0, 0), metal, { pans = 12, uni = true })
		laurier(m, seal * CF(0, 0, -0.06), r * 1.3, C.feuille)
		-- La coupe de chacun, au coin de sa marche
		coupe(m, block * CF(if i == 2 then -1.55 else 1.55, height + 0.12, -1.35), if i == 1 then 1.05 else 0.85, metal)
	end
	-- Arche dorée derrière les vainqueurs, couronnée d'une étoile
	local arch = at * CF(0, ESTRADE, 3.3)
	for _, s in { -1, 1 } do
		m.pierre:tour({ { 0.95, 0 }, { 0.95, 0.5 }, { 0.7, 0.8 }, { 0.56, 1.1 }, { 0.5, 7.6 }, { 0.72, 7.9 }, { 0.72, 8.2 } }, arch * CF(s * 7.4, 0, 0), C.pierre:Lerp(C.creme, 0.5), { pans = 10 })
		m.lisse:tour({ { 0.74, 8.2 }, { 0.9, 8.6 }, { 0.6, 9.1 }, { 0, 9.3 } }, arch * CF(s * 7.4, 0, 0), OR, { pans = 9 })
		-- Bannière suspendue à la colonne
		local hang = arch * CF(s * 7.4, 7.2, -0.62)
		m.lisse:contour({ P(-0.85, 0), P(0.85, 0), P(0.85, -3.9), P(0, -3.1), P(-0.85, -3.9) }, 0.08, hang, if s < 0 then C.bleu else C.rouge, { uni = true })
		m.lisse:pave(V(2.1, 0.16, 0.16), hang * CF(0, 0.05, -0.02), OR, { uni = true })
		m.lisse:losange(V(0.8, 0.8, 0.1), hang * CF(0, -1.5, -0.06), OR, { uni = true })
	end
	local bow = {}
	for k = 0, 10 do
		local a = math.pi - k * math.pi / 10
		table.insert(bow, arch * V(math.cos(a) * 7.4, 8.1 + math.sin(a) * 3.4, 0))
	end
	m.lisse:tube(bow, 0.62, OR, { pans = 6 })
	for k = 1, 9 do
		if k ~= 5 then
			m.lumiere:losange(V(0.5, 0.5, 0.5), CF(bow[k + 1]) * CF(0, 0, -0.45), C.lampe, { uni = true })
		end
	end
	local star = {}
	for k = 0, 9 do
		local a, r = math.pi / 2 + k * math.pi / 5, if k % 2 == 0 then 1.5 else 0.66
		table.insert(star, P(math.cos(a) * r, math.sin(a) * r))
	end
	m.lisse:contour(star, 0.5, arch * CF(0, 11.9, -0.3), C.jaune, { arete = 0.14, uni = true })
	-- Cordons de velours le long du tapis
	for _, s in { -1, 1 } do
		local posts = { V(s * 3.1, 0, -10.9), V(s * 3.1, 0, -13.2), V(s * 3.1, 0, -15.5) }
		for i, post in posts do
			m.metal:tour({ { 0.42, 0 }, { 0.4, 0.12 }, { 0.09, 0.22 }, { 0.09, 2 }, { 0.2, 2.12 }, { 0.2, 2.3 }, { 0, 2.42 } }, CF(post), OR, { pans = 8, uni = true })
			local after = posts[i + 1]
			if after then
				m.lisse:tube({ post + V(0, 2, 0), post:Lerp(after, 0.25) + V(0, 1.55, 0), post:Lerp(after, 0.5) + V(0, 1.4, 0), post:Lerp(after, 0.75) + V(0, 1.55, 0), after + V(0, 2, 0) }, 0.2, C.rougeSombre, { pans = 6, uni = true, ouvert = true })
			end
		end
	end
end

-- Le podium attend les trois premiers : chaque « Marche » invisible porte son rang
local function podium(parent: Instance, floor: CFrame)
	local model = Bloc.model(parent, "Podium")
	Bloc.moule(model, "classements:scene", floor, scene, { fondre = { "metal" } })
	local at = floor * CF(0, 0, -5.4)
	Bloc.mur(model, V(17.6, ESTRADE, 9), at * CF(0, ESTRADE / 2, 0), Enum.Material.Slate)
	for i, step in Panneaux.MARCHES do
		local height = step[2] + 0.12
		local block = Bloc.mur(model, V(4.5, height, 4.4), at * CF(step[1], ESTRADE + height / 2, 0.4), Enum.Material.Slate)
		block.Name = "Marche"
		block:SetAttribute("Rang", i)
		block:AddTag("Podium")
		local seal = Bloc.ghost(Bloc.part(model, V(1.4, 1.4, 0.05), at * CF(step[1], ESTRADE + step[2] * 0.5 + 0.06, 0.4 - 2.42), C.creme))
		seal.Transparency = 1
		Bloc.paint(seal, tostring(i), Enum.NormalId.Front, C.encre)
	end
	for _, s in { -1, 1 } do
		Bloc.mur(model, V(1.4, 9, 1.4), at * CF(s * 7.4, ESTRADE + 4.5, 3.3), Enum.Material.Slate)
	end
end

-- Coin des classements : temps de jeu, argent, et le podium entre les deux
function Panneaux.classements(parent: Instance, base: CFrame)
	local model = Bloc.model(parent, "Classements")
	Place.esplanade(model, base, 44, 32)
	local floor = base * CF(0, Place.ESPLANADE, 0)
	for _, board in { { "playtime", -1, "nuit" }, { "money", 1, "soir" } } do
		local stat, s = board[1] :: string, board[2] :: number
		local cf = floor * CF(s * 12.6, 0, 7) * tourne(0, s * 16, 0)
		dresser(model, cf, RANG, stat, C.bleu)
		fresque(model, cf, RANG, board[3] :: string)
		murs(model, cf, RANG)
		local screen = ecran(model, cf, RANG, sombre(C.bleu, 0.4))
		screen.Name = "Classement"
		screen:SetAttribute("Stat", stat)
		screen:AddTag("Classement")
		Bloc.sign(screen, `sign_top_{stat}`, 12)
		screen:SetAttribute("SignReach", Config.Rankings.reach)
		for _, t in { -1, 1 } do
			Jardins.pots(model, cf * CF(t * 4.4, 0, -1.7) * tourne(0, t * 10, 0))
		end
	end
	podium(model, floor)
	for _, s in { -1, 1 } do
		Jardins.bac(model, floor * CF(s * 17.6, 0, -11.6))
	end
end

return Panneaux
