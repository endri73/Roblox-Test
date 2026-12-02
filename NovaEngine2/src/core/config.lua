--============================================================
--  nova · config
--  single source of truth: features read and write here
--============================================================

return {
	esp = {
		enabled  = false,
		box      = true,
		name     = true,
		health   = true,
		distance = true,
		tracer   = false,
		tracerOrigin = 1,   -- 0 = top of the screen, 1 = bottom
		maxDist  = 900,
	},

	players = {
		infiniteJump = false,
	},

	speed = {
		enabled = false,
		value   = 45,
	},

	speedV2 = {
		enabled = false,
		value   = 30,   -- pushSpeed from Speed V2.txt
	},

	cars = {
		fly      = false,
		flySpeed = 140,
		flyLift  = 90,
	},
}
