-- La garde-robe : ce que porte chaque personnage qui marche (employés de la ferme, villageois), dessiné articulation par
-- articulation. Tout ce qui tient à la même articulation est fondu dans un seul moule (voir shared/Moule), motifs et visage
-- compris : un personnage complet coûte treize pièces. Taillé dans le bois (voir direction-artistique.md) : blocs à arête cassée,
-- tête carrée au visage commun, grosses bottes.
--
-- Chaque dessin se fait dans le repère du personnage debout, pieds à l'origine, qui regarde vers -Z ; ModeleFermier le ramène
-- ensuite au pivot de l'articulation.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Palette = require(ReplicatedStorage.Shared.Palette)
local Visage = require(ReplicatedStorage.Shared.Visage)
local Textures = require(script.Parent.Textures)

local Tenues = {}

local C = Palette.couleurs
local clair, sombre = Palette.clair, Palette.sombre
local V, CF = Vector3.new, CFrame.new
local GRIS = Color3.fromRGB(214, 206, 204)
local TETE = CF(0, 4.7, 0)

export type Tenue = {
	shirt: Color3,
	motif: string?, -- "plaid" sauf mention contraire, "stripes", "dots" ou "plain"
	accent: Color3?, -- couleur des rayures ou des pois
	bottom: string?, -- "overalls" sauf mention contraire, "trousers", "shorts" ou "skirt"
	cloth: Color3?, -- pantalon ou jupe ; jean sauf mention contraire
	patch: boolean?, -- une pièce cousue au genou
	shoes: Color3?,
	gloves: boolean?,
	scarf: Color3?, -- foulard ; sans lui, un col de chemise
	vest: Color3?, -- gilet ouvert
	shawl: Color3?, -- châle sur les épaules
	hat: string?, -- "straw" sauf mention contraire, "flowers", "cap", "beret" ou "none"
	band: Color3?, -- ruban du chapeau, ou couleur de la casquette et du béret
	hair: Color3?,
	hairdo: string?, -- "short" sauf mention contraire, "bun", "pigtails" ou "long"
	skin: Color3?,
	moustache: boolean?,
	beard: boolean?,
	glasses: boolean?,
	holds: string?, -- ce qu'il ne quitte pas : "cane", "basket", "can", "satchel" ou "guitar"
	size: number?, -- 1 : un adulte
}

-- Les employés partagent la même salopette, en d'autres couleurs
Tenues.employes = {
	farmer = { shirt = C.orange:Lerp(C.rouge, 0.35), band = C.rouge, scarf = C.feuille, moustache = true, patch = true, gloves = true },
	keeper = { shirt = C.bleu, band = C.turquoise, scarf = C.jaune, patch = true, gloves = true },
	porter = { shirt = C.feuille, band = C.cuir, scarf = C.rouge, moustache = true, patch = true, gloves = true },
	artisan = { shirt = C.creme, band = C.boisSombre, scarf = C.orange, moustache = true, patch = true, gloves = true },
	baker = { shirt = C.rose, band = C.rouge, scarf = C.creme, patch = true, gloves = true },
	courier = { shirt = C.turquoise, band = C.orange, scarf = C.creme, hat = "cap", patch = true, gloves = true },
} :: { [string]: Tenue }

