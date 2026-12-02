--============================================================
--  nova · tab: esp
--============================================================

local page, ctx = ...
local Config = ctx.config

local Esp = ctx.load("src/core/esp.lua", ctx)

--==============================================================
--  jobs  (top of the tab)
--==============================================================
local jobs = page:section("Jobs")
jobs:text("Role esp - reads teams, attributes and leaderstats and colours the player by their job.", 32)

local JOB_ROWS = {
	{ key = "police",   text = "Police ESP",      sub = "Blue - police, officers, sheriffs, swat" },
	{ key = "fire",     text = "Firefighter ESP", sub = "Red - firefighters, fire, rescue" },
	{ key = "medic",    text = "Medic ESP",       sub = "Green - ems, doctors, paramedics" },
	{ key = "criminal", text = "Criminal ESP",    sub = "Orange - criminals, robbers, inmates" },
	{ key = "military", text = "Military ESP",    sub = "Olive - army, soldiers, guards" },
	{ key = "mechanic", text = "Mechanic ESP",    sub = "Yellow - mechanics, tow, repair" },
}

for _, entry in ipairs(JOB_ROWS) do
	jobs:toggle({
		text = entry.text,
		sub = entry.sub,
		default = Config.esp.jobs[entry.key] == true,
		callback = function(value)
			Config.esp.jobs[entry.key] = value
		end,
	})
end

--==============================================================
--  visuals
--==============================================================
local visuals = page:section("Visuals")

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
	text = "Skeleton",
	sub = "Bones of each player - R6 and R15 detected automatically",
	default = Config.esp.skeleton,
	callback = function(value)
		Config.esp.skeleton = value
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

local tracerButtons = nil

local function refreshTracer()
	if tracerButtons then
		tracerButtons.row.Visible = Config.esp.tracer and true or false
	end
end

visuals:toggle({
	text = "Tracer",
	sub = "Line from the screen edge to each player",
	default = Config.esp.tracer,
	callback = function(value)
		Config.esp.tracer = value
		refreshTracer()
	end,
})

tracerButtons = visuals:buttons({
	text = "Tracer Start",
	sub = "Where the tracer lines begin",
	options = { "Top", "Bottom" },
	default = (Config.esp.tracerFrom == "top") and "Top" or "Bottom",
	callback = function(choice)
		Config.esp.tracerFrom = (choice == "Top") and "top" or "bottom"
	end,
})

refreshTracer()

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
