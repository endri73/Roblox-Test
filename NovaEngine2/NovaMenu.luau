--============================================================
--  nova menu  ·  emergency hamburg
--  tabs: ESP / Players        key: INSERT
--============================================================

local Players      = game:GetService("Players")
local UIS          = game:GetService("UserInputService")
local RunService   = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local LP = Players.LocalPlayer

--============================================================
--  cleanup (nuk lejon dy kopje njëkohësisht)
--============================================================
if type(getgenv().NovaCleanup) == "function" then
	pcall(getgenv().NovaCleanup)
end

local cleanups = {}
local function onCleanup(fn) table.insert(cleanups, fn) end
local function runCleanup()
	for i = #cleanups, 1, -1 do pcall(cleanups[i]) end
	cleanups = {}
end
getgenv().NovaCleanup = runCleanup

--============================================================
--  config
--============================================================
local Cfg = {
	esp = {
		enabled  = false,
		box      = true,
		name     = true,
		health   = true,
		distance = true,
		tracer   = false,
		maxDist  = 900,
	},
	infJump = false,
	speed = {
		enabled = false,
		value   = 45,
		fx      = true,
	},
}

--============================================================
--  paleta
--============================================================
local G = {
	bg       = Color3.fromRGB(13, 13, 16),
	panel    = Color3.fromRGB(18, 18, 22),
	row      = Color3.fromRGB(26, 26, 31),
	rowHover = Color3.fromRGB(33, 33, 39),
	track    = Color3.fromRGB(49, 49, 58),
	stroke   = Color3.fromRGB(52, 52, 62),
	text     = Color3.fromRGB(238, 238, 244),
	sub      = Color3.fromRGB(134, 134, 150),
	accent   = Color3.fromRGB(86, 132, 255),
	accentDim = Color3.fromRGB(30, 40, 62),
	good     = Color3.fromRGB(86, 220, 140),
}

local TWEEN = TweenInfo.new(0.16, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)

-- forward declarations (përdoren nga callback-ët e UI-së)
local destroyMover, destroyFX

--============================================================
--  helpers
--============================================================
local function apply(o, props)
	if props then
		for k, v in pairs(props) do
			if k ~= "Parent" then o[k] = v end
		end
		if props.Parent then o.Parent = props.Parent end
	end
	return o
end

local function frame(props)
	return apply(Instance.new("Frame"), props)
end

local function label(props)
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency = 1
	t.Font = Enum.Font.GothamMedium
	t.TextSize = 13
	t.TextColor3 = G.text
	t.TextXAlignment = Enum.TextXAlignment.Left
	t.TextYAlignment = Enum.TextYAlignment.Center
	t.RichText = true
	return apply(t, props)
end

local function corner(o, r)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, r or 8)
	c.Parent = o
	return c
end

local function stroke(o, color, transparency, thickness)
	local s = Instance.new("UIStroke")
	s.Color = color or G.stroke
	s.Transparency = transparency or 0.2
	s.Thickness = thickness or 1
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	s.Parent = o
	return s
end

local function listLayout(parent, padding)
	local l = Instance.new("UIListLayout")
	l.Padding = UDim.new(0, padding or 6)
	l.SortOrder = Enum.SortOrder.LayoutOrder
	l.Parent = parent
	return l
end

local function nextOrder(parent)
	local n = 0
	for _, c in ipairs(parent:GetChildren()) do
		if c:IsA("GuiObject") then n += 1 end
	end
	return n
end

--============================================================
--  UI root
--============================================================
local gui = Instance.new("ScreenGui")
gui.Name = "NovaMenuGui"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.DisplayOrder = 99999
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling

local host = (typeof(gethui) == "function" and gethui()) or game:GetService("CoreGui")
gui.Parent = host
onCleanup(function() gui:Destroy() end)

-- shadow
local shadow = frame({
	Parent = gui,
	Name = "Shadow",
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.5),
	Size = UDim2.fromOffset(566, 394),
	BackgroundColor3 = Color3.new(0, 0, 0),
	BackgroundTransparency = 0.62,
	BorderSizePixel = 0,
	ZIndex = 8,
})
corner(shadow, 20)

-- window
local win = frame({
	Parent = gui,
	Name = "Window",
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.5),
	Size = UDim2.fromOffset(548, 376),
	BackgroundColor3 = G.bg,
	BorderSizePixel = 0,
	ClipsDescendants = false,
	ZIndex = 10,
})
corner(win, 14)
stroke(win, G.stroke, 0.35, 1)

-- gradient depth
local grad = Instance.new("UIGradient")
grad.Rotation = 90
grad.Color = ColorSequence.new(Color3.fromRGB(255, 255, 255), Color3.fromRGB(210, 214, 255))
grad.Transparency = NumberSequence.new({
	NumberSequenceKeypoint.new(0, 0),
	NumberSequenceKeypoint.new(1, 0),
})
grad.Parent = win

local uiScale = Instance.new("UIScale")
uiScale.Scale = 1
uiScale.Parent = win