-- Les villageois (voir Config.Villagers), chacun sa silhouette
Tenues.villageois = {
	-- Mamie : chignon, lunettes, châle et panier
	grandma = { shirt = C.creme, motif = "dots", accent = C.violet, bottom = "skirt", cloth = sombre(C.violet, 0.35), shawl = C.violet, hat = "none", hair = GRIS, hairdo = "bun", glasses = true, holds = "basket", shoes = C.boisSombre },
	-- Papi : béret, barbe blanche, gilet et canne
	grandpa = { shirt = C.creme, motif = "plain", bottom = "trousers", cloth = C.boisSombre, vest = C.rougeSombre, hat = "beret", band = sombre(C.bleu, 0.45), hair = GRIS, moustache = true, beard = true, holds = "cane", scarf = C.jaune },
	-- Fillette : couettes et robe jaune
	girl = { shirt = C.jaune, motif = "plain", bottom = "skirt", cloth = C.jaune, hat = "none", hair = C.cheveux, hairdo = "pigtails", band = C.rouge, shoes = C.rouge, size = 0.74 },
	-- Garçon : tricot rayé, culotte courte et casquette
	boy = { shirt = C.creme, motif = "stripes", accent = C.rouge, bottom = "shorts", cloth = C.jean, hat = "cap", band = C.bleu, hair = C.boisSombre, skin = Color3.fromRGB(196, 128, 84), shoes = C.bleu, size = 0.78 },
	-- Facteur : uniforme bleu, casquette et sacoche pleine de lettres
	postman = { shirt = C.bleu, motif = "plain", bottom = "trousers", cloth = sombre(C.bleu, 0.45), hat = "cap", band = sombre(C.bleu, 0.45), hair = C.encre, skin = Color3.fromRGB(150, 96, 66), moustache = true, scarf = C.rouge, holds = "satchel", shoes = C.encre },
	-- Jardinière : chapeau fleuri, tablier vert et arrosoir
	gardener = { shirt = C.creme, motif = "dots", accent = C.rouge, bottom = "overalls", cloth = C.sapin, hat = "flowers", band = C.sapin, hair = C.paille, hairdo = "long", holds = "can", gloves = true },
	-- Musicien : gilet, chapeau de paille et guitare
	musician = { shirt = C.creme, motif = "stripes", accent = C.turquoise, bottom = "trousers", cloth = C.jean, vest = C.cuir, band = C.turquoise, hair = C.encre, skin = Color3.fromRGB(222, 152, 104), holds = "guitar" },
	-- Promeneuse, avec son chien
	walker = { shirt = C.rouge, motif = "plaid", bottom = "trousers", cloth = C.jean, hat = "none", hair = C.boisSombre, hairdo = "long", skin = Color3.fromRGB(176, 112, 74), scarf = C.creme, shoes = C.cuir },
} :: { [string]: Tenue }

local function at(x: number, y: number, z: number): CFrame
	return CF(x, y, z)
end

-- Pavé à arête cassée. top : largeurs du haut par rapport au bas. Renvoie de quoi l'habiller (voir Textures)
local function bloc(l: any, x: number, y: number, z: number, cf: CFrame, color: Color3, edge: number, top: { number }?): Textures.Pave
	local size = V(x, y, z)
	l:pave(size, cf, color, { arete = edge, haut = top })
	return { size = size, cf = cf, edge = edge, color = color }
end

local function bottom(s: Tenue): string
	return s.bottom or "overalls"
end

local function cloth(s: Tenue): Color3
	return s.cloth or C.jean
end

-- Motif de la chemise
local function dress(l: any, s: Tenue, pave: Textures.Pave, faces: { string }?)
	local motif = s.motif or "plaid"
	if motif == "plaid" then
		Textures.plaid(l, pave, faces)
	elseif motif == "stripes" then
		Textures.stripes(l, pave, s.accent or C.rouge, faces)
	elseif motif == "dots" then
		Textures.dots(l, pave, s.accent or C.rouge, faces)
	end
end

----------------------------------------------------------------------------------------------------
-- Jambes courtes : grosses bottes à semelle épaisse, jean surpiqué à gros ourlet

local function cuisse(l: any, s: Tenue, side: number)
	local x = side * 0.48
	if bottom(s) == "skirt" then
		bloc(l, 0.64, 0.8, 0.64, at(x, 1.5, 0), C.creme, 0.07)
		return
	end
	local leg = bloc(l, 0.9, 0.76, 0.9, at(x, 1.55, 0.02), cloth(s), 0.07)
	if cloth(s) == C.jean then
		Textures.denim(l, leg)
	end
	if s.patch and side > 0 then
		Textures.patch(l, bloc(l, 0.5, 0.46, 0.06, at(x, 1.55, -0.45), C.orange, 0.02))
	end
