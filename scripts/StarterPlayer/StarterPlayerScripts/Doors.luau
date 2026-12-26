-- Opens and closes the two doors that can move: the player's own and the kitchen's.
-- 1 is open the way the house was built, 0 is shut.
local RunService = game:GetService("RunService")

local Hallway = workspace:WaitForChild("House"):WaitForChild("Hallway")
local SWING = 95 -- degrees between open and shut

local Doors = {}
local doors = {}

for _, name in { "DoorPlayer", "DoorKitchen" } do
	local leaf = Hallway:WaitForChild(name):WaitForChild("Leaf") :: Model
	local slab = leaf:WaitForChild("Slab") :: BasePart
	doors[name] = {
		leaf = leaf,
		slab = slab,
		pivot = leaf:GetPivot(),
		hinge = CFrame.new((slab.CFrame * CFrame.new(-slab.Size.X / 2, 0, 0)).Position),
		amount = 1,
		moving = nil :: RBXScriptConnection?,
	}
end

local function pose(door, amount: number)
	door.amount = amount
	local turn = CFrame.Angles(0, math.rad(SWING * (1 - amount)), 0)
	door.leaf:PivotTo(door.hinge * turn * door.hinge:Inverse() * door.pivot)
end

local function halt(door)
	if door.moving then
		door.moving:Disconnect()
		door.moving = nil
	end
	door.slab.CanCollide = true
end

function Doors.set(name: string, amount: number)
	halt(doors[name])
	pose(doors[name], amount)
end

-- Moves over `duration` seconds without holding the scene up.
function Doors.swing(name: string, amount: number, duration: number)
	local door = doors[name]
	halt(door)
	door.slab.CanCollide = false -- never pushes the player
	local from, clock = door.amount, 0
	door.moving = RunService.PreRender:Connect(function(dt)
		clock += dt
		local t = math.min(1, clock / duration)
		pose(door, from + (amount - from) * t * t * (3 - 2 * t))
		if t == 1 then
			halt(door)
		end
	end)
end

function Doors.reset()
	for name in doors do
		Doors.set(name, 1)
	end
end

return Doors
