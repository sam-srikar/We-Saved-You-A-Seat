-- Moves a character's right hand gently to a point in front of them and back again.
local RunService = game:GetService("RunService")

local UPPER, LOWER = 0.82, 0.93 -- studs: shoulder to elbow, elbow to the middle of the hand

local CharacterReach = {}
local reaches = {}

local function smooth(t: number): number
	return t * t * (3 - 2 * t)
end

RunService.PreRender:Connect(function(dt)
	for _, reach in reaches do
		if reach.clock < reach.duration then
			reach.clock = math.min(reach.duration, reach.clock + dt)
			local t = smooth(reach.clock / reach.duration)
			for name, joint in reach.joints do
				joint.Transform = reach.from[name]:Lerp(reach.to[name], t)
			end
		end
	end
end)

local function move(reach, to, duration: number)
	reach.from = {}
	for name, joint in reach.joints do
		reach.from[name] = joint.Transform
	end
	reach.to, reach.clock, reach.duration = to, 0, duration
end

function CharacterReach.to(model: Model, point: Vector3, duration: number)
	CharacterReach.reset(model)
	local joints, rest = {}, {}
	for _, name in { "RightShoulder", "RightElbow", "RightWrist" } do
		joints[name] = model:FindFirstChild(name, true)
		rest[name] = joints[name].Transform
	end
	local shoulder = joints.RightShoulder.Attachment0.WorldPosition
	local away = model:GetPivot():VectorToObjectSpace(point - shoulder)
	local ahead, up = -away.Z, away.Y
	-- Two straight bones: find how far the elbow and shoulder must bend.
	local distance = math.clamp(math.sqrt(ahead * ahead + up * up), 0.4, UPPER + LOWER - 0.02)
	local inside = math.acos(math.clamp((UPPER ^ 2 + LOWER ^ 2 - distance ^ 2) / (2 * UPPER * LOWER), -1, 1))
	local elbow = math.pi - inside
	local lift = math.atan2(ahead, -up) - math.asin(math.clamp(LOWER * math.sin(elbow) / distance, -1, 1))
	local reach = { joints = joints, rest = rest, clock = 0, duration = 0 }
	reaches[model] = reach
	move(reach, {
		RightShoulder = CFrame.Angles(lift, 0, 0),
		RightElbow = CFrame.Angles(elbow, 0, 0),
		RightWrist = CFrame.Angles(math.rad(80) - lift - elbow, 0, 0), -- palm down
	}, duration)
end

function CharacterReach.release(model: Model, duration: number)
	local reach = reaches[model]
	if reach then
		move(reach, reach.rest, duration)
	end
end

-- Puts the arm straight back.
function CharacterReach.reset(model: Model)
	local reach = reaches[model]
	if reach then
		reaches[model] = nil
		for name, joint in reach.joints do
			joint.Transform = reach.rest[name]
		end
	end
end

function CharacterReach.resetAll()
	for model in reaches do
		CharacterReach.reset(model)
	end
end

return CharacterReach
