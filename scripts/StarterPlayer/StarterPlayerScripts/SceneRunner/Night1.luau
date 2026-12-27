-- Scene 4. Three taps, a voice through a door, a silence with nothing in it, one with Ren, and Mom.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Lines = require(Shared:WaitForChild("Dialogue")).Night1

local tuning = Config.Night1
local Hallway = workspace:WaitForChild("House"):WaitForChild("Hallway")
local underLight = Hallway:WaitForChild("DoorYuki"):WaitForChild("UnderLight")

local YUKI = Vector3.new(2.7, 3, 14)
local PIPE = Vector3.new(0, 8, 24)
local DOOR = { at = Vector3.new(-3.2, 3.7, 7), reach = tuning.DoorReach, hint = "OpenDoor" }
-- Between the lamp and the wall, and close enough that a wide phone sees nothing but ceiling.
local CEILING = CFrame.lookAt(Vector3.new(-13.9, 6.6, 10.75), Vector3.new(-13.9, 7.6, 10.75), -Vector3.xAxis)
local ROOM_EDGE = -3.6 -- west of this is the player's room
local HALL = { minX = -1.7, maxX = 1.7, minZ = 1.2, maxZ = 42 }

local Night1 = {}

local function light(on: boolean)
	underLight.Line.Enabled = on
	underLight.Spill.Light.Enabled = on
end

function Night1.cleanup()
	light(false)
end

local function away(a: Vector3, b: Vector3): number
	return Vector2.new(a.X - b.X, a.Z - b.Z).Magnitude
end

-- Shows the goal, with a hint for whatever the player is looking at. Returns that thing.
local function watch(stage, goal: string)
	local shown = false :: any
	return function(things)
		local focus = stage.interact.focus(things, tuning.Aim)
		if focus ~= shown then
			shown = focus
			stage.ui.goal(goal, if focus then focus.hint else nil)
		end
		return focus
	end
end

-- He says his line, then leaves the way anyone would.
local function sendBack(stage, ren: Model, path: { Vector3 })
	stage.ui.play(Lines.RenBehindYou)
	stage.ui.hide()
	task.wait(0.5)
	stage.walk.start(ren, path, tuning.RenWalk)
	task.wait(1.7)
end

-- Lying down is only a camera. The player's body waits out of sight in the hallway.
local function lieDown(stage)
	stage.placePlayer("PlayerArrival")
	local camera = workspace.CurrentCamera
	camera.CameraType = Enum.CameraType.Scriptable
	camera.CFrame = workspace.House.Markers.EyeBed.CFrame
end

-- Both ways through the night end here, with the player in bed and Ren gone.
local function overBed(stage, closeUp: Model)
	stage.scare.overBed(stage.actor("Mom"), closeUp, {
		close = stage.fade.black,
		open = stage.fade.clear,
		ceiling = function()
			stage.hide("Ren")
			workspace.CurrentCamera.CFrame = CEILING
		end,
		black = function()
			stage.fade.black(0)
		end,
	})
end

local function yukiTalks(stage)
	stage.interact.stop()
	stage.ui.goal(nil)
	stage.control.holdWalking("scene", true)
	stage.control.lookAt(Vector3.new(2.7, 2.9, 14), 0)
	task.wait(1)
	stage.ui.play(Lines.YukiDoor)
	stage.ui.hide()
	-- Their own door has shut behind them without a sound.
	stage.doors.set("DoorPlayer", 0)
	task.wait(0.9)
	light(false)
	stage.audio.play("LightOff", { at = YUKI })
	task.wait(0.9)
	stage.control.lookAt(nil)
	stage.control.holdWalking("scene", false)
end

