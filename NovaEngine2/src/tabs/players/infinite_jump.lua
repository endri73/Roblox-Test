--============================================================
--  nova · players / infinite jump
--============================================================

local ctx = ...
local Config = ctx.config

local Players = game:GetService("Players")
local UIS = game:GetService("UserInputService")
local LP = Players.LocalPlayer

local InfiniteJump = {}

function InfiniteJump.attach(section)
	section:toggle({
		text = "Infinite Jump",
		sub = "Jump again while already in the air",
		default = Config.players.infiniteJump,
		callback = function(value)
			Config.players.infiniteJump = value
		end,
	})
end

local connection = UIS.JumpRequest:Connect(function()
	if not Config.players.infiniteJump then
		return
	end

	local char = LP.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if hum and hum.Health > 0 then
		hum:ChangeState(Enum.HumanoidStateType.Jumping)
	end
end)

ctx.onCleanup(function()
	connection:Disconnect()
end)

return InfiniteJump
