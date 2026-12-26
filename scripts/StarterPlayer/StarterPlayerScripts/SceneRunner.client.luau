-- Plays the scene the server asks for. Each scene is a module inside this script with a
-- `play(stage)` function that runs from top to bottom.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Scripts = script.Parent
local Audio = require(Scripts:WaitForChild("Audio"))
local DecorateMode = require(Scripts:WaitForChild("DecorateMode"))
local DialogueUI = require(Scripts:WaitForChild("DialogueUI"))
local Doors = require(Scripts:WaitForChild("Doors"))
local Interact = require(Scripts:WaitForChild("Interact"))
local KitchenDecor = require(Scripts:WaitForChild("KitchenDecor"))
local PlayerControl = require(Scripts:WaitForChild("PlayerControl"))
local TimeOfDay = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("TimeOfDay"))
local ScareController = require(Scripts:WaitForChild("ScareController"))
local TitleMenu = require(Scripts:WaitForChild("TitleMenu"))
local RenDecor = require(Scripts:WaitForChild("RenDecor"))
local ScreenFade = require(Scripts:WaitForChild("ScreenFade"))
local CharacterWalk = require(Scripts:WaitForChild("CharacterWalk"))
local CharacterReach = require(Scripts:WaitForChild("CharacterReach"))
local Carry = require(Scripts:WaitForChild("Carry"))
local PaintedDoors = require(Scripts:WaitForChild("PaintedDoors"))
local Photo = require(Scripts:WaitForChild("Photo"))

local player = Players.LocalPlayer
local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local Markers = workspace:WaitForChild("House"):WaitForChild("Markers")
local Cast = workspace:WaitForChild("Characters")
local Props = ReplicatedStorage:WaitForChild("SceneProps")

-- Things only one scene needs. Emptied before the next one.
local sceneFolder = Instance.new("Folder")
sceneFolder.Name = "SceneProps"
sceneFolder.Parent = workspace

-- What every scene can use.
local stage = {
	audio = Audio,
	carry = Carry,
	control = PlayerControl,
	decorate = DecorateMode,
	doors = Doors,
	fade = ScreenFade,
	interact = Interact,
	painted = PaintedDoors,
	photo = Photo,
	reach = CharacterReach,
	renDecor = RenDecor,
	scare = ScareController,
	title = TitleMenu,
	ui = DialogueUI,
	walk = CharacterWalk,
}

function stage.actor(name: string): Model
	return Cast:WaitForChild(name) :: Model
end

-- Puts a character on a marker in a plain, relaxed state. `pose` is "Stand" unless given.
function stage.place(name: string, marker: string, expression: string, pose: string?): Model
	local model = stage.actor(name)
	CharacterWalk.stop(model)
	CharacterReach.reset(model)
	model:PivotTo((Markers:WaitForChild(marker) :: BasePart).CFrame)
	model:SetAttribute("Expression", expression)
	model:SetAttribute("Still", false)
	model:SetAttribute("FollowPlayer", true)
	model:SetAttribute("Lean", 0)
	model:SetAttribute("LookDown", false)
	model:SetAttribute("LookAt", nil)
	model:SetAttribute("HeadTime", nil)
	model:SetAttribute("Pose", pose or "Stand")
	return model
end

-- Takes a character out of the house.
function stage.hide(name: string)
	stage.place(name, "Offstage", "Neutral")
end

-- Adds a set of props from ReplicatedStorage.SceneProps until the scene ends.
function stage.prop(name: string): Instance
	local prop = Props:WaitForChild(name):Clone()
	prop.Parent = sceneFolder
	return prop
end

-- Shows a goal, with a hint for whatever the player is looking at. Call the function it returns
-- every frame with a list of { at, reach, hint, values }; it gives back the one being looked at.
function stage.watch(aim: number)
	local shownThing, shownGoal = false :: any, nil :: string?
	return function(goal: string, things)
		local focus = Interact.focus(things, aim)
		if focus ~= shownThing or goal ~= shownGoal then
			shownThing, shownGoal = focus, goal
			DialogueUI.goal(goal, if focus then focus.hint else nil, if focus then focus.values else nil)
		end
		return focus
	end
