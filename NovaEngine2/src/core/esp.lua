--============================================================
--  nova · esp engine
--  drawing based player esp (client side only)
--============================================================

local ctx = ...
local Config = ctx.config

local Players    = game:GetService("Players")
local RunService = game:GetService("RunService")
local LP = Players.LocalPlayer

local Esp = {}

-- far away players are only a few pixels tall; draw a small marker
-- instead of hiding them, otherwise the max distance never works
local MIN_BOX_HEIGHT = 7

local FONT = 0
if Drawing and Drawing.Fonts then
	FONT = Drawing.Fonts.Plex or Drawing.Fonts.UI or 0
end

--==============================================================
--  drawing helpers
--==============================================================
local function newLine()
	local line = Drawing.new("Line")
	line.Thickness = 1
	line.Transparency = 1
	line.Visible = false
	return line
end

local function newText(size)
	local text = Drawing.new("Text")
	text.Size = size
	text.Center = true
	text.Outline = true
	text.Font = FONT
	text.Visible = false
	return text
end

local function createSet()
	return {
		box    = { newLine(), newLine(), newLine(), newLine() },
		hpBg   = newLine(),
		hpFill = newLine(),
		name   = newText(13),
		dist   = newText(11),
		tracer = newLine(),
	}
end

local function removeSet(set)
	if not set then return end
	pcall(function()
		for _, line in ipairs(set.box) do line:Remove() end
		set.hpBg:Remove()
		set.hpFill:Remove()
		set.name:Remove()
		set.dist:Remove()
		set.tracer:Remove()
	end)
end

local function hideSet(set)
	for _, line in ipairs(set.box) do line.Visible = false end
	set.hpBg.Visible = false
	set.hpFill.Visible = false
	set.name.Visible = false
	set.dist.Visible = false
	set.tracer.Visible = false
end

local function segment(line, from, to, color, thickness)
	line.From = from
	line.To = to
	line.Color = color
	line.Thickness = thickness or 1
	line.Visible = true
end

--==============================================================
--  colours
--==============================================================
local function teamColor(player)
	local ok, color = pcall(function()
		return player.TeamColor.Color
	end)
	if ok and color then
		return color
	end
	return Color3.fromRGB(235, 235, 240)
end

local function healthColor(frac)
	if frac > 0.5 then
		return Color3.fromRGB(255, 210, 90):Lerp(Color3.fromRGB(86, 220, 140), (frac - 0.5) * 2)
	end
	return Color3.fromRGB(255, 80, 80):Lerp(Color3.fromRGB(255, 210, 90), frac * 2)
end

--==============================================================
--  render
--==============================================================
local sets = {}

local function renderPlayer(player, set)
	local camera = workspace.CurrentCamera
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local root = char and char:FindFirstChild("HumanoidRootPart")
	local head = char and char:FindFirstChild("Head")

	if not (camera and hum and root) or hum.Health <= 0 then
		hideSet(set)
		return
	end

	local distance = (camera.CFrame.Position - root.Position).Magnitude
	if distance > Config.esp.maxDist then
		hideSet(set)
		return
	end

	local topWorld
	if head then
		topWorld = head.Position + Vector3.new(0, 0.55, 0)
	else
		topWorld = root.Position + Vector3.new(0, 1.4, 0)
	end
	local bottomWorld = root.Position - Vector3.new(0, root.Size.Y * 0.5, 0)

	local top = camera:WorldToViewportPoint(topWorld)
	local bottom = camera:WorldToViewportPoint(bottomWorld)

	if top.Z <= 0 or bottom.Z <= 0 then
		hideSet(set)
		return
	end

	local boxHeight = bottom.Y - top.Y
	local boxTop = top.Y
	if boxHeight < MIN_BOX_HEIGHT then
		-- clamp instead of culling, so 2500m players stay visible
		local centreY = (top.Y + bottom.Y) * 0.5
		boxHeight = MIN_BOX_HEIGHT
		boxTop = centreY - boxHeight * 0.5
	elseif boxHeight > 4000 then
		hideSet(set)
		return
	end

	local boxWidth = boxHeight * 0.58
	local x = top.X - boxWidth * 0.5
	local y = boxTop
	local color = teamColor(player)

	if Config.esp.box then
		segment(set.box[1], Vector2.new(x, y), Vector2.new(x, y + boxHeight), color, 1)
		segment(set.box[2], Vector2.new(x, y), Vector2.new(x + boxWidth, y), color, 1)
		segment(set.box[3], Vector2.new(x + boxWidth, y), Vector2.new(x + boxWidth, y + boxHeight), color, 1)
		segment(set.box[4], Vector2.new(x, y + boxHeight), Vector2.new(x + boxWidth, y + boxHeight), color, 1)
	else
		for _, line in ipairs(set.box) do line.Visible = false end
	end

	if Config.esp.health then
		local frac = math.clamp(hum.Health / math.max(hum.MaxHealth, 1), 0, 1)
		local hx = x - 6
		segment(set.hpBg, Vector2.new(hx, y), Vector2.new(hx, y + boxHeight), Color3.new(0, 0, 0), 3)
		segment(set.hpFill, Vector2.new(hx, y + boxHeight * (1 - frac)), Vector2.new(hx, y + boxHeight), healthColor(frac), 3)
	else
		set.hpBg.Visible = false
		set.hpFill.Visible = false
	end

	if Config.esp.name then
		set.name.Text = player.Name
		set.name.Color = color
		set.name.Position = Vector2.new(x + boxWidth * 0.5, y - 16)
		set.name.Visible = true
	else
		set.name.Visible = false
	end

	if Config.esp.distance then
		set.dist.Text = tostring(math.floor(distance + 0.5)) .. "m"
		set.dist.Color = Color3.fromRGB(220, 220, 232)
		set.dist.Position = Vector2.new(x + boxWidth * 0.5, y + boxHeight + 3)
		set.dist.Visible = true
	else
		set.dist.Visible = false
	end

	if Config.esp.tracer then
		local viewport = camera.ViewportSize
		local origin = math.clamp(Config.esp.tracerOrigin or 1, 0, 1)
		segment(set.tracer,
			Vector2.new(viewport.X * 0.5, viewport.Y * origin),
			Vector2.new(x + boxWidth * 0.5, y + boxHeight),
			color, 1)
	else
		set.tracer.Visible = false
	end
end

--==============================================================
--  loop
--==============================================================
local connection = nil

local function start()
	if connection then return end
	connection = RunService.RenderStepped:Connect(function()
		if not Config.esp.enabled then
			for _, set in pairs(sets) do hideSet(set) end
			return
		end

		for _, player in ipairs(Players:GetPlayers()) do
			if player ~= LP then
				local set = sets[player]
				if not set then
					set = createSet()
					sets[player] = set
				end
				renderPlayer(player, set)
			end
		end
	end)
end

local function stop()
	if connection then
		connection:Disconnect()
		connection = nil
	end
	for _, set in pairs(sets) do hideSet(set) end
end

--==============================================================
--  public api
--==============================================================
function Esp.setEnabled(value)
	Config.esp.enabled = value and true or false
	if Config.esp.enabled then
		start()
	else
		stop()
	end
end

local leavingConnection = Players.PlayerRemoving:Connect(function(player)
	local set = sets[player]
	if set then
		removeSet(set)
		sets[player] = nil
	end
end)

function Esp.destroy()
	stop()
	for _, set in pairs(sets) do removeSet(set) end
	sets = {}
	if leavingConnection then
		leavingConnection:Disconnect()
		leavingConnection = nil
	end
end

ctx.onCleanup(Esp.destroy)

return Esp
