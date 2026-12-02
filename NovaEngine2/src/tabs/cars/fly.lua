--============================================================
--  nova · cars / fly
--
--  Method: instead of teleporting the vehicle every frame,
--  the car is flown by physics. Two constraints are attached
--  to the vehicle's assembly root:
--    AlignPosition    -> holds the car on a target point
--    AlignOrientation -> keeps it level, yaw follows the mouse
--  The target point is integrated from your input, so the car
--  still collides with the world, keeps its momentum and can
--  be pushed - it flies, it does not warp.
--
--  Steering follows the mouse in 3D: the flight direction is
--  the ray from the camera through the mouse pointer, so aiming
--  the screen up lifts the car and aiming down dives with it.
--
--  When you are not pulling up, the car sinks very slowly back
--  to the ground on its own and stops just above the floor.
--============================================================

local ctx = ...
local Config = ctx.config

local Players    = game:GetService("Players")
local RunService = game:GetService("RunService")
local UIS        = game:GetService("UserInputService")
local LP = Players.LocalPlayer

local Fly = {}

-- gentle auto-descent: a few studs per second, never a drop
local DESCEND_SPEED = 5
-- stop sinking when the car is this close to the floor
local GROUND_CLEARANCE = 3
-- how far down we look for the floor
local PROBE_LENGTH = 120

local state = nil
local connection = nil
local toggleRef = nil

local groundParams = RaycastParams.new()
groundParams.FilterType = Enum.RaycastFilterType.Exclude
groundParams.IgnoreWater = true

--==============================================================
--  vehicle detection
--==============================================================
local function getVehicle()
	local char = LP.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local seat = hum and hum.SeatPart
	if not seat then
		return nil
	end

	local model = seat:FindFirstAncestorOfClass("Model")
	if not model then
		return nil
	end

	local root = model.PrimaryPart or seat.AssemblyRootPart or seat
	return model, root
end

--==============================================================
--  constraints
--==============================================================
local function teardown()
	if state then
		pcall(function() state.ap:Destroy() end)
		pcall(function() state.ao:Destroy() end)
		pcall(function() state.att:Destroy() end)
		state = nil
	end
end

local function setup()
	local model, root = getVehicle()
	if not model or not root then
		ctx.notify("Nova", "Sit in a vehicle first")
		return false
	end

	if root.Anchored then
		ctx.notify("Nova", "This vehicle is anchored by the game")
		return false
	end

	pcall(function()
		root:SetNetworkOwner(LP)
	end)

	local att = Instance.new("Attachment")
	att.Name = "NovaFlyAttachment"
	att.Parent = root

	local ap = Instance.new("AlignPosition")
	ap.Name = "NovaFlyPosition"
	ap.Mode = Enum.PositionAlignmentMode.OneAttachment
	ap.Attachment0 = att
	ap.ApplyAtCenterOfMass = true
	ap.MaxForce = 1e7
	ap.Responsiveness = 200
	ap.Position = root.Position
	ap.Parent = root

	local ao = Instance.new("AlignOrientation")
	ao.Name = "NovaFlyOrientation"
	ao.Mode = Enum.OrientationAlignmentMode.OneAttachment
	ao.Attachment0 = att
	ao.MaxTorque = 1e7
	ao.Responsiveness = 200
	ao.CFrame = root.CFrame
	ao.Parent = root

	state = {
		model = model,
		root = root,
		att = att,
		ap = ap,
		ao = ao,
		pos = root.Position,
		vel = Vector3.zero,
	}

	return true
end

--==============================================================
--  helpers
--==============================================================
-- direction from the camera through the mouse pointer: contains
-- both yaw and pitch, so the car follows the mouse vertically too
local function aimDirection(camera)
	local mouse = UIS:GetMouseLocation()
	local ok, ray = pcall(function()
		return camera:ViewportPointToRay(mouse.X, mouse.Y)
	end)

	local dir = ok and ray and ray.Direction or nil
	if not dir or dir.Magnitude < 0.001 then
		dir = camera.CFrame.LookVector
	end
	if dir.Magnitude < 0.001 then
		dir = Vector3.new(0, 0, -1)
	end
	return dir.Unit
