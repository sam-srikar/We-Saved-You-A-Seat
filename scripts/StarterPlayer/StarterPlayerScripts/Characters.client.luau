-- Brings every model tagged "StoryCharacter" to life on the player's device.
-- The model's "Expression" attribute picks its face: see CharacterFace.Expressions.
local CollectionService = game:GetService("CollectionService")
local RunService = game:GetService("RunService")

local CharacterFace = require(script.Parent:WaitForChild("CharacterFace"))
local CharacterIdle = require(script.Parent:WaitForChild("CharacterIdle"))
local CharacterPose = require(script.Parent:WaitForChild("CharacterPose"))

local TAG = "StoryCharacter"
local faces = {}
local idles = {}

local function add(model: Instance)
	if not model:IsDescendantOf(workspace) or faces[model] then
		return
	end
	local head = model:WaitForChild("Head", 10)
	if not head or not head:WaitForChild("FacePlate", 10) then
		warn(`{model.Name} has no face plate`)
		return
	end
	local face = CharacterFace.attach(model :: Model, model.Name)
	faces[model] = face
	idles[model] = CharacterIdle.attach(model :: Model, face)
	CharacterPose.attach(model :: Model)

	local function current(): string
		local name = model:GetAttribute("Expression")
		return if CharacterFace.Expressions[name] then name else "Neutral"
	end
	face:setExpression(current(), 0)
	model:GetAttributeChangedSignal("Expression"):Connect(function()
		face:setExpression(current())
	end)
end

CollectionService:GetInstanceAddedSignal(TAG):Connect(add)
CollectionService:GetInstanceRemovedSignal(TAG):Connect(function(model)
	faces[model] = nil
	idles[model] = nil
end)
for _, model in CollectionService:GetTagged(TAG) do
	task.spawn(add, model)
end

RunService.PreSimulation:Connect(function(dt)
	for _, idle in idles do
		idle:step(dt)
	end
end)

RunService.PreRender:Connect(function(dt)
	for _, face in faces do
		face:step(dt)
	end
end)