end

local function tibia(l: any, s: Tenue, side: number)
	local x = side * 0.48
	local kind, shoes = bottom(s), s.shoes or C.cuir
	if kind == "skirt" then
		bloc(l, 0.62, 0.7, 0.62, at(x, 0.95, 0.02), C.creme, 0.06)
	elseif kind == "shorts" then
		bloc(l, 0.62, 0.66, 0.62, at(x, 1, 0.02), s.skin or C.peau, 0.06)
		bloc(l, 0.72, 0.28, 0.72, at(x, 0.84, 0.02), C.creme, 0.05)
	else
		local leg = bloc(l, 0.86, 0.54, 0.86, at(x, 1.02, 0.02), cloth(s), 0.07)
		if cloth(s) == C.jean then
			Textures.denim(l, leg)
		end
		bloc(l, 0.98, 0.26, 0.98, at(x, 0.9, 0.02), if cloth(s) == C.jean then C.jeanClair else clair(cloth(s), 0.22), 0.05)
	end
	-- La tige de la botte ; la semelle et le bout plient à la cheville
	bloc(l, 0.86, 0.5, 0.8, at(x, 0.72, 0.05), shoes, 0.08)
end

local function pied(l: any, s: Tenue, side: number)
	local x = side * 0.48
	bloc(l, 0.94, 0.22, 1.34, at(x, 0.11, -0.16), C.boisSombre, 0.05)
	bloc(l, 0.9, 0.5, 1.26, at(x, 0.42, -0.16), s.shoes or C.cuir, 0.1, { 1, 0.86 })
end

----------------------------------------------------------------------------------------------------
-- Bassin et buste

local function bassin(l: any, s: Tenue)
	local kind, color = bottom(s), cloth(s)
	if kind == "skirt" then
		-- Jupe évasée, son ourlet et sa ceinture : assez ample pour que les jambes n'en sortent pas
		bloc(l, 2.5, 1.4, 2, at(0, 1.7, 0.02), color, 0.1, { 0.78, 0.56 })
		bloc(l, 2.56, 0.18, 2.06, at(0, 1.08, 0.02), clair(color, 0.3), 0.05)
		bloc(l, 2, 0.22, 1.16, at(0, 2.36, 0.02), sombre(color, 0.3), 0.05)
		return
	end
	bloc(l, 1.96, 0.5, 1.12, at(0, 2.14, 0.02), color, 0.08)
	if kind ~= "overalls" then
		bloc(l, 2, 0.2, 1.17, at(0, 2.34, 0.02), C.cuir, 0.04)
		bloc(l, 0.32, 0.26, 0.08, at(0, 2.34, -0.58), C.jaune, 0.04)
	end
end

