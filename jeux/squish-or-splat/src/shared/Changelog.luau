-- Historique des versions mises en ligne, de la plus récente à la plus ancienne. Une mise en ligne = une version.
-- Entre deux mises en ligne, les notes s'accumulent dans `upcoming`, que le joueur ne voit pas
-- (règle dans le CLAUDE.md racine). Notes en anglais seulement, affichées telles quelles dans les Réglages.
local Changelog = {}

Changelog.sections = {
	{ key = "features", title = "New" },
	{ key = "visuals", title = "Visuals" },
	{ key = "balance", title = "Balance" },
	{ key = "fixes", title = "Fixes" },
	{ key = "other", title = "Other" },
}

-- Pas encore en ligne
Changelog.upcoming = {}

Changelog.entries = {
	{
		version = "1.1.3",
		date = "2026-12-31",
		features = {
			"Safe press is now yours to switch on: fill the gauge, then choose which press can't fail.",
			"Toy collection: a red dot marks each toy you haven't seen yet, and the tab to find it.",
		},
		visuals = {
			"The rebirth window shows your cash multiplier now and after the rebirth.",
		},
	},
	{
		version = "1.1.2",
		date = "2026-12-30",
		features = {
			"Buy a block right where you see it: walk up to it in the block shop, or tap it, and a bar shows what it does, its odds and its price.",
		},
		visuals = {
			"A button now opens the full block list as soon as you reach the block shop.",
			"New phone layout: big Menu, Quests and Upgrade buttons, and nothing in the middle of the screen anymore.",
		},
	},
	{
		version = "1.1.1",
		date = "2026-12-29",
		visuals = {
			"Your first press upgrade now has one big button, right in the middle of the screen.",
		},
		fixes = {
			"The beginner guide no longer gets stuck if you skip your first upgrade.",
		},
		balance = {
			"New players risk their very first toy right away: the first extra press always works, then it's up to you.",
		},
	},
	{
		version = "1.1.0",
		date = "2026-12-28",
		features = {
			"Block shop: see what every block does and its exact odds, and turn on the ones you want to play with.",
			"Visit the block shop on the map: every block is on display with its price.",
			"New blocks to unlock with rebirths and cash: Twin gives you 2 toys, Prism finds more special toys, Iron makes your second press safe, and Meteor starts 2 rarities higher.",
			"Royal and Galaxy blocks are in the block shop too, for Robux.",
			"Shelf missions: 10 goals, each one adds a shelf spot you keep forever. Shelves now hold up to 50 toys.",
			"Slime fights: throw slime at other players in the plaza. They go flat for 2 seconds, then bounce back up! You are safe at your own stand, and you can turn it off in Settings.",
			"Love a stand? Give it a heart! The most loved stand on the server wears a crown, and so does its owner.",
		},
		balance = {
			"Jumbo blocks now always give a Huge toy, and Golden blocks a Gold toy, both 1 rarity higher.",
			"Daily rewards give 3 or 5 Jumbo blocks instead of 1, and 5 Golden blocks on day 7. Playtime gifts give 2 blocks at a time.",
			"Rebirths from the 4th one cost a little more.",
		},
		visuals = {
			"The What's new list now shows a title for each category.",
		},
	},
	{
		version = "1.0.3",
		date = "2026-12-28",
		balance = {
			"Pets and auras are harder to get: missions ask for more, and pressing gives tickets half as often.",
		},
		fixes = {
			"You can now see the blocks and toys of players who joined before you.",
		},
		features = {
			"A new button at the top right hides the screen buttons.",
			"On phones, a player list shows everyone's rebirths and toys.",
		},
		visuals = {
			"Advice from other players now pops up big, with their picture, and lights up the button they suggest.",
		},
	},
	{
		version = "1.0.2",
		date = "2026-12-27",
		balance = {
			"Rebirths cost more, so each new press and toy family feels earned.",
			"More Power and Shelf levels to buy before your first rebirth.",
			"Cash earned while you are away now stops at a quarter of your next rebirth.",
		},
	},
	{
		version = "1.0.1",
		date = "2026-12-27",
		features = {
			"Send us your feedback from Settings.",
		},
	},
	{
		version = "1.0.0",
		date = "2026-12-27",
		features = {
			"Squish surprise blocks under your giant press and see which toy pops out.",
			"Keep your toy, or press again for a rarer one. Miss, and it goes SPLAT!",
			"Collect 40 toys, each in a normal and a pancake version. Complete a family to claim a reward.",
			"Each family hides a secret toy. Super rare: the whole server hears about it when you find one!",
			"Toy of the week: a new toy takes the stage every Friday. Find it before it leaves!",
			"Fusion: three identical toys on your shelf merge into a Huge, then Gold, then Rainbow one.",
			"Press duels: challenge a player, press at the same time, and the best toy wins a bonus. Nobody loses anything.",
			"Grow your shelf up to 40 toys: stand on the green button and watch a little door pop open for each new spot. Rebirths open new upgrade levels.",
			"Huge, Gold and Rainbow toys: any winning press can turn your toy special and multiply its cash.",
			"Rebirth to unlock new toy families and new presses.",
			"Trade your spare pancakes with players nearby.",
			"Vote KEEP or PRESS when another player hesitates.",
			"Step under the big press in the middle and get flattened for 10 seconds.",
			"Smash the giant block with the whole server: everyone gets a toy.",
			"Lucky Capsules: roll for 11 pets and 8 auras that boost your cash. Land on Luck and it rolls again with better odds. Open 3 at once!",
			"Three big leaderboards in the plaza: top rebirths, collectors and splats.",
			"Every toy on your shelf shows how much cash it earns.",
			"Streaks: win several risky presses in a row for bigger and bigger cash bonuses.",
			"Safe press: every splat fills a gauge. Once it is full, your next press again can't fail.",
			"Three quick missions always on screen, paid in free capsule rolls.",
			"Playtime gifts and a daily toy hunt.",
			"A button takes you straight to the giant block when it lands.",
			"Glowing pads around the map: stand on one to see what it offers.",
			"Auto Press tells you the odds before you choose how many times to press each toy.",
			"Settings: a volume slider for the music, the press, rewards and buttons, and a full progress reset.",
			"Turn the passes you own on and off in the shop.",
		},
		visuals = {
			"A much livelier map: slime fountain, claw machine, donut stand, gumball machine and six themed areas.",
			"Brand new icons with a soft, squishy look.",
		},
	},
} :: { { version: string, date: string, [string]: any } }

Changelog.version = if Changelog.entries[1] then Changelog.entries[1].version else nil

return Changelog
