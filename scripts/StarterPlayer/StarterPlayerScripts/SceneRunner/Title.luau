-- The title screen. Four chairs, one lamp, and the empty place nearest the player.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))

local VIEW = CFrame.lookAt(Vector3.new(-12.25, 6.6, 25), Vector3.new(-12.25, 2.1, 34))

local Title = {}
local menu = nil

function Title.cleanup()
	if menu then
		menu.close()
	end
end

function Title.play(stage)
	menu = stage.title
	stage.fade.black(0)
	stage.control.holdWalking("scene", true)
	stage.hide("Mom")
	stage.hide("Ren")
	stage.light("Title")
	stage.root() -- the default camera takes over once the body arrives, so wait for it first
	task.wait(0.3)
	workspace.CurrentCamera.CameraType = Enum.CameraType.Scriptable
	workspace.CurrentCamera.CFrame = VIEW
	stage.audio.ambience("NightTone", 3)
	task.wait(0.4)
	stage.fade.clear(2)
	task.wait(0.8)
	stage.title.run()
	stage.fade.black(Config.Title.Leave)
	task.wait(Config.Title.Leave)
end

return Title