-- Chemise, puis ce qu'on porte dessus
local function buste(l: any, s: Tenue)
	dress(l, s, bloc(l, 1.94, 1.5, 1.08, at(0, 2.98, 0.02), s.shirt, 0.1))
	if bottom(s) == "overalls" then
		-- Plastron à poche, bretelles et boutons jaunes
		local color = cloth(s)
		Textures.bib(l, bloc(l, 1.24, 1.02, 0.14, at(0, 2.7, -0.55), color, 0.05))
		bloc(l, 0.66, 0.44, 0.06, at(0, 2.6, -0.64), (if color == C.jean then C.jeanClair else clair(color, 0.4)):Lerp(color, 0.5), 0.02)
		bloc(l, 1.24, 0.7, 0.14, at(0, 2.54, 0.58), color, 0.05)
		for _, side in { -1, 1 } do
			bloc(l, 0.28, 0.66, 0.12, at(side * 0.5, 3.44, -0.54), color, 0.04)
			bloc(l, 0.28, 0.12, 1.2, at(side * 0.5, 3.75, 0.02), color, 0.04)
			bloc(l, 0.28, 1.2, 0.12, at(side * 0.5, 3.18, 0.58), color, 0.04)
			bloc(l, 0.26, 0.26, 0.1, at(side * 0.5, 3.1, -0.63), C.jaune, 0.05)
		end
	else
		for i = 0, 2 do
			bloc(l, 0.13, 0.13, 0.06, at(0, 2.66 + i * 0.36, -0.55), if s.motif == "plain" and s.shirt ~= C.creme then C.jaune else C.boisClair, 0.03)
		end
	end
	if s.vest then
		-- Gilet ouvert, sa poche et sa chaîne de montre
		for _, side in { -1, 1 } do
			bloc(l, 0.7, 1.5, 0.12, at(side * 0.64, 2.98, -0.56), s.vest, 0.05)
			bloc(l, 0.12, 1.5, 1.2, at(side * 0.98, 2.98, 0.02), s.vest, 0.05)
			bloc(l, 0.4, 0.09, 0.05, at(side * 0.66, 2.72, -0.63), sombre(s.vest, 0.3), 0.02)
		end
		bloc(l, 2.04, 1.5, 0.12, at(0, 2.98, 0.6), s.vest, 0.05)
		bloc(l, 0.62, 0.07, 0.05, at(0.4, 2.62, -0.65) * CFrame.Angles(0, 0, 0.35), C.jaune, 0.02)
	end
	if s.shawl then
		bloc(l, 2.34, 0.62, 1.5, at(0, 3.5, 0.02), s.shawl, 0.12, { 0.76, 0.76 })
		bloc(l, 2.42, 0.14, 1.58, at(0, 3.22, 0.02), clair(s.shawl, 0.4), 0.05)
		bloc(l, 0.4, 0.4, 0.2, at(0, 3.42, -0.74) * CFrame.Angles(0, 0, math.pi / 4), clair(s.shawl, 0.25), 0.07)
	end
	if s.scarf then
		bloc(l, 1.16, 0.26, 0.96, at(0, 3.8, 0), s.scarf, 0.08)
		bloc(l, 0.36, 0.34, 0.16, at(0, 3.66, if s.vest then -0.64 else -0.55), s.scarf, 0.06)
	else
		-- Col de chemise, à deux pointes
		local color = if s.shirt == C.creme then clair(s.shirt, 0.5) else C.creme
		bloc(l, 1.12, 0.22, 0.96, at(0, 3.78, 0), color, 0.06)
		for _, side in { -1, 1 } do
			bloc(l, 0.44, 0.26, 0.1, at(side * 0.24, 3.66, -0.56) * CFrame.Angles(0, 0, side * 0.35), color, 0.03)
		end
	end
	if s.holds == "satchel" then
		-- Sacoche de cuir en bandoulière, d'où dépassent des lettres
		bloc(l, 0.26, 2.1, 0.08, at(0, 3, -0.57) * CFrame.Angles(0, 0, 0.78), C.cuir, 0.03)
		bloc(l, 0.26, 2.1, 0.08, at(0, 3, 0.61) * CFrame.Angles(0, 0, 0.78), C.cuir, 0.03)
		local bag = at(0.78, 2.2, 0.82)
		for i, tone in { C.creme, C.bleuClair, C.creme, C.rose } do
			bloc(l, 0.62, 0.5, 0.05, bag * at(-0.1 + i * 0.05, 0.36 + (i % 2) * 0.08, -0.14 + i * 0.07) * CFrame.Angles(0, 0, 0.12 - i * 0.05), tone, 0.01)
		end
		bloc(l, 1.06, 0.8, 0.42, bag, C.cuir, 0.08)
		bloc(l, 1.1, 0.42, 0.08, bag * at(0, 0.12, 0.23), sombre(C.cuir, 0.25), 0.03)
		bloc(l, 0.2, 0.2, 0.06, bag * at(0, -0.06, 0.29), C.jaune, 0.03)
	elseif s.holds == "guitar" then
		-- Guitare en travers du ventre : caisse en deux ronds, manche et cordes
		local box = at(-0.1, 2.5, -0.86) * CFrame.Angles(0, 0, math.rad(-62))
		local belly = box * CFrame.Angles(math.rad(-90), 0, 0)
		l:cylindre(0.34, 1.36, belly * CF(0, 0, 0.36), C.bois, 12)
		l:cylindre(0.34, 1.06, belly * CF(0, 0, -0.42), C.bois, 12)
		l:cylindre(0.36, 1.2, belly * CF(0, 0, 0.36), C.boisClair, 12, { uni = true })
		l:cylindre(0.36, 0.9, belly * CF(0, 0, -0.42), C.boisClair, 12, { uni = true })
		l:cylindre(0.38, 0.36, belly * CF(0, 0, -0.1), C.encre, 10, { uni = true })
		bloc(l, 0.24, 1.9, 0.14, box * at(0, 1.55, -0.12), C.boisSombre, 0.03)
		bloc(l, 0.36, 0.44, 0.16, box * at(0, 2.66, -0.1), C.cuir, 0.05)
		bloc(l, 0.5, 0.1, 0.1, box * at(0, -0.56, -0.2), C.boisSombre, 0.02)
		for i = -1, 1 do
			bloc(l, 0.025, 3.1, 0.02, box * at(i * 0.07, 0.98, -0.22), C.creme, 0)
		end
		bloc(l, 0.2, 2.4, 0.08, at(0, 3.02, 0.62) * CFrame.Angles(0, 0, 0.7), C.rouge, 0.03)
	end