--============================================================
--  sidebar
--============================================================
local sidebar = frame({
	Parent = win,
	Name = "Sidebar",
	Size = UDim2.new(0, 156, 1, 0),
	BackgroundColor3 = G.panel,
	BackgroundTransparency = 0.35,
	BorderSizePixel = 0,
	ZIndex = 11,
})
corner(sidebar, 14)
-- mask bottom-right rounding of sidebar
local sideMask = frame({
	Parent = sidebar, Size = UDim2.fromOffset(14, 1),
	Position = UDim2.new(1, -14, 0, 0), BackgroundTransparency = 1,
})

local divider = frame({
	Parent = sidebar,
	Size = UDim2.new(0, 1, 1, -28),
	Position = UDim2.fromOffset(155, 14),
	BackgroundColor3 = G.stroke,
	BackgroundTransparency = 0.45,
	BorderSizePixel = 0,
	ZIndex = 12,
})

-- logo block (drag handle)
local logo = frame({
	Parent = sidebar,
	Name = "Logo",
	Size = UDim2.new(1, 0, 0, 68),
	Position = UDim2.fromOffset(0, 0),
	BackgroundTransparency = 1,
	Active = true,
	ZIndex = 13,
})

local mark = frame({
	Parent = logo,
	Size = UDim2.fromOffset(26, 26),
	Position = UDim2.fromOffset(16, 18),
	BackgroundColor3 = G.accent,
	BorderSizePixel = 0,
	ZIndex = 14,
})
corner(mark, 8)

label({
	Parent = mark,
	Size = UDim2.fromScale(1, 1),
	Text = "N",
	TextSize = 15,
	Font = Enum.Font.GothamBold,
	TextColor3 = Color3.new(1, 1, 1),
	TextXAlignment = Enum.TextXAlignment.Center,
	ZIndex = 15,
})

label({
	Parent = logo,
	Position = UDim2.fromOffset(50, 17),
	Size = UDim2.fromOffset(90, 18),
	Text = "Nova",
	TextSize = 15,
	Font = Enum.Font.GothamBold,
	TextColor3 = G.text,
	ZIndex = 15,
})

label({
	Parent = logo,
	Position = UDim2.fromOffset(50, 34),
	Size = UDim2.fromOffset(96, 14),
	Text = "menu v1.0",
	TextSize = 10,
	TextColor3 = G.sub,
	ZIndex = 15,
})

-- tabs
local tabHolder = frame({
	Parent = sidebar,
	Position = UDim2.fromOffset(10, 78),
	Size = UDim2.new(1, -20, 0, 120),
	BackgroundTransparency = 1,
	ZIndex = 13,
})
listLayout(tabHolder, 4)

-- user card
local userCard = frame({
	Parent = sidebar,
	AnchorPoint = Vector2.new(0, 0),
	Position = UDim2.new(0, 10, 1, -58),
	Size = UDim2.new(1, -20, 0, 46),
	BackgroundColor3 = G.row,
	BackgroundTransparency = 0.25,
	BorderSizePixel = 0,
	ZIndex = 13,
})
corner(userCard, 9)

local avatar = Instance.new("ImageLabel")
avatar.Parent = userCard
avatar.Size = UDim2.fromOffset(28, 28)
avatar.Position = UDim2.fromOffset(9, 9)
avatar.BackgroundColor3 = G.track
avatar.BackgroundTransparency = 0.2
avatar.BorderSizePixel = 0
avatar.ZIndex = 14
corner(avatar, 7)

label({
	Parent = userCard,
	Position = UDim2.fromOffset(45, 6),
	Size = UDim2.fromOffset(90, 16),
	Text = LP.Name,
	TextSize = 12,
	Font = Enum.Font.GothamMedium,
	TextTruncate = Enum.TextTruncate.AtEnd,
	ZIndex = 14,
})

local teamLbl = label({
	Parent = userCard,
	Position = UDim2.fromOffset(45, 22),
	Size = UDim2.fromOffset(90, 14),
	Text = "—",
	TextSize = 10,
	TextColor3 = G.sub,
	TextTruncate = Enum.TextTruncate.AtEnd,
	ZIndex = 14,
})
teamLbl.Name = "Team"

local function refreshUser()
	teamLbl.Text = (LP.Team and LP.Team.Name) or "Citizen"
	task.spawn(function()
		local ok, img = pcall(function()
			return Players:GetUserThumbnailAsync(
				LP.UserId,
				Enum.ThumbnailType.HeadShot,
				Enum.ThumbnailSize.Size48x48
			)
		end)
		if ok and img then avatar.Image = img end
	end)
end
refreshUser()
onCleanup(LP.CharacterAdded:Connect(refreshUser))

--============================================================
--  content header
--============================================================
local content = frame({
	Parent = win,
	Position = UDim2.fromOffset(156, 0),
	Size = UDim2.new(1, -156, 1, 0),
	BackgroundTransparency = 1,
	ZIndex = 11,
})

local header = frame({
	Parent = content,
	Name = "Header",
	Size = UDim2.new(1, 0, 0, 54),
	BackgroundTransparency = 1,
	Active = true,
	ZIndex = 12,
})

local pageTitle = label({
	Parent = header,
	Position = UDim2.fromOffset(18, 14),
	Size = UDim2.fromOffset(240, 26),
	Text = "ESP",
	TextSize = 16,
	Font = Enum.Font.GothamBold,
	ZIndex = 13,
})
pageTitle.Name = "PageTitle"

