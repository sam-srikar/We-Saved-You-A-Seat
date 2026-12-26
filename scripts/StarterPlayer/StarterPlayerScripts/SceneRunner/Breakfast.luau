-- Scene 5. Morning. One door is only paint now, and nobody remembers it being anything else.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Lines = require(Shared:WaitForChild("Dialogue")).Breakfast

local tuning = Config.Breakfast
local HANDLE = Vector3.new(2.74, 3.3, 12.8)
local PAINTED = { at = Vector3.new(2.7, 3.6, 13.8), reach = tuning.DoorReach, hint = "TouchDoor" }
local SINK = Vector3.new(-17.2, 0, 50)
local PARENTS_ROOM = Vector3.new(0, 3.7, 45.5) -- just inside Mom and Dad's door
local KITCHEN_EDGE = -3.6 -- west of this is the kitchen
local KITCHEN_SOUTH = 24.5

local Breakfast = {}

function Breakfast.play(stage)
	stage.control.holdWalking("scene", true)
	stage.fade.black(0)
	stage.painted.paint("DoorYuki")
	stage.prop("BreakfastPlaces")
	stage.prop("ClosetThings")
	local mom = stage.place("Mom", "MomMorning", "Smile")
	local ren = stage.place("Ren", "RenDinner", "Neutral", "Sit")
	stage.placePlayer("PlayerMorning")
	task.wait(1)
	stage.scare.loadFace(mom)
	stage.placePlayer("PlayerMorning") -- the mouse can turn the view while it is black
	stage.fade.clear(2)
	task.wait(1.4)
	stage.control.holdWalking("scene", false)

	-- The hallway can be explored for as long as they like.
	local look = stage.watch(tuning.Aim)
	stage.interact.start()
	while true do
		task.wait()
		local at = stage.root().Position
		if at.X < KITCHEN_EDGE and at.Z > KITCHEN_SOUTH and stage.distanceTo(mom) < tuning.SpeakAt then
			break
		end
		local focus = look("Breakfast", { PAINTED })
		if stage.interact.used() and focus then
			stage.audio.play("WallTouch", { at = HANDLE })
		end
	end
	stage.interact.stop()
	stage.ui.goal(nil)

	stage.control.holdWalking("scene", true)
	stage.control.lookAt(Vector3.new(-17.2, 5.2, 40.9), 6)
	task.wait(1)
	local talked = Players.LocalPlayer:GetAttribute("TalkedToYuki")
	stage.ui.play(if talked then Lines.Morning else Lines.MorningSlept, {
		WhoDear = function()
			stage.scare.eyesSlip(mom)
		end,
	})
	stage.ui.hide()
	task.wait(0.6)

	mom:SetAttribute("FollowPlayer", false)
	stage.walk.face(mom, SINK, tuning.Turn)
	task.wait(tuning.Turn + 0.5)
	stage.control.lookAt(ren.Head.Position, 6)
	task.wait(1.1)
	stage.ui.play(if talked then Lines.RenWhispers else Lines.RenWhispersSlept)
	stage.ui.hide()
	ren:SetAttribute("LookDown", true)

	-- One knock, from the inside.
	mom:SetAttribute("LookDown", true)
	task.wait(tuning.KnockAfter)
	stage.audio.play("HeavyKnock", { at = PARENTS_ROOM })
	ren:SetAttribute("Still", true)
	task.wait(tuning.KnockHold)
	stage.ui.play(Lines.Knock)
	stage.ui.hide()
	task.wait(1.2)
end

return Breakfast