end

----------------------------------------------------------------------------------------------------
-- Bras : manche retroussée, avant-bras nu, gros gants ou grosses mains

-- Le même des deux côtés : à droite, il fait demi-tour. x : celui du bras gauche
local function bras(l: any, s: Tenue)
	local sleeve = bloc(l, 0.7, 1.16, 0.78, at(-1.32, 3.13, 0), s.shirt, 0.08)
	dress(l, s, sleeve, { "avant", "arriere", "gauche" })
end

local function avantBras(l: any, s: Tenue, side: number)
	local x = side * 1.32
	bloc(l, 0.76, 0.24, 0.84, at(x, 2.56, 0), if s.shirt == C.creme and not s.gloves then clair(C.creme, 0.5) else C.creme, 0.05)
	bloc(l, 0.58, 0.6, 0.64, at(x, 2.23, 0), s.skin or C.peau, 0.07)
	local hand = if s.gloves then C.boisClair else s.skin or C.peau
	bloc(l, 0.66, 0.6, 0.74, at(x, 1.74, -0.02), hand, 0.1)
	bloc(l, 0.22, 0.36, 0.26, at(x - side * 0.34, 1.86, -0.24), hand, 0.05)
	if s.holds == "cane" and side > 0 then
		-- Canne à crosse, bout ferré
		l:tube({ V(x, 1.72, 0.3), V(x, 1.98, 0.22), V(x, 2.06, -0.06), V(x, 1.96, -0.3), V(x, 1.6, -0.4), V(x, 0.16, -0.5) }, 0.17, C.bois, { rayon = 0.16, segments = 3, pans = 6 })
		l:cylindre(0.16, 0.22, at(x, 0.1, -0.5), C.fer, 6, { uni = true })
	elseif s.holds == "basket" and side < 0 then
		-- Panier d'osier au bras, plein de légumes
		local basket = at(x, 1.02, -0.12)
		l:tube({ V(x, 1.2, -0.72), V(x, 1.72, -0.5), V(x, 1.9, -0.1), V(x, 1.72, 0.3), V(x, 1.2, 0.52) }, 0.12, C.boisClair, { rayon = 0.3, segments = 3, pans = 5, uni = true })
		bloc(l, 1, 0.6, 1.4, basket * at(0, -0.08, 0) * CFrame.Angles(math.pi, 0, 0), C.boisClair, 0.1, { 0.82, 0.86 })
		bloc(l, 1.1, 0.16, 1.5, basket * at(0, 0.2, 0), C.bois, 0.05)
		for i, food in { { -0.2, -0.36, C.rouge }, { 0.2, -0.3, C.orange }, { -0.1, 0.1, C.feuille }, { 0.24, 0.24, C.rouge }, { -0.2, 0.46, C.orange } } do
			l:pave(V(0.4, 0.36, 0.4), basket * at(food[1], 0.34 + (i % 2) * 0.05, food[2]) * CFrame.Angles(0.3, i, 0.2), food[3], { arete = 0.13 })
		end
	elseif s.holds == "can" and side > 0 then
		-- Arrosoir turquoise, tenu par son anse
		local can = at(x, 0.92, -0.2)
		l:tronc(0.9, 1, 0.86, can, C.turquoise, 10)
		l:cylindre(0.12, 1.06, can * CF(0, -0.36, 0), sombre(C.turquoise, 0.25), 10, { uni = true })
		l:cylindre(0.12, 0.94, can * CF(0, 0.4, 0), clair(C.turquoise, 0.25), 10, { uni = true })
		l:tube({ V(x, 1.2, 0.2), V(x, 1.66, 0.12), V(x, 1.72, -0.2), V(x, 1.5, -0.56) }, 0.13, sombre(C.turquoise, 0.25), { rayon = 0.2, segments = 3, pans = 5, uni = true })
		l:tube({ V(x, 0.72, -0.6), V(x, 1, -1.1), V(x, 1.36, -1.42) }, 0.2, C.turquoise, { pans = 6, uni = true })
		l:tronc(0.18, 0.24, 1.9, at(x, 1.4, -1.47) * CFrame.Angles(math.rad(-48), 0, 0), C.jaune, 8, { uni = true })
	end
