-- Ce que propose un bloc au joueur : l'acheter (argent du jeu ou Robux), faire un rebirth d'abord, ou l'allumer et le
-- couper s'il est à lui. Sert à la fenêtre des blocs et au comptoir de la boutique sur la carte.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Blocs = require(ReplicatedStorage.Shared.Blocs)
local Config = require(ReplicatedStorage.Shared.Config)

local AchatBloc = {}

export type Offer = {
	kind: string, -- "mine", "pass", "money" ou "rebirth"
	text: string,
	tone: string,
	act: () -> (),
}

-- Passes qui agissent : aucun pour un joueur que Roblox restreint
function AchatBloc.passes(state: any): { [string]: boolean }
	return if state.restricted then {} else state.passes
end

-- nil pour un bloc surprise : il ne s'achète pas
function AchatBloc.offer(ctx: any, kind: string): Offer?
	local state, info = ctx.state, Config.Blocks[kind]
	local passes = AchatBloc.passes(state)
	if info.special then
		return nil
	end
	if Blocs.owns(Config, state, kind, passes) then
		local on = Blocs.isOn(Config, state, kind, passes)
		return {
			kind = "mine",
			text = ctx.tr(if on then "ui_on" else "ui_off"),
			tone = if on then "go" else "off",
			act = function()
				if on and #Blocs.pool(Config, ctx.state, AchatBloc.passes(ctx.state)) <= Config.BlockMin then
					ctx.message(ctx.tr("blocks_min", { Config.BlockMin }), "bad")
					ctx.sound("bad")
					return
				end
				ctx.send("blockToggle", kind)
			end,
		}
	end
	if info.pass then
		return {
			kind = "pass",
			text = ctx.price(info.pass),
			tone = "sel",
			act = function()
				ctx.buy(info.pass)
			end,
		}
	end
	local price = Blocs.price(Config, state, kind)
	if not price then
		return {
			kind = "rebirth",
			text = ctx.tr("lock_rebirth", { info.unlock.rebirths }),
			tone = "off",
			act = function()
				ctx.openRebirth()
			end,
		}
	end
	local rich = state.money >= price
	return {
		kind = "money",
		text = ctx.money(price),
		tone = if rich then "go" else "off",
		act = function()
			if rich then
				ctx.send("blockUnlock", kind)
			else
				ctx.sound("bad")
			end
		end,
	}
end

return AchatBloc
