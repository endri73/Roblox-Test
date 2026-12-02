--============================================================
--  nova · tab: esp
--============================================================

local page, ctx = ...
local Config = ctx.config

local Esp = ctx.load("src/core/esp.lua", ctx)

--==============================================================
--  visuals
--==============================================================
local visuals = page:section("Visuals")

visuals:toggle({
	text = "ESP",
	sub = "Master switch for every element below",
	default = Config.esp.enabled,
	callback = function(value)
		Esp.setEnabled(value)
	end,
})

visuals:toggle({
	text = "Box",
	sub = "Outline around each player",
	default = Config.esp.box,
	callback = function(value)
		Config.esp.box = value
	end,
})

visuals:toggle({
	text = "Name",
	sub = "Username above the box",
	default = Config.esp.name,
	callback = function(value)
		Config.esp.name = value
	end,
})

visuals:toggle({
	text = "Health",
	sub = "Vertical health bar beside the box",
	default = Config.esp.health,
	callback = function(value)
		Config.esp.health = value
	end,
})

visuals:toggle({
	text = "Distance",
	sub = "Distance in metres under the box",
	default = Config.esp.distance,
	callback = function(value)
		Config.esp.distance = value
	end,
})

visuals:toggle({
	text = "Tracer",
	sub = "Line from the bottom of the screen",
	default = Config.esp.tracer,
	callback = function(value)
		Config.esp.tracer = value
	end,
})

visuals:slider({
	text = "Tracer Height",
	sub = "Where the tracer starts: 0% top, 100% bottom",
	min = 0,
	max = 100,
	default = (Config.esp.tracerOrigin or 1) * 100,
	format = function(value)
		return tostring(math.floor(value + 0.5)) .. "%"
	end,
	callback = function(value)
		Config.esp.tracerOrigin = value / 100
	end,
})

--==============================================================
--  range
--==============================================================
local range = page:section("Range")

range:slider({
	text = "Max Distance",
	sub = "How far players are drawn",
	min = 100,
	max = 2500,
	default = Config.esp.maxDist,
	format = function(value)
		return tostring(math.floor(value)) .. "m"
	end,
	callback = function(value)
		Config.esp.maxDist = value
	end,
})
