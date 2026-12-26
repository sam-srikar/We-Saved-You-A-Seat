-- Swaps a real door for one painted flat on the wall, and puts the real one back.
-- Each painted door is a model in ReplicatedStorage.SceneProps named "Painted" + the door's name.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Hallway = workspace:WaitForChild("House"):WaitForChild("Hallway")
local Props = ReplicatedStorage:WaitForChild("SceneProps")

local PaintedDoors = {}
local swapped = {}

function PaintedDoors.paint(name: string)
	if swapped[name] then
		return
	end
	local real = Hallway:WaitForChild(name)
	local painted = Props:WaitForChild("Painted" .. name):Clone()
	painted.Parent = Hallway
	real.Parent = nil
	swapped[name] = { real = real, painted = painted }
end

function PaintedDoors.reset()
	for name, pair in swapped do
		pair.painted:Destroy()
		pair.real.Parent = Hallway
		swapped[name] = nil
	end
end

return PaintedDoors
