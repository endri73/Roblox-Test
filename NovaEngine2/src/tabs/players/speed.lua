--============================================================
--  nova · players / speed
--
--  Two layers, both evaluated every frame:
--
--    1. conveyor pad - an invisible kinematic platform follows
--       your feet and its surface velocity drags you forward.
--       Nothing is parented to the character and no character
--       property is written.
--
--    2. velocity servo - reads the real horizontal speed and,
--       only when the pad is not carrying you (stairs, slopes,
--       custom controllers), pushes the root directly.
--
--  There is no calibration window and no permanent mode switch,
--  so the speed can never "expire" after a few seconds: if the
--  pad loses grip the servo takes over on the very next frame.
--
--  The slider is EXTRA speed: total = Humanoid.WalkSpeed + value.
--============================================================

local ctx = ...
local Config = ctx.config

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local LP = Players.LocalPlayer

local Speed = {}

local PAD_SIZE = Vector3.new(7, 0.5, 7)
local SERVO_RATIO = 0.85

local pad = nil
local connection = nil

local rayParams = RaycastParams.new()
rayParams.FilterType = Enum.RaycastFilterType.Exclude
rayParams.IgnoreWater = true

--==============================================================
--  helpers
--==============================================================
local function setSurfaceVelocity(part, velocity)
	local ok = pcall(function()
		part.Velocity = velocity
	end)
	if not ok then
		pcall(function()
			part.AssemblyLinearVelocity = velocity
		end)
	end
end

local function createPad()
	if pad and pad.Parent then
		return pad
	end

	local part = Instance.new("Part")
	part.Name = "NovaSpeedPad"
	part.Size = PAD_SIZE
	part.Anchored = true
	part.CanCollide = true
	part.CanTouch = false
	part.CanQuery = false
	part.CastShadow = false
	part.Transparency = 1
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	pcall(function()
		part.CustomPhysicalProperties = PhysicalProperties.new(0.7, 2, 0, 1, 1)
	end)
	part.Parent = workspace

	pad = part
	return part
end

local function destroyPad()
	if pad then
		pcall(function()
			pad:Destroy()
		end)
		pad = nil
	end
end

local function groundY(char, root)
	rayParams.FilterDescendantsInstances = { char, pad }
	local result = workspace:Raycast(root.Position, Vector3.new(0, -12, 0), rayParams)
	if result then
		return result.Position.Y
	end
	return root.Position.Y - 3
end

local function horizontalSpeed(root)
	local v = root.AssemblyLinearVelocity
	return Vector3.new(v.X, 0, v.Z).Magnitude
end

--==============================================================
--  loop
--==============================================================
local function step()
	if not Config.speed.enabled then
		if pad then
			setSurfaceVelocity(pad, Vector3.zero)
		end
		return
	end

	local char = LP.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local root = char and char:FindFirstChild("HumanoidRootPart")

	if not (hum and root) or hum.Health <= 0 or hum.Sit then
		destroyPad()
		return
	end

	local move = hum.MoveDirection
	local dir = Vector3.new(move.X, 0, move.Z)
	local moving = dir.Magnitude > 0.05
	if moving then
		dir = dir.Unit
	end

	local extra = Config.speed.value
	local target = hum.WalkSpeed + extra

	local part = createPad()
	local y = groundY(char, root)
	part.CFrame = CFrame.new(
		root.Position.X,
		y + 0.05 - PAD_SIZE.Y * 0.5,
		root.Position.Z
	)
	setSurfaceVelocity(part, moving and dir * extra or Vector3.zero)

	-- per-frame assist: only when the pad is not already carrying us
	if moving and horizontalSpeed(root) < target * SERVO_RATIO then
		local current = root.AssemblyLinearVelocity
		root.AssemblyLinearVelocity = Vector3.new(dir.X * target, current.Y, dir.Z * target)
	end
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
	destroyPad()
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
		sub = "Conveyor + velocity assist - no character edits",
		default = Config.speed.enabled,
		callback = function(value)
			Speed.setEnabled(value)
		end,
	})

	section:slider({
		text = "Speed",
		sub = "Extra speed on top of WalkSpeed",
		min = 1,
		max = 20,
		default = Config.speed.value,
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
