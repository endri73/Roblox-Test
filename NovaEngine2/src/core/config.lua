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
		maxDist  = 900,
	},

	players = {
		infiniteJump = false,
	},

	speed = {
		enabled = false,
		value   = 45,
	},

	cars = {
		fly      = false,
		flySpeed = 140,
		flyLift  = 90,
	},
}
