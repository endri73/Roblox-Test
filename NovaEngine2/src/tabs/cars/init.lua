--============================================================
--  nova · cars tab
--============================================================

local page, ctx = ...

local vehicle = page:section("Vehicle")

local Fly = ctx.load("src/tabs/cars/fly.lua", ctx)
Fly.attach(vehicle)
