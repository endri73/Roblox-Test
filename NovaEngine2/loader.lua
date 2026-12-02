--============================================================
--  nova · loader
--
--  Downloads src/main.lua and lets it pull every other module.
--  Nothing is cached: each run gets the current GitHub files.
--
--  usage:
--      loadstring(game:HttpGet("<raw url of this file>"))()
--============================================================

local BASE  = "https://raw.githubusercontent.com/endri73/Roblox-Test/refs/heads/main/NovaEngine2/"
local ENTRY = "src/main.lua"

--==============================================================
--  helpers
--==============================================================
local function notify(title, text, duration)
	pcall(function()
		game:GetService("StarterGui"):SetCore("SendNotification", {
			Title = title,
			Text = text,
			Duration = duration or 6,
		})
	end)
end

local function fail(message)
	warn("[nova loader] " .. message)
	notify("Nova · Loader", message, 10)
	error("[nova loader] " .. message, 0)
end

local function fetch(path)
	local url = BASE .. path .. "?t=" .. tostring(os.time())
	local ok, body = pcall(function()
		return game:HttpGet(url)
	end)

	if not ok then
		return nil, tostring(body)
	end

	if type(body) ~= "string" or #body < 40 then
		return nil, "empty response"
	end

	if body:find("<!DOCTYPE", 1, true) or body:find("<html", 1, true) then
		return nil, "404 (received html)"
	end

	return body
end

--==============================================================
--  run
--==============================================================
if not game:IsLoaded() then
	game.Loaded:Wait()
end

local source, err = fetch(ENTRY)
if not source then
	fail("Could not download " .. ENTRY .. ": " .. tostring(err))
end

local chunk, compileErr = loadstring(source, "@" .. ENTRY)
if not chunk then
	fail("Syntax error in " .. ENTRY .. ": " .. tostring(compileErr))
end

if setfenv and getgenv then
	pcall(setfenv, chunk, getgenv())
end

local ok, runErr = pcall(chunk, fetch)
if not ok then
	fail("Runtime error: " .. tostring(runErr))
end

notify("Nova", "Loaded · press INSERT", 4)
