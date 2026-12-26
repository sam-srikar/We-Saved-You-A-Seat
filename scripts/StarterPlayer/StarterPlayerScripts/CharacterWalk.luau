-- Walks a character along the floor from point to point, swinging the legs in code.
local RunService = game:GetService("RunService")

local STRIDE = 1.5 -- studs per step
local HIP, KNEE, ARM = math.rad(24), math.rad(34), math.rad(9)
local TURN = 6 -- how briskly they turn to face where they are going

local CharacterWalk = {}
local walks = {}
local turns = {}

local function step(model: Model, walk, dt: number)
	local pivot = model:GetPivot()
	local target = walk.points[walk.next]
	local gap = Vector3.new(target.X - pivot.X, 0, target.Z - pivot.Z)
	if gap.Magnitude < 0.1 then
		walk.next += 1
		if not walk.points[walk.next] then
			CharacterWalk.stop(model)
		end
		return
	end
	local toward = CFrame.lookAt(Vector3.zero, gap)
	local facing = pivot.Rotation:Lerp(toward, 1 - math.exp(-TURN * dt))
	-- Turns first, then sets off.
	local along = math.clamp(facing.LookVector:Dot(gap.Unit), 0, 1) ^ 3
	walk.pace += (along - walk.pace) * (1 - math.exp(-8 * dt))
	local moved = math.min(walk.speed * walk.pace * dt, gap.Magnitude)
	walk.phase += moved / STRIDE * math.pi
	model:PivotTo(CFrame.new(pivot.Position + gap.Unit * moved) * facing)

	for side, sign in { Left = 1, Right = -1 } do
		local swing = math.sin(walk.phase) * sign
		local lift = math.max(0, math.cos(walk.phase) * sign)
		local joints, rest = walk.joints, walk.rest
		joints[side .. "Hip"].Transform = rest[side .. "Hip"] * CFrame.Angles(HIP * swing * walk.pace, 0, 0)
		joints[side .. "Knee"].Transform = rest[side .. "Knee"] * CFrame.Angles(-KNEE * lift * walk.pace, 0, 0)
		joints[side .. "Shoulder"].Transform = rest[side .. "Shoulder"] * CFrame.Angles(-ARM * swing * walk.pace, 0, 0)
	end
end

RunService.PreRender:Connect(function(dt)
	for model, walk in walks do
		step(model, walk, dt)
	end
	for model, turn in turns do
		turn.clock += dt
		local t = math.min(1, turn.clock / turn.duration)
		model:PivotTo(turn.from:Lerp(turn.to, t * t * (3 - 2 * t)))
		if t == 1 then
			turns[model] = nil
		end
	end
end)

function CharacterWalk.start(model: Model, points: { Vector3 }, speed: number)
	CharacterWalk.stop(model)
	local joints, rest = {}, {}
	for _, joint in model:GetDescendants() do
		if joint:IsA("AnimationConstraint") then
			joints[joint.Name] = joint
			rest[joint.Name] = joint.Transform
		end
	end
	walks[model] = { points = points, next = 1, speed = speed, pace = 0, phase = 0, joints = joints, rest = rest }
end

-- Turns on the spot to face a point.
function CharacterWalk.face(model: Model, point: Vector3, duration: number)
	CharacterWalk.stop(model)
	local from = model:GetPivot()
	local to = CFrame.lookAt(from.Position, Vector3.new(point.X, from.Position.Y, point.Z))
	turns[model] = { from = from, to = to, clock = 0, duration = duration }
end

function CharacterWalk.stop(model: Model)
	turns[model] = nil
	local walk = walks[model]
	if walk then
		walks[model] = nil
		for _, side in { "Left", "Right" } do
			for _, name in { "Hip", "Knee", "Shoulder" } do
				walk.joints[side .. name].Transform = walk.rest[side .. name]
			end
		end
	end
end

function CharacterWalk.stopAll()
	for model in walks do
		CharacterWalk.stop(model)
	end
	table.clear(turns)
end

return CharacterWalk