local pageSub = label({
	Parent = header,
	Position = UDim2.fromOffset(18, 33),
	Size = UDim2.fromOffset(240, 14),
	Text = "Visuals",
	TextSize = 10,
	TextColor3 = G.sub,
	ZIndex = 13,
})
pageSub.Name = "PageSub"

-- close button
local closeBtn = Instance.new("TextButton")
closeBtn.Parent = header
closeBtn.Name = "Close"
closeBtn.AnchorPoint = Vector2.new(1, 0)
closeBtn.Position = UDim2.new(1, -16, 0, 12)
closeBtn.Size = UDim2.fromOffset(28, 28)
closeBtn.BackgroundColor3 = G.row
closeBtn.BackgroundTransparency = 0.2
closeBtn.BorderSizePixel = 0
closeBtn.Text = "✕"
closeBtn.Font = Enum.Font.GothamBold
closeBtn.TextSize = 13
closeBtn.TextColor3 = G.sub
closeBtn.AutoButtonColor = false
closeBtn.ZIndex = 14
corner(closeBtn, 8)

--============================================================
--  element factories
--============================================================
local function newRow(parent, height)
	local row = frame({
		Parent = parent,
		Size = UDim2.new(1, 0, 0, height or 44),
		BackgroundColor3 = G.row,
		BackgroundTransparency = 0.1,
		BorderSizePixel = 0,
		Active = true,
		ZIndex = 12,
	})
	corner(row, 9)
	row.LayoutOrder = nextOrder(parent)
	return row
end

local function hoverize(row)
	row.MouseEnter:Connect(function()
		TweenService:Create(row, TWEEN, { BackgroundColor3 = G.rowHover }):Play()
	end)
	row.MouseLeave:Connect(function()
		TweenService:Create(row, TWEEN, { BackgroundColor3 = G.row }):Play()
	end)
end

local function makeToggle(parent, opts)
	local hasSub = opts.sub ~= nil
	local row = newRow(parent, hasSub and 52 or 44)
	hoverize(row)

	label({
		Parent = row,
		Position = UDim2.fromOffset(12, hasSub and 8 or 0),
		Size = UDim2.new(1, -74, 0, hasSub and 20 or 44),
		Text = opts.title,
		TextSize = 13,
		TextColor3 = G.text,
		ZIndex = 13,
	})

	if hasSub then
		label({
			Parent = row,
			Position = UDim2.fromOffset(12, 26),
			Size = UDim2.new(1, -74, 0, 16),
			Text = opts.sub,
			TextSize = 10,
			TextColor3 = G.sub,
			ZIndex = 13,
		})
	end

	local pill = frame({
		Parent = row,
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -12, 0.5, 0),
		Size = UDim2.fromOffset(38, 21),
		BackgroundColor3 = G.track,
		BorderSizePixel = 0,
		ZIndex = 13,
	})
	corner(pill, 11)

	local knob = frame({
		Parent = pill,
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, 2, 0.5, 0),
		Size = UDim2.fromOffset(17, 17),
		BackgroundColor3 = Color3.fromRGB(225, 227, 235),
		BorderSizePixel = 0,
		ZIndex = 14,
	})
	corner(knob, 9)

	local on = opts.default and true or false
	local suppress = true

	local function render(animate)
		local t = animate and TWEEN or TweenInfo.new(0)
		TweenService:Create(pill, t, {
			BackgroundColor3 = on and G.accent or G.track,
		}):Play()
		TweenService:Create(knob, t, {
			Position = on and UDim2.new(1, -19, 0.5, 0) or UDim2.new(0, 2, 0.5, 0),
			BackgroundColor3 = on and Color3.new(1, 1, 1) or Color3.fromRGB(225, 227, 235),
		}):Play()
	end
	render(false)

	local function set(value, animate, fire)
		on = value and true or false
		render(animate ~= false)
		if fire and opts.callback then opts.callback(on) end
	end

	row.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1
			or input.UserInputType == Enum.UserInputType.Touch then
			set(not on, true, true)
		end
	end)

	return { set = set, row = row }
end

