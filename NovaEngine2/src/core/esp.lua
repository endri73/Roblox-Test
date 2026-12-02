--============================================================
--  nova · esp engine
--  drawing based player esp (client side only)
--
--  ESP is always running - there is no master switch. Every
--  element below has its own toggle in the tab.
--
--  Job esp: each player's role is read from their team, their
--  attributes and their leaderstats, then matched against a few
--  keyword lists, so it works in games that use teams, in games
--  that use a "Job" attribute and in games that use
--  leaderstats. Matched players get a coloured box + role text.
--
--  Skeleton esp: bones are picked automatically - R15 rigs use
--  UpperTorso / LowerTorso and limbs, R6 rigs use Torso and its
--  five parts, so the same toggle works in both.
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
--  jobs
--==============================================================
local JOB_ORDER = { "police", "fire", "medic", "criminal", "military", "mechanic" }

local JOBS = {
	police   = { label = "POLICE",   color = Color3.fromRGB(64, 132, 255) },
	fire     = { label = "FIRE",     color = Color3.fromRGB(255, 78, 78) },
	medic    = { label = "MEDIC",    color = Color3.fromRGB(90, 235, 165) },
	criminal = { label = "CRIMINAL", color = Color3.fromRGB(255, 152, 61) },
	military = { label = "MILITARY", color = Color3.fromRGB(160, 195, 90) },
	mechanic = { label = "MECHANIC", color = Color3.fromRGB(255, 216, 84) },
}

local JOB_WORDS = {
	police   = { "police", "cop", "officer", "sheriff", "swat", "trooper", "constable", "detective", "security" },
	fire     = { "fire", "rescue", "fireman", "firemen", "arson" },
	medic    = { "medic", "ems", "doctor", "paramedic", "nurse", "surgeon", "ambulance", "hospital" },
	criminal = { "criminal", "robber", "prisoner", "inmate", "gang", "thief", "convict", "suspect", "wanted" },
	military = { "military", "army", "soldier", "marine", "guard", "general", "sergeant" },
	mechanic = { "mechanic", "tow", "repair", "engineer", "garage" },
}

local JOB_ATTRS = {
	"Job", "job", "Occupation", "occupation", "Role", "role",
	"Profession", "profession", "Department", "department", "Rank", "rank",
}

local JOB_REFRESH = 1.5

local function jobSourceText(player)
	local parts = {}

	local team = player.Team
	if team then
		table.insert(parts, team.Name)
	end

	for _, name in ipairs(JOB_ATTRS) do
		local value = player:GetAttribute(name)
		if type(value) == "string" then
			table.insert(parts, value)
		end
	end

	local ok, stats = pcall(function()
		return player:FindFirstChild("leaderstats")
	end)
	if ok and stats then
		for _, child in ipairs(stats:GetChildren()) do
			if child:IsA("StringValue") then
				table.insert(parts, child.Name .. " " .. child.Value)
			end
		end
	end

	local char = player.Character
	if char then
		for _, name in ipairs({ "Job", "Occupation", "Role", "Profession" }) do
			local value = char:GetAttribute(name)
			if type(value) == "string" then
				table.insert(parts, value)
			end
		end
	end

	return string.lower(table.concat(parts, " "))
end

local function classify(text)
	if text == "" then
		return nil
	end
	for _, key in ipairs(JOB_ORDER) do
		for _, word in ipairs(JOB_WORDS[key]) do
			if string.find(text, word, 1, true) then
				return key
			end
		end
	end
	return nil
end

local function jobOf(player, set, now)
	if set.jobAt and (now - set.jobAt) < JOB_REFRESH then
		return set.jobKey
	end
	set.jobAt = now
	set.jobKey = classify(jobSourceText(player))
	return set.jobKey
end

--==============================================================
--  skeleton rigs
--==============================================================
local R15_BONES = {
	{ "Head", "UpperTorso" },
	{ "UpperTorso", "LowerTorso" },
	{ "UpperTorso", "LeftUpperArm" },
	{ "LeftUpperArm", "LeftLowerArm" },
	{ "LeftLowerArm", "LeftHand" },
	{ "UpperTorso", "RightUpperArm" },
	{ "RightUpperArm", "RightLowerArm" },
	{ "RightLowerArm", "RightHand" },
	{ "LowerTorso", "LeftUpperLeg" },
	{ "LeftUpperLeg", "LeftLowerLeg" },
	{ "LeftLowerLeg", "LeftFoot" },
	{ "LowerTorso", "RightUpperLeg" },
	{ "RightUpperLeg", "RightLowerLeg" },
	{ "RightLowerLeg", "RightFoot" },
}

