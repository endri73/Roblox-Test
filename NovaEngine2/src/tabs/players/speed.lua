--============================================================
--  nova · players / speed
--
--  Method: a kinematic "conveyor" platform that follows you.
--  Nothing is parented to the character and no character
--  property is written - the pad lives in workspace and its
--  surface velocity drags your feet forward, exactly like a
--  moving floor pushing you.
--
--  If the physics solver refuses to grip the platform (some
--  custom character controllers), the module falls back to a
--  velocity impulse after a short calibration window.
--============================================================

local ctx = ...
local Config = ctx.config

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local LP = Players.LocalPlayer

local Speed = {}

local PAD_SIZE = Vector3.new(7, 0.5, 7)
local CALIBRATION = 1.5

local pad = nil
local connection = nil
local mode = "platform"
local probe = 0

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
	-- short probe: only a real floor right under the feet counts
	local result = workspace:Raycast(root.Position, Vector3.new(0, -7, 0), rayParams)
	if result then
		return result.Position.Y
	end
	return nil
end

local function horizontalSpeed(root)
	local v = root.AssemblyLinearVelocity
	return Vector3.new(v.X, 0, v.Z).Magnitude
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
		return
	end

	local move = hum.MoveDirection
	local dir = Vector3.new(move.X, 0, move.Z)
	local moving = dir.Magnitude > 0.05
	if moving then
		dir = dir.Unit
	end

	local target = Config.speed.value

	if mode == "platform" then
		local y = groundY(char, root)
		if not y then
			-- airborne: no pad under the feet, otherwise it catches you
			-- and gravity never pulls the character down
			destroyPad()
			probe = 0
			return
		end

		local part = createPad()
		part.CFrame = CFrame.new(
			root.Position.X,
			y + 0.05 - PAD_SIZE.Y * 0.5,
			root.Position.Z
		)
		setSurfaceVelocity(part, moving and dir * target or Vector3.zero)

		-- calibration: is the platform actually carrying us?
		if moving then
			local floorSpeed = math.max(hum.WalkSpeed, 16)
			if horizontalSpeed(root) < floorSpeed * 1.25 then
				probe += dt
				if probe >= CALIBRATION then
					mode = "impulse"
					destroyPad()
				end
			else
				probe = math.max(probe - dt * 2, 0)
			end
		end
	else
		if moving then
			local current = root.AssemblyLinearVelocity
			root.AssemblyLinearVelocity = Vector3.new(dir.X * target, current.Y, dir.Z * target)
		end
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
		mode = "platform"
		probe = 0
	end
end

function Speed.attach(section)
	section:toggle({
		text = "Speed",
		sub = "Moving platform pushes you - no character edits",
		default = Config.speed.enabled,
		callback = function(value)
			Speed.setEnabled(value)
		end,
	})

	section:slider({
		text = "Speed",
		sub = "Push force in studs per second",
		min = 1,
		max = 14,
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