local function makeSlider(parent, opts)
	local row = newRow(parent, 58)

	label({
		Parent = row,
		Position = UDim2.fromOffset(12, 8),
		Size = UDim2.new(1, -100, 0, 18),
		Text = opts.title,
		TextSize = 13,
		TextColor3 = G.text,
		ZIndex = 13,
	})

	if opts.sub then
		label({
			Parent = row,
			Position = UDim2.fromOffset(12, 25),
			Size = UDim2.new(1, -100, 0, 14),
			Text = opts.sub,
			TextSize = 10,
			TextColor3 = G.sub,
			ZIndex = 13,
		})
	end

	local valueLbl = label({
		Parent = row,
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -12, 0, 9),
		Size = UDim2.fromOffset(60, 18),
		Text = "",
		TextSize = 12,
		Font = Enum.Font.GothamMedium,
		TextColor3 = G.accent,
		TextXAlignment = Enum.TextXAlignment.Right,
		ZIndex = 13,
	})

	local track = frame({
		Parent = row,
		Position = UDim2.fromOffset(12, 42),
		Size = UDim2.new(1, -24, 0, 4),
		BackgroundColor3 = G.track,
		BorderSizePixel = 0,
		ZIndex = 13,
	})
	corner(track, 2)

	local fill = frame({
		Parent = track,
		Size = UDim2.fromScale(0, 1),
		BackgroundColor3 = G.accent,
		BorderSizePixel = 0,
		ZIndex = 14,
	})
	corner(fill, 2)

	local knob = frame({
		Parent = track,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0, 0, 0.5, 0),
		Size = UDim2.fromOffset(12, 12),
		BackgroundColor3 = Color3.new(1, 1, 1),
		BorderSizePixel = 0,
		ZIndex = 15,
	})
	corner(knob, 6)

	-- invisible grab area
	local grab = frame({
		Parent = row,
		Position = UDim2.fromOffset(12, 30),
		Size = UDim2.new(1, -24, 0, 24),
		BackgroundTransparency = 1,
		Active = true,
		ZIndex = 16,
	})

	local minV, maxV = opts.min or 0, opts.max or 100
	local value = opts.default or minV

	local function format(v)
		if opts.format then return opts.format(v) end
		return tostring(math.floor(v + 0.5))
	end

	local function apply(v, fire)
		value = math.clamp(v, minV, maxV)
		local frac = (value - minV) / (maxV - minV)
		fill.Size = UDim2.fromScale(frac, 1)
		knob.Position = UDim2.new(frac, 0, 0.5, 0)
		valueLbl.Text = format(value)
		if fire and opts.callback then opts.callback(value) end
	end
	apply(value, false)

	local dragging = false
	local function fromX(px)
		local abs = track.AbsolutePosition.X
		local w = math.max(track.AbsoluteSize.X, 1)
		return minV + ((px - abs) / w) * (maxV - minV)
	end

	grab.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1
			or input.UserInputType == Enum.UserInputType.Touch then
			dragging = true
			apply(fromX(input.Position.X), true)
		end
	end)

	local moveConn = UIS.InputChanged:Connect(function(input)
		if not dragging then return end
		if input.UserInputType == Enum.UserInputType.MouseMovement
			or input.UserInputType == Enum.UserInputType.Touch then
			apply(fromX(input.Position.X), true)
		end
	end)
	onCleanup(function() moveConn:Disconnect() end)

	local endConn = UIS.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1
			or input.UserInputType == Enum.UserInputType.Touch then
			dragging = false
		end
	end)
	onCleanup(function() endConn:Disconnect() end)

	return { set = function(v) apply(v, false) end, row = row }
end

local function makeSection(page, title)
	local holder = frame({
		Parent = page,
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
		ZIndex = 11,
	})
	holder.LayoutOrder = nextOrder(page)
	listLayout(holder, 6)

	label({
		Parent = holder,
		Size = UDim2.new(1, 0, 0, 20),
		Text = string.upper(title),
		TextSize = 10,
		Font = Enum.Font.GothamBold,
		TextColor3 = G.sub,
		ZIndex = 12,
		LayoutOrder = -1,
	})

	local body = frame({
		Parent = holder,
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
		ZIndex = 11,
	})
	listLayout(body, 6)
	body.LayoutOrder = 0

	return body
end

local function makeText(parent, text, height)
	local t = label({
		Parent = parent,
		Size = UDim2.new(1, -8, 0, height or 34),
		Text = text,
		TextSize = 11,
		TextColor3 = G.sub,
		TextWrapped = true,
		TextYAlignment = Enum.TextYAlignment.Top,
		ZIndex = 12,
	})
	t.LayoutOrder = nextOrder(parent)
	return t
end

--============================================================
--  pages
--============================================================
local pagesHolder = frame({
	Parent = content,
	Position = UDim2.fromOffset(0, 54),
	Size = UDim2.new(1, 0, 1, -54),
	BackgroundTransparency = 1,
	ZIndex = 11,
})

local function newPage()
	local scroller = Instance.new("ScrollingFrame")
	scroller.Parent = pagesHolder
	scroller.Size = UDim2.fromScale(1, 1)
	scroller.BackgroundTransparency = 1
	scroller.BorderSizePixel = 0
	scroller.ScrollBarThickness = 2
	scroller.ScrollBarImageColor3 = G.stroke
	scroller.ScrollBarImageTransparency = 0.4
	scroller.CanvasSize = UDim2.new(0, 0, 0, 0)
	scroller.AutomaticCanvasSize = Enum.AutomaticSize.Y
	scroller.ScrollingDirection = Enum.ScrollingDirection.Y
	scroller.Visible = false
	scroller.ZIndex = 11

	local pad = Instance.new("UIPadding")
	pad.PaddingLeft = UDim.new(0, 16)
	pad.PaddingRight = UDim.new(0, 16)
	pad.PaddingTop = UDim.new(0, 8)
	pad.PaddingBottom = UDim.new(0, 16)
	pad.Parent = scroller

	listLayout(scroller, 10)
	return scroller
end

-- ---------- ESP page ----------
local espPage = newPage()
local sVisuals = makeSection(espPage, "Visuals")

makeToggle(sVisuals, {
	title = "ESP",
	sub = "Aktivizon / fiket i gjithë ESP",
	default = Cfg.esp.enabled,
	callback = function(v) Cfg.esp.enabled = v end,
})