local function hallway(stage, ren: Model, closeUp: Model)
	yukiTalks(stage)
	stage.ui.goal("CountDoors")

	local from = stage.root().Position
	while away(stage.root().Position, from) < tuning.WalkBack do
		task.wait()
	end
	stage.scare.fakeOut(PIPE)
	while away(stage.root().Position, DOOR.at) > tuning.NearDoor do
		task.wait()
	end

	local look = watch(stage, "CountDoors")
	local turned = false
	stage.interact.start()
	stage.scare.behindPlayer(ren, HALL, function()
		if not turned then
			local focus = look({ DOOR })
			if stage.interact.used() and focus then
				turned = true
				stage.interact.stop()
				stage.ui.goal(nil)
				stage.doors.swing("DoorPlayer", 0.16, 2.2)
			end
		end
		return turned
	end, function()
		stage.interact.stop()
		stage.ui.reset()
	end)

	-- Past the player if he has to, up the hall and into the dark.
	local here, eye = ren:GetPivot().Position, stage.root().Position
	local path = {}
	if here.Z < eye.Z then
		table.insert(path, Vector3.new(if eye.X > 0 then -1.7 else 1.7, 0, eye.Z))
	end
	table.insert(path, Vector3.new(0, 0, eye.Z + 16))
	sendBack(stage, ren, path)
	stage.fade.black(2)
	task.wait(2.6)

	-- And so to bed.
	stage.control.lookAt(nil)
	stage.hide("Ren")
	stage.doors.set("DoorPlayer", 0)
	lieDown(stage)
	stage.fade.clear(1.2)
	task.wait(1.2 + tuning.InBed)
	overBed(stage, closeUp)
end

local function bedside(stage, ren: Model, closeUp: Model)
	stage.interact.stop()
	stage.ui.goal(nil)
	stage.control.holdWalking("scene", true)
	stage.fade.black(1.4)
	task.wait(1.6)

	lieDown(stage)
	stage.place("Ren", "RenBedside", "Blank")
	stage.doors.set("DoorPlayer", 1)
	stage.scare.openEyes(ren, function()
		stage.fade.clear(0)
	end)
	sendBack(stage, ren, { Vector3.new(-7.5, 0, 7.2), Vector3.new(0, 0, 7.2), Vector3.new(0, 0, 20) })
	task.wait(tuning.InBed + 1)
	overBed(stage, closeUp)
end

function Night1.play(stage)
	stage.control.holdWalking("scene", true)
	stage.fade.black(0)
	stage.hide("Mom")
	stage.hide("Ren")
	local ren = stage.actor("Ren")
	stage.doors.set("DoorPlayer", 0)
	stage.doors.set("DoorKitchen", 0)
	light(true)
	stage.placePlayer("PlayerBedroom")
	local closeUp = stage.prop("CloseUp")
	stage.scare.prepare(ren)
	stage.scare.load({ "MomNight1" })
	stage.audio.ambience("NightTone", 2.5)
	stage.placePlayer("PlayerBedroom") -- the mouse can turn the view while it is black
	stage.fade.clear(2.2)
	task.wait(1.4)
	stage.ui.goal("Bedtime")
	stage.control.holdWalking("scene", false)

	task.wait(tuning.TapsAfter)
	for _ = 1, 3 do
		stage.audio.play("Tap", { at = YUKI })
		task.wait(tuning.TapGap)
	end

	-- To bed, or to look. Either is fine.
	stage.control.holdWalking("scene", true)
	stage.ui.goal(nil)
	task.wait(0.6)
	local answer = stage.ui.choose(Lines.Taps.options)
	ReplicatedStorage.Remotes.ChoiceMade:FireServer(Lines.Taps.choose, answer.id)
	stage.ui.hide()
	if answer.id == "sleep" then
		bedside(stage, ren, closeUp)
		return
	end
	stage.control.holdWalking("scene", false)
	stage.ui.goal("CheckHallway")
	stage.interact.start()
	local look = watch(stage, "CheckHallway")
	local open = false
	while true do
		task.wait()
		local at = stage.root().Position
		if at.X > ROOM_EDGE and away(at, YUKI) < tuning.YukiHears then
			hallway(stage, ren, closeUp)
			return
		end
		local focus = look(if open then {} else { DOOR })
		if stage.interact.used() and focus == DOOR then
			open = true
			stage.audio.play("DoorOpen", { at = DOOR.at })
			stage.doors.swing("DoorPlayer", 1, 1.5)
		end
	end
end

return Night1