end

----------------------------------------------------------------------------------------------------
-- Grosse tête carrée : le visage commun, les cheveux, la coiffe

local function chapeauDePaille(l: any, s: Tenue)
	-- À pans, posé en arrière pour laisser le visage à la lumière
	local hat = TETE * at(0, 0.9, 0.14) * CFrame.Angles(math.rad(9), 0, 0)
	l:tronc(0.16, 3.44 / 1.45, 1.45, hat * at(0, 0.08, 0), C.paille, 10)
	l:tronc(0.14, 3.44, 1, hat * at(0, 0.22, 0), C.paille, 10)
	bloc(l, 1.9, 0.9, 1.8, hat * at(0, 0.55, 0), C.paille, 0.14, { 0.8, 0.8 })
	bloc(l, 1.96, 0.28, 1.86, hat * at(0, 0.34, 0), s.band or C.rouge, 0.06)
	if s.hat == "flowers" then
		for i, petal in { C.rose, C.jaune, C.creme, C.violet, C.rouge } do
			local angle = math.rad(-150 + i * 40)
			local flower = hat * at(math.cos(angle) * 1.12, 0.42, math.sin(angle) * 1.08) * CFrame.Angles(0, -angle, math.rad(-20))
			bloc(l, 0.2, 0.5, 0.5, flower, petal, 0.12)
			bloc(l, 0.26, 0.2, 0.2, flower, if petal == C.jaune then C.orange else C.jaune, 0.05)
		end
	else
		-- Son épi
		for i = 0, 2 do
			bloc(l, 0.26, 0.26, 0.24, hat * at(1.02 + i * 0.07, 0.6 + i * 0.22, -0.28) * CFrame.Angles(0, 0, -0.35), C.ble, 0.04, { 1.3, 1.3 })
		end
	end
end

local function casquette(l: any, s: Tenue)
	-- À visière et à écusson
	local cap = TETE * at(0, 0.82, 0.08) * CFrame.Angles(math.rad(5), 0, 0)
	local band = s.band or C.orange
	bloc(l, 1.96, 0.28, 1.86, cap * at(0, 0.02, 0), band, 0.06)
	bloc(l, 1.9, 0.38, 1.8, cap * at(0, 0.28, 0), s.shirt, 0.12, { 0.8, 0.8 })
	bloc(l, 1.5, 0.12, 0.9, cap * at(0, -0.02, -1.2) * CFrame.Angles(math.rad(-10), 0, 0), band, 0.05, { 0.9, 0.9 })
	bloc(l, 0.5, 0.44, 0.06, cap * at(0, 0.22, -0.9) * CFrame.Angles(math.rad(14), 0, 0), C.creme, 0.02)
	bloc(l, 0.2, 0.26, 0.24, cap * at(0, 0.22, -0.86) * CFrame.Angles(math.rad(14), 0, 0), C.ble, 0.04, { 1.3, 1.3 })