makeToggle(sVisuals, {
	title = "Box",
	sub = "Kuti rreth lojtarit",
	default = Cfg.esp.box,
	callback = function(v) Cfg.esp.box = v end,
})

makeToggle(sVisuals, {
	title = "Name",
	sub = "Emri sipër kutisë",
	default = Cfg.esp.name,
	callback = function(v) Cfg.esp.name = v end,
})

makeToggle(sVisuals, {
	title = "Health",
	sub = "Shiriti i jetës në anën e kutisë",
	default = Cfg.esp.health,
	callback = function(v) Cfg.esp.health = v end,
})

makeToggle(sVisuals, {
	title = "Distance",
	sub = "Distanca në metra",
	default = Cfg.esp.distance,
	callback = function(v) Cfg.esp.distance = v end,
})

makeToggle(sVisuals, {
	title = "Tracer",
	sub = "Vijë nga fundi i ekranit",
	default = Cfg.esp.tracer,
	callback = function(v) Cfg.esp.tracer = v end,
})

local sRange = makeSection(espPage, "Range")
makeSlider(sRange, {
	title = "Max Distance",
	sub = "Deri ku shfaqen lojtarët",
	min = 100,
	max = 2500,
	default = Cfg.esp.maxDist,
	format = function(v) return math.floor(v) .. "m" end,
	callback = function(v) Cfg.esp.maxDist = v end,
})

-- ---------- Players page ----------
local playersPage = newPage()

local sMove = makeSection(playersPage, "Movement")

makeToggle(sMove, {
	title = "Infinite Jump",
	sub = "Kërce pa kufi, edhe në ajër",
	default = Cfg.infJump,
	callback = function(v) Cfg.infJump = v end,
})

makeToggle(sMove, {
	title = "Physics Speed",
	sub = "Shtytje fizike — WalkSpeed nuk ndryshon",
	default = Cfg.speed.enabled,
	callback = function(v)
		Cfg.speed.enabled = v
		if not v then destroyMover() end
	end,
})

makeSlider(sMove, {
	title = "Speed",
	sub = "Forca e shtytjes",
	min = 18,
	max = 160,
	default = Cfg.speed.value,
	format = function(v) return math.floor(v + 0.5) .. "" end,
	callback = function(v)
		Cfg.speed.value = v
	end,
})

makeToggle(sMove, {
	title = "Speed FX",
	sub = "Gjurmë drite kur lëviz shpejt",
	default = Cfg.speed.fx,
	callback = function(v)
		Cfg.speed.fx = v
		if not v then destroyFX() end
	end,
})

local sInfo = makeSection(playersPage, "Info")
makeText(sInfo,
	"<font color='#6d6d82'>Speed nuk e prek Humanoid.WalkSpeed.</font> "
	.. "Në vend të tij vendoset një constraint mbi HumanoidRootPart që të <b>shtyn</b> "
	.. "në drejtimin e lëvizjes — njësoj si muri që të shtynte, por i kontrolluar nga slider-i. "
	.. "Prandaj duket si impuls fizik dhe jo si shpejtësi e modifikuar.", 62)

--============================================================
--  tab switching
--============================================================
local tabs = {
	{ id = "esp", label = "ESP", icon = "◆", page = espPage, title = "ESP", sub = "Visuals" },
	{ id = "players", label = "Players", icon = "●", page = playersPage, title = "Players", sub = "Movement" },
}

local activeTab = nil

local function selectTab(id)
	for _, t in ipairs(tabs) do
		local isActive = (t.id == id)
		t.page.Visible = isActive
		if isActive then
			activeTab = id
			pageTitle.Text = t.title
			pageSub.Text = t.sub
			TweenService:Create(t.btn, TWEEN, {
				BackgroundColor3 = G.accentDim,
			}):Play()
			TweenService:Create(t.iconLbl, TWEEN, { TextColor3 = G.accent }):Play()
			TweenService:Create(t.textLbl, TWEEN, { TextColor3 = G.text }):Play()
			TweenService:Create(t.bar, TWEEN, { BackgroundTransparency = 0 }):Play()
		else
			TweenService:Create(t.btn, TWEEN, {
				BackgroundColor3 = G.panel,
			}):Play()
			TweenService:Create(t.iconLbl, TWEEN, { TextColor3 = G.sub }):Play()
			TweenService:Create(t.textLbl, TWEEN, { TextColor3 = G.sub }):Play()
			TweenService:Create(t.bar, TWEEN, { BackgroundTransparency = 1 }):Play()
		end
	end
end

