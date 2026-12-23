-- Famille « spooky » : du haricot fantôme à la guimauve faucheuse
return {
	function(o) -- Boo Bean
		o:blob(3.1, 3.8, 2.7, "f3efff", 0.5)
		for i = 1, 7 do
			local a = i / 7 * 2 * math.pi
			o:ball(math.sin(a) * 1.0, 0.75, math.cos(a) * 0.9, 0.95, 1.4, 0.95, "f3efff")
		end
		o:face("dot", "open", { gap = 0.6, dy = 0.45, size = 1.15, cheeks = "c9a6ff" })
		o:arms("f3efff", 1.65, 2.3, 1, 70)
		o.minor = true
		o:ball(0.2, 4.35, 0.1, 0.5, 0.9, 0.5, "f3efff", 0, 0, -30)
		o:ring(0, 0.12, 0, 1.3, 0.12, "a06bff", 0, 0, 0, "N")
	end,
	function(o) -- Mummy Muffin
		o:cyl(0, 0.9, 0, 1.5, 2.6, "8a5a3c")
		o:blob(3.8, 2.9, 3.6, "efe3c4", 1.3)
		for i = 0, 5 do
			local y = 1.75 + i * 0.42
			local r = 1.92 * math.sqrt(math.max(0.02, 1 - ((y - 2.75) / 1.45) ^ 2))
			if i ~= 2 then
				o:ring(0, y, 0, r * 0.95, 0.34, if i % 2 == 0 then "fff7e0" else "d9c79c", i * 3 - 6, 0, i * 4 - 8)
			end
		end
		o:face("glow", "grump", { gap = 0.65, dy = 0.05, size = 0.95, color = "9dff3d", cheeks = false, drop = 0.9 })
		o:arms("efe3c4", 1.95, 2.1, 1, 80)
		o:feet("efe3c4", 0.7)
		o.minor = true
		for i = 1, 10 do
			local a = i / 10 * 2 * math.pi
			o:box(math.sin(a) * 1.28, 0.9, math.cos(a) * 1.28, 0.16, 1.45, 0.16, "6b4028", 0, math.deg(a), 0)
		end
		o:box(1.6, 3.9, 0.3, 0.3, 1.2, 0.1, "fff7e0", 0, 0, -50)
	end,
	function(o) -- Bat Nugget
		o:blob(2.9, 2.8, 2.5, "6b3fb8", 0.6)
		o:ball(0, 1.7, -0.45, 2.0, 1.9, 1.8, "9a6be0")
		o:face("big", "fangs", { gap = 0.6, dy = 0.4, size = 0.95, color = "ff3d7f" })
		o:pair(function(s)
			o:cone(s * 0.85, 3.0, 0, 1.1, 1.5, "6b3fb8", 0, 0, s * -12)
			o:cone(s * 0.85, 3.05, -0.25, 0.6, 1.0, "ff8fd0", 0, 0, s * -12)
			-- Ailes en trois doigts
			for i = 0, 2 do
				o:ball(s * (2.0 + i * 0.65), 2.7 - i * 0.25, 0.3, 0.35, 1.9 - i * 0.2, 1.0 - i * 0.2, if i % 2 == 0 then "4a2a88" else "7d4fd0", 0, 0, s * (-20 - i * 14))
			end
			o:ball(s * 2.3, 3.4, 0.3, 2.4, 0.3, 0.4, "4a2a88", 0, 0, s * 8)
			o:ball(s * 0.5, 0.4, -0.2, 0.5, 0.8, 0.5, "ffb52b")
		end)
		o.minor = true
		o:ball(0, 1.0, -1.35, 0.5, 0.3, 0.2, "d98a3d")
	end,
	function(o) -- Cauldron Kid
		o:ball(0, 1.75, 0, 4.0, 3.2, 3.8, "3a3450")
		o:ring(0, 3.0, 0, 1.55, 0.5, "524a70")
		o:cyl(0, 3.1, 0, 0.3, 2.8, "7dff3d", 0, 0, 0, "N")
		o.y = 1.7
		o.front = function(px, py)
			return -1.9 * math.sqrt(math.max(0.05, 1 - (px / 2) ^ 2 - ((py - 1.75) / 1.6) ^ 2))
		end
		o:face("glow", "grin", { gap = 0.72, dy = 0.35, size = 1, color = "7dff3d", cheeks = "ff6fb0" })
		o:pair(function(s)
			o:ring(s * 2.05, 2.2, 0, 0.45, 0.2, "ffcf3d", 90, 90, 0, "F", 9)
			o:ball(s * 1.0, 0.25, -0.6, 0.8, 0.6, 0.8, "524a70")
		end)
		o:ball(-0.6, 3.6, 0.2, 1.1, 1.1, 1.1, "9dff6b", 0, 0, 0, "G")
		o:ball(0.6, 3.5, -0.3, 0.8, 0.8, 0.8, "9dff6b", 0, 0, 0, "G")
		o:ball(0.2, 4.4, 0.2, 0.65, 0.65, 0.65, "c9ff9d", 0, 0, 0, "G")
		o:ball(1.0, 2.75, -1.35, 0.4, 1.2, 0.3, "7dff3d", 0, 0, 0, "N")
		o.minor = true
		o:cyl(0.9, 4.2, 0.6, 2.6, 0.24, "a5713f", 20, 0, -25)
		o:ball(-0.5, 5.1, 0, 0.4, 0.4, 0.4, "c9ff9d", 0, 0, 0, "G")
	end,
	function(o) -- Pumpkin Punk
		for i = 0, 7 do
			local a = i / 8 * 2 * math.pi
			o:ball(math.sin(a) * 1.0, 1.8, -math.cos(a) * 0.9, 1.9, 3.1, 1.9, if i % 2 == 0 then "ff8a1f" else "f57a0c")
		end
		o.y = 1.8
		o.front = function(px)
			return -1.86 + math.abs(px) * 0.28
		end
		o:face("glow", "grin", { gap = 0.75, dy = 0.4, size = 1.1, color = "ffe45e", cheeks = false, drop = 0.95 })
		-- Crête
		for i = 0, 5 do
			o:cone(0, 3.1 + math.sin(i / 5 * math.pi) * 0.25, -1.3 + i * 0.5, 0.7, 1.5, if i % 2 == 0 then "7dff3d" else "ff3d9a", -35 + i * 15, 0, 0, nil, 4)
		end
		o:pair(function(s)
			o:cone(s * 1.9, 1.2, -0.3, 0.5, 0.7, "d6dcea", 0, 0, s * -90, "M", 4)
			o:ball(s * 0.9, 0.3, -0.7, 1.1, 0.7, 1.6, "2a2233")
		end)
		o.minor = true
		o:ring(0, 0.85, 0, 1.75, 0.28, "2a2233")
		o:ring(1.5, 1.6, -1.35, 0.2, 0.08, "ffcf3d", 90, 0, 0, "F", 7)
	end,
	function(o) -- Skelly Jelly
		o:ball(0, 2.2, 0, 4.0, 4.3, 3.5, "5fffa8", 0, 0, 0, "G")
		o:blob(2.5, 2.2, 2.2, "ffffff", 2.0)
		o:rbox(0, 2.0, -0.3, 1.5, 0.9, 1.4, 0.25, "ffffff")
		o:pair(function(s)
			if o.flat then
				o:box(s * 0.55, 3.15, -1.05, 0.7, 0.2, 0.2, "261a30", 0, 0, 45)
				o:box(s * 0.55, 3.15, -1.05, 0.7, 0.2, 0.2, "261a30", 0, 0, -45)
			else
				o:ball(s * 0.55, 3.15, -0.95, 0.75, 0.85, 0.4, "261a30")
				o:ball(s * 0.55, 3.15, -1.12, 0.3, 0.3, 0.2, "ff3d9a", 0, 0, 0, "N")
			end
			o:ball(s * 1.0, 1.15, -0.2, 0.35, 1.2, 0.35, "ffffff", 0, 0, s * 35)
		end)
		o:ball(0, 2.6, -1.15, 0.24, 0.3, 0.16, "261a30")
		for i = -2, 2 do
			o:box(i * 0.28, 1.85, -1.0, 0.22, 0.5, 0.12, "ffffff")
			o:box(i * 0.28 + 0.14, 1.85, -0.98, 0.06, 0.55, 0.12, "261a30")
		end
		o:cyl(0, 1.0, 0, 1.4, 0.4, "ffffff")
		for i = 0, 2 do
			o:ring(0, 0.6 + i * 0.4, 0, 0.75 - i * 0.05, 0.18, "ffffff")
		end
		o.minor = true
		for i = 1, 6 do
			local a = i / 6 * 2 * math.pi
			o:ball(math.sin(a) * 1.55, 0.3, math.cos(a) * 1.35, 0.9, 0.6, 0.9, "5fffa8", 0, 0, 0, "G")
		end
		o:ball(1.0, 3.4, 0.6, 0.3, 0.3, 0.3, "ffffff", 0, 0, 0, "N")
	end,
	function(o) -- Count Pudding
		o:cyl(0, 0.15, 0, 0.3, 4.6, "f7f2ff", 0, 0, 0, "F")
		for i = 0, 5 do
			o:cyl(0, 0.55 + i * 0.5, 0, 0.52, 3.7 - i * 0.22, "ffd98a")
		end
		o:ball(0, 3.3, 0, 2.9, 1.2, 2.9, "6b2a1f")
		o:pair(function(s)
			o:ball(s * 0.95, 2.75, -0.95, 0.6, 1.3, 0.5, "6b2a1f")
		end)
		o:cone(0, 3.35, -1.0, 0.9, 0.9, "6b2a1f", 160)
		o.y = 1.9
		o.front = function(px)
			return -math.sqrt(math.max(0.1, 1.62 ^ 2 - px * px))
		end
		o:face("angry", "fangs", { gap = 0.6, dy = 0.15, size = 0.95, color = "ff2f4f", cheeks = false })
		-- Cape à grand col
		o:box(0, 1.9, 1.75, 4.2, 3.6, 0.25, "2a1a3d", 8)
		o:box(0, 1.9, 1.6, 3.9, 3.4, 0.2, "d61f4a", 8)
		o:pair(function(s)
			o:box(s * 1.9, 3.1, 0.7, 0.25, 2.0, 2.0, "2a1a3d", 0, s * -25, s * -18)
			o:box(s * 1.75, 3.1, 0.65, 0.2, 1.8, 1.8, "d61f4a", 0, s * -25, s * -18)
		end)
		o:ball(0, 0.85, -1.85, 0.6, 0.6, 0.35, "ff2f4f", 0, 0, 0, "N")
		o.minor = true
		o:ring(0, 0.85, -1.78, 0.36, 0.14, "ffcf3d", 90, 0, 0, "F", 9)
		o:pair(function(s)
			o:cone(s * 0.6, 0.85, -1.75, 0.5, 0.8, "2a1a3d", 0, 0, s * -90, nil, 3)
		end)
	end,
	function(o) -- Reaper Mallow
		o:cyl(0, 1.7, 0, 3.0, 3.2, "2b2140")
		for i = 1, 8 do
			local a = i / 8 * 2 * math.pi
			o:ball(math.sin(a) * 1.3, 0.55, math.cos(a) * 1.3, 1.2, 1.3, 1.2, "2b2140")
		end
		o:ball(0, 3.4, 0.1, 3.7, 3.2, 3.5, "3a2c58")
		o:cone(0, 4.6, 0.3, 1.8, 1.4, "3a2c58", 25)
		o:ball(0, 3.25, -0.7, 2.7, 2.4, 2.3, "150c22")
		o:ball(0, 3.2, -0.75, 2.2, 1.9, 2.0, "ffffff")
		o.y = 3.2
		o.front = function(px, py)
			return -0.75 - 1.0 * math.sqrt(math.max(0.05, 1 - (px / 1.1) ^ 2 - ((py - 3.2) / 0.95) ^ 2))
		end
		o:face("glow", "smile", { gap = 0.48, dy = 0.15, size = 0.85, color = "b04bff", cheeks = "ffb0d8", drop = 0.65 })
		-- Faux lumineuse
		o:cyl(2.3, 2.7, -0.6, 5.6, 0.28, "6b4a8f", 0, 0, -6)
		for i = 0, 5 do
			o:ball(2.35 - i * 0.48, 5.5 - i * i * 0.05, -0.6, 0.75, 0.75 - i * 0.1, 0.18, "7dfff0", 0, 0, i * 9, "N")
		end
		o:arms("3a2c58", 1.85, 2.0, 1.3, 30)
		o:ball(2.15, 2.2, -0.6, 0.7, 0.7, 0.7, "ffffff")
		o:ring(0, 0.25, 0, 2.2, 0.2, "b04bff", 0, 0, 0, "N")
		o.minor = true
		o:ring(0, 2.0, 0, 1.65, 0.24, "ffcf3d", 0, 0, 0, "F")
		for i = 1, 5 do
			local a = i / 5 * 2 * math.pi
			o:ball(math.sin(a) * 2.3, 1.0 + (i % 3) * 0.8, math.cos(a) * 2.1, 0.35, 0.55, 0.35, "b04bff", 0, 0, 0, "N")
		end
	end,
	function(o) -- Dracula Duck (secret)
		-- Un canard de bain vampire dans sa baignoire de brume
		o:ball(0, 1.7, 0.3, 4.0, 2.7, 4.0, "ffe14a")
		o:ball(0, 1.95, 2.1, 1.6, 1.6, 1.5, "ffd21a", -35)
		o:blob(3.1, 2.9, 2.9, "ffe95e", 2.55)
		o:face("glow", "smile", { gap = 0.72, dy = 0.38, size = 1.0, color = "ff2b5e", cheeks = "ff9d5e", drop = 5 })
		-- Bec, crocs
		o:ball(0, 3.75, -1.6, 1.7, 0.55, 1.2, "ff8a1f")
		o:ball(0, 3.5, -1.5, 1.4, 0.4, 0.95, "e06a0c")
		o:pair(function(s)
			o:cone(s * 0.42, 3.55, -1.95, 0.27, 0.5, "ffffff", 180, 0, 0, nil, 4)
			-- Cape au grand col
			o:ball(s * 1.55, 3.1, 0.85, 0.5, 2.5, 1.9, "1a1030", -12, s * 20, s * -24)
			o:ball(s * 1.42, 3.1, 0.72, 0.4, 2.2, 1.6, "e0184a", -12, s * 20, s * -24)
			-- Ailes de chauve-souris
			for i = 0, 3 do
				o:ball(s * (2.0 + i * 0.52), 2.55 + i * 0.32 - (if i == 3 then 0.3 else 0), 0.9, 0.85, 1.7 - i * 0.28, 0.32, if i % 2 == 0 then "3b1f63" else "52308a", 0, 0, s * (-20 - i * 8))
				o:cone(s * (2.0 + i * 0.52), 1.85 + i * 0.42, 0.9, 0.34, 0.6, "3b1f63", 180, 0, 0, nil, 3)
			end
			-- Cheveux gominés, en pointe sur le front
			o:ball(s * 0.65, 5.15, -0.1, 1.7, 0.95, 2.4, "1a1030", 0, 0, s * -20)
			o:cone(s * 1.15, 5.15, 0.1, 0.65, 0.85, "1a1030", 0, 0, s * -24, nil, 4)
		end)
		o:ball(0, 4.98, -1.12, 0.7, 0.75, 0.5, "1a1030", 0, 0, 45)
		for i = 0, 3 do
			o:ball(0, 2.6 - i * 0.62, 1.75 + i * 0.22, 3.1 + i * 0.35, 1.0, 1.1, if i % 2 == 0 then "1a1030" else "271845")
		end
		-- Nœud papillon et rubis
		o:pair(function(s)
			o:ball(s * 0.55, 2.62, -1.62, 0.9, 0.7, 0.4, "e0184a", 0, 0, s * 18)
		end)
		o:ball(0, 2.62, -1.8, 0.45, 0.45, 0.32, "ff5f8a", 0, 0, 0, "N")
		o:ring(0, 2.75, 0, 1.38, 0.26, "ffcf3d", 0, 0, 0, "F", 16)
		-- Brume et eau du bain
		o:cyl(0, 0.35, 0, 0.5, 5.0, "7b3bff", 0, 0, 0, "G")
		for i = 1, 11 do
			local a = i / 11 * 2 * math.pi
			o:ball(math.sin(a) * 2.35, 0.5 + (i % 2) * 0.12, math.cos(a) * 2.35, 1.15, 0.85, 1.15, if i % 2 == 0 then "d9b8ff" else "f1e2ff")
		end
		-- Petite lune accrochée derrière
		o:ball(-2.3, 5.3, 0.9, 1.25, 1.25, 0.4, "fff2a8", 0, 0, 0, "N")
		o.minor = true
		for i = 1, 3 do
			local x, y = 1.6 + i * 0.5, 4.6 + i * 0.55
			o:ball(x, y, 0.4, 0.34, 0.28, 0.24, "3b1f63")
			o:pair(function(s)
				o:ball(x + s * 0.28, y + 0.08, 0.4, 0.42, 0.18, 0.1, "3b1f63", 0, 0, s * 24)
			end)
		end
		o:ball(-2.45, 5.45, 0.68, 0.3, 0.3, 0.1, "ffd95e")
		o:ball(-2.1, 5.1, 0.68, 0.2, 0.2, 0.1, "ffd95e")
	end,
}
