-- Famille « cosmic » : de la miette de lune à l'empereur des galaxies
return {
	function(o) -- Moon Crumb
		o:blob(3.6, 3.4, 3.3, "e6e3f5", 0.35)
		o:face("sleepy", "smile", { gap = 0.7, dy = 0.3, cheeks = "b9a6ff" })
		for _, c in { { 1.1, 2.9, 0.9 }, { -1.2, 2.8, 0.7 }, { 1.35, 1.2, 0.7 }, { -1.1, 0.95, 0.9 } } do
			local z = o.front(c[1], c[2])
			o:ball(c[1], c[2], z + 0.05, c[3], c[3], 0.3, "c5c0de")
		end
		o:feet("b9b3d9", 0.8)
		o.minor = true
		o:star(1.9, 3.8, 0, 0.7, "ffe45e", "N")
		o:ball(0.3, 3.6, 0.9, 0.9, 0.4, 0.9, "c5c0de")
	end,
	function(o) -- Martian Mallow
		o:cyl(0, 1.6, 0, 2.4, 2.9, "8dff5a")
		o:ball(0, 2.8, 0, 2.9, 1.3, 2.9, "8dff5a")
		o:ball(0, 0.5, 0, 2.9, 1.0, 2.9, "8dff5a")
		o.y = 1.8
		o.front = function(px)
			return -math.sqrt(math.max(0.1, 1.46 ^ 2 - px * px))
		end
		if o.flat then
			o:face("cross", "open", { gap = 0.6 })
		else
			-- Un seul grand œil
			o:ball(0, 2.3, -1.3, 1.5, 1.5, 0.7, "ffffff")
			o:ball(0, 2.3, -1.6, 0.85, 0.85, 0.35, "ff5fa8")
			o:ball(0, 2.3, -1.74, 0.5, 0.5, 0.2, "261a30")
			o:ball(-0.15, 2.5, -1.84, 0.2, 0.2, 0.1, "ffffff")
			for i = -2, 2 do
				o:ball(i * 0.16, 1.2 + i * i * 0.04, -1.45, 0.22, 0.13, 0.16, "261a30")
			end
		end
		o:pair(function(s)
			o:cyl(s * 0.65, 3.75, 0, 1.1, 0.18, "8dff5a", 0, 0, s * -18)
			o:ball(s * 0.82, 4.35, 0, 0.55, 0.55, 0.55, "ff5fa8", 0, 0, 0, "N")
		end)
		o:arms("8dff5a", 1.65, 1.8)
		o:feet("5fd636", 0.7)
		o.minor = true
		o:ball(0.9, 0.9, -1.15, 0.4, 0.4, 0.2, "5fd636")
		o:ball(-1.0, 2.9, -0.8, 0.45, 0.35, 0.3, "5fd636")
	end,
	function(o) -- Comet Kitty
		o:blob(3.0, 2.8, 2.7, "3d5bff", 0.6)
		o:face("big", "cat", { gap = 0.68, dy = 0.25, color = "ffb52b", cheeks = "8fd8ff" })
		o:pair(function(s)
			o:cone(s * 0.9, 2.95, 0, 1.15, 1.35, "3d5bff", 0, 0, s * -14)
			o:cone(s * 0.9, 3.0, -0.24, 0.65, 0.95, "8fd8ff", 0, 0, s * -14)
			o:ball(s * 0.7, 0.45, -0.6, 0.8, 0.7, 1.0, "8fd8ff")
		end)
		for i = 0, 4 do
			local s = 2.1 - i * 0.36
			o:ball(math.sin(i * 0.9) * 0.3, 2.0 + i * 0.35, 1.3 + i * 0.75, s, s, 1.4, ({ "5fe0ff", "7dfff0", "b9fff5", "e6fffb", "ffffff" })[i + 1], 0, 0, 0, "N")
		end
		o.minor = true
		o:star(-1.8, 3.5, 1.2, 0.6, "ffe45e", "N")
		o:star(1.9, 2.9, 2.0, 0.5, "ffe45e", "N")
		o:ball(0, 3.05, -0.95, 0.5, 0.5, 0.2, "ffe45e", 0, 0, 0, "N")
	end,
	function(o) -- Saturn Donut
		o:blob(3.2, 3.2, 3.2, "ffb45e", 0.9)
		for i = 0, 2 do
			local y = 1.7 + i * 0.75
			local r = 1.6 * math.sqrt(1 - ((y - 2.5) / 1.6) ^ 2)
			o:cyl(0, y, 0, 0.3, r * 2.03, ({ "ff8a5e", "ffd08a", "ff8a5e" })[i + 1])
		end
		o:face("happy", "open", { gap = 0.6, dy = 0.35 })
		o:ring(0, 2.4, 0, 2.6, 0.75, "ff6fd0", 14, 0, 12, nil, 20)
		o:ring(0, 2.45, 0, 2.6, 0.62, "ff9be6", 14, 0, 12, nil, 20)
		o:feet("ff8a5e", 0.7)
		o.minor = true
		for i = 1, 14 do
			local a = i / 14 * 2 * math.pi
			local cf = CFrame.new(0, 2.4, 0) * CFrame.fromOrientation(math.rad(14), 0, math.rad(12)) * CFrame.new(math.sin(a) * 2.6, 0.38, math.cos(a) * 2.6)
			o:ball(cf.X, cf.Y, cf.Z, 0.4, 0.13, 0.13, ({ "ffe45e", "5fe0ff", "ffffff", "9dff6b" })[i % 4 + 1], 0, i * 50, 0)
		end
	end,
	function(o) -- Astro Axo
		o:ball(0, 1.1, 0.1, 2.6, 2.3, 2.3, "f4f6ff")
		o:blob(3.0, 2.5, 2.5, "ff9fcb", 1.8)
		o:ball(0, 3.1, 0, 3.7, 3.5, 3.5, "bff0ff", 0, 0, 0, "G")
		o:face("dot", "smile", { gap = 0.85, dy = 0.1, size = 1.05, drop = 0.55 })
		o:pair(function(s)
			for i = -1, 1 do
				o:ball(s * 1.75, 3.2 + i * 0.6, 0.3, 1.5, 0.38, 0.38, "ff4f9a", 0, 0, s * i * 26)
			end
			o:ball(s * 1.45, 1.3, -0.3, 0.8, 1.3, 0.8, "f4f6ff", 0, 0, s * 40)
			o:ball(s * 0.75, 0.35, -0.3, 1.0, 0.8, 1.3, "3a7dff")
		end)
		o:ring(0, 1.95, 0, 1.25, 0.4, "ffc52b", 0, 0, 0, "F")
		o:box(0, 1.1, -1.12, 1.1, 0.75, 0.3, "3a4a7a")
		o:box(0, 1.2, 1.4, 1.7, 1.7, 0.8, "c9d0e0")
		o.minor = true
		for i = -1, 1 do
			o:ball(i * 0.32, 1.15, -1.3, 0.22, 0.22, 0.12, ({ "ff3d5e", "ffe45e", "7dffb0" })[i + 2], 0, 0, 0, "N")
		end
		o:ball(-0.9, 4.1, -1.1, 0.8, 0.25, 0.2, "ffffff", 0, 0, 35)
	end,
	function(o) -- Alien Disco
		o:cyl(0, 0.75, 0, 0.5, 5.0, "8d96ff", 0, 0, 0, "M")
		o:ball(0, 0.85, 0, 5.4, 0.9, 5.4, "5a4bff", 0, 0, 0, "F")
		o:ball(0, 1.2, 0, 3.4, 0.9, 3.4, "2b2470")
		o:ball(0, 2.4, 0, 3.3, 3.5, 3.3, "9ff6ff", 0, 0, 0, "G")
		o:blob(2.2, 2.4, 2.0, "4dffb8", 1.2)
		o:face("shades", "grin", { gap = 0.5, dy = 0.3, size = 0.85, drop = 0.75, cheeks = false })
		for i = 1, 12 do
			local a = i / 12 * 2 * math.pi
			o:ball(math.sin(a) * 2.45, 0.85, math.cos(a) * 2.45, 0.42, 0.42, 0.42, ({ "ff3d9a", "ffe45e", "38f2ff" })[i % 3 + 1], 0, 0, 0, "N")
		end
		o:cyl(0, 4.4, 0, 0.5, 0.12, "d6dcea", 0, 0, 0, "M")
		o:ball(0, 5.05, 0, 1.2, 1.2, 1.2, "e6ecff", 0, 0, 0, "F")
		o:pair(function(s)
			o:cyl(s * 0.5, 3.7, 0, 0.6, 0.12, "4dffb8", 0, 0, s * -20)
			o:ball(s * 0.62, 4.0, 0, 0.3, 0.3, 0.3, "ff3d9a", 0, 0, 0, "N")
		end)
		o:cone(0, 0.55, 0, 2.6, -0.55, "ffe45e", 0, 0, 0, "N", 3)
		o.minor = true
		for i = 1, 10 do
			local a = i / 10 * 2 * math.pi
			o:box(math.sin(a) * 0.56, 5.05 + (i % 3 - 1) * 0.28, math.cos(a) * 0.56, 0.24, 0.24, 0.1, ({ "ff3d9a", "ffe45e", "38f2ff", "7dffb0" })[i % 4 + 1], 0, math.deg(a), 0, "N")
		end
	end,
	function(o) -- Black Hole Bun
		o:blob(2.9, 2.9, 2.9, "0d0820", 1.1)
		o:ball(0, 2.55, 0, 3.2, 3.2, 3.2, "7a3dff", 0, 0, 0, "G")
		o:face("glow", "open", { gap = 0.6, dy = 0.3, size = 1.05, color = "ffffff", cheeks = false })
		local colors = { "ff8a1f", "ff3d9a", "a04bff" }
		for i, color in colors do
			o:ring(0, 2.5, 0, 1.75 + i * 0.5, 0.5 - i * 0.08, color, 20, 0, 16, "N", 20)
		end
		o:pair(function(s)
			o:ball(s * 0.65, 4.7, 0.2, 0.75, 2.2, 0.6, "1d1240", 0, 0, s * -14)
			o:ball(s * 0.67, 4.7, -0.05, 0.4, 1.6, 0.35, "ff6fd0", 0, 0, s * -14, "N")
			o:ball(s * 0.7, 0.7, -0.4, 0.9, 0.7, 1.3, "1d1240")
		end)
		o.minor = true
		for i = 1, 9 do
			local a = i / 9 * 2 * math.pi
			o:ball(math.sin(a) * 3.3, 2.5 + math.cos(a * 2) * 0.9, math.cos(a) * 3.1, 0.26, 0.26, 0.26, "ffffff", 0, 0, 0, "N")
		end
	end,
	function(o) -- Galaxy Emperor
		-- Manteau d'étoiles
		for i = 0, 5 do
			o:cyl(0, 0.35 + i * 0.5, 0, 0.52, 4.4 - i * 0.42, if i % 2 == 0 then "2a1a8f" else "3b27b8")
		end
		o:ring(0, 0.25, 0, 2.2, 0.5, "ffcf3d", 0, 0, 0, "F", 18)
		o:blob(3.3, 2.9, 3.0, "6b4bff", 2.8)
		o:ball(0, 4.25, 0.12, 3.5, 3.05, 3.1, "38f2ff", 0, 0, 0, "G")
		o:face("big", "smile", { gap = 0.75, dy = 0.15, size = 1.15, color = "ffcf3d", cheeks = "ff8fe0" })
		o:crown(5.55, 1.05, "ffcf3d", "38f2ff")
		o:cone(0, 5.6, 0, 0.8, 1.7, "ffcf3d", 0, 0, 0, "F", 5)
		o:star(0, 7.6, 0, 1.0, "ffffff", "N")
		o:pair(function(s)
			o:ball(s * 1.9, 2.9, 0, 1.6, 0.9, 1.7, "ffcf3d", 0, 0, s * 18, "F")
			o:ball(s * 2.15, 2.1, -0.4, 0.8, 1.6, 0.8, "3b27b8", 0, 0, s * 30)
			o:ball(s * 2.5, 1.45, -0.6, 0.7, 0.7, 0.7, "6b4bff")
			o:ball(s * 1.4, 1.6, 1.8, 1.5, 3.4, 0.4, "ff3d9a", 18, 0, s * 14)
		end)
		-- Sceptre planète
		o:cyl(2.75, 2.6, -0.7, 4.0, 0.24, "ffcf3d", 0, 0, 0, "F")
		o:ball(2.75, 5.0, -0.7, 1.1, 1.1, 1.1, "ff5fc4", 0, 0, 0, "N")
		o:ring(2.75, 5.0, -0.7, 0.85, 0.16, "38f2ff", 20, 0, 15, "N", 12)
		o.minor = true
		for i = 1, 12 do
			local a = i / 12 * 2 * math.pi
			local y = 0.7 + (i % 4) * 0.55
			local r = 2.18 - (y - 0.35) * 0.42
			o:ball(math.sin(a) * r, y, -math.cos(a) * r, 0.24, 0.24, 0.24, "ffffff", 0, 0, 0, "N")
		end
		o:ring(0, 4.0, 0, 3.1, 0.12, "ffffff", 12, 0, -8, "N", 24)
	end,
	function(o) -- Big Bang Bunny (secret)
		-- Un lapin fait de nuit étoilée, qui jaillit d'une explosion
		for i = 1, 10 do
			local a = i / 10 * 2 * math.pi
			local color = ({ "ff3d9a", "ff9a2b", "ffe45e", "38f2ff", "a04bff" })[i % 5 + 1]
			o:cone(math.sin(a) * 1.2, 0.55, math.cos(a) * 1.2, 0.9, 2.1, color, math.deg(math.cos(a)) * 1.25, 0, -math.deg(math.sin(a)) * 1.25, "N", 5)
		end
		o:cyl(0, 0.3, 0, 0.5, 3.4, "ffffff", 0, 0, 0, "N")
		o:ball(0, 1.75, 0.1, 2.9, 2.5, 2.7, "2a1a8f")
		o:ball(0, 1.65, -0.5, 1.9, 1.8, 1.7, "ff8fe0")
		o:blob(3.4, 2.9, 3.0, "3b27b8", 2.5)
		o:face("big", "cat", { gap = 0.78, dy = 0.15, size = 1.15, color = "ff3d9a", cheeks = "ff5fc4" })
		o:pair(function(s)
			-- Oreilles en comètes
			o:ball(s * 0.85, 6.0, 0.15, 1.05, 2.9, 0.75, "3b27b8", 0, 0, s * -13)
			o:ball(s * 0.87, 6.0, -0.15, 0.6, 2.2, 0.4, "ff5fc4", 0, 0, s * -13, "N")
			o:ball(s * 1.18, 7.4, 0.15, 0.7, 0.7, 0.7, "ffffff", 0, 0, 0, "N")
			-- Joues de fourrure, pattes
			o:ball(s * 1.45, 3.35, -0.25, 0.85, 0.7, 1.1, "4d38d6", 0, 0, s * 25)
			o:ball(s * 0.9, 0.95, -1.2, 1.05, 0.75, 1.5, "4d38d6")
			o:ball(s * 0.9, 0.98, -1.88, 0.55, 0.45, 0.25, "ff8fe0")
			o:ball(s * 1.7, 2.2, -0.75, 0.75, 1.35, 0.75, "3b27b8", 0, 0, s * 48)
			o:ball(s * 0.17, 3.05, -1.5, 0.27, 0.4, 0.14, "ffffff")
		end)
		-- Une étoile entre les pattes, deux anneaux qui se croisent
		o:star(0, 2.15, -1.75, 1.35, "ffe45e", "N")
		o:ring(0, 3.0, 0, 2.75, 0.2, "ffcf3d", -14, 0, 20, "F", 24)
		o:ring(0, 3.2, 0, 3.05, 0.14, "38f2ff", -20, 0, -18, "N", 24)
		-- Planètes sur les anneaux
		o:ball(2.6, 4.0, -0.7, 0.75, 0.75, 0.75, "ff9a2b")
		o:ring(2.6, 4.0, -0.7, 0.55, 0.12, "ffe9a8", 20, 0, 20, "N", 10)
		o:ball(-2.8, 2.35, -0.8, 0.6, 0.6, 0.6, "38f2ff")
		o:ball(-2.2, 4.7, 0.9, 0.45, 0.45, 0.45, "ff5fc4")
		o:ball(0, 1.7, 1.65, 1.2, 1.2, 1.2, "ffffff", 0, 0, 0, "N")
		o:crown(5.15, 0.55, "ffcf3d", "ffffff")
		o.minor = true
		for i = 1, 16 do
			local a = i * 2.4
			local y = 2.9 + (i % 6) * 0.38
			local r = math.sqrt(math.max(0.05, 1 - ((y - 3.95) / 1.45) ^ 2))
			o:ball(math.sin(a) * 1.7 * r, y, math.abs(math.cos(a)) * 1.5 * r, 0.17, 0.17, 0.17, "ffffff", 0, 0, 0, "N")
		end
	end,
}