for _, t in ipairs(tabs) do
	local btn = Instance.new("TextButton")
	btn.Parent = tabHolder
	btn.Name = "Tab_" .. t.id
	btn.Size = UDim2.new(1, 0, 0, 32)
	btn.BackgroundColor3 = G.panel
	btn.BackgroundTransparency = 0.15
	btn.BorderSizePixel = 0
	btn.Text = ""
	btn.AutoButtonColor = false
	btn.ZIndex = 14
	corner(btn, 8)
	t.btn = btn

	local bar = frame({
		Parent = btn,
		Size = UDim2.fromOffset(3, 16),
		Position = UDim2.new(0, 0, 0.5, 0),
		AnchorPoint = Vector2.new(0, 0.5),
		BackgroundColor3 = G.accent,
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ZIndex = 15,
	})
	corner(bar, 2)
	t.bar = bar

	local iconLbl = label({
		Parent = btn,
		Position = UDim2.fromOffset(14, 0),
		Size = UDim2.fromOffset(16, 32),
		Text = t.icon,
		TextSize = 11,
		TextColor3 = G.sub,
		ZIndex = 15,
	})
	t.iconLbl = iconLbl

	local textLbl = label({
		Parent = btn,
		Position = UDim2.fromOffset(34, 0),
		Size = UDim2.new(1, -40, 0, 32),
		Text = t.label,
		TextSize = 13,
		TextColor3 = G.sub,
		ZIndex = 15,
	})
	t.textLbl = textLbl

	btn.MouseEnter:Connect(function()
		if activeTab ~= t.id then
			TweenService:Create(btn, TWEEN, { BackgroundColor3 = G.row }):Play()
			TweenService:Create(textLbl, TWEEN, { TextColor3 = G.text }):Play()
		end
	end)
	btn.MouseLeave:Connect(function()
		if activeTab ~= t.id then
			TweenService:Create(btn, TWEEN, { BackgroundColor3 = G.panel }):Play()
			TweenService:Create(textLbl, TWEEN, { TextColor3 = G.sub }):Play()
		end
	end)
	btn.MouseButton1Click:Connect(function() selectTab(t.id) end)
end

selectTab("esp")

--============================================================
--  window open / close + drag
--============================================================
local opened = true

