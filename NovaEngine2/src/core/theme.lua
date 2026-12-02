--============================================================
--  nova · theme
--  every colour / font / tween used by the ui
--============================================================

return {
	bg        = Color3.fromRGB(13, 13, 16),
	panel     = Color3.fromRGB(18, 18, 22),
	row       = Color3.fromRGB(26, 26, 31),
	rowHover  = Color3.fromRGB(33, 33, 39),
	track     = Color3.fromRGB(49, 49, 58),
	stroke    = Color3.fromRGB(52, 52, 62),
	text      = Color3.fromRGB(238, 238, 244),
	sub       = Color3.fromRGB(134, 134, 150),
	accent    = Color3.fromRGB(86, 132, 255),
	accentDim = Color3.fromRGB(30, 40, 62),
	good      = Color3.fromRGB(86, 220, 140),
	danger    = Color3.fromRGB(255, 92, 92),

	font      = Enum.Font.GothamMedium,
	fontBold  = Enum.Font.GothamBold,
	tween     = TweenInfo.new(0.16, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
}
