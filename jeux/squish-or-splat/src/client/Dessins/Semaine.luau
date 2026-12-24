-- Les jouets de la semaine, dans l'ordre de Jouets.Weekly
return {
	function(o) -- Brr Bert (bonhomme de neige)
		o:ball(0, 0.12, 0, 4.6, 0.3, 4.0, "dff3ff")
		o:ball(0, 1.35, 0.1, 3.7, 2.7, 3.4, "ffffff")
		o:blob(2.9, 2.6, 2.7, "ffffff", 2.25)
		o:face("dot", "open", { gap = 0.62, dy = 0.3, drop = 1.0, size = 0.95, cheeks = "ff9fb8" })
		o:cone(0, 3.6, -1.25, 0.5, 1.35, "ff8a1f", -96, 0, 0, nil, 6)
		-- Écharpe rayée et son pan qui vole
		for i = 1, 14 do
			local a = i / 14 * 2 * math.pi
			o:ball(math.sin(a) * 1.25, 2.45, math.cos(a) * 1.2, 0.85, 0.6, 0.7, if i % 2 == 0 then "ff3d5e" else "ffd43b", 0, math.deg(a), 0)
		end
		for i = 0, 3 do
			o:box(1.15 + i * 0.12, 2.1 - i * 0.42, -1.45 - i * 0.05, 0.75, 0.44, 0.24, if i % 2 == 0 then "ff3d5e" else "ffd43b", 0, 0, 14)
		end
		-- Bonnet à pompon
		o:cyl(0, 4.5, 0, 0.55, 2.5, "ffffff")
		o:ring(0, 4.5, 0, 1.15, 0.6, "ffffff", 0, 0, 0, nil, 12)
		o:cone(0, 4.65, 0, 2.3, 1.7, "2b8df0", 0, 0, -10, nil, 7)
		o:ring(0.1, 5.15, 0, 0.92, 0.22, "ffd43b", 0, 0, -10, nil, 12)
		o:ball(0.35, 6.45, 0, 0.95, 0.95, 0.95, "ffffff")
		-- Bras en branche, moufles
		o:pair(function(s)
			o:cyl(s * 2.0, 2.05, -0.1, 1.5, 0.2, "8a5230", 0, 0, s * -58)
			o:cyl(s * 2.3, 2.45, -0.1, 0.55, 0.13, "8a5230", 0, 0, s * -10)
			o:ball(s * 2.65, 2.5, -0.15, 0.8, 0.9, 0.65, "ff3d5e", 0, 0, s * -30)
			o:ball(s * 2.35, 2.72, -0.3, 0.32, 0.5, 0.35, "ff3d5e", 0, 0, s * 25)
			o:ball(s * 0.95, 0.35, -1.35, 1.2, 0.7, 1.2, "eaf7ff")
		end)
		for i = 0, 2 do
			o:ball(0, 0.75 + i * 0.52, -1.55 - math.sin((i + 0.6)) * 0.08, 0.32, 0.32, 0.22, "2a2233")
		end
		o.minor = true
		for i = 1, 9 do
			local a = i / 9 * 2 * math.pi
			o:ball(math.sin(a) * 2.05, 0.35, math.cos(a) * 1.75, 0.5, 0.42, 0.5, if i % 2 == 0 then "ffffff" else "bfe8ff")
			o:ball(math.sin(a * 2) * 2.4, 1.2 + i * 0.5, math.cos(a * 2) * 1.6, 0.16, 0.16, 0.16, "8ff0ff", 0, 0, 0, "N")
		end
	end,
	function(o) -- Confetti Clucker (poule de fête)
		o:blob(3.5, 3.4, 3.4, "ffffff", 0.7)
		o:ball(0, 1.75, 1.35, 2.5, 2.0, 1.9, "ffffff")
		o:ball(0, 1.5, -0.7, 2.4, 1.8, 2.0, "fff1c9")
		o:face("big", "smile", { gap = 0.72, dy = 0.75, size = 1.05, drop = 0.5, color = "a04bff", cheeks = false })
		o:cone(0, 2.65, -1.5, 0.95, 0.95, "ffa51f", -90, 0, 0, nil, 6)
		o:ball(0, 2.35, -1.75, 0.6, 0.22, 0.75, "e87b0c")
		o:pair(function(s)
			o:ball(s * 0.2, 1.95, -1.7, 0.38, 0.65, 0.3, "ff3d5e")
			o:ball(s * 1.15, 2.3, -1.35, 0.5, 0.32, 0.2, "ff9fc0")
			-- Ailes levées
			for i = 0, 2 do
				o:ball(s * (1.85 + i * 0.28), 2.2 + i * 0.35, 0.1 + i * 0.22, 0.55, 1.75 - i * 0.2, 1.0, ({ "ffffff", "ffe1f2", "ff8fd0" })[i + 1], 0, 0, s * (-42 - i * 9))
			end
			-- Pattes
			o:cyl(s * 0.7, 0.5, -0.1, 0.9, 0.26, "ffa51f")
			for t = -1, 1 do
				o:ball(s * 0.7 + t * 0.3, 0.12, -0.5, 0.26, 0.24, 0.9, "ffa51f", 0, t * -24, 0)
			end
		end)
		-- Queue en éventail
		for i = -2, 2 do
			o:ball(i * 0.55, 3.1 - math.abs(i) * 0.2, 2.25, 0.7, 2.3, 0.5, ({ "ff3d9a", "ffb52b", "6be05a", "38c8ff", "a04bff" })[i + 3], 28, 0, i * -20)
		end
		-- Crête et chapeau pointu
		o:ball(0, 4.1, -0.55, 0.45, 0.7, 0.65, "ff3d5e")
		o:cone(0, 3.95, 0.15, 1.75, 2.4, "8b45ff", 8, 0, 0, nil, 8)
		o:ring(0, 4.05, 0.15, 0.85, 0.26, "ffd43b", 8, 0, 0, "F", 14)
		o:ring(0, 4.75, 0.26, 0.6, 0.2, "ff5fb0", 8, 0, 0, nil, 12)
		o:ring(0, 5.4, 0.35, 0.36, 0.16, "38d8ff", 8, 0, 0, nil, 10)
		o:star(0, 6.4, 0.45, 1.25, "ffe45e", "N")
		-- Canon à confettis
		o:cyl(2.5, 3.6, -0.7, 0.9, 0.42, "ff3d9a", 0, 0, -35, "F")
		o:ball(2.77, 4.0, -0.7, 0.75, 0.35, 0.75, "ffe45e", 0, 0, -35, "N")
		o.minor = true
		for i = 1, 18 do
			local a = i * 2.4
			o:box(math.sin(a) * 2.5, 3.2 + (i % 7) * 0.5, math.cos(a) * 1.7, 0.24, 0.3, 0.07, ({ "ff3d9a", "ffe45e", "38d8ff", "6be05a", "ff8a2b", "a04bff" })[i % 6 + 1], i * 40, i * 70, i * 25)
		end
	end,
	function(o) -- Sir Waddle (manchot chevalier)
		o:blob(3.4, 4.0, 3.0, "2a3566", 0.3)
		o:ball(0, 1.95, -0.45, 2.6, 3.1, 2.3, "ffffff")
		o:pair(function(s)
			o:ball(s * 0.55, 3.0, -0.8, 1.35, 1.4, 1.35, "ffffff")
		end)
		o:flatFront(3.05, -1.5)
		o:face("angry", "smile", { gap = 0.6, dy = 0.0, size = 0.85, drop = 0.6, color = "3aa0ff", cheeks = false })
		o:cone(0, 2.55, -1.35, 0.85, 0.85, "ffa51f", -90, 0, 0, nil, 5)
		o:pair(function(s)
			o:ball(s * 0.98, 2.45, -1.42, 0.44, 0.26, 0.2, "ff9fb8")
			o:ball(s * 0.8, 0.22, -0.95, 1.15, 0.45, 1.6, "ffa51f")
			-- Épaulières d'acier
			for i = 0, 2 do
				o:ball(s * (1.6 + i * 0.12), 2.55 - i * 0.35, 0, 1.05, 0.6, 1.5, if i == 1 then "ffcf3d" else "c9d3ea", 0, 0, s * -28, if i == 1 then "F" else "M")
			end
			o:ball(s * 1.95, 1.55, -0.2, 0.5, 1.7, 1.0, "2a3566", 0, 0, s * 20)
		end)
		-- Ceinture, heaume et visière relevée
		o:cyl(0, 1.2, 0, 0.4, 3.12, "8a4a24")
		o:rbox(0, 1.2, -1.68, 0.85, 0.7, 0.25, 0.15, "ffcf3d", "F")
		o:ball(0, 3.95, 0.12, 3.1, 1.9, 2.9, "c9d3ea", 0, 0, 0, "M")
		o:ring(0, 3.85, 0.08, 1.48, 0.28, "ffcf3d", 0, 0, 0, "F", 18)
		o:ball(0, 4.3, -0.85, 2.3, 0.75, 1.2, "a9b6d6", -22, 0, 0, "M")
		for i = -2, 2 do
			o:box(i * 0.32, 4.32, -1.42, 0.12, 0.42, 0.12, "2a2f4a", -22)
		end
		for i = 0, 4 do
			o:ball(0, 5.0 + math.sin(i * 0.7) * 0.75, 0.1 + i * 0.42, 0.55, 0.95 - i * 0.05, 0.75, if i % 2 == 0 then "ff3d5e" else "ff7a8a", 20 + i * 18)
		end
		-- Épée
		o:cyl(2.45, 1.05, -1.0, 0.75, 0.24, "8a4a24")
		o:rbox(2.45, 1.5, -1.0, 1.15, 0.28, 0.3, 0.12, "ffcf3d", "F")
		o:rbox(2.45, 2.95, -1.0, 0.5, 2.7, 0.14, 0.2, "e6f1ff", "M")
		o:ball(2.45, 0.6, -1.0, 0.4, 0.4, 0.4, "ff3d5e", 0, 0, 0, "N")
		-- Bouclier glacé, un poisson pour blason
		o:cyl(-2.25, 1.65, -1.05, 0.3, 2.3, "ffcf3d", 90, 0, 0, "F")
		o:cyl(-2.25, 1.65, -1.15, 0.3, 1.9, "2b8df0", 90, 0, 0)
		o:ball(-2.33, 1.65, -1.36, 0.95, 0.55, 0.2, "ffffff")
		o:ball(-1.75, 1.65, -1.36, 0.24, 0.6, 0.16, "ffffff")
		o:ball(-2.6, 1.72, -1.47, 0.12, 0.14, 0.08, "2a2233")
		o.minor = true
		for i = 1, 8 do
			local a = i / 8 * 2 * math.pi
			o:ball(-2.25 + math.sin(a) * 1.04, 1.65 + math.cos(a) * 1.04, -1.24, 0.2, 0.2, 0.14, "fff2a8")
			o:ball(math.sin(a) * 1.45, 4.35, 0.1 + math.cos(a) * 1.3, 0.18, 0.18, 0.18, "ffcf3d", 0, 0, 0, "F")
		end
	end,
	function(o) -- Taco Twister (taco dans sa tornade)
		-- Tourbillon
		for i = 0, 3 do
			o:ring(math.sin(i * 1.5) * 0.22, 0.3 + i * 0.44, math.cos(i * 1.5) * 0.2, 0.45 + i * 0.32, 0.4, if i % 2 == 0 then "8fe8ff" else "ffffff", i * 3, 0, 6 - i * 3, nil, 14)
		end
		-- La galette pliée : deux demi-lunes
		local y = 2.0
		o:pair(function(s)
			local z = s * 0.75
			for i = 0, 8 do
				local a = (i / 8 - 0.5) * math.pi * 0.94
				o:ball(math.sin(a) * 1.35, y + 0.35 + math.cos(a) * 1.15, z, 1.3, 1.7, 0.5, if s < 0 then "ffc24a" else "f0a52e", 0, 0, -math.deg(a))
			end
			o:ball(0, y + 0.8, z, 3.3, 2.1, 0.62, if s < 0 then "ffc24a" else "f0a52e")
		end)
		o:ball(0, y + 0.1, 0, 3.4, 1.1, 1.7, "f0a52e")
		-- Garniture
		for i = -4, 4 do
			local top = y + 1.95 + math.cos(i * 0.36) * 0.55
			o:ball(i * 0.42, top, (i % 2) * 0.3 - 0.12, 0.85, 0.75, 0.95, if i % 2 == 0 then "6fd64a" else "8bea55", i * 20, 0, i * 15)
			if i % 2 == 0 then
				o:ball(i * 0.42 + 0.2, top + 0.22, -0.3, 0.55, 0.5, 0.5, "ff4a3d")
			else
				o:box(i * 0.42, top + 0.32, 0.05, 0.16, 0.85, 0.16, "ffe45e", 20, 0, i * 22)
			end
		end
		o:flatFront(y + 0.85, -1.06)
		o:face("happy", "open", { gap = 0.72, dy = 0.35, size = 1.15, drop = 0.6, cheeks = "ff7a5a" })
		-- Sombrero
		o:cyl(0, 4.95, 0, 0.25, 3.3, "ff3d7f")
		o:ring(0, 5.05, 0, 1.6, 0.4, "ffd43b", 0, 0, 0, nil, 18)
		o:ball(0, 5.45, 0, 1.6, 1.7, 1.6, "ff3d7f")
		o:ring(0, 5.25, 0, 0.8, 0.26, "38d8ff", 0, 0, 0, nil, 14)
		-- Maracas
		o:pair(function(s)
			o:ball(s * 2.05, 2.7, -0.4, 0.55, 0.55, 0.55, "ffc24a")
			o:cyl(s * 2.3, 3.1, -0.45, 1.2, 0.2, "8a4a24", 0, 0, s * -28)
			o:ball(s * 2.65, 3.8, -0.45, 0.9, 1.1, 0.9, if s < 0 then "ff3d5e" else "6be05a", 0, 0, s * -28)
			o:cyl(s * 2.65, 3.8, -0.45, 0.24, 0.98, "ffe45e", 0, 0, s * -28)
		end)
		o.minor = true
		for i = 1, 10 do
			local a = i / 10 * 2 * math.pi
			o:ball(math.sin(a) * 1.5, 5.18, math.cos(a) * 1.5, 0.22, 0.22, 0.22, if i % 2 == 0 then "ffffff" else "ff8a2b")
			o:ball(math.sin(a) * 0.98, 0.5 + (i % 4) * 0.4, math.cos(a) * 1.4, 0.2, 0.2, 0.2, "ffffff", 0, 0, 0, "N")
			o:ball(-1.35 + (i % 5) * 0.66, y + 0.25 + (i % 3) * 0.55, -1.05, 0.12, 0.12, 0.06, "d98516")
		end
	end,
	function(o) -- Cactus Cuddles
		-- Pot de terre cuite
		o:cone(0, 0, 0, 2.5, 0.02, "c95f33", 0, 0, 0, nil, 1)
		for i = 0, 3 do
			o:cyl(0, 0.2 + i * 0.32, 0, 0.34, 2.2 + i * 0.2, if i == 2 then "ffd43b" else "e87a45")
		end
		o:cyl(0, 1.5, 0, 0.45, 3.2, "ff935c")
		o:cyl(0, 1.7, 0, 0.12, 2.75, "6b3f24")
		-- Corps à côtes
		o:blob(2.7, 3.7, 2.6, "3fc46a", 1.45)
		for i = 1, 10 do
			local a = i / 10 * 2 * math.pi
			if math.cos(a) < 0.75 then
				o:ball(math.sin(a) * 0.98, 3.3, -math.cos(a) * 0.94, 0.7, 3.2, 0.7, if i % 2 == 0 then "58dc82" else "35b05d")
			end
		end
		o:face("big", "cat", { gap = 0.62, dy = 0.5, size = 1.05, color = "ff5fb0", cheeks = "ff8fb0" })
		-- Bras ouverts pour un câlin
		o:pair(function(s)
			o:ball(s * 1.6, 2.9, -0.3, 1.3, 0.85, 0.9, "3fc46a", 0, s * 14, s * 12)
			o:ball(s * 2.15, 3.55, -0.5, 0.88, 1.75, 0.88, "3fc46a", 0, 0, s * -8)
			o:ball(s * 2.15, 3.6, -0.82, 0.4, 1.3, 0.35, "58dc82", 0, 0, s * -8)
			for p = 0, 4 do
				local a = p / 5 * 2 * math.pi
				o:ball(s * 2.25 + math.sin(a) * 0.24, 4.5, -0.5 + math.cos(a) * 0.24, 0.32, 0.2, 0.32, "ffe45e")
			end
			o:ball(s * 2.25, 4.56, -0.5, 0.22, 0.22, 0.22, "ff8a2b")
		end)
		-- Grande fleur
		for p = 0, 6 do
			local a = p / 7 * 2 * math.pi
			o:ball(0.35 + math.sin(a) * 0.72, 5.2, math.cos(a) * 0.72, 0.8, 0.34, 0.8, if p % 2 == 0 then "ff5fb0" else "ff8fd0", 0, 0, math.sin(a) * 22)
		end
		o:ball(0.35, 5.38, 0, 0.7, 0.45, 0.7, "ffe45e")
		-- Pansement en cœur : il pique ceux qu'il aime
		o:pair(function(s)
			o:ball(s * 0.2 - 0.0, 2.32, -1.2, 0.42, 0.62, 0.2, "ff3d5e", 0, 0, s * -38)
		end)
		o.minor = true
		for i = 1, 20 do
			local a = 0.9 + (i % 10) / 10 * 4.5
			local h = 2.1 + (i % 5) * 0.6
			local r = 1.42 * math.sqrt(math.max(0.1, 1 - ((h - 3.3) / 2) ^ 2))
			o:cyl(math.sin(a) * r, h, -math.cos(a) * r, 0.34, 0.07, "fffbe0", math.deg(-math.cos(a)) * 1.5, 0, -math.deg(math.sin(a)) * 1.5)
		end
		for i = 1, 7 do
			local a = i / 7 * 2 * math.pi
			o:ball(math.sin(a) * 1.12, 1.75, math.cos(a) * 1.12, 0.36, 0.26, 0.36, if i % 2 == 0 then "ffffff" else "cbb59a")
		end
	end,
	function(o) -- Ramen Ronin (bol de nouilles samouraï)
		o:cyl(0, 0.25, 0, 0.5, 1.9, "b8162c")
		for i = 0, 5 do
			o:cyl(0, 0.62 + i * 0.36, 0, 0.38, 2.7 + math.sqrt(i) * 0.78, if i == 4 then "ffffff" else "ff3d4e")
		end
		o:ring(0, 2.68, 0, 2.18, 0.3, "ffcf3d", 0, 0, 0, "F", 22)
		o:cyl(0, 2.6, 0, 0.2, 4.1, "f0a03a")
		o.y = 1.55
		o.front = function(px, py)
			local r = 1.35 + math.sqrt(math.max(0, (py - 0.62) / 0.36)) * 0.39
			return -math.sqrt(math.max(0.1, r * r - px * px)) - 0.03
		end
		o:face("angry", "fangs", { gap = 0.75, dy = 0.22, size = 1.0, drop = 0.75, color = "ffb52b", cheeks = "ff9a8a" })
		-- Nouilles
		for i = 1, 8 do
			local a = i * 0.9
			o:ring(math.sin(a) * 0.75, 2.85 + (i % 3) * 0.14, math.cos(a) * 0.6, 0.66, 0.27, if i % 2 == 0 then "ffe08a" else "ffd062", (i % 3 - 1) * 14, i * 30, (i % 2) * 16, nil, 10)
		end
		-- Œuf, narutomaki, algues, ciboule
		o:ball(-1.05, 3.4, -0.75, 1.15, 1.4, 0.7, "ffffff", -20, 0, 14)
		o:ball(-1.05, 3.42, -1.05, 0.66, 0.74, 0.3, "ff9a1f", -20, 0, 14)
		o:cyl(0.55, 3.35, -1.15, 0.24, 1.15, "ffffff", 72, 0, 0)
		o:ring(0.55, 3.37, -1.28, 0.27, 0.12, "ff5fb0", 72, 0, 0, nil, 10)
		for i = 0, 1 do
			o:rbox(1.35 + i * 0.35, 3.75, 0.3 + i * 0.3, 1.0, 1.7, 0.12, 0.12, if i == 0 then "1d5a3a" else "17402f")
		end
		-- Chapeau de paille du ronin
		for i = 0, 6 do
			o:cyl(0, 4.55 + i * 0.2, 0.25, 0.22, 4.4 - i * 0.64, if i % 2 == 0 then "e8bd6a" else "d4a24c", -6)
		end
		o:ring(0, 4.52, 0.25, 2.18, 0.2, "8a5230", -6, 0, 0, nil, 20)
		o:ball(0, 5.95, 0.15, 0.4, 0.35, 0.4, "ff3d4e")
		-- Baguettes en guise de sabres
		o:pair(function(s)
			o:cyl(s * 1.5, 3.5, 1.75, 5.4, 0.24, "8a4a24", 0, 0, s * -38)
			o:cyl(s * 2.75, 5.1, 1.75, 0.9, 0.32, "2a2233", 0, 0, s * -38)
			o:cyl(s * 2.48, 4.75, 1.75, 0.14, 0.75, "ffcf3d", 0, 0, s * -38, "F")
			o:ball(s * 2.25, 1.6, -0.6, 0.7, 0.8, 0.75, "ff3d4e")
		end)
		o.minor = true
		for i = 1, 12 do
			local a = i / 12 * 2 * math.pi
			o:cyl(math.sin(a) * 1.55, 2.85, math.cos(a) * 1.55, 0.14, 0.34, if i % 2 == 0 then "6be05a" else "a6ec6f", 20, 0, 15)
			o:box(math.sin(a) * 2.13, 2.06, math.cos(a) * 2.13, 0.5, 0.14, 0.1, "ff3d4e", 0, math.deg(a), 0)
		end
	end,
	function(o) -- Lava Larry (petit volcan)
		for i = 0, 6 do
			o:cyl(0, 0.25 + i * 0.5, 0, 0.54, 4.4 - i * 0.42 + math.sin(i * 2.1) * 0.12, if i % 2 == 0 then "6b4a6e" else "7d587d")
		end
		for i = 1, 9 do
			local a = i / 9 * 2 * math.pi + 0.35
			o:ball(math.sin(a) * 1.95, 0.45, math.cos(a) * 1.95, 1.35, 1.0, 1.2, if i % 2 == 0 then "7d587d" else "5a3c60", 0, i * 40, 0)
		end
		-- Cratère en fusion
		o:ring(0, 3.55, 0, 0.98, 0.55, "8f688c", 0, 0, 0, nil, 14)
		o:cyl(0, 3.6, 0, 0.35, 1.75, "ff6a1f", 0, 0, 0, "N")
		o:ball(0, 3.75, 0, 1.4, 0.55, 1.4, "ffd23b", 0, 0, 0, "N")
		-- Coulées
		for _, flow in { { 0.05, 1 }, { 1.2, 4 }, { 2.4, 3 }, { 3.7, 5 }, { 5.1, 3 } } do
			for k = 0, flow[2] do
				local r = 1.02 + k * 0.235
				o:ball(math.sin(flow[1]) * r, 3.45 - k * 0.56, -math.cos(flow[1]) * r, 0.62 - k * 0.03, 0.8, 0.5, if k == flow[2] then "ffb52b" else "ff6a1f", 0, 0, 0, "N")
			end
		end
		o.y = 1.75
		o.front = function(px, py)
			local r = 2.24 - py * 0.42
			return -math.sqrt(math.max(0.1, r * r - px * px)) - 0.03
		end
		o:face("big", "grin", { gap = 0.62, dy = 0.35, size = 1.05, drop = 0.85, color = "ff7a12", cheeks = "ff7a5a" })
		-- Bras de roche
		o:pair(function(s)
			o:ball(s * 1.85, 1.7, -0.4, 1.25, 0.85, 0.85, "7d587d", 0, 0, s * -20)
			o:ball(s * 2.4, 2.25, -0.5, 0.85, 0.95, 0.85, "8f688c")
			o:ball(s * 0.85, 0.2, -2.1, 1.2, 0.5, 1.0, "5a3c60")
		end)
		-- Éruption
		for i = 1, 6 do
			local a = i / 6 * 2 * math.pi
			o:ball(math.sin(a) * 0.55, 4.5, math.cos(a) * 0.55, 0.5, 1.3, 0.5, "ff6a1f", math.cos(a) * 24, 0, -math.sin(a) * 24, "N")
			o:ball(math.sin(a) * 1.15, 5.3 + (i % 2) * 0.35, math.cos(a) * 1.0, 0.44, 0.55, 0.44, if i % 2 == 0 then "ffd23b" else "ff8a1f", 0, 0, 0, "N")
		end
		o:ball(0, 4.85, 0, 0.75, 2.0, 0.75, "ffd23b", 0, 0, 0, "N")
		o:ball(0, 5.05, 0, 0.45, 2.1, 0.45, "fff6c2", 0, 0, 0, "N")
		o.minor = true
		for i = 1, 12 do
			local a = i * 2.4
			local h = 0.8 + (i % 5) * 0.5
			local r = 2.18 - h * 0.42
			o:ball(math.sin(a) * r, h, math.abs(math.cos(a)) * r, 0.45, 0.3, 0.3, "9a7497", 0, i * 30, 0)
		end
	end,
	function(o) -- Cupid Croissant
		o:ball(0, 0.35, 0, 3.6, 0.5, 2.4, "ffffff")
		o:pair(function(s)
			o:ball(s * 1.3, 0.35, 0.1, 1.7, 0.85, 1.9, "ffe6f3")
		end)
		-- Le croissant, en bourrelets, les pointes vers le bas
		for i = -4, 4 do
			local a = i * 0.36
			local size = 2.15 - math.abs(i) * 0.33
			o:ball(math.sin(a) * 1.95, 1.0 + math.cos(a) * 1.55, 0, 1.12, size * 1.1, size * 1.08, if i % 2 == 0 then "f2a540" else "e08f2c", 0, 0, -math.deg(a))
			if i % 2 ~= 0 then
				o:ball(math.sin(a) * 1.95, 1.02 + math.cos(a) * 1.55, 0, 0.42, size * 1.15, size * 1.13, "ffcb75", 0, 0, -math.deg(a))
			end
		end
		o:flatFront(2.55, -1.2)
		o:face("big", "cat", { gap = 0.6, dy = 0.05, size = 0.95, color = "ff3d9a", cheeks = "ff7a9a" })
		-- Ailes
		o:pair(function(s)
			for i = 0, 3 do
				o:ball(s * (1.75 + i * 0.32), 3.25 + i * 0.3, 0.95 + i * 0.06, 0.55, 2.0 - i * 0.25, 0.4, if i % 2 == 0 then "ffffff" else "ffd9ec", 0, 0, s * (-62 + i * 13))
			end
		end)
		-- Auréole
		o:cyl(0, 4.35, 0.5, 1.1, 0.1, "ffe9a8")
		o:ring(0, 4.95, 0.2, 0.85, 0.24, "ffe45e", 12, 0, 0, "N", 18)
		-- Arc doré et flèche au cœur
		for i = -4, 4 do
			local a = i * 0.27
			o:ball(-1.55 - math.cos(a) * 1.05, 1.9 + math.sin(a) * 1.7, -1.25, 0.3, 0.68, 0.3, "ffcf3d", 0, 0, -math.deg(a), "F")
		end
		o:cyl(-2.02, 1.9, -1.25, 2.9, 0.07, "ffffff")
		o:cyl(-2.0, 1.9, -1.4, 2.5, 0.16, "a8542b", 0, 0, 90)
		o:pair(function(s)
			o:ball(-3.35, 1.9 + s * 0.18, -1.4, 0.8, 0.46, 0.34, "ff3d5e", 0, 0, s * -38)
			o:ball(-0.85, 1.9 + s * 0.14, -1.4, 0.55, 0.22, 0.12, "ff8fd0", 0, 0, s * 28)
			o:ball(s * 0.95, 0.72, -1.0, 0.8, 0.6, 0.95, "f2a540")
		end)
		o:ball(-1.15, 1.75, -1.45, 0.55, 0.55, 0.5, "f2a540")
		o:ball(2.2, 1.6, -0.75, 0.6, 0.9, 0.6, "f2a540", 0, 0, 40)
		o.minor = true
		for i = 1, 5 do
			local x, y = 1.9 + math.sin(i * 2.2) * 0.75, 2.6 + i * 0.6
			o:ball(x - 0.1, y, -0.9, 0.24, 0.4, 0.14, "ff5fa8", 0, 0, 38, "N")
			o:ball(x + 0.1, y, -0.9, 0.24, 0.4, 0.14, "ff5fa8", 0, 0, -38, "N")
		end
		for i = 1, 10 do
			o:ball(math.sin(i * 1.7) * 1.5, 2.95 + math.cos(i * 1.7) ^ 2 * 0.55, 0.75 + (i % 2) * 0.12, 0.18, 0.1, 0.18, "ffffff")
		end
	end,
}