end

local function beret(l: any, s: Tenue)
	local cap = TETE * at(-0.12, 0.86, 0.1) * CFrame.Angles(math.rad(6), 0, math.rad(8))
	local color = s.band or C.bleu
	bloc(l, 1.92, 0.2, 1.8, cap, sombre(color, 0.2), 0.06)
	l:tour({ { 0.96, 0.06 }, { 1.24, 0.26 }, { 1.12, 0.46 }, { 0, 0.58 } }, cap, color, { pans = 12 })
	l:cylindre(0.2, 0.12, cap * at(0, 0.64, 0), sombre(color, 0.2), 6, { uni = true })
end

local function cheveux(l: any, s: Tenue)
	local head, hair = TETE, s.hair or C.cheveux
	local hairdo = s.hairdo or "short"
	local bare = s.hat == "none"
	for _, side in { -1, 1 } do
		bloc(l, 0.18, 0.96, 1.02, head * at(side * 0.91, 0.4, 0.38), hair, 0.05)
		bloc(l, 0.16, 0.5, 0.66, head * at(side * 0.9, 0.62, -0.42), hair, 0.05)
	end
	bloc(l, 1.86, 1.36, 0.36, head * at(0, 0.25, 0.78), hair, 0.1)
	-- Mèches sur le front : place, largeur, inclinaison
	for i, lock in { { -0.66, 0.5, 0.15 }, { -0.2, 0.56, -0.1 }, { 0.28, 0.5, 0.12 }, { 0.7, 0.42, -0.18 } } do
		bloc(l, lock[2], 0.36, 0.24, head * at(lock[1], 0.74, -0.78) * CFrame.Angles(0, 0, lock[3]), clair(hair, (i % 2) * 0.08), 0.06)
	end
	if bare then
		-- Sans chapeau : le dessus du crâne, et sa raie
		bloc(l, 1.96, 0.4, 1.84, head * at(0, 0.98, 0.04), hair, 0.14, { 0.84, 0.86 })
		bloc(l, 0.1, 0.06, 1.3, head * at(0.3, 1.18, -0.06), sombre(hair, 0.18), 0.02)
	end
	if hairdo == "bun" then
		l:boule(V(1, 0.9, 0.96), head * at(0, 1.4, 0.46), clair(hair, 0.08))
		bloc(l, 0.8, 0.14, 0.8, head * at(0, 1.1, 0.4), s.shawl or C.rouge, 0.05)
	elseif hairdo == "pigtails" then
		for _, side in { -1, 1 } do
			local tail = head * at(side * 1.1, 0.5, 0.3) * CFrame.Angles(0, 0, side * 0.42)
			bloc(l, 0.36, 0.36, 0.36, tail, s.band or C.rouge, 0.08)
			bloc(l, 0.56, 0.9, 0.56, tail * at(0, -0.56, 0), hair, 0.12, { 1.15, 1.15 })
			bloc(l, 0.36, 0.34, 0.36, tail * at(0, -1.1, 0), clair(hair, 0.08), 0.1, { 1.3, 1.3 })
		end
	elseif hairdo == "long" then
		bloc(l, 1.9, 1.5, 0.4, head * at(0, -0.62, 0.8), hair, 0.12, { 1, 1 })
		for _, side in { -1, 1 } do
			bloc(l, 0.24, 1.36, 0.8, head * at(side * 0.92, -0.42, 0.52), hair, 0.08)
			bloc(l, 0.3, 0.6, 0.34, head * at(side * 0.98, -0.86, -0.02), clair(hair, 0.08), 0.1, { 1.2, 1.2 })
		end
	end
	if s.beard then
		bloc(l, 1.66, 0.5, 0.4, head * at(0, -0.88, -0.72), hair, 0.12, { 1.08, 1 })
		bloc(l, 1.16, 0.46, 0.36, head * at(0, -1.18, -0.76), clair(hair, 0.1), 0.12, { 1.3, 1 })
		for _, side in { -1, 1 } do
			bloc(l, 0.2, 1, 0.76, head * at(side * 0.88, -0.4, -0.42), hair, 0.07)
		end
	end
