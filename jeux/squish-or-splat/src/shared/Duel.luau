-- Les règles du duel de presses. Module pur.
local Duel = {}

-- Valeur d'un jouet gardé pendant un duel : sa rareté d'abord, sa version rare pour départager
function Duel.score(config: any, toy: any): number
	if toy.flat then
		return toy.r * config.Duel.flat
	end
	local rank = if toy.r == config.Weekly.rarity then config.Weekly.like else toy.r
	return rank + (if toy.s then config.Duel.special else 0)
end

-- Le côté gagnant, "a" ou "b". nil : égalité. a, b : meilleurs scores, 0 si rien n'a été gardé
function Duel.winner(a: number, b: number): string?
	if a == b then
		return nil
	end
	return if a > b then "a" else "b"
end

-- Prime d'un joueur, en argent du jeu
function Duel.prize(config: any, won: boolean, income: number): number
	return math.max(config.Duel.floor, math.floor(income * (if won then config.Duel.win else config.Duel.lose)))
end

return Duel
