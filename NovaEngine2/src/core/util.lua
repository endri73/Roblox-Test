--============================================================
--  nova · util
--  tiny instance helpers shared by every module
--============================================================

local Theme = ...

local U = {}

function U.apply(instance, props)
	if props then
		for k, v in pairs(props) do
			if k ~= "Parent" then
				instance[k] = v
			end
		end
		if props.Parent then
			instance.Parent = props.Parent
		end
	end
	return instance
end

function U.frame(props)
	return U.apply(Instance.new("Frame"), props)
end

function U.label(props)
	local text = Instance.new("TextLabel")
	text.BackgroundTransparency = 1
	text.Font = Theme.font
	text.TextSize = 13
	text.TextColor3 = Theme.text
	text.TextXAlignment = Enum.TextXAlignment.Left
	text.TextYAlignment = Enum.TextYAlignment.Center
	text.RichText = true
	return U.apply(text, props)
end

function U.corner(instance, radius)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, radius or 8)
	corner.Parent = instance
	return corner
end

function U.stroke(instance, color, transparency, thickness)
	local stroke = Instance.new("UIStroke")
	stroke.Color = color or Theme.stroke
	stroke.Transparency = transparency or 0.2
	stroke.Thickness = thickness or 1
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Parent = instance
	return stroke
end

function U.list(parent, padding)
	local layout = Instance.new("UIListLayout")
	layout.Padding = UDim.new(0, padding or 6)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = parent
	return layout
end

function U.hlist(parent, padding)
	local layout = Instance.new("UIListLayout")
	layout.FillDirection = Enum.FillDirection.Horizontal
	layout.Padding = UDim.new(0, padding or 6)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = parent
	return layout
end

function U.nextOrder(parent)
	local count = 0
	for _, child in ipairs(parent:GetChildren()) do
		if child:IsA("GuiObject") then
			count += 1
		end
	end
	return count
end

function U.round(value)
	return math.floor(value + 0.5)
end

function U.notify(title, text, duration)
	pcall(function()
		game:GetService("StarterGui"):SetCore("SendNotification", {
			Title = title,
			Text = text,
			Duration = duration or 5,
		})
	end)
end

return U
