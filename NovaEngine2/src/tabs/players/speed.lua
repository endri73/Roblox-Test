--============================================================
--  nova · players / speed
--
--  Method: the horizontal velocity is written straight to the
--  character every frame, so the speed is the same number the
--  whole time you hold a key - no boost, no slow-down, no
--  stepping between two values.
--
--  Vertical velocity is never touched, so jumps, falls and
--  gravity behave normally, and nothing is parented to the
--  character.
--============================================================

local ctx = ...
local Config = ctx.config

local Players    = game:GetService("Players")
local RunService = game:GetService("RunService")
local LP = Players.LocalPlayer

local Speed = {}

-- how quickly the horizontal velocity reaches the target speed
local RESPONSE = 18

local connection = nil

--==============================================================
--  loop
--==============================================================
local function step(dt)
	if not Config.speed.enabled then
		return
	end

	local char = LP.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local root = char and char:FindFirstChild("HumanoidRootPart")

	if not (hum and root) or hum.Health <= 0 or hum.Sit then
		return
	end

	local move = hum.MoveDirection
	local dir = Vector3.new(move.X, 0, move.Z)
	if dir.Magnitude <= 0.05 then
		return
	end
	dir = dir.Unit

	local target = dir * Config.speed.value
	local current = root.AssemblyLinearVelocity

	-- one steady value: eased in, then kept exactly on the target
	local alpha = math.clamp(1 - math.exp(-RESPONSE * dt), 0, 1)
	local flat = Vector3.new(current.X, 0, current.Z):Lerp(target, alpha)

	root.AssemblyLinearVelocity = Vector3.new(flat.X, current.Y, flat.Z)
end

local function start()
	if connection then
		return
	end
	connection = RunService.RenderStepped:Connect(step)
end

local function stop()
	if connection then
		connection:Disconnect()
		connection = nil
	end
end

--==============================================================
--  public api
--==============================================================
function Speed.setEnabled(value)
	Config.speed.enabled = value and true or false
	if Config.speed.enabled then
		start()
	else
		stop()
	end
end

function Speed.attach(section)
	section:toggle({
		text = "Speed",
		sub = "Constant walk speed - no character edits",
		default = Config.speed.enabled,
		callback = function(value)
			Speed.setEnabled(value)
		end,
	})

	section:slider({
		text = "Speed",
		sub = "Speed in studs per second",
		min = 1,
		max = 20,
		default = Config.speed.value,
		format = function(value)
			return tostring(math.floor(value + 0.5))
		end,
		callback = function(value)
			Config.speed.value = value
		end,
	})
end

function Speed.destroy()
	stop()
end

ctx.onCleanup(Speed.destroy)

return Speed
