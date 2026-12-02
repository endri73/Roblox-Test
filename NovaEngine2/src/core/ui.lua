--============================================================
--  nova · ui
--  custom window: sidebar tabs, toggles, sliders
--============================================================

local Theme, U = ...

local Players      = game:GetService("Players")
local UIS          = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")

local TWEEN = Theme.tween
local UI = {}

-- every connection made by this module, so a reload can drop them
local connections = {}

local function keep(connection)
	connections[#connections + 1] = connection
	return connection
end

function UI.cleanup()
	for _, connection in ipairs(connections) do
		pcall(function()
			connection:Disconnect()
		end)
	end
	connections = {}
end

--==============================================================
--  elements
--==============================================================
local function newRow(parent, height)
	local row = U.frame({
		Parent = parent,
		Size = UDim2.new(1, 0, 0, height or 44),
		BackgroundColor3 = Theme.row,
		BackgroundTransparency = 0.1,
		BorderSizePixel = 0,
		Active = true,
		ZIndex = 12,
	})
	U.corner(row, 9)
	row.LayoutOrder = U.nextOrder(parent)

	row.MouseEnter:Connect(function()
		TweenService:Create(row, TWEEN, { BackgroundColor3 = Theme.rowHover }):Play()
	end)
	row.MouseLeave:Connect(function()
		TweenService:Create(row, TWEEN, { BackgroundColor3 = Theme.row }):Play()
	end)

	return row
end

local function buildToggle(parent, opts)
	local hasSub = opts.sub ~= nil
	local row = newRow(parent, hasSub and 52 or 44)

	U.label({
		Parent = row,
		Position = UDim2.fromOffset(12, hasSub and 8 or 0),
		Size = UDim2.new(1, -74, 0, hasSub and 20 or 44),
		Text = opts.text,
		ZIndex = 13,
	})

	if hasSub then
		U.label({
			Parent = row,
			Position = UDim2.fromOffset(12, 26),
			Size = UDim2.new(1, -74, 0, 16),
			Text = opts.sub,
			TextSize = 10,
			TextColor3 = Theme.sub,
			ZIndex = 13,
		})
	end

	local pill = U.frame({
		Parent = row,
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -12, 0.5, 0),
		Size = UDim2.fromOffset(38, 21),
		BackgroundColor3 = Theme.track,
		BorderSizePixel = 0,
		ZIndex = 13,
	})
	U.corner(pill, 11)

	local knob = U.frame({
		Parent = pill,
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, 2, 0.5, 0),
		Size = UDim2.fromOffset(17, 17),
		BackgroundColor3 = Color3.fromRGB(225, 227, 235),
		BorderSizePixel = 0,
		ZIndex = 14,
	})
	U.corner(knob, 9)

	local on = opts.default and true or false

	local function render(animate)
		local info = animate and TWEEN or TweenInfo.new(0)
		TweenService:Create(pill, info, {
			BackgroundColor3 = on and Theme.accent or Theme.track,
		}):Play()
		TweenService:Create(knob, info, {
			Position = on and UDim2.new(1, -19, 0.5, 0) or UDim2.new(0, 2, 0.5, 0),
			BackgroundColor3 = on and Color3.new(1, 1, 1) or Color3.fromRGB(225, 227, 235),
		}):Play()
	end
	render(false)

	local function set(value, fire)
		on = value and true or false
		render(true)
		if fire and opts.callback then
			opts.callback(on)
		end
	end

	row.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1
			or input.UserInputType == Enum.UserInputType.Touch then
			set(not on, true)
		end
	end)

	return { set = set, row = row }
end

