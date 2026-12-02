--============================================================
--  nova · cars / fly
--
--  Method: instead of teleporting the vehicle every frame,
--  the car is flown by physics. Two constraints are attached
--  to the vehicle's assembly root:
--    AlignPosition    -> holds the car on a target point
--    AlignOrientation -> turns the car with the camera
--  The target point is integrated from your input, so the car
--  still collides with the world, keeps its momentum and can
--  be pushed - it flies, it does not warp.
--
--  Steering uses the camera's own look direction, which is
--  exactly where the screen points: no mouse pixel is read, so
--  the GUI inset (the top bar) can never bias the flight and
--  the car also follows the screen vertically - look up to
--  climb, look down to dive.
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
local DESCEND_SPEED = 4
-- stop sinking when the car is this close to the floor
local GROUND_CLEARANCE = 3
-- how far down we look for the floor
local PROBE_LENGTH = 120
-- if the car gets stuck the target may not run away from it,
-- otherwise the car snaps forward once it is free again
local MAX_LEAD = 3
-- velocity easing: independent of the frame rate
local RESPONSE = 9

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
	ap.Responsiveness = 70
	ap.Position = root.Position
	ap.Parent = root

	local ao = Instance.new("AlignOrientation")
	ao.Name = "NovaFlyOrientation"
	ao.Mode = Enum.OrientationAlignmentMode.OneAttachment
	ao.Attachment0 = att
	ao.MaxTorque = 1e7
	ao.Responsiveness = 70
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

	-- where the screen points, pitch included: no mouse pixel is
	-- read, so the GUI inset cannot bias the direction
	local look = camera.CFrame.LookVector
	if look.Magnitude < 0.001 then
		look = Vector3.new(0, 0, -1)
	end
	look = look.Unit

	local flatLook = Vector3.new(look.X, 0, look.Z)
	if flatLook.Magnitude < 0.001 then
		flatLook = Vector3.new(0, 0, -1)
	end
	flatLook = flatLook.Unit

	local right = Vector3.new(-flatLook.Z, 0, flatLook.X)

	local forward = (UIS:IsKeyDown(Enum.KeyCode.W) and 1 or 0)
		- (UIS:IsKeyDown(Enum.KeyCode.S) and 1 or 0)
	local strafe = (UIS:IsKeyDown(Enum.KeyCode.D) and 1 or 0)
		- (UIS:IsKeyDown(Enum.KeyCode.A) and 1 or 0)
	local lift = (UIS:IsKeyDown(Enum.KeyCode.Space) and 1 or 0)
		- ((UIS:IsKeyDown(Enum.KeyCode.LeftControl) or UIS:IsKeyDown(Enum.KeyCode.LeftShift)) and 1 or 0)

	-- full 3D direction: W drives the car where the screen points
	local move = look * forward + right * strafe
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

	local alpha = math.clamp(1 - math.exp(-RESPONSE * dt), 0, 1)
	state.vel = state.vel:Lerp(target, alpha)
	state.pos = state.pos + state.vel * dt

	-- stuck against something: keep the target next to the car
	local real = state.root.Position
	local lead = state.pos - real
	if lead.Magnitude > MAX_LEAD then
		state.pos = real + lead.Unit * MAX_LEAD
	end

	state.ap.Position = state.pos
	-- yaw and pitch follow the camera, roll is kept at zero
	state.ao.CFrame = CFrame.lookAt(Vector3.zero, look, Vector3.yAxis)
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
		sub = "Follows the screen - aim up to climb, down to dive",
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
