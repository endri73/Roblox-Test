--============================================================
--  nova · players tab
--============================================================

local page, ctx = ...

local movement = page:section("Movement")

local InfiniteJump = ctx.load("src/tabs/players/infinite_jump.lua", ctx)
InfiniteJump.attach(movement)

-- two independent speeds: each one has its own toggle
local Speed = ctx.load("src/tabs/players/speed.lua", ctx)
Speed.attach(movement)

local SpeedV2 = ctx.load("src/tabs/players/speed_v2.lua", ctx)
SpeedV2.attach(movement)