local function setOpen(v)
	opened = v
	if v then
		win.Visible = true
		shadow.Visible = true
		uiScale.Scale = 0.94
		TweenService:Create(uiScale, TweenInfo.new(0.18, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
	else
		TweenService:Create(uiScale, TweenInfo.new(0.12), { Scale = 0.94 }):Play()
		task.delay(0.12, function()
			if not opened then
				win.Visible = false
				shadow.Visible = false
			end
		end)
	end
end

closeBtn.MouseEnter:Connect(function()
	TweenService:Create(closeBtn, TWEEN, { BackgroundColor3 = Color3.fromRGB(58, 30, 34) }):Play()
	TweenService:Create(closeBtn, TWEEN, { TextColor3 = Color3.fromRGB(255, 120, 120) }):Play()
end)
closeBtn.MouseLeave:Connect(function()
	TweenService:Create(closeBtn, TWEEN, { BackgroundColor3 = G.row }):Play()
	TweenService:Create(closeBtn, TWEEN, { TextColor3 = G.sub }):Play()
end)
closeBtn.MouseButton1Click:Connect(function() setOpen(false) end)

local function makeDraggable(handle)
	local dragging, dragStart, startPos

	handle.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1
			or input.UserInputType == Enum.UserInputType.Touch then
			dragging = true
			dragStart = input.Position
			startPos = win.Position
			input.Changed:Connect(function()
				if input.UserInputState == Enum.UserInputState.End then
					dragging = false
				end
			end)
		end
	end)

	local conn = UIS.InputChanged:Connect(function(input)
		if not dragging then return end
		if input.UserInputType == Enum.UserInputType.MouseMovement
			or input.UserInputType == Enum.UserInputType.Touch then
			local delta = input.Position - dragStart
			win.Position = UDim2.new(
				startPos.X.Scale, startPos.X.Offset + delta.X,
				startPos.Y.Scale, startPos.Y.Offset + delta.Y
			)
			shadow.Position = win.Position
		end
	end)
	onCleanup(function() conn:Disconnect() end)
end

makeDraggable(logo)
makeDraggable(header)

-- keep shadow glued to the window
local shadowConn = RunService.RenderStepped:Connect(function()
	if shadow.Position ~= win.Position then
		shadow.Position = win.Position
	end
end)
onCleanup(function() shadowConn:Disconnect() end)

-- keybind
local keyConn = UIS.InputBegan:Connect(function(input, gpe)
	if gpe then return end
	if input.KeyCode == Enum.KeyCode.Insert then
		setOpen(not opened)
	end
end)
onCleanup(function() keyConn:Disconnect() end)

--============================================================
--  ESP engine (Drawing)
--============================================================
local FONT = 0
if Drawing and Drawing.Fonts then
	FONT = Drawing.Fonts.Plex or Drawing.Fonts.UI or 0
end

local function newLine()
	local l = Drawing.new("Line")
	l.Thickness = 1
	l.Transparency = 1
	l.Visible = false
	return l
end

local function newText(size)
	local t = Drawing.new("Text")
	t.Size = size
	t.Center = true
	t.Outline = true
	t.Font = FONT
	t.Visible = false
	return t
end

local function createSet()
	return {
		box     = { newLine(), newLine(), newLine(), newLine() },
		hpBg    = newLine(),
		hpFill  = newLine(),
		name    = newText(13),
		dist    = newText(11),
		tracer  = newLine(),
	}
end

local function removeSet(s)
	if not s then return end
	pcall(function()
		for _, l in ipairs(s.box) do l:Remove() end
		s.hpBg:Remove(); s.hpFill:Remove()
		s.name:Remove(); s.dist:Remove()
		s.tracer:Remove()
	end)
end

local function hideSet(s)
	for _, l in ipairs(s.box) do l.Visible = false end
	s.hpBg.Visible = false
	s.hpFill.Visible = false
	s.name.Visible = false
	s.dist.Visible = false
	s.tracer.Visible = false
end

local espSets = {}
getgenv().NovaEspSets = espSets
onCleanup(function() getgenv().NovaEspSets = nil end)

local function teamColorOf(plr)
	local ok, color = pcall(function() return plr.TeamColor.Color end)
	if ok and color then return color end
	return Color3.fromRGB(235, 235, 240)
end

local function hpColor(frac)
	if frac > 0.5 then
		return Color3.fromRGB(255, 210, 90):Lerp(Color3.fromRGB(86, 220, 140), (frac - 0.5) * 2)
	end
	return Color3.fromRGB(255, 80, 80):Lerp(Color3.fromRGB(255, 210, 90), frac * 2)
end

local function segment(line, from, to, color, thickness)
	line.From = from
	line.To = to
	line.Color = color
	line.Thickness = thickness or 1
	line.Visible = true
end

local function renderPlayer(plr, set)
	local cam = workspace.CurrentCamera
	local char = plr.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local root = char and char:FindFirstChild("HumanoidRootPart")
	local head = char and char:FindFirstChild("Head")

	if not (cam and hum and root and head) or hum.Health <= 0 then
		hideSet(set)
		return
	end

	local dist = (cam.CFrame.Position - root.Position).Magnitude
	if dist > Cfg.esp.maxDist then
		hideSet(set)
		return
	end

	local topWorld = head.Position + Vector3.new(0, 0.55, 0)
	local botWorld = root.Position - Vector3.new(0, root.Size.Y * 0.5, 0)

	local t, b = cam:WorldToViewportPoint(topWorld), cam:WorldToViewportPoint(botWorld)
	if t.Z <= 0 or b.Z <= 0 then
		hideSet(set)
		return
	end

	local h = b.Y - t.Y
	if h < 6 or h > 4000 then
		hideSet(set)
		return
	end

	local w = h * 0.58
	local x = t.X - w * 0.5
	local y = t.Y
	local color = teamColorOf(plr)

	if Cfg.esp.box then
		segment(set.box[1], Vector2.new(x, y), Vector2.new(x, y + h), color, 1)
		segment(set.box[2], Vector2.new(x, y), Vector2.new(x + w, y), color, 1)
		segment(set.box[3], Vector2.new(x + w, y), Vector2.new(x + w, y + h), color, 1)
		segment(set.box[4], Vector2.new(x, y + h), Vector2.new(x + w, y + h), color, 1)
	else
		for _, l in ipairs(set.box) do l.Visible = false end
	end

	if Cfg.esp.health then
		local frac = math.clamp(hum.Health / math.max(hum.MaxHealth, 1), 0, 1)
		local hx = x - 6
		segment(set.hpBg, Vector2.new(hx, y), Vector2.new(hx, y + h), Color3.new(0, 0, 0), 3)
		segment(set.hpFill, Vector2.new(hx, y + h * (1 - frac)), Vector2.new(hx, y + h), hpColor(frac), 3)
	else
		set.hpBg.Visible = false
		set.hpFill.Visible = false
	end

	if Cfg.esp.name then
		set.name.Text = plr.Name
		set.name.Color = color
		set.name.Position = Vector2.new(x + w * 0.5, y - 16)
		set.name.Visible = true
	else
		set.name.Visible = false
	end

	if Cfg.esp.distance then
		set.dist.Text = math.floor(dist + 0.5) .. "m"
		set.dist.Color = Color3.fromRGB(220, 220, 232)
		set.dist.Position = Vector2.new(x + w * 0.5, y + h + 3)
		set.dist.Visible = true
	else
		set.dist.Visible = false
	end

	if Cfg.esp.tracer then
		local vp = cam.ViewportSize
		segment(set.tracer, Vector2.new(vp.X * 0.5, vp.Y - 2), Vector2.new(x + w * 0.5, y + h), color, 1)
	else
		set.tracer.Visible = false
	end
end

local espConn = RunService.RenderStepped:Connect(function()
	if not Cfg.esp.enabled then
		for _, s in pairs(espSets) do hideSet(s) end
		return
	end
	for _, plr in ipairs(Players:GetPlayers()) do
		if plr ~= LP then
			local set = espSets[plr]
			if not set then
				set = createSet()
				espSets[plr] = set
			end
			renderPlayer(plr, set)
		end
	end
end)
onCleanup(function() espConn:Disconnect() end)

local leaveConn = Players.PlayerRemoving:Connect(function(plr)
	local set = espSets[plr]
	if set then
		removeSet(set)
		espSets[plr] = nil
	end
end)
onCleanup(function() leaveConn:Disconnect() end)

onCleanup(function()
	for _, s in pairs(espSets) do removeSet(s) end
	espSets = {}
end)

--============================================================
--  infinite jump
--============================================================
local jumpConn = UIS.JumpRequest:Connect(function()
	if not Cfg.infJump then return end
	local char = LP.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if hum and hum.Health > 0 then
		hum:ChangeState(Enum.HumanoidStateType.Jumping)
	end
end)
onCleanup(function() jumpConn:Disconnect() end)

--============================================================
--  physics speed  (constraint, jo WalkSpeed)
--============================================================
local mover = nil
local moverChar = nil

local MOVER_CLASS = "BodyVelocity"
do
	local ok, test = pcall(Instance.new, "BodyVelocity")
	if not ok or not test then MOVER_CLASS = "LinearVelocity" end
end

destroyMover = function()
	if mover then
		pcall(function() mover:Destroy() end)
		mover = nil
	end
	moverChar = nil
end
onCleanup(destroyMover)

local function ensureMover(hrp)
	if mover and mover.Parent == hrp then return mover end
	destroyMover()

	if MOVER_CLASS == "BodyVelocity" then
		local bv = Instance.new("BodyVelocity")
		bv.Name = "NovaMover"
		bv.P = 5200
		bv.MaxForce = Vector3.new(1e5, 0, 1e5)   -- Y = 0 → graviteti nuk preket
		bv.Velocity = Vector3.zero
		bv.Parent = hrp
		mover = bv
	else
		local att = Instance.new("Attachment")
		att.Name = "NovaMoverAtt"
		att.Parent = hrp

		local lv = Instance.new("LinearVelocity")
		lv.Name = "NovaMover"
		lv.Attachment0 = att
		lv.VelocityConstraintMode = Enum.VelocityConstraintMode.Vector
		lv.ForceLimitMode = Enum.ForceLimitMode.MaxMagnitude
		lv.MaxForce = 1e5
		lv.VectorVelocity = Vector3.zero
		lv.Parent = hrp
		mover = lv
	end

	moverChar = hrp.Parent
	return mover
end

local function setMoverVelocity(v)
	if not mover then return end
	if MOVER_CLASS == "BodyVelocity" then
		mover.Velocity = v
	else
		mover.VectorVelocity = v
	end
end

-- speed FX
local fxParts = {}

destroyFX = function()
	for _, o in ipairs(fxParts) do pcall(function() o:Destroy() end) end
	fxParts = {}
end
onCleanup(destroyFX)

local function ensureFX(hrp)
	if #fxParts > 0 and fxParts[1] and fxParts[1].Parent and fxParts[1].Parent.Parent == hrp then
		return fxParts
	end
	destroyFX()

	local att = Instance.new("Attachment")
	att.Name = "NovaFX"
	att.Position = Vector3.new(0, -2.2, 0)
	att.Parent = hrp

	local em = Instance.new("ParticleEmitter")
	em.Name = "NovaTrail"
	em.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	em.Color = ColorSequence.new(G.accent)
	em.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.45),
		NumberSequenceKeypoint.new(1, 0),
	})
	em.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.55),
		NumberSequenceKeypoint.new(1, 1),
	})
	em.Lifetime = NumberRange.new(0.25, 0.45)
	em.Rate = 0
	em.Speed = NumberRange.new(0, 1)
	em.SpreadAngle = Vector2.new(35, 35)
	em.LightEmission = 0.6
	em.Parent = att

	fxParts = { em, att }
	return fxParts
