-- Les 45 jouets : cinq familles, un jouet par rareté ; le neuvième est le jouet secret. Et les jouets de la semaine. Module pur.
-- Ce sont des noms propres inventés : ils ne passent pas par Lang et ne se traduisent pas.
-- Les dessins sont dans client/Dessins/<famille>.
local Jouets = {}

Jouets.Families = {
	{ key = "snack", icon = "family1", color = { 255, 120, 170 }, second = { 255, 214, 90 }, names = { "Toasty", "Picklo", "Dozy Donut", "Boba Bop", "Sir Sundae", "Burger Boss", "Pizza Wizard", "King Cakeling", "Sushi Samurai" } },
	{ key = "wild", icon = "family2", color = { 110, 220, 90 }, second = { 255, 170, 60 }, names = { "Puddle Quack", "Froggle", "Mop Mutt", "Jelly Kitty", "Disco Bamboo", "Turbo Slowpoke", "Foxplosion", "Unicorn Jumbo", "Captain Kraken" } },
	{ key = "gadget", icon = "family3", color = { 60, 190, 255 }, second = { 255, 230, 70 }, names = { "Beep Cube", "Grumpy Toaster", "Snoozer", "Bulbert", "DJ Boombox", "Roomba Rocket", "Arcade Andy", "Mega Bolt", "Tickety Rex" } },
	{ key = "spooky", icon = "family4", color = { 160, 90, 240 }, second = { 140, 240, 90 }, names = { "Boo Bean", "Mummy Muffin", "Bat Nugget", "Cauldron Kid", "Pumpkin Punk", "Skelly Jelly", "Count Pudding", "Reaper Mallow", "Dracula Duck" } },
	{ key = "cosmic", icon = "family5", color = { 60, 70, 200 }, second = { 60, 240, 230 }, names = { "Moon Crumb", "Martian Mallow", "Comet Kitty", "Saturn Donut", "Astro Axo", "Alien Disco", "Black Hole Bun", "Galaxy Emperor", "Big Bang Bunny" } },
}

-- Les jouets de la semaine, dans leur ordre de passage (dessins : client/Dessins/Semaine). Leur « famille » est leur numéro.
Jouets.Weekly = { "Brr Bert", "Confetti Clucker", "Sir Waddle", "Taco Twister", "Cactus Cuddles", "Ramen Ronin", "Lava Larry", "Cupid Croissant" }

-- family : numéro du jouet pour un jouet de la semaine
function Jouets.name(family: number, rarity: number): string
	return if rarity > #Jouets.Families[1].names then Jouets.Weekly[family] else Jouets.Families[family].names[rarity]
end

return Jouets
