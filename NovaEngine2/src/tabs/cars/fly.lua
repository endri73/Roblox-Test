--============================================================
--  nova · cars / fly
--
--  Method: instead of teleporting the vehicle every frame,
--  the car is flown by physics. Two constraints are attached
--  to the vehicle's assembly root:
--    AlignPosition    -> holds the car on a target point
--    AlignOrientation -> keeps it level, yaw follows the camera
--  The target point is integrated from your input, so the car
--  still collides with the world, keeps its momentum and can
--  be pushed - it flies, it does not warp.
--============================================================

local ctx = ...
local Config = ctx.config

local Players    = game:GetService("Players")
local RunService = game:GetService("RunService")
local UIS        = game:GetService("UserInputService")
local LP = Players.LocalPlayer

local Fly = {}

local state = nil
local connection = nil
local toggleRef = nil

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

	-- full camera direction (yaw + pitch): the car flies where the
	-- screen points, so looking up and pressing W lifts it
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

	local move = look * forward + right * strafe
	if move.Magnitude > 1 then
		move = move.Unit
	end

	local target = move * Config.cars.flySpeed + Vector3.new(0, lift * Config.cars.flyLift, 0)
	state.vel = state.vel:Lerp(target, math.clamp(dt * 8, 0, 1))
	state.pos = state.pos + state.vel * dt

	state.ap.Position = state.pos
	state.ao.CFrame = CFrame.Angles(0, math.atan2(-flatLook.X, -flatLook.Z), 0)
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
		sub = "Follows the camera - W flies where you look, Space up",
		default = Config.cars.fly,
		callback = function(value)
			Fly.setEnabled(value)
		end,
	})

	section:slider({
		text = "Fly Speed",
		sub = "Horizontal flight speed",
		min = 40,
		max = 400,
		default = Config.cars.flySpeed,
		callback = function(value)
			Config.cars.flySpeed = value
		end,
	})

	section:slider({
		text = "Vertical Speed",
		sub = "Rise and descend speed",
		min = 20,
		max = 250,
		default = Config.cars.flyLift,
		callback = function(value)
			Config.cars.flyLift = value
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