local function buildSlider(parent, opts)
	local row = newRow(parent, 58)

	U.label({
		Parent = row,
		Position = UDim2.fromOffset(12, 8),
		Size = UDim2.new(1, -100, 0, 18),
		Text = opts.text,
		ZIndex = 13,
	})

	if opts.sub then
		U.label({
			Parent = row,
			Position = UDim2.fromOffset(12, 25),
			Size = UDim2.new(1, -100, 0, 14),
			Text = opts.sub,
			TextSize = 10,
			TextColor3 = Theme.sub,
			ZIndex = 13,
		})
	end

	local valueLbl = U.label({
		Parent = row,
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -12, 0, 9),
		Size = UDim2.fromOffset(64, 18),
		Text = "",
		TextSize = 12,
		TextColor3 = Theme.accent,
		TextXAlignment = Enum.TextXAlignment.Right,
		ZIndex = 13,
	})

	local track = U.frame({
		Parent = row,
		Position = UDim2.fromOffset(12, 42),
		Size = UDim2.new(1, -24, 0, 4),
		BackgroundColor3 = Theme.track,
		BorderSizePixel = 0,
		ZIndex = 13,
	})
	U.corner(track, 2)

	local fill = U.frame({
		Parent = track,
		Size = UDim2.fromScale(0, 1),
		BackgroundColor3 = Theme.accent,
		BorderSizePixel = 0,
		ZIndex = 14,
	})
	U.corner(fill, 2)

	local knob = U.frame({
		Parent = track,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0, 0, 0.5, 0),
		Size = UDim2.fromOffset(12, 12),
		BackgroundColor3 = Color3.new(1, 1, 1),
		BorderSizePixel = 0,
		ZIndex = 15,
	})
	U.corner(knob, 6)

	local grab = U.frame({
		Parent = row,
		Position = UDim2.fromOffset(12, 30),
		Size = UDim2.new(1, -24, 0, 24),
		BackgroundTransparency = 1,
		Active = true,
		ZIndex = 16,
	})

	local minV = opts.min or 0
	local maxV = opts.max or 100
	local value = opts.default or minV

	local function format(v)
		if opts.format then
			return opts.format(v)
		end
		return tostring(U.round(v))
	end

	local function apply(v, fire)
		value = math.clamp(v, minV, maxV)
		local frac = (value - minV) / (maxV - minV)
		fill.Size = UDim2.fromScale(frac, 1)
		knob.Position = UDim2.new(frac, 0, 0.5, 0)
		valueLbl.Text = format(value)
		if fire and opts.callback then
			opts.callback(value)
		end
	end
	apply(value, false)

	local dragging = false
	local function fromX(px)
		local absX = track.AbsolutePosition.X
		local width = math.max(track.AbsoluteSize.X, 1)
		return minV + ((px - absX) / width) * (maxV - minV)
	end

	grab.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1
			or input.UserInputType == Enum.UserInputType.Touch then
			dragging = true
			apply(fromX(input.Position.X), true)
		end
	end)

	keep(UIS.InputChanged:Connect(function(input)
		if not dragging then return end
		if input.UserInputType == Enum.UserInputType.MouseMovement
			or input.UserInputType == Enum.UserInputType.Touch then
			apply(fromX(input.Position.X), true)
		end
	end))

	keep(UIS.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1
			or input.UserInputType == Enum.UserInputType.Touch then
			dragging = false
		end
	end))

	return { set = function(v) apply(v, false) end, row = row }
end

