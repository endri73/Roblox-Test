--============================================================
--  nova · config
--  single source of truth: features read and write here
--============================================================

return {
	esp = {
		box      = true,
		name     = true,
		health   = true,
		distance = true,
		skeleton = false,
		tracer   = false,
		tracerFrom = "bottom",   -- "top" or "bottom"
		maxDist  = 900,
		jobs     = {
			police   = false,
			fire     = false,
			medic    = false,
			criminal = false,
			military = false,
			mechanic = false,
		},
	},

	players = {
		infiniteJump = false,
	},

	speed = {
		enabled = false,
		value   = 14,
	},

	speedV2 = {
		enabled = false,
		value   = 14,   -- pushSpeed from Speed V2.txt
	},

	cars = {
		fly      = false,
		flySpeed = 100,
	},
}