local R6_BONES = {
	{ "Head", "Torso" },
	{ "Torso", "Left Arm" },
	{ "Torso", "Right Arm" },
	{ "Torso", "Left Leg" },
	{ "Torso", "Right Leg" },
}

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
		job    = newText(11),
		tracer = newLine(),
		bones  = {},
		jobAt  = 0,
		jobKey = nil,
	}
end

local function boneLine(set, index)
	local line = set.bones[index]
	if not line then
		line = newLine()
		set.bones[index] = line
	end
	return line
end

local function removeSet(set)
	if not set then return end
	pcall(function()
		for _, line in ipairs(set.box) do line:Remove() end
		for _, line in ipairs(set.bones) do line:Remove() end
		set.hpBg:Remove()
		set.hpFill:Remove()
		set.name:Remove()
		set.dist:Remove()
		set.job:Remove()
		set.tracer:Remove()
	end)
end

local function hideSet(set)
	for _, line in ipairs(set.box) do line.Visible = false end
	for _, line in ipairs(set.bones) do line.Visible = false end
	set.hpBg.Visible = false
	set.hpFill.Visible = false
	set.name.Visible = false
	set.dist.Visible = false
	set.job.Visible = false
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
--  skeleton
--==============================================================
local function renderSkeleton(camera, char, set, color)
	local rig = char:FindFirstChild("UpperTorso") and R15_BONES or R6_BONES
	local used = 0

	for _, pair in ipairs(rig) do
		local a = char:FindFirstChild(pair[1])
		local b = char:FindFirstChild(pair[2])
		if a and b then
			local pa = camera:WorldToViewportPoint(a.Position)
			local pb = camera:WorldToViewportPoint(b.Position)
			if pa.Z > 0 and pb.Z > 0 then
				used += 1
				segment(boneLine(set, used),
					Vector2.new(pa.X, pa.Y),
					Vector2.new(pb.X, pb.Y),
					color, 1)
			end
		end
	end

	for i = used + 1, #set.bones do
		set.bones[i].Visible = false
	end
end

--==============================================================
--  render
--==============================================================
local sets = {}

local function renderPlayer(player, set, now)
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

	local jobKey = jobOf(player, set, now)
	local jobInfo = jobKey and JOBS[jobKey] or nil
	local showJob = jobInfo ~= nil and Config.esp.jobs[jobKey] == true

	local color = showJob and jobInfo.color or teamColor(player)

	if Config.esp.box or showJob then
		local thickness = showJob and 2 or 1
		segment(set.box[1], Vector2.new(x, y), Vector2.new(x, y + boxHeight), color, thickness)
		segment(set.box[2], Vector2.new(x, y), Vector2.new(x + boxWidth, y), color, thickness)
		segment(set.box[3], Vector2.new(x + boxWidth, y), Vector2.new(x + boxWidth, y + boxHeight), color, thickness)
		segment(set.box[4], Vector2.new(x, y + boxHeight), Vector2.new(x + boxWidth, y + boxHeight), color, thickness)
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

	local labelY = y + boxHeight + 3

	if Config.esp.distance then
		set.dist.Text = tostring(math.floor(distance + 0.5)) .. "m"
		set.dist.Color = Color3.fromRGB(220, 220, 232)
		set.dist.Position = Vector2.new(x + boxWidth * 0.5, labelY)
		set.dist.Visible = true
		labelY += 13
	else
		set.dist.Visible = false
	end

	if showJob then
		set.job.Text = jobInfo.label
		set.job.Color = jobInfo.color
		set.job.Position = Vector2.new(x + boxWidth * 0.5, labelY)
		set.job.Visible = true
	else
		set.job.Visible = false
	end

	if Config.esp.skeleton then
		renderSkeleton(camera, char, set, color)
	else
		for _, line in ipairs(set.bones) do line.Visible = false end
	end

	if Config.esp.tracer then
		local viewport = camera.ViewportSize
		local originY = (Config.esp.tracerFrom == "top") and 0 or viewport.Y
		segment(set.tracer,
			Vector2.new(viewport.X * 0.5, originY),
			Vector2.new(x + boxWidth * 0.5, (Config.esp.tracerFrom == "top") and y or (y + boxHeight)),
			color, 1)
	else
		set.tracer.Visible = false
	end
end

--==============================================================
--  loop  (always on)
--==============================================================
local connection = nil

local function start()
	if connection then return end
	connection = RunService.RenderStepped:Connect(function()
		local now = os.clock()
		for _, player in ipairs(Players:GetPlayers()) do
			if player ~= LP then
				local set = sets[player]
				if not set then
					set = createSet()
					sets[player] = set
				end
				renderPlayer(player, set, now)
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

local leavingConnection = Players.PlayerRemoving:Connect(function(player)
	local set = sets[player]
	if set then
		removeSet(set)
		sets[player] = nil
	end
end)

start()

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
