-- Famille « snack » : du pain grillé au roi des gâteaux
return {
	function(o) -- Toasty
		o:block(3.6, 3.4, 1.5, 0.7, "d98a3d", 0.35)
		o:rbox(0, 2.05, -0.1, 3.0, 2.8, 1.45, 0.55, "ffe0a3")
		o:flatFront(2.05, -0.83)
		o:face("dot", "smile", { size = 1.05 })
		o:feet("b9702c")
		o:arms("d98a3d", 1.95, 1.8)
		o:rbox(0.5, 3.5, -0.2, 1.5, 0.35, 1.5, 0.15, "ffe45e")
		o.minor = true
		o:ball(1.05, 3.1, -0.85, 0.35, 0.9, 0.2, "ffe45e")
		o:ball(-1.1, 1.2, -0.83, 0.22, 0.22, 0.1, "d98a3d")
		o:ball(1.15, 1.35, -0.83, 0.18, 0.18, 0.1, "d98a3d")
	end,
	function(o) -- Picklo
		o:blob(2.5, 4.3, 2.4, "6cc93a", 0.3)
		o:face("happy", "open", { gap = 0.55, dy = 0.5 })
		o:feet("4c9a24", 0.6)
		o:arms("6cc93a", 1.4, 2.2)
		o:cyl(0, 4.7, 0, 0.5, 0.35, "4c9a24", 0, 0, 12)
		o:ball(0.35, 4.95, 0, 0.8, 0.25, 0.5, "8be05a", 0, 0, 20)
		o.minor = true
		for i, spot in { { 0.7, 3.7 }, { -0.8, 3.5 }, { 0.9, 1.3 }, { -0.85, 1.5 }, { 0.2, 0.9 }, { 0.05, 4.1 } } do
			o:ball(spot[1], spot[2], o.front(spot[1], spot[2]), 0.32, 0.4, 0.2, if i % 2 == 0 then "93e35c" else "4fa928")
		end
	end,
	function(o) -- Dozy Donut
		o:ring(0, 2, 0, 1.25, 1.5, "f0b56a", 90, 0, 0, nil, 16)
		o:ring(0, 2, -0.22, 1.25, 1.34, "ff6fae", 90, 0, 0, nil, 16)
		o.y = 1.5
		o.front = function()
			return -0.86
		end
		o:face("sleepy", "smile", { gap = 0.95, dy = 0.7, drop = 1.25, size = 0.95, cheeks = false })
		o:feet("f0b56a", 0.8, 0.9)
		o:ball(1.2, 3.75, -0.2, 0.9, 0.9, 0.9, "ffffff")
		o:cone(1.0, 3.3, -0.2, 1.7, 1.2, "3aa0ff", 0, 0, -25)
		o.minor = true
		for i = 1, 12 do
			local a = i / 12 * 2 * math.pi + 0.3
			o:ball(math.sin(a) * (1.1 + i % 3 * 0.18), 2 + math.cos(a) * (1.1 + i % 3 * 0.18), -0.92, 0.13, 0.4, 0.13, ({ "ffe45e", "5fe0ff", "ffffff", "9dff6b" })[i % 4 + 1], 0, 0, i * 47)
		end
	end,
	function(o) -- Boba Bop
		o:cyl(0, 1.75, 0, 3.1, 2.7, "f7c9a0", 0, 0, 0)
		o:cyl(0, 2.6, 0, 1.5, 2.85, "ffe3c9", 0, 0, 0)
		o:cyl(0, 3.45, 0, 0.3, 3.1, "ff5fa8")
		o:ball(0, 3.55, 0, 2.7, 1.5, 2.7, "ffd6ea", 0, 0, 0, "G")
		o:cyl(0.5, 4.6, 0.2, 2.6, 0.42, "7ff0e0", 0, 0, -14)
		o.y = 2.1
		o.front = function(px)
			return -math.sqrt(math.max(0.1, 1.42 ^ 2 - px * px))
		end
		o:face("big", "cat", { gap = 0.62, size = 0.95, color = "b0562e" })
		o:feet("ff5fa8", 0.7)
		for i = 0, 6 do
			local a = i / 7 * 2 * math.pi
			o:ball(math.sin(a) * 1.05, 0.6 + (i % 2) * 0.35, -math.cos(a) * 1.05, 0.68, 0.68, 0.68, "3d2030")
		end
		o.minor = true
		o:arms("ffe3c9", 1.55, 2)
		o:ring(0, 0.3, 0, 1.3, 0.22, "ff5fa8")
	end,
	function(o) -- Sir Sundae
		o:cone(0, 0, 0, 0.1, 0.1, "e8a24a")
		o:cyl(0, 0.2, 0, 0.35, 2.2, "9fe8ff", 0, 0, 0, "G")
		o:cyl(0, 0.6, 0, 0.6, 0.7, "9fe8ff", 0, 0, 0, "G")
		o:ball(0, 1.6, 0, 3.6, 2.2, 3.2, "9fe8ff", 0, 0, 0, "G")
		o:ball(0, 2.7, 0, 2.9, 2.6, 2.7, "ff9ccb")
		o:ball(-1, 1.95, 0.1, 1.9, 1.8, 1.9, "fff0b8")
		o:ball(1, 1.95, 0.1, 1.9, 1.8, 1.9, "8a5236")
		o:ball(0, 3.75, 0, 2.2, 0.7, 2.1, "6b3a24")
		o:ball(0.55, 3.45, -0.95, 0.5, 1.1, 0.4, "6b3a24")
		o:ball(-0.7, 3.5, -0.8, 0.45, 0.9, 0.4, "6b3a24")
		o:ball(0, 4.25, 0, 0.85, 0.85, 0.85, "ff2f4f", 0, 0, 0, "F")
		o:ball(0.2, 4.95, 0, 0.12, 0.9, 0.12, "4c9a24", 0, 0, -20)
		o.y = 2.6
		o.front = function(px, py)
			return -1.36 * math.sqrt(math.max(0.05, 1 - (px / 1.45) ^ 2 - ((py - 2.7) / 1.3) ^ 2))
		end
		o:face("dot", "smile", { gap = 0.6, dy = 0.2 })
		-- Monocle et moustache de chevalier
		o:ring(0.6, 2.8, -1.32, 0.44, 0.12, "ffcf3d", 90, 0, 0, "F", 10)
		o.minor = true
		o:pair(function(s)
			o:ball(s * 0.38, 2.36, -1.42, 0.75, 0.24, 0.22, "f7f2ff", 0, 0, s * 14)
		end)
		o:box(1.45, 4.2, 0.4, 0.75, 1.7, 0.22, "e8a24a", 0, 0, -25)
	end,
	function(o) -- Burger Boss
		o:ball(0, 0.85, 0, 4.2, 1.7, 3.9, "e59a3c")
		o:cyl(0, 1.45, 0, 0.55, 4.1, "6b3420")
		o:cyl(0, 1.85, 0, 0.24, 4.3, "ffc52b")
		o:ball(0, 2.1, 0, 4.7, 0.5, 4.4, "7ddc4c")
		o:cyl(0, 2.3, 0, 0.3, 3.8, "ff4a3d")
		o:ball(0, 3.0, 0, 4.3, 3.0, 4.0, "f2a94b")
		o.y = 2.9
		o.front = function(px, py)
			return -2 * math.sqrt(math.max(0.05, 1 - (px / 2.15) ^ 2 - ((py - 3) / 1.5) ^ 2))
		end
		o:face("shades", "grin", { gap = 0.68, dy = 0.45, size = 1.1, drop = 0.85, cheeks = false })
		o:arms("e59a3c", 2.3, 1.6, 1.2)
		o:crown(4.35, 0.75, "ffcf3d", "ff3d7f")
		o.minor = true
		o:pair(function(s)
			o:box(s * 1.2, 1.68, -1.75, 0.8, 0.5, 0.2, "ffc52b", 0, 0, 45)
		end)
		for i = 1, 9 do
			local a = i / 9 * 2 * math.pi
			o:ball(math.sin(a) * 1.35, 4.12, math.cos(a) * 1.3, 0.2, 0.12, 0.32, "fff3d0", 0, i * 40, 0)
		end
	end,
	function(o) -- Pizza Wizard
		o:cone(0, 0.3, 0, 0.1, 0.1, "ffc52b")
		for i = 0, 5 do
			local w = 3.9 * (1 - i / 6.6)
			o:box(0, 3.35 - i * 0.55, 0, w, 0.57, 0.8, "ffcc4a")
		end
		o:ball(0, 3.75, 0, 4.4, 0.95, 1.25, "d9843a")
		o:flatFront(2.9, -0.42)
		o:face("glow", "open", { gap = 0.72, dy = 0.15, color = "7cf6ff", size = 0.95 })
		-- Chapeau d'étoiles
		o:cyl(0, 4.2, 0, 0.2, 3.3, "5b34d6")
		o:cone(0, 4.25, 0, 2.1, 2.6, "6d42f0", 0, 0, 8, nil, 7)
		o:star(0, 5.2, -0.85, 0.75, "ffe45e", "N")
		o:ring(0, 4.42, 0, 0.98, 0.26, "ffcf3d", 0, 0, 0, "F")
		o:cyl(2.45, 2.4, -0.3, 3.6, 0.22, "8a5a34", 0, 0, -10)
		o:star(2.75, 4.35, -0.3, 1.05, "7cf6ff", "N")
		o:arms("d9843a", 1.9, 2.3)
		o.minor = true
		for _, p in { { -1.05, 2.3, 0.62 }, { 0.75, 1.75, 0.6 }, { -0.25, 1.1, 0.5 }, { 1.35, 3.1, 0.5 } } do
			o:cyl(p[1], p[2], -0.42, 0.16, p[3], "e2412f", 90)
		end
		o:ball(0.1, 0.35, 0, 0.35, 0.8, 0.4, "ffdd7a")
		o:ball(-0.6, 1.5, -0.42, 0.4, 0.2, 0.16, "5cc93a", 0, 0, 30)
	end,
	function(o) -- King Cakeling
		o:cyl(0, 0.2, 0, 0.3, 5.2, "ffffff", 0, 0, 0, "F")
		o:cyl(0, 1.15, 0, 1.7, 4.3, "ff86bd")
		o:cyl(0, 2.6, 0, 1.4, 3.3, "fff4d9")
		o:cyl(0, 3.8, 0, 1.1, 2.3, "86e8ff")
		for i = 1, 14 do
			local a = i / 14 * 2 * math.pi
			o:ball(math.sin(a) * 2.05, 1.95, math.cos(a) * 2.05, 0.75, 0.6, 0.75, "ffffff")
		end
		for i = 1, 10 do
			local a = i / 10 * 2 * math.pi
			o:ball(math.sin(a) * 1.55, 3.3, math.cos(a) * 1.55, 0.6, 0.5, 0.6, "ff5fa8")
		end
		o.y = 1.1
		o.front = function(px)
			return -math.sqrt(math.max(0.2, 2.17 ^ 2 - px * px))
		end
		o:face("big", "open", { gap = 0.85, dy = 0.3, size = 1.15, color = "a04bff" })
		o:crown(4.5, 1.0, "ffcf3d", "ff3d7f")
		o:cyl(0, 5.3, 0, 1.3, 0.35, "ffffff")
		o:ball(0, 6.2, 0, 0.4, 0.75, 0.4, "ffb52b", 0, 0, 0, "N")
		o:arms("ff86bd", 2.35, 1.2, 1.2)
		o.minor = true
		for i = 1, 12 do
			local a = i / 12 * 2 * math.pi
			o:ball(math.sin(a) * 1.68, 2.55 + (i % 3 - 1) * 0.3, math.cos(a) * 1.68, 0.26, 0.26, 0.26, ({ "ff3d7f", "3aa0ff", "9dff6b" })[i % 3 + 1])
		end
	end,
	function(o) -- Sushi Samurai (secret)
		-- Socle de riz : des grains tout autour d'un corps moelleux
		o:blob(3.7, 3.1, 3.3, "ffffff", 0.35)
		for i = 1, 12 do
			local a = i / 12 * 2 * math.pi
			o:ball(math.sin(a) * 1.72, 1.35 + (i % 3) * 0.32, math.cos(a) * 1.5, 0.62, 0.5, 0.62, if i % 2 == 0 then "fff7ea" else "ffffff", 0, i * 40, 20)
		end
		o:face("angry", "grin", { gap = 0.72, dy = 0.42, size = 0.95, color = "ff3d2b", cheeks = "ff9d8a" })
		-- Ceinture d'algue et son nœud doré
		o:cyl(0, 1.0, 0, 0.62, 3.62, "17402f")
		o:cyl(0, 1.0, 0, 0.2, 3.72, "ffcf3d", 0, 0, 0, "F")
		o:ball(0, 1.0, -1.85, 0.75, 0.75, 0.35, "ffcf3d", 0, 0, 0, "F")
		o:ball(0, 1.0, -2.0, 0.36, 0.36, 0.2, "ff3d2b", 0, 0, 0, "N")
		-- Le saumon posé dessus fait le casque
		o:ball(0, 3.62, 0.1, 4.3, 1.35, 3.9, "ff6a4d")
		for i = -2, 2 do
			o:ball(i * 0.8, 3.72 - i * i * 0.05, 0.1, 0.26, 1.3 - i * i * 0.1, 3.75 - i * i * 0.28, "ffd9c2", 0, 0, i * -9)
		end
		o:cyl(0, 3.2, 0, 0.3, 3.8, "ffcf3d", 0, 0, 0, "F")
		o:pair(function(s)
			-- Cornes du casque en croissant
			for i = 0, 6 do
				o:ball(s * (0.35 + i * 0.26), 4.1 + i * i * 0.055, -1.75 + i * 0.04, 0.85 - i * 0.06, 0.62 - i * 0.05, 0.36, "ffcf3d", 0, 0, s * i * 11, "F")
			end
			-- Protège-nuque et épaulières en lamelles
			for i = 0, 2 do
				o:box(s * (1.95 + i * 0.2), 2.45 - i * 0.42, 0.1, 0.95, 0.34, 1.9, if i % 2 == 0 then "d92638" else "ffcf3d", 0, 0, s * -24)
			end
			o:ball(s * 2.25, 1.35, -0.75, 0.75, 0.75, 0.75, "ffffff")
			-- Deux baguettes croisées dans le dos
			o:cyl(s * 0.9, 3.4, 1.85, 6.4, 0.26, "a8542b", 0, 0, s * -34)
			o:cyl(s * 2.45, 5.65, 1.85, 0.5, 0.34, "ffcf3d", 0, 0, s * -34, "F")
		end)
		o:feet("17402f", 0.85, 1.05)
		o:ball(0, 4.28, -1.72, 0.62, 0.62, 0.34, "ff3d2b", 0, 0, 0, "N")
		-- Sabre lumineux
		o:cyl(2.5, 1.5, -1.0, 0.95, 0.3, "2b1650", 0, 0, -14)
		o:cyl(2.62, 2.05, -1.0, 0.16, 0.9, "ffcf3d", 0, 0, -14, "F")
		o:rbox(3.0, 3.55, -1.0, 0.42, 2.9, 0.14, 0.18, "7cf6ff", "N")
		o.minor = true
		for i = 1, 10 do
			local a = i / 10 * 2 * math.pi
			o:ball(math.sin(a) * 1.5, 4.0 + math.cos(i * 2) * 0.12, math.cos(a) * 1.35, 0.26, 0.26, 0.26, if i % 2 == 0 then "ff3d2b" else "ffb52b", 0, 0, 0, "N")
		end
		o:cyl(-2.35, 1.75, -0.9, 0.12, 1.3, "6fd64a", 60, 0, 20)
	end,
}
