-- Scene 3. Mom and Ren are seated, two chairs are empty, and the player stands.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Decor = require(Shared:WaitForChild("Decor"))
local Lines = require(Shared:WaitForChild("Dialogue")).Dinner

local Dinner = {}

function Dinner.play(stage)
	local tuning = Config.Dinner
	stage.control.holdWalking("scene", true)
	stage.fade.black(0)
	local mom = stage.place("Mom", "MomDinner", "Smile", "Sit")
	stage.place("Ren", "RenDinner", "Neutral", "Sit")
	stage.prop("DinnerPlaces")
	stage.placePlayer("PlayerDinner")
	task.wait(1)
	stage.placePlayer("PlayerDinner") -- the mouse can turn the view while it is black
	stage.fade.clear(1.8)
	task.wait(2.4)

	-- She looks slowly around everything the player chose, then back at them.
	mom:SetAttribute("HeadTime", tuning.LookTime)
	for _, name in { "Wall", "Ceiling", "Shelf", "Table" } do
		mom:SetAttribute("LookAt", Decor.spot(name).Anchor)
		task.wait(tuning.LookHold)
	end
	mom:SetAttribute("LookAt", nil)
	task.wait(tuning.LookHold)
	mom:SetAttribute("HeadTime", nil)

	stage.ui.play(Lines.Reaction[Players.LocalPlayer:GetAttribute("Style")] or Lines.Reaction.plain)
	stage.ui.play(Lines.Question)
	stage.ui.hide()
	task.wait(1.2)
	stage.fade.black(1.6)
	task.wait(2)
end

return Dinner
