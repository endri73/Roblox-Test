--============================================================
--  nova · main
--  entry point: builds the window, loads every tab folder
--
--  called by loader.lua with the fetch function:
--      chunk(fetch)
--============================================================

local fetch = ...

if type(fetch) ~= "function" then
	error("[nova] main.lua must be called with a fetch function", 0)
end

--==============================================================
--  cleanup registry
--==============================================================
local cleanups = {}

local function onCleanup(fn)
	table.insert(cleanups, fn)
end

local function runCleanup()
	for i = #cleanups, 1, -1 do
		pcall(cleanups[i])
	end
	cleanups = {}
end

if type(getgenv().NovaCleanup) == "function" then
	pcall(getgenv().NovaCleanup)
end
getgenv().NovaCleanup = runCleanup

--==============================================================
--  module loader
--==============================================================
local function load(path, ...)
	local source, err = fetch(path)
	if not source then
		error("[nova] could not fetch " .. path .. ": " .. tostring(err), 0)
	end

	local chunk, compileErr = loadstring(source, "@" .. path)
	if not chunk then
		error("[nova] " .. path .. ": " .. tostring(compileErr), 0)
	end

	if setfenv then
		pcall(setfenv, chunk, getgenv())
	end

	return chunk(...)
end

--==============================================================
--  core
--==============================================================
local Theme  = load("src/core/theme.lua")
local Util   = load("src/core/util.lua", Theme)
local UI     = load("src/core/ui.lua", Theme, Util)
local Config = load("src/core/config.lua")

local Window = UI.newWindow({
	title = "Nova",
	subtitle = "v2.0",
	keybind = Enum.KeyCode.Insert,
})

-- loading screen: nothing of the menu is visible until this is done
local function progress(fraction, text)
	Window:setProgress(fraction, text)
	task.wait(0.05)
end

progress(0.15, "core ready")

local function notify(title, text, duration)
	pcall(function()
		game:GetService("StarterGui"):SetCore("SendNotification", {
			Title = title,
			Text = text,
			Duration = duration or 5,
		})
	end)
end

local ctx = {
	theme = Theme,
	util = Util,
	ui = UI,
	config = Config,
	window = Window,
	load = load,
	notify = notify,
	onCleanup = onCleanup,
}

onCleanup(function()
	UI.cleanup()
end)

--==============================================================
--  tabs  (one folder each)
--==============================================================
progress(0.25, "loading esp tab")
local espPage = Window:addTab({
	id = "esp",
	label = "ESP",
	icon = "◆",
	subtitle = "Visuals",
})
load("src/tabs/esp/init.lua", espPage, ctx)
progress(0.45, "esp ready")

progress(0.55, "loading players tab")
local playersPage = Window:addTab({
	id = "players",
	label = "Players",
	icon = "●",
	subtitle = "Movement",
})
load("src/tabs/players/init.lua", playersPage, ctx)
progress(0.75, "players ready")

progress(0.82, "loading cars tab")
local carsPage = Window:addTab({
	id = "cars",
	label = "Cars",
	icon = "▲",
	subtitle = "Vehicles",
})
load("src/tabs/cars/init.lua", carsPage, ctx)
progress(0.94, "cars ready")

--==============================================================
--  teardown
--==============================================================
onCleanup(function()
	Window:destroy()
end)

getgenv().NovaCfg = Config
onCleanup(function()
	getgenv().NovaCfg = nil
end)

-- everything is built: fade the loading screen and show the menu
progress(1, "ready")
Window:finishLoading()

print("[nova] loaded - press INSERT")