--==============================================================
--  pick-one buttons (used by the tracer start control)
--==============================================================
local function buildButtons(parent, opts)
	local hasSub = opts.sub ~= nil
	local row = newRow(parent, hasSub and 84 or 66)

	U.label({
		Parent = row,
		Position = UDim2.fromOffset(12, 8),
		Size = UDim2.new(1, -24, 0, 18),
		Text = opts.text,
		ZIndex = 13,
	})

	if hasSub then
		U.label({
			Parent = row,
			Position = UDim2.fromOffset(12, 26),
			Size = UDim2.new(1, -24, 0, 14),
			Text = opts.sub,
			TextSize = 10,
			TextColor3 = Theme.sub,
			ZIndex = 13,
		})
	end

	local holder = U.frame({
		Parent = row,
		Position = UDim2.fromOffset(12, hasSub and 48 or 34),
		Size = UDim2.new(1, -24, 0, 26),
		BackgroundTransparency = 1,
		ZIndex = 13,
	})
	U.hlist(holder, 6)

	local options = opts.options or {}
	local count = math.max(#options, 1)
	local padding = 6
	local width = UDim2.new(1 / count, -((count - 1) * padding) / count, 1, 0)

	local buttons = {}
	local value = opts.default or options[1]

	local function render()
		for choice, btn in pairs(buttons) do
			local on = (choice == value)
			TweenService:Create(btn, TWEEN, {
				BackgroundColor3 = on and Theme.accent or Theme.track,
			}):Play()
			TweenService:Create(btn, TWEEN, {
				TextColor3 = on and Color3.new(1, 1, 1) or Theme.sub,
			}):Play()
		end
	end

	for _, choice in ipairs(options) do
		local btn = Instance.new("TextButton")
		btn.Parent = holder
		btn.Size = width
		btn.BackgroundColor3 = Theme.track
		btn.BorderSizePixel = 0
		btn.Text = choice
		btn.Font = Theme.fontBold
		btn.TextSize = 11
		btn.TextColor3 = Theme.sub
		btn.AutoButtonColor = false
		btn.ZIndex = 14
		U.corner(btn, 7)

		btn.MouseButton1Click:Connect(function()
			value = choice
			render()
			if opts.callback then
				opts.callback(choice)
			end
		end)

		buttons[choice] = btn
	end

	render()

	return {
		row = row,
		set = function(choice)
			value = choice
			render()
		end,
	}
end

--==============================================================
--  section
--==============================================================
local function newSection(pageFrame, title)
	local holder = U.frame({
		Parent = pageFrame,
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
		ZIndex = 11,
	})
	holder.LayoutOrder = U.nextOrder(pageFrame)
	U.list(holder, 6)

	U.label({
		Parent = holder,
		Size = UDim2.new(1, 0, 0, 20),
		Text = string.upper(title),
		TextSize = 10,
		Font = Theme.fontBold,
		TextColor3 = Theme.sub,
		ZIndex = 12,
		LayoutOrder = -1,
	})

	local body = U.frame({
		Parent = holder,
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
		ZIndex = 11,
	})
	U.list(body, 6)
	body.LayoutOrder = 0

	local section = {}

	function section:toggle(opts)
		return buildToggle(body, opts)
	end

	function section:slider(opts)
		return buildSlider(body, opts)
	end

	function section:buttons(opts)
		return buildButtons(body, opts)
	end

	function section:text(text, height)
		local lbl = U.label({
			Parent = body,
			Size = UDim2.new(1, -8, 0, height or 34),
			Text = text,
			TextSize = 11,
			TextColor3 = Theme.sub,
			TextWrapped = true,
			TextYAlignment = Enum.TextYAlignment.Top,
			ZIndex = 12,
		})
		lbl.LayoutOrder = U.nextOrder(body)
		return lbl
	end

	function section:divider(height)
		local spacer = U.frame({
			Parent = body,
			Size = UDim2.new(1, 0, 0, height or 2),
			BackgroundTransparency = 1,
			ZIndex = 11,
		})
		spacer.LayoutOrder = U.nextOrder(body)
		return spacer
	end

	return section
end

--==============================================================
--  page
--==============================================================
local function newPage(parent)
	local scroller = Instance.new("ScrollingFrame")
	scroller.Parent = parent
	scroller.Size = UDim2.fromScale(1, 1)
	scroller.BackgroundTransparency = 1
	scroller.BorderSizePixel = 0
	scroller.ScrollBarThickness = 2
	scroller.ScrollBarImageColor3 = Theme.stroke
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

	U.list(scroller, 10)

	local page = { frame = scroller }

	function page:section(title)
		return newSection(scroller, title)
	end

	return page
end

--==============================================================
--  window
--==============================================================
function UI.newWindow(opts)
	opts = opts or {}

	local title    = opts.title or "Nova"
	local subtitle = opts.subtitle or "v2.0"
	local keybind  = opts.keybind or Enum.KeyCode.Insert
	local width    = opts.width or 548
	local height   = opts.height or 376

	local gui = Instance.new("ScreenGui")
	gui.Name = "NovaMenuGui"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.DisplayOrder = 99999
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling

	local host = (typeof(gethui) == "function" and gethui()) or game:GetService("CoreGui")
	gui.Parent = host

	-- shadow --------------------------------------------------
	local shadow = U.frame({
		Parent = gui,
		Name = "Shadow",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(width + 18, height + 18),
		BackgroundColor3 = Color3.new(0, 0, 0),
		BackgroundTransparency = 0.62,
		BorderSizePixel = 0,
		ZIndex = 8,
	})
	U.corner(shadow, 20)

	-- window --------------------------------------------------
	local win = U.frame({
		Parent = gui,
		Name = "Window",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(width, height),
		BackgroundColor3 = Theme.bg,
		BorderSizePixel = 0,
		ClipsDescendants = false,
		ZIndex = 10,
	})
	U.corner(win, 14)
	U.stroke(win, Theme.stroke, 0.35, 1)

	local grad = Instance.new("UIGradient")
	grad.Rotation = 90
	grad.Color = ColorSequence.new(Color3.fromRGB(255, 255, 255), Color3.fromRGB(210, 214, 255))
	grad.Transparency = NumberSequence.new(0)
	grad.Parent = win

	local uiScale = Instance.new("UIScale")
	uiScale.Scale = 1
	uiScale.Parent = win

	-- loading screen -----------------------------------------
	local loading = true

	local loadingRoot = U.frame({
		Parent = gui,
		Name = "Loading",
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Color3.new(0, 0, 0),
		BackgroundTransparency = 0.35,
		BorderSizePixel = 0,
		ZIndex = 500,
	})

	local loadCard = U.frame({
		Parent = loadingRoot,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(360, 176),
		BackgroundColor3 = Theme.bg,
		BorderSizePixel = 0,
		ZIndex = 501,
	})
	U.corner(loadCard, 16)
	U.stroke(loadCard, Theme.stroke, 0.25, 1)

	local loadMark = U.frame({
		Parent = loadCard,
		Position = UDim2.fromOffset(20, 20),
		Size = UDim2.fromOffset(26, 26),
		BackgroundColor3 = Theme.accent,
		BorderSizePixel = 0,
		ZIndex = 502,
	})
	U.corner(loadMark, 8)

	U.label({
		Parent = loadMark,
		Size = UDim2.fromScale(1, 1),
		Text = "N",
		TextSize = 15,
		Font = Theme.fontBold,
		TextColor3 = Color3.new(1, 1, 1),
		TextXAlignment = Enum.TextXAlignment.Center,
		ZIndex = 503,
	})

	U.label({
		Parent = loadCard,
		Position = UDim2.fromOffset(56, 17),
		Size = UDim2.fromOffset(160, 20),
		Text = title,
		TextSize = 15,
		Font = Theme.fontBold,
		ZIndex = 502,
	})

	U.label({
		Parent = loadCard,
		Position = UDim2.fromOffset(56, 34),
		Size = UDim2.fromOffset(180, 14),
		Text = "loading modules",
		TextSize = 10,
		TextColor3 = Theme.sub,
		RichText = false,
		ZIndex = 502,
	})

	local loadPct = U.label({
		Parent = loadCard,
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -20, 0, 16),
		Size = UDim2.fromOffset(90, 32),
		Text = "0%",
		TextSize = 22,
		Font = Theme.fontBold,
		TextColor3 = Theme.accent,
		TextXAlignment = Enum.TextXAlignment.Right,
		ZIndex = 502,
	})

	local loadStatus = U.label({
		Parent = loadCard,
		Position = UDim2.fromOffset(20, 76),
		Size = UDim2.new(1, -40, 0, 16),
		Text = "starting",
		TextSize = 10,
		TextColor3 = Theme.sub,
		RichText = false,
		ZIndex = 502,
	})

	local loadTrack = U.frame({
		Parent = loadCard,
		Position = UDim2.fromOffset(20, 106),
		Size = UDim2.new(1, -40, 0, 6),
		BackgroundColor3 = Theme.track,
		BorderSizePixel = 0,
		ZIndex = 502,
	})
	U.corner(loadTrack, 3)

	local loadFill = U.frame({
		Parent = loadTrack,
		Size = UDim2.fromScale(0, 1),
		BackgroundColor3 = Theme.accent,
		BorderSizePixel = 0,
		ZIndex = 503,
	})
	U.corner(loadFill, 3)

	U.label({
		Parent = loadCard,
		Position = UDim2.fromOffset(20, 124),
		Size = UDim2.new(1, -40, 0, 14),
		Text = "please wait - the menu opens when loading is done",
		TextSize = 10,
		TextColor3 = Theme.sub,
		RichText = false,
		ZIndex = 502,
	})

	local function setProgress(fraction, text)
		fraction = math.clamp(fraction or 0, 0, 1)
		loadFill.Size = UDim2.fromScale(fraction, 1)
		loadPct.Text = tostring(math.floor(fraction * 100 + 0.5)) .. "%"
		if text then
			loadStatus.Text = text
		end
	end
	setProgress(0, "starting")

	-- sidebar -------------------------------------------------
	local sidebar = U.frame({
		Parent = win,
		Name = "Sidebar",
		Size = UDim2.new(0, 156, 1, 0),
		BackgroundColor3 = Theme.panel,
		BackgroundTransparency = 0.35,
		BorderSizePixel = 0,
		ZIndex = 11,
	})
	U.corner(sidebar, 14)

	U.frame({
		Parent = sidebar,
		Size = UDim2.new(0, 1, 1, -28),
		Position = UDim2.fromOffset(155, 14),
		BackgroundColor3 = Theme.stroke,
		BackgroundTransparency = 0.45,
		BorderSizePixel = 0,
		ZIndex = 12,
	})

	local logo = U.frame({
		Parent = sidebar,
		Name = "Logo",
		Size = UDim2.new(1, 0, 0, 68),
		BackgroundTransparency = 1,
		Active = true,
		ZIndex = 13,
	})

	local mark = U.frame({
		Parent = logo,
		Size = UDim2.fromOffset(26, 26),
		Position = UDim2.fromOffset(16, 18),
		BackgroundColor3 = Theme.accent,
		BorderSizePixel = 0,
		ZIndex = 14,
	})
	U.corner(mark, 8)

	U.label({
		Parent = mark,
		Size = UDim2.fromScale(1, 1),
		Text = "N",
		TextSize = 15,
		Font = Theme.fontBold,
		TextColor3 = Color3.new(1, 1, 1),
		TextXAlignment = Enum.TextXAlignment.Center,
		ZIndex = 15,
	})

	U.label({
		Parent = logo,
		Position = UDim2.fromOffset(50, 17),
		Size = UDim2.fromOffset(96, 18),
		Text = title,
		TextSize = 15,
		Font = Theme.fontBold,
		ZIndex = 15,
	})

	U.label({
		Parent = logo,
		Position = UDim2.fromOffset(50, 34),
		Size = UDim2.fromOffset(96, 14),
		Text = subtitle,
		TextSize = 10,
		TextColor3 = Theme.sub,
		ZIndex = 15,
	})

	local tabHolder = U.frame({
		Parent = sidebar,
		Position = UDim2.fromOffset(10, 78),
		Size = UDim2.new(1, -20, 1, -150),
		BackgroundTransparency = 1,
		ZIndex = 13,
	})
	U.list(tabHolder, 4)

	-- user card -----------------------------------------------
	local userCard = U.frame({
		Parent = sidebar,
		Position = UDim2.new(0, 10, 1, -58),
		Size = UDim2.new(1, -20, 0, 46),
		BackgroundColor3 = Theme.row,
		BackgroundTransparency = 0.25,
		BorderSizePixel = 0,
		ZIndex = 13,
	})
	U.corner(userCard, 9)

	local avatar = Instance.new("ImageLabel")
	avatar.Parent = userCard
	avatar.Size = UDim2.fromOffset(28, 28)
	avatar.Position = UDim2.fromOffset(9, 9)
	avatar.BackgroundColor3 = Theme.track
	avatar.BackgroundTransparency = 0.2
	avatar.BorderSizePixel = 0
	avatar.ZIndex = 14
	U.corner(avatar, 7)

	local localPlayer = Players.LocalPlayer

	U.label({
		Parent = userCard,
		Position = UDim2.fromOffset(45, 6),
		Size = UDim2.fromOffset(92, 16),
		Text = localPlayer.Name,
		TextSize = 12,
		RichText = false,
		TextTruncate = Enum.TextTruncate.AtEnd,
		ZIndex = 14,
	})

	local teamLbl = U.label({
		Parent = userCard,
		Position = UDim2.fromOffset(45, 22),
		Size = UDim2.fromOffset(92, 14),
		Text = "—",
		TextSize = 10,
		TextColor3 = Theme.sub,
		RichText = false,
		TextTruncate = Enum.TextTruncate.AtEnd,
		ZIndex = 14,
	})

	local function refreshUser()
		teamLbl.Text = (localPlayer.Team and localPlayer.Team.Name) or "—"
		task.spawn(function()
			local ok, image = pcall(function()
				return Players:GetUserThumbnailAsync(
					localPlayer.UserId,
					Enum.ThumbnailType.HeadShot,
					Enum.ThumbnailSize.Size48x48
				)
			end)
			if ok and image then
				avatar.Image = image
			end
		end)
	end
	refreshUser()
	keep(localPlayer.CharacterAdded:Connect(refreshUser))

	-- content -------------------------------------------------
	local content = U.frame({
		Parent = win,
		Position = UDim2.fromOffset(156, 0),
		Size = UDim2.new(1, -156, 1, 0),
		BackgroundTransparency = 1,
		ZIndex = 11,
	})

	local header = U.frame({
		Parent = content,
		Name = "Header",
		Size = UDim2.new(1, 0, 0, 54),
		BackgroundTransparency = 1,
		Active = true,
		ZIndex = 12,
	})

	local titleLbl = U.label({
		Parent = header,
		Position = UDim2.fromOffset(18, 14),
		Size = UDim2.fromOffset(240, 26),
		Text = "",
		TextSize = 16,
		Font = Theme.fontBold,
		ZIndex = 13,
	})

	local subLbl = U.label({
		Parent = header,
		Position = UDim2.fromOffset(18, 33),
		Size = UDim2.fromOffset(240, 14),
		Text = "",
		TextSize = 10,
		TextColor3 = Theme.sub,
		ZIndex = 13,
	})

	local closeBtn = Instance.new("TextButton")
	closeBtn.Parent = header
	closeBtn.Name = "Close"
	closeBtn.AnchorPoint = Vector2.new(1, 0)
	closeBtn.Position = UDim2.new(1, -16, 0, 12)
	closeBtn.Size = UDim2.fromOffset(28, 28)
	closeBtn.BackgroundColor3 = Theme.row
	closeBtn.BackgroundTransparency = 0.2
	closeBtn.BorderSizePixel = 0
	closeBtn.Text = "✕"
	closeBtn.Font = Theme.fontBold
	closeBtn.TextSize = 13
	closeBtn.TextColor3 = Theme.sub
	closeBtn.AutoButtonColor = false
	closeBtn.ZIndex = 14
	U.corner(closeBtn, 8)

	local pagesHolder = U.frame({
		Parent = content,
		Position = UDim2.fromOffset(0, 54),
		Size = UDim2.new(1, 0, 1, -54),
		BackgroundTransparency = 1,
		ZIndex = 11,
	})

	-- tabs ----------------------------------------------------
	local tabs = {}
	local activeId = nil
	local opened = true

	local function activate(id)
		for _, tab in ipairs(tabs) do
			local on = (tab.id == id)
			tab.page.frame.Visible = on
			if on then
				activeId = id
				titleLbl.Text = tab.title
				subLbl.Text = tab.subtitle
			end
			TweenService:Create(tab.btn, TWEEN, {
				BackgroundColor3 = on and Theme.accentDim or Theme.panel,
			}):Play()
			TweenService:Create(tab.icon, TWEEN, {
				TextColor3 = on and Theme.accent or Theme.sub,
			}):Play()
			TweenService:Create(tab.text, TWEEN, {
				TextColor3 = on and Theme.text or Theme.sub,
			}):Play()
			TweenService:Create(tab.bar, TWEEN, {
				BackgroundTransparency = on and 0 or 1,
			}):Play()
		end
	end

	local function setOpen(value)
		if loading and value then
			return
		end
		opened = value
		if value then
			win.Visible = true
			shadow.Visible = true
			uiScale.Scale = 0.94
			TweenService:Create(uiScale,
				TweenInfo.new(0.18, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
				{ Scale = 1 }):Play()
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

	-- loading reveal ----------------------------------------
	local function finishLoading()
		if not loading then
			return
		end

		setProgress(1, "ready")
		task.wait(0.22)

		local fade = TweenInfo.new(0.22, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
		for _, item in ipairs(loadingRoot:GetDescendants()) do
			if item:IsA("GuiObject") then
				TweenService:Create(item, fade, { BackgroundTransparency = 1 }):Play()
			end
			if item:IsA("TextLabel") then
				TweenService:Create(item, fade, { TextTransparency = 1 }):Play()
			end
			if item:IsA("UIStroke") then
				TweenService:Create(item, fade, { Transparency = 1 }):Play()
			end
		end
		TweenService:Create(loadingRoot, fade, { BackgroundTransparency = 1 }):Play()

		loading = false
		setOpen(true)

		task.delay(0.3, function()
			pcall(function()
				loadingRoot.Visible = false
			end)
		end)
	end

	local window = {
		gui = gui,
		frame = win,
	}

	function window:addTab(cfg)
		local page = newPage(pagesHolder)

		local btn = Instance.new("TextButton")
		btn.Parent = tabHolder
		btn.Name = "Tab_" .. cfg.id
		btn.Size = UDim2.new(1, 0, 0, 32)
		btn.BackgroundColor3 = Theme.panel
		btn.BackgroundTransparency = 0.15
		btn.BorderSizePixel = 0
		btn.Text = ""
		btn.AutoButtonColor = false
		btn.ZIndex = 14
		U.corner(btn, 8)

		local bar = U.frame({
			Parent = btn,
			Size = UDim2.fromOffset(3, 16),
			Position = UDim2.new(0, 0, 0.5, 0),
			AnchorPoint = Vector2.new(0, 0.5),
			BackgroundColor3 = Theme.accent,
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			ZIndex = 15,
		})
		U.corner(bar, 2)

		local icon = U.label({
			Parent = btn,
			Position = UDim2.fromOffset(14, 0),
			Size = UDim2.fromOffset(16, 32),
			Text = cfg.icon or "•",
			TextSize = 11,
			TextColor3 = Theme.sub,
			ZIndex = 15,
		})

		local text = U.label({
			Parent = btn,
			Position = UDim2.fromOffset(34, 0),
			Size = UDim2.new(1, -40, 0, 32),
			Text = cfg.label,
			TextSize = 13,
			TextColor3 = Theme.sub,
			ZIndex = 15,
		})

		btn.MouseEnter:Connect(function()
			if activeId ~= cfg.id then
				TweenService:Create(btn, TWEEN, { BackgroundColor3 = Theme.row }):Play()
				TweenService:Create(text, TWEEN, { TextColor3 = Theme.text }):Play()
			end
		end)
		btn.MouseLeave:Connect(function()
			if activeId ~= cfg.id then
				TweenService:Create(btn, TWEEN, { BackgroundColor3 = Theme.panel }):Play()
				TweenService:Create(text, TWEEN, { TextColor3 = Theme.sub }):Play()
			end
		end)
		btn.MouseButton1Click:Connect(function()
			activate(cfg.id)
		end)

		tabs[#tabs + 1] = {
			id = cfg.id,
			title = cfg.label,
			subtitle = cfg.subtitle or "",
			page = page,
			btn = btn,
			icon = icon,
			text = text,
			bar = bar,
		}

		if #tabs == 1 then
			activate(cfg.id)
		end

		return page
	end

	function window:select(id)
		activate(id)
	end

	function window:setOpen(value)
		setOpen(value)
	end

	function window:setProgress(fraction, text)
		setProgress(fraction, text)
	end

	function window:finishLoading()
		finishLoading()
	end

	function window:toggle()
		setOpen(not opened)
	end

	function window:destroy()
		gui:Destroy()
	end

	-- close button --------------------------------------------
	closeBtn.MouseEnter:Connect(function()
		TweenService:Create(closeBtn, TWEEN, { BackgroundColor3 = Color3.fromRGB(58, 30, 34) }):Play()
		TweenService:Create(closeBtn, TWEEN, { TextColor3 = Color3.fromRGB(255, 120, 120) }):Play()
	end)
	closeBtn.MouseLeave:Connect(function()
		TweenService:Create(closeBtn, TWEEN, { BackgroundColor3 = Theme.row }):Play()
		TweenService:Create(closeBtn, TWEEN, { TextColor3 = Theme.sub }):Play()
	end)
	closeBtn.MouseButton1Click:Connect(function()
		setOpen(false)
	end)

	-- dragging ------------------------------------------------
	local function makeDraggable(handle)
		local dragging = false
		local dragStart = nil
		local startPos = nil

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

		keep(UIS.InputChanged:Connect(function(input)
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
		end))
	end

	makeDraggable(logo)
	makeDraggable(header)

	-- keybind -------------------------------------------------
	keep(UIS.InputBegan:Connect(function(input, processed)
		if processed then return end
		if input.KeyCode == keybind then
			setOpen(not opened)
		end
	end))

	-- the window stays hidden until main.lua finishes loading
	win.Visible = false
	shadow.Visible = false
	opened = false

	return window
end

return UI