end

local speedConn = RunService.RenderStepped:Connect(function()
	if not Cfg.speed.enabled then
		if mover then destroyMover() end
		if #fxParts > 0 then destroyFX() end
		return
	end

	local char = LP.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local hrp = char and char:FindFirstChild("HumanoidRootPart")

	if not (hum and hrp) or hum.Health <= 0 or hum.Sit then
		if mover then destroyMover() end
		if #fxParts > 0 then destroyFX() end
		return
	end

	local bv = ensureMover(hrp)
	if not bv then return end

	local move = hum.MoveDirection
	local target = Vector3.zero
	local moving = move.Magnitude > 0.05

	if moving then
		local dir = Vector3.new(move.X, 0, move.Z)
		if dir.Magnitude > 0.01 then
			dir = dir.Unit
			target = dir * Cfg.speed.value
		end
	end

	setMoverVelocity(target)

	-- trail
	if Cfg.speed.fx then
		local parts = ensureFX(hrp)
		local em = parts[1]
		if em then
			local speedNow = hrp.AssemblyLinearVelocity.Magnitude
			em.Rate = (moving and speedNow > 12) and math.clamp(speedNow * 0.9, 0, 70) or 0
		end
	elseif #fxParts > 0 then
		destroyFX()
	end
end)
onCleanup(function() speedConn:Disconnect() end)

-- reset mover on respawn
local charConn = LP.CharacterAdded:Connect(function()
	destroyMover()
	destroyFX()
end)
onCleanup(function() charConn:Disconnect() end)

--============================================================
--  start
--============================================================
setOpen(true)

-- API e vogël për kontroll nga jashtë (testim / keybind-e)
getgenv().NovaSelectTab = selectTab
getgenv().NovaCfg = Cfg
getgenv().NovaOpen = setOpen
onCleanup(function()
	getgenv().NovaSelectTab = nil
	getgenv().NovaCfg = nil
	getgenv().NovaOpen = nil
end)

if type(STATE) == "table" and type(STATE.onCleanup) == "function" then
	pcall(STATE.onCleanup, runCleanup)
end

print("[nova] ngarkuar — INSERT për menunë")