end

-- distance from the car root down to the floor (math.huge if none)
local function groundClearance()
	local ignore = { state.model }
	local char = LP.Character
	if char then
		table.insert(ignore, char)
	end
	groundParams.FilterDescendantsInstances = ignore

	local origin = state.root.Position
	local result = workspace:Raycast(origin, Vector3.new(0, -PROBE_LENGTH, 0), groundParams)
	if result then
		return origin.Y - result.Position.Y
	end
	return math.huge
end

--==============================================================
--  flight loop
--==============================================================
local function step(dt)
	if not Config.cars.fly or not state then
		return
	end

	local char = LP.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if not hum or not hum.SeatPart then
		Fly.setEnabled(false)
		return
	end

	local camera = workspace.CurrentCamera
	if not camera then
		return
	end

	local aim = aimDirection(camera)

	local flatAim = Vector3.new(aim.X, 0, aim.Z)
	if flatAim.Magnitude < 0.001 then
		flatAim = Vector3.new(0, 0, -1)
	end
	flatAim = flatAim.Unit

	local right = Vector3.new(-flatAim.Z, 0, flatAim.X)

	local forward = (UIS:IsKeyDown(Enum.KeyCode.W) and 1 or 0)
		- (UIS:IsKeyDown(Enum.KeyCode.S) and 1 or 0)
	local strafe = (UIS:IsKeyDown(Enum.KeyCode.D) and 1 or 0)
		- (UIS:IsKeyDown(Enum.KeyCode.A) and 1 or 0)
	local lift = (UIS:IsKeyDown(Enum.KeyCode.Space) and 1 or 0)
		- ((UIS:IsKeyDown(Enum.KeyCode.LeftControl) or UIS:IsKeyDown(Enum.KeyCode.LeftShift)) and 1 or 0)

	-- full 3D direction: W drives the car where the mouse points
	local move = aim * forward + right * strafe
	if move.Magnitude > 1 then
		move = move.Unit
	end

	local target = move * Config.cars.flySpeed
	if lift ~= 0 then
		target = target + Vector3.new(0, lift * Config.cars.flySpeed, 0)
	end

	-- no vertical intent: sink slowly until just above the floor
	if lift == 0 and target.Y <= 0.5 and groundClearance() > GROUND_CLEARANCE then
		target = Vector3.new(target.X, target.Y - DESCEND_SPEED, target.Z)
	end

	if target.Magnitude > Config.cars.flySpeed then
		target = target.Unit * Config.cars.flySpeed
	end

	state.vel = state.vel:Lerp(target, math.clamp(dt * 8, 0, 1))
	state.pos = state.pos + state.vel * dt

	state.ap.Position = state.pos
	state.ao.CFrame = CFrame.Angles(0, math.atan2(-flatAim.X, -flatAim.Z), 0)
end

--==============================================================
--  public api
--==============================================================
function Fly.setEnabled(value)
	Config.cars.fly = value and true or false

	if Config.cars.fly then
		if not setup() then
			Config.cars.fly = false
			if toggleRef then
				toggleRef.set(false)
			end
			return
		end
		if not connection then
			connection = RunService.RenderStepped:Connect(step)
		end
	else
		teardown()
		if connection then
			connection:Disconnect()
			connection = nil
		end
		if toggleRef then
			toggleRef.set(false)
		end
	end
end

function Fly.attach(section)
	toggleRef = section:toggle({
		text = "Car Fly",
		sub = "Follows the mouse - aim up to climb, down to dive",
		default = Config.cars.fly,
		callback = function(value)
			Fly.setEnabled(value)
		end,
	})

	section:slider({
		text = "Fly Speed",
		sub = "Flight speed",
		min = 10,
		max = 100,
		default = Config.cars.flySpeed,
		format = function(value)
			return tostring(math.floor(value + 0.5))
		end,
		callback = function(value)
			Config.cars.flySpeed = value
		end,
	})
end

function Fly.destroy()
	teardown()
	if connection then
		connection:Disconnect()
		connection = nil
	end
end

ctx.onCleanup(Fly.destroy)

return Fly