end

-- The spare chair the player set down, or the one that turned up after they said no.
function stage.fifthChair(marker: string): Model
	local kind = player:GetAttribute("ChairKind") or "Plain"
	local chair = Props.ClosetThings:WaitForChild(kind):Clone()
	chair:PivotTo((Markers:WaitForChild(marker) :: BasePart).CFrame)
	chair.Parent = sceneFolder
	return chair
end

function stage.root(): BasePart
	local character = player.Character or player.CharacterAdded:Wait()
	return character:WaitForChild("HumanoidRootPart") :: BasePart
end

-- Stands the player on an eye-height marker, looking the way it points.
function stage.placePlayer(marker: string)
	local root = stage.root()
	local humanoid = root.Parent:WaitForChild("Humanoid") :: Humanoid
	local eye = (Markers:WaitForChild(marker) :: BasePart).CFrame
	local height = humanoid.HipHeight + root.Size.Y / 2
	root.AssemblyLinearVelocity = Vector3.zero
	root.CFrame = CFrame.new(eye.X, height, eye.Z) * eye.Rotation
	workspace.CurrentCamera.CFrame = eye
end

-- Changes the light on this device only. Pass nil to go back to the scene's own light.
function stage.light(mood: string?)
	TimeOfDay.apply(mood or workspace:GetAttribute("TimeOfDay"))
end

-- How far a character is from a point, ignoring height.
function stage.distanceToPoint(model: Model, point: Vector3): number
	local gap = model:GetPivot().Position - point
	return Vector2.new(gap.X, gap.Z).Magnitude
end

-- How far the player is from a character, ignoring height.
function stage.distanceTo(model: Model): number
	local gap = stage.root().Position - model:GetPivot().Position
	return Vector2.new(gap.X, gap.Z).Magnitude
end

-- Mom's uploaded eyes and smile stay in memory from the night before breakfast until her night 2 scare.
local KEEP_FACE = { Night1 = true, Breakfast = true, RenRoom = true, Request = true, Night2 = true }

local playing: thread? = nil
local lastScene: any = nil
local finished: string? = nil -- the scene that just ended by itself

local function run(name: string)
	if playing then
		pcall(task.cancel, playing)
		playing = nil
	end
	if lastScene and lastScene.cleanup then
		lastScene.cleanup()
	end
	lastScene = nil
	stage.cameFrom = finished -- nil after a scene jump
	finished = nil
	ScareController.reset()
	ScareController.keepFace(stage.actor("Mom"), KEEP_FACE[name] == true)
	CharacterWalk.stopAll()
	CharacterReach.resetAll()
	Carry.stop()
	Photo.close()
	PaintedDoors.reset()
	PlayerControl.lookAt(nil)
	Interact.stop()
	Doors.reset()
	stage.light(nil)
	workspace.CurrentCamera.CameraType = Enum.CameraType.Custom
	DialogueUI.reset()
	DecorateMode.reset()
	KitchenDecor.sync()
	sceneFolder:ClearAllChildren()
	Audio.stopAll()
	PlayerControl.holdWalking("scene", false)

	local module = script:FindFirstChild(name)
	if not module then
		-- Not built yet: leave the player free in an empty house.
		stage.hide("Mom")
		stage.hide("Ren")
		ScreenFade.clear(1)
		return
	end
	local scene = require(module) :: any
	lastScene = scene
	playing = task.spawn(function()
		scene.play(stage)
		playing = nil
		finished = name
		DialogueUI.reset()
		PlayerControl.holdWalking("scene", false)
		Remotes.SceneFinished:FireServer(name)
	end)
end

player:GetAttributeChangedSignal("SceneRun"):Connect(function()
	run(player:GetAttribute("Scene"))
end)
if player:GetAttribute("SceneRun") then
	run(player:GetAttribute("Scene"))
end
