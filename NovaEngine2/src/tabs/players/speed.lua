--============================================================
--  nova · players / speed
--
--  Method: a kinematic "conveyor" platform that follows you.
--  Nothing is parented to the character and no character
--  property is written - the pad lives in workspace and its
--  surface velocity drags your feet forward, exactly like a
--  moving floor pushing you.
--
--  Differences from the old backup version:
--
--    * no calibration window - the pad is placed and driven on
--      the very first frame, so the speed starts immediately.
--
--    * the pad only exists while you are standing on real ground
--      (short downward ray + Humanoid.FloorMaterial). The old
--      fallback "place it 3 studs below the root" kept rebuilding
--      the pad under you in mid-air, so you hovered instead of
--      falling. Now, once the ground is gone, the pad is parked
--      away and gravity works again.
--
--    * the pad is aligned to the ground normal, so slopes no
--      longer lift the character or clip the platform.
--
--    * releasing the keys clears the horizontal velocity once, so
--      you stop where you are instead of gliding on for a bit.
--
--    * if a game's controller refuses to grip the platform, a
--      self-tuning push takes over after half a second and keeps
--      raising its command until the measured speed matches the
--      target - it never settles below WalkSpeed like the old
--      impulse fallback did.
--
--  The slider is EXTRA speed: total = Humanoid.WalkSpeed + value.
--============================================================

local ctx = ...;
local Config = ctx.config

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local LP = Players.LocalPlayer

local Speed = {}

local PAD_SIZE = Vector3.new(6, 0.4, 6)
local GROUND_REACH = 6
local PARK_POSITION = Vector3.new(0, -500, 0)

-- fallback servo (only used when the pad is not carrying us)
local NO_GRIP = 0.5      -- seconds without grip before we assist
local GAIN = 0.3
local DEADBAND = 0.02
local MAX_WRITE = 2.5
local BLOCKED = 0.15
local TURN = 0.7

local pad = nil
local connection = nil
local wasMoving = false
local servoTime = 0
local command = 0
local lastDir = Vector3.zero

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

local function parkPad()
	if pad then
		setSurfaceVelocity(pad, Vector3.zero)
		pad.CFrame = CFrame.new(PARK_POSITION)
	end
end

-- ground under the character, or nil when there is none in reach
local function groundHit(char, root)
	rayParams.FilterDescendantsInstances = { char, pad }
	local result = workspace:Raycast(root.Position, Vector3.new(0, -GROUND_REACH, 0), rayParams)
	if result and result.Normal.Y > 0.5 then
		return result
	end
	return nil
end

-- a flat pad sitting on the ground, tilted with the slope
local function padCFrame(hit, dir)
	local up = hit.Normal
	local forward = dir - up * dir:Dot(up)
	if forward.Magnitude < 0.01 then
		forward = Vector3.new(0, 0, 1)
	end
	forward = forward.Unit

	-- sink the slab so its top face sits flush with the ground:
	-- standing on the pad must not lift the character off the floor
	local center = hit.Position - up * (PAD_SIZE.Y * 0.5 - 0.02)
	return CFrame.lookAt(center, center + forward, up)
end

local function horizontalSpeed(root)
	local v = root.AssemblyLinearVelocity
	return Vector3.new(v.X, 0, v.Z).Magnitude
end

local function resetServo()
	servoTime = 0
	command = 0
	lastDir = Vector3.zero
end

--==============================================================
--  loop
--==============================================================
local function step(dt)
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
		resetServo()
		wasMoving = false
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

	if not moving then
		if pad then
			setSurfaceVelocity(pad, Vector3.zero)
		end

		-- released: stop the glide right away instead of coasting
		if wasMoving and hum.FloorMaterial ~= Enum.Material.Air then
			local current = root.AssemblyLinearVelocity
			root.AssemblyLinearVelocity = Vector3.new(0, current.Y, 0)
		end

		wasMoving = false
		resetServo()
		return
	end

	wasMoving = true

	-- in the air: park the pad and let gravity do its job
	local hit = groundHit(char, root)
	if not hit or hum.FloorMaterial == Enum.Material.Air then
		parkPad()
		resetServo()
		return
	end

	local part = createPad()
	part.CFrame = padCFrame(hit, dir)
	setSurfaceVelocity(part, dir * extra)

	-- is the pad actually carrying us?
	local actual = horizontalSpeed(root)
	if actual < target * 0.85 then
		servoTime += dt
	else
		servoTime = 0
		command = 0
	end

	if servoTime < NO_GRIP then
		return
	end

	-- fallback: push the root, self-tuning like Speed V2
	if lastDir.Magnitude > 0 and dir:Dot(lastDir) < TURN then
		command = target
	end
	lastDir = dir

	if command <= 0 then
		command = target
	end

	if actual > target * BLOCKED then
		if actual < target * (1 - DEADBAND) then
			command += (target - actual) * GAIN
		elseif actual > target * (1 + DEADBAND) then
			command -= (actual - target) * GAIN
		end
		command = math.clamp(command, target, target * MAX_WRITE)
	end

	local current = root.AssemblyLinearVelocity
	root.AssemblyLinearVelocity = Vector3.new(dir.X * command, current.Y, dir.Z * command)
end

local function start()
	if connection then
		return
	end
	servoTime = 0
	command = 0
	lastDir = Vector3.zero
	connection = RunService.RenderStepped:Connect(step)
end

local function stop()
	if connection then
		connection:Disconnect()
		connection = nil
	end
	destroyPad()
	resetServo()
	wasMoving = false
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
		sub = "Conveyor pad under your feet - no character edits",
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
