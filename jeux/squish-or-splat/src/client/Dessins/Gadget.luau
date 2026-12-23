-- Famille « gadget » : du cube qui bipe au robot géant
return {
	function(o) -- Beep Cube
		o:block(3.2, 2.9, 2.7, 0.6, "4fc3ff", 0.5)
		o:rbox(0, 2.05, -0.12, 2.6, 2.0, 2.7, 0.45, "16324f")
		o:flatFront(2.0, -1.48)
		o:face("glow", "smile", { gap = 0.65, dy = 0.25, color = "7dffb0", size = 0.85, cheeks = false })
		o:feet("ffd43b", 0.8)
		o:cyl(0, 3.8, 0, 0.9, 0.18, "d6dcea", 0, 0, 0, "M")
		o:ball(0, 4.35, 0, 0.55, 0.55, 0.55, "ff3d5e", 0, 0, 0, "N")
		o.minor = true
		o:pair(function(s)
			o:cyl(s * 1.7, 2.0, 0, 0.35, 1.1, "ffd43b", 0, 0, 90)
			o:cyl(s * 1.9, 2.0, 0, 0.2, 0.6, "ffffff", 0, 0, 90)
		end)
		for i = -1, 1 do
			o:ball(i * 0.5, 0.78, -1.36, 0.25, 0.25, 0.12, ({ "ff5fa8", "ffe45e", "7dffb0" })[i + 2], 0, 0, 0, "N")
		end
	end,
	function(o) -- Grumpy Toaster
		o:block(3.9, 2.7, 2.4, 0.9, "ff5a4a", 0.4)
		o:rbox(0, 1.75, 0, 4.0, 1.0, 2.2, 0.3, "ff7d6e")
		o:face("angry", "grump", { gap = 0.75, dy = 0.3, color = "ffb52b", cheeks = false })
		o:pair(function(s)
			o:rbox(s * 0.85, 3.45, 0, 1.35, 1.3, 0.45, 0.4, "d98a3d")
			o:rbox(s * 0.85, 3.45, 0, 1.0, 1.0, 0.5, 0.3, "ffe0a3")
			o:ball(s * 1.3, 0.25, 0, 0.8, 0.5, 1.6, "3a3448")
		end)
		o:box(2.1, 2.3, 0, 0.5, 0.3, 0.8, "3a3448")
		o:cyl(2.0, 1.2, -0.3, 0.3, 0.7, "e8ecf5", 0, 0, 90, "M")
		o.minor = true
		o:box(0, 3.08, 0, 2.9, 0.08, 1.2, "3a3448")
		o:ball(-1.6, 3.9, 0.2, 0.7, 0.7, 0.7, "f1f1f7", 0, 0, 0, "G")
		o:ball(-1.9, 4.5, 0.2, 0.5, 0.5, 0.5, "f1f1f7", 0, 0, 0, "G")
	end,
	function(o) -- Snoozer (réveil)
		o:cyl(0, 2.15, 0, 1.6, 3.7, "ffd43b", 90)
		o:cyl(0, 2.15, -0.12, 1.6, 3.0, "fffdf2", 90)
		o:flatFront(2.1, -0.93)
		o:face("sleepy", "open", { gap = 0.7, dy = 0.3, size = 0.95 })
		o:pair(function(s)
			o:ball(s * 1.2, 4.1, 0, 1.6, 1.2, 1.5, "ff5fa8", 0, 0, s * -28, "F")
			o:ball(s * 1.1, 0.35, 0, 0.6, 1.0, 0.6, "3a7dff", 0, 0, s * 25)
		end)
		o:cyl(0, 4.35, 0, 0.8, 0.22, "d6dcea", 0, 0, 0, "M")
		o:ball(0, 4.75, 0, 0.55, 0.45, 0.45, "d6dcea", 0, 0, 0, "M")
		o.minor = true
		for i = 1, 12 do
			local a = i / 12 * 2 * math.pi
			o:ball(math.sin(a) * 1.28, 2.15 + math.cos(a) * 1.28, -0.93, 0.18, 0.18, 0.1, "3a7dff")
		end
		o:box(1.9, 5.0, 0, 0.6, 0.14, 0.14, "8fd8ff", 0, 0, 0, "N")
		o:box(1.9, 5.3, 0, 0.6, 0.14, 0.14, "8fd8ff", 0, 0, -45, "N")
		o:box(1.9, 5.6, 0, 0.6, 0.14, 0.14, "8fd8ff", 0, 0, 0, "N")
	end,
	function(o) -- Bulbert (ampoule)
		o:blob(3.4, 3.5, 3.2, "ffe873", 1.5, "G")
		o:ball(0, 3.3, 0.3, 1.9, 2.0, 1.6, "fff7bd", 0, 0, 0, "N")
		o:cyl(0, 1.45, 0, 0.9, 1.9, "c9d0e0", 0, 0, 0, "M")
		o:cyl(0, 0.85, 0, 0.5, 1.7, "8d96ad", 0, 0, 0, "M")
		o:cyl(0, 0.45, 0, 0.5, 1.4, "c9d0e0", 0, 0, 0, "M")
		o:face("dot", "open", { gap = 0.65, dy = 0.15, size = 1.05 })
		o:arms("ffd43b", 1.75, 2.6, 0.9, 60)
		o:feet("ff8a1f", 0.6, 0.8)
		o.minor = true
		for i = 0, 6 do
			local a = math.rad(-90 + i * 30)
			o:ball(math.sin(a) * 2.35, 3.3 + math.cos(a) * 2.35, 0, 0.2, 0.7, 0.2, "ffe45e", 0, 0, -math.deg(a), "N")
		end
	end,
	function(o) -- DJ Boombox
		o:block(5.0, 2.8, 1.8, 0.5, "7a3dff", 0.35)
		o:pair(function(s)
			o:cyl(s * 1.55, 1.75, -0.75, 0.5, 1.9, "1d1626", 90)
			o:cyl(s * 1.55, 1.75, -0.85, 0.5, 1.4, "38f2ff", 90, 0, 0, "N")
			o:cyl(s * 1.55, 1.75, -0.95, 0.5, 1.0, "1d1626", 90)
			o:ball(s * 1.55, 1.75, -1.2, 0.5, 0.5, 0.3, "ff3d9a", 0, 0, 0, "N")
			o:cyl(s * 1.7, 3.4, 0, 0.8, 0.3, "ffd43b")
			o:ball(s * 1.6, 0.25, 0, 0.9, 0.5, 1.6, "ff3d9a")
		end)
		o:cyl(0, 3.8, 0, 3.7, 0.35, "ffd43b", 0, 0, 90)
		o:face("shades", "grin", { gap = 0.45, dy = 0.4, size = 0.85, drop = 0.95, cheeks = false })
		-- Casque
		o:ring(0, 3.2, 0.2, 1.5, 0.28, "ff3d9a", 90, 0, 0)
		o.minor = true
		for i = -3, 3 do
			o:box(i * 0.24, 2.85, -0.92, 0.16, 0.2 + (i * i % 4) * 0.12, 0.1, ({ "7dffb0", "ffe45e", "ff5fa8" })[(i + 3) % 3 + 1], 0, 0, 0, "N")
		end
		o:cyl(2.2, 4.4, 0.3, 2.2, 0.1, "d6dcea", 0, 0, -20, "M")
	end,
	function(o) -- Roomba Rocket
		o:cyl(0, 1.0, 0, 1.1, 4.5, "f4f6ff")
		o:cyl(0, 0.65, 0, 0.6, 4.7, "ff3d5e")
		o:cyl(0, 1.6, 0, 0.25, 3.4, "3a7dff")
		o:ball(0, 1.9, -0.1, 2.7, 2.5, 2.7, "8fe3ff", 0, 0, 0, "G")
		o:ball(0, 1.95, -0.1, 2.1, 1.9, 2.0, "1b2a55")
		o.y = 2.0
		o.front = function(px, py)
			return -0.1 - 1.32 * math.sqrt(math.max(0.05, 1 - (px / 1.35) ^ 2 - ((py - 1.9) / 1.25) ^ 2))
		end
		o:face("glow", "smile", { gap = 0.5, dy = 0.2, size = 0.8, color = "ffe45e", cheeks = false })
		o:pair(function(s)
			o:cyl(s * 1.6, 1.9, 1.3, 2.4, 0.95, "ff3d5e", 65)
			o:cone(s * 1.6, 2.4, 0.25, 0.95, 0.9, "ffffff", -115)
			o:ball(s * 1.6, 1.2, 2.85, 0.8, 0.8, 1.6, "ffb52b", -25, 0, 0, "N")
			o:ball(s * 1.6, 1.25, 2.75, 0.45, 0.45, 1.0, "fff6c2", -25, 0, 0, "N")
			o:cyl(s * 1.4, 0.3, -1.6, 0.2, 1.0, "ffd43b")
		end)
		o.minor = true
		for i = 1, 10 do
			local a = i / 10 * 2 * math.pi
			o:ball(math.sin(a) * 2.24, 1.1, -math.cos(a) * 2.24, 0.26, 0.26, 0.26, if i % 2 == 0 then "7dffb0" else "ffe45e", 0, 0, 0, "N")
		end
		o:cyl(0, 3.4, -0.1, 0.8, 0.14, "d6dcea", 0, 0, 0, "M")
		o:ball(0, 3.85, -0.1, 0.35, 0.35, 0.35, "ff3d5e", 0, 0, 0, "N")
	end,
	function(o) -- Arcade Andy
		o:box(0, 2.4, 0.5, 3.4, 4.8, 2.2, "ff2f8e")
		o:box(0, 1.1, -0.3, 3.4, 2.2, 2.6, "ff2f8e")
		o:box(0, 3.3, -0.66, 2.7, 1.9, 0.2, "150c2b", -8)
		o:box(0, 5.0, 0.2, 3.6, 0.9, 2.8, "ffd43b", 0, 0, 0, "N")
		o:box(0, 2.25, -0.95, 3.4, 0.2, 1.6, "2b1a55", -12)
		o:pair(function(s)
			o:box(s * 1.78, 2.6, 0.3, 0.2, 5.2, 2.7, "38f2ff", 0, 0, 0, "N")
			o:cyl(s * 2.3, 2.1, -0.2, 1.3, 0.45, "ff2f8e", 0, 0, s * 35)
			o:ball(s * 2.7, 2.7, -0.2, 0.75, 0.75, 0.75, "ffffff")
			o:ball(s * 0.95, 0.2, -0.6, 1.4, 0.5, 2.0, "ffffff")
		end)
		o:flatFront(3.2, -0.8)
		o:face("glow", "grin", { gap = 0.65, dy = 0.3, size = 0.95, color = "7dffb0", cheeks = false })
		o:cyl(-0.8, 2.6, -1.1, 0.7, 0.16, "d6dcea", 0, 0, 0, "M")
		o:ball(-0.8, 3.0, -1.1, 0.5, 0.5, 0.5, "ff3d3d")
		o.minor = true
		for i = 0, 3 do
			o:cyl(0.3 + (i % 2) * 0.6, 2.45 - (i // 2) * 0.08, -0.9 - (i // 2) * 0.5, 0.16, 0.38, ({ "ffe45e", "38f2ff", "7dffb0", "ff8a1f" })[i + 1], -12, 0, 0, "N")
		end
		o:box(0, 0.95, -1.64, 1.2, 0.9, 0.1, "2b1a55")
		o:box(0, 1.1, -1.7, 0.12, 0.4, 0.1, "ffe45e", 0, 0, 0, "N")
		o:star(0, 5.0, -1.25, 0.7, "ff2f8e", "N")
	end,
	function(o) -- Mega Bolt
		o:rbox(0, 2.6, 0, 3.6, 2.2, 2.4, 0.5, "ffc21a", "F")
		o:box(0, 1.5, 0, 2.2, 0.8, 1.8, "3a3f5c", 0, 0, 0, "M")
		o:block(2.6, 1.9, 2.2, 0.5, "3a7dff", 3.8)
		o:rbox(0, 4.75, -0.1, 2.2, 1.1, 2.2, 0.35, "0f1733")
		o:flatFront(4.6, -1.22)
		o:face("angry", "grump", { gap = 0.5, dy = 0.25, size = 0.72, color = "38f2ff", cheeks = false })
		o:pair(function(s)
			o:cyl(s * 0.8, 0.75, 0, 1.3, 0.8, "3a3f5c", 0, 0, 0, "M")
			o:rbox(s * 0.85, 0.35, -0.25, 1.3, 0.7, 2.0, 0.2, "3a7dff")
			o:ball(s * 2.2, 3.2, 0, 1.5, 1.4, 1.6, "3a7dff")
			o:cyl(s * 2.45, 2.2, -0.2, 1.4, 0.7, "3a3f5c", 0, 0, 0, "M")
			o:ball(s * 2.45, 1.3, -0.4, 1.3, 1.2, 1.4, "ffc21a", 0, 0, 0, "F")
			o:cone(s * 1.0, 5.6, 0, 0.6, 1.3, "ffc21a", 0, 0, s * -28, "F")
			o:box(s * 1.1, 4.0, 1.4, 1.0, 2.4, 0.3, "ff3d5e", -15, 0, s * -30)
		end)
		-- Éclair sur le torse
		o:box(0.15, 2.95, -1.25, 0.45, 1.0, 0.2, "38f2ff", 0, 0, -28, "N")
		o:box(-0.15, 2.3, -1.25, 0.45, 1.0, 0.2, "38f2ff", 0, 0, -28, "N")
		o:box(0, 2.62, -1.25, 0.95, 0.28, 0.2, "38f2ff", 0, 0, 12, "N")
		o.minor = true
		o:pair(function(s)
			o:ball(s * 2.35, 3.85, 0, 0.35, 0.35, 0.35, "38f2ff", 0, 0, 0, "N")
			o:ball(s * 1.4, 3.3, -1.2, 0.26, 0.26, 0.16, "ffffff")
			o:ball(s * 1.4, 1.9, -1.2, 0.26, 0.26, 0.16, "ffffff")
			o:ball(s * 0.6, 3.2, 1.6, 0.6, 0.6, 1.2, "ffb52b", 0, 0, 0, "N")
		end)
	end,
}
