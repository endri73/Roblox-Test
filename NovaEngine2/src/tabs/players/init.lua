--============================================================
--  nova · players tab
--============================================================

local page, ctx = ...

local movement = page:section("Movement")

local InfiniteJump = ctx.load("src/tabs/players/infinite_jump.lua", ctx)
InfiniteJump.attach(movement)

local Speed = ctx.load("src/tabs/players/speed.lua", ctx)
Speed.attach(movement)
