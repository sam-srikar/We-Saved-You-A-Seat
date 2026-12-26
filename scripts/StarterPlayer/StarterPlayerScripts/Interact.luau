-- Looking at something and using it: E, click, X on a controller, or a tap on the goal.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local context = ReplicatedStorage:WaitForChild("Inputs"):WaitForChild("SpotContext") :: InputContext
local use = context:WaitForChild("Use") :: InputAction

local Interact = {}
local pressed = false

use.Pressed:Connect(function()
	pressed = true
end)

function Interact.start()
	pressed = false
	context.Enabled = true
end

function Interact.stop()
	context.Enabled = false
	pressed = false
end

-- True once for each press since the last time this was asked.
function Interact.used(): boolean
	local was = pressed
	pressed = false
	return was
end

-- Of a list of { at = position, reach = studs, ... }, the one nearest the middle of the view.
function Interact.focus(things, aim: number)
	local view = workspace.CurrentCamera.CFrame
	local best, bestAngle = nil, math.rad(aim)
	for _, thing in things do
		local to = thing.at - view.Position
		if to.Magnitude <= thing.reach then
			local angle = math.acos(math.clamp(view.LookVector:Dot(to.Unit), -1, 1))
			if angle < bestAngle then
				best, bestAngle = thing, angle
			end
		end
	end
	return best
end

return Interact
