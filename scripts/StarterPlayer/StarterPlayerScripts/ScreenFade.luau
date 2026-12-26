-- Fades the whole view to black and back.
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")

local ScreenFade = {}
local tween: Tween? = nil

local function to(transparency: number, duration: number)
	local black = Players.LocalPlayer:WaitForChild("PlayerGui"):WaitForChild("ScreenFade"):WaitForChild("Black") :: Frame
	if tween then
		tween:Cancel()
		tween = nil
	end
	if duration <= 0 then
		black.BackgroundTransparency = transparency
		return
	end
	tween = TweenService:Create(black, TweenInfo.new(duration, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut), {
		BackgroundTransparency = transparency,
	})
	tween:Play()
end

function ScreenFade.black(duration: number?)
	to(0, duration or 0)
end

function ScreenFade.clear(duration: number?)
	to(1, duration or 0)
end

return ScreenFade