end

local function tete(l: any, s: Tenue)
	local hair = s.hair or C.cheveux
	Visage.humain(l, TETE, { moustache = s.moustache, cheveux = hair, peau = s.skin })
	cheveux(l, s)
	if s.glasses then
		local face = TETE * at(0, 0.02, -Visage.TETE.Z / 2 - 0.09)
		for _, side in { -1, 1 } do
			l:anneau(0.29, 0.07, face * at(side * 0.4, 0, 0) * CFrame.Angles(math.rad(90), 0, 0), C.jaune, 12, 4, { uni = true })
			bloc(l, 0.05, 0.06, 0.9, face * at(side * 0.93, 0.04, 0.46), C.jaune, 0.01)
			bloc(l, 0.24, 0.06, 0.05, face * at(side * 0.8, 0.04, 0.02), C.jaune, 0.01)
		end
		bloc(l, 0.24, 0.07, 0.05, face, C.jaune, 0.01)
	end
	local hat = s.hat or "straw"
	if hat == "straw" or hat == "flowers" then
		chapeauDePaille(l, s)
	elseif hat == "cap" then
		casquette(l, s)
	elseif hat == "beret" then
		beret(l, s)
	end
end

----------------------------------------------------------------------------------------------------

-- Ce que dessine une articulation. look : les réglages de la tenue qui y changent quelque chose ; deux personnages qui ont les mêmes
-- partagent ce moule. from : celle dont elle reprend le moule (les deux tibias, les deux pieds et les deux bras sont les mêmes),
-- turned : en lui faisant faire demi-tour
export type Dessin = { draw: ((l: any, s: Tenue) -> ())?, look: { string }?, from: string?, turned: boolean? }

local function cote(draw: (any, Tenue, number) -> (), side: number, look: { string }): Dessin
	return {
		look = look,
		draw = function(l, s)
			draw(l, s, side)
		end,
	}
end

Tenues.dessins = {
	hips = { draw = bassin, look = { "bottom", "cloth" } },
	torso = { draw = buste, look = { "shirt", "motif", "accent", "bottom", "cloth", "vest", "shawl", "scarf", "holds" } },
	head = { draw = tete, look = { "shirt", "hat", "band", "hair", "hairdo", "skin", "moustache", "beard", "glasses", "shawl" } },
	armL = { draw = bras, look = { "shirt", "motif", "accent" } },
	armR = { from = "armL", turned = true },
	foreL = cote(avantBras, -1, { "shirt", "gloves", "skin", "holds" }),
	foreR = cote(avantBras, 1, { "shirt", "gloves", "skin", "holds" }),
	thighL = cote(cuisse, -1, { "bottom", "cloth" }),
	thighR = cote(cuisse, 1, { "bottom", "cloth", "patch" }),
	shinL = cote(tibia, -1, { "bottom", "cloth", "shoes", "skin" }),
	shinR = { from = "shinL" },
	footL = cote(pied, -1, { "shoes" }),
	footR = { from = "footL" },
} :: { [string]: Dessin }

-- Le nom du moule d'une articulation pour cette tenue
function Tenues.cle(joint: string, s: Tenue): string
	local parts = { joint }
	for _, name in Tenues.dessins[joint].look or {} do
		local value = (s :: any)[name]
		table.insert(parts, if typeof(value) == "Color3" then value:ToHex() else tostring(value or ""))
	end
	return table.concat(parts, ":")
end

return Tenues
