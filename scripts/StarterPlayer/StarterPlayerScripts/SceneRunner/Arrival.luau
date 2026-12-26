-- Scene 1. Black screen, a door, a long hallway, and Mom exactly in the middle of it.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Lines = require(Shared:WaitForChild("Dialogue")).Arrival

local Arrival = {}

function Arrival.play(stage)
	local tuning = Config.Arrival
	stage.fade.black(0)
	stage.control.holdWalking("scene", true)

	local mom = stage.place("Mom", "MomArrival", "Smile")
	local ren = stage.place("Ren", "RenArrival", "Neutral") -- hidden behind her
	stage.placePlayer("PlayerArrival")

	task.wait(1)
	stage.ui.cards(Lines.Opening)
	task.wait(0.7)
	stage.audio.play("DoorOpen")
	task.wait(1.2)
	-- The mouse can turn the view while the screen is black, so face the hallway again now.
	stage.placePlayer("PlayerArrival")
	stage.fade.clear(2.6)
	task.wait(1.8)
	stage.control.holdWalking("scene", false)

	-- She waits for as long as it takes. She only speaks when the player comes to her.
	-- The goal stays up until they reach her; the controls go once they have walked a little.
	task.wait(tuning.GoalAfter)
	stage.ui.goal("MeetMom", "Walk")
	local start = stage.root().Position
	local walked = false
	while stage.distanceTo(mom) > tuning.SpeakAt do
		task.wait()
		if not walked and (stage.root().Position - start).Magnitude > 4 then
			walked = true
			stage.ui.goal("MeetMom")
		end
	end
	stage.ui.goal(nil)
	stage.control.holdWalking("scene", true)
	task.wait(0.9)

	stage.ui.play(Lines.Greeting, {
		RenLeansOut = function()
			ren:SetAttribute("Expression", "LookingAtPlayer")
			ren:SetAttribute("Lean", tuning.Lean)
			task.wait(1.5)
		end,
		-- Mom's smile doesn't change.
		RenLooksDown = function()
			ren:SetAttribute("Expression", "Neutral")
			ren:SetAttribute("LookDown", true)
		end,
	})
	stage.ui.hide()
	task.wait(0.4)
end

return Arrival
