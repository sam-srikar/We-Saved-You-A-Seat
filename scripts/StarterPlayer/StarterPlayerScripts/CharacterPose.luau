-- Standing and sitting. The model's "Pose" attribute picks one: "Stand" or "Sit".
-- Parts with their own "Pose" attribute only show in that pose, like Mom's skirt and lap.
local CharacterPose = {}

local function bend(x: number, y: number?, z: number?): CFrame
	return CFrame.Angles(math.rad(x), math.rad(y or 0), math.rad(z or 0))
end

-- Joints that change when seated. Everything else keeps the pose it was built with.
local SIT = {
	Mom = {
		LeftHip = bend(70),
		RightHip = bend(70),
		LeftKnee = bend(-70),
		RightKnee = bend(-70),
	},
	Ren = {
		LeftHip = bend(84),
		RightHip = bend(84),
		LeftKnee = bend(-78),
		RightKnee = bend(-74),
		LeftShoulder = bend(24, 0, -6),
		RightShoulder = bend(24, 0, 6),
		LeftElbow = bend(38, 0, 12),
		RightElbow = bend(38, 0, -12),
	},
}

function CharacterPose.attach(model: Model)
	local joints, standing, parts = {}, {}, {}
	for _, item in model:GetDescendants() do
		if item:IsA("AnimationConstraint") then
			joints[item.Name] = item
			standing[item.Name] = item.Transform
		elseif item:IsA("BasePart") and item:GetAttribute("Pose") then
			table.insert(parts, item)
		end
	end

	local function apply()
		local pose = model:GetAttribute("Pose") or "Stand"
		local seated = SIT[model.Name] or {}
		for name in seated do
			joints[name].Transform = if pose == "Sit" then seated[name] else standing[name]
		end
		for _, part in parts do
			part.Transparency = if part:GetAttribute("Pose") == pose then 0 else 1
		end
	end
	model:GetAttributeChangedSignal("Pose"):Connect(apply)
	apply()
end

return CharacterPose
