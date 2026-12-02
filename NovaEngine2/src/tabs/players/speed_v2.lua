--============================================================
--  nova · players / speed v2
--
--  Method copied from Speed V2.txt: an invisible wall is parked
--  2.5 studs behind the move direction and the horizontal
--  velocity is set to flatDir * (WalkSpeed + pushSpeed).
--  Y is kept untouched, so jumps and gravity still work.
--
--  Only the wall / velocity part was copied - no second GUI, no
--  title bar, no slider of its own: the toggle and the slider
--  live in the Nova menu.
--
--  Fix: when the keys are released the horizontal velocity is
--  cleared once, so the character does not keep walking alone.
--============================================================

local ctx = ...
local Config = ctx.config

local Players    = game:GetService("Players")
local RunService = game:GetService("RunService")
local LP = Players.LocalPlayer

local SpeedV2 = {}

local WALL_SIZE = Vector3.new(7, 7, 1.2)
local WALL_OFFSET = 2.5
local PARK_POSITION = Vector3.new(0, -500, 0)

local wall = nil
local connection = nil
local toggleRef = nil
local wasMoving = false

--==============================================================
--  the invisible wall
--==============================================================
local function ensureWall()
	if wall and wall.Parent then
		return wall
	end

	local part = Instance.new("Part")
	part.Name = "NovaSpeedWall"
	part.Size = WALL_SIZE
	part.Transparency = 1
	part.Anchored = true
	part.CanCollide = false
	part.CanTouch = false
	part.CanQuery = false
	part.CastShadow = false
	part.Parent = workspace

	wall = part
	return part
end

local function parkWall()
	if wall then
		wall.CFrame = CFrame.new(PARK_POSITION)
	end
end

local function destroyWall()
	if wall then
		pcall(function()
			wall:Destroy()
		end)
		wall = nil
	end
	wasMoving = false
end

--==============================================================
--  loop
--==============================================================
local function step()
	if not Config.speedV2.enabled then
		parkWall()
		return
	end

	local character = LP.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local humanoid = character and character:FindFirstChild("Humanoid")

	if not root or not humanoid or humanoid.Health <= 0 then
		destroyWall()
		return
	end

	local part = ensureWall()
	local moveDir = humanoid.MoveDirection

	if moveDir.Magnitude > 0.05 then
		local dir = moveDir.Unit
		local flatDir = Vector3.new(dir.X, 0, dir.Z)
		if flatDir.Magnitude > 0 then
			flatDir = flatDir.Unit
		end

		-- the wall sits behind the player, facing them
		local wallPos = root.Position - (flatDir * WALL_OFFSET)
		part.CFrame = CFrame.lookAt(wallPos, root.Position)

		-- push along the move direction, keep vertical velocity
		local currentY = root.AssemblyLinearVelocity.Y
		local target = flatDir * (humanoid.WalkSpeed + Config.speedV2.value)
		root.AssemblyLinearVelocity = Vector3.new(target.X, currentY, target.Z)
		wasMoving = true
	else
		-- waiting behind the back
		local backPos = root.CFrame * CFrame.new(0, 0, WALL_OFFSET)
		part.CFrame = CFrame.lookAt(backPos.Position, root.Position)

		-- released: no free walk, stop the glide right away
		if wasMoving then
			local current = root.AssemblyLinearVelocity
			root.AssemblyLinearVelocity = Vector3.new(0, current.Y, 0)
			wasMoving = false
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
	parkWall()
	wasMoving = false
end

--==============================================================
--  public api
--==============================================================
function SpeedV2.setEnabled(value)
	Config.speedV2.enabled = value and true or false

	if Config.speedV2.enabled then
		start()
	else
		stop()
		if toggleRef then
			toggleRef.set(false)
		end
	end
end

function SpeedV2.attach(section)
	toggleRef = section:toggle({
		text = "Speed V2",
		sub = "Invisible wall push - stops dead when you release",
		default = Config.speedV2.enabled,
		callback = function(value)
			SpeedV2.setEnabled(value)
		end,
	})

	section:slider({
		text = "Speed V2 Force",
		sub = "Push on top of WalkSpeed (studs/s)",
		min = 20,
		max = 200,
		default = Config.speedV2.value,
		format = function(value)
			return tostring(math.floor(value + 0.5))
		end,
		callback = function(value)
			Config.speedV2.value = value
		end,
	})
end

function SpeedV2.destroy()
	stop()
	destroyWall()
end

ctx.onCleanup(SpeedV2.destroy)

return SpeedV2
