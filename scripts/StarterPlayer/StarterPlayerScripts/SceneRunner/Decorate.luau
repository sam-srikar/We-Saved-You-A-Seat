-- Scene 2. The player fills the kitchen while Ren watches from the counter.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Lines = require(Shared:WaitForChild("Dialogue")).Decorate

local Decorate = {}

function Decorate.play(stage)
	stage.control.holdWalking("scene", true)
	stage.fade.black(0.9)
	task.wait(1.1)
	stage.hide("Mom")
	local ren = stage.place("Ren", "RenCounter", "Neutral", "Sit")
	stage.placePlayer("PlayerKitchen")
	stage.scare.load({ "Ren" })
	stage.fade.clear(1.4)
	task.wait(1)
	stage.control.holdWalking("scene", false)

	stage.decorate.run(function(count)
		local lines = Lines.AfterPieces[count]
		if lines then
			local first = count == 2
			local function turnToRen()
				stage.control.holdWalking("scene", true)
				stage.control.lookAt(ren.Head.Position, 6)
			end
			if first then
				-- He is already smiling when the view gets there, and that is when he screeches.
				stage.scare.smile(ren, function()
					ren:SetAttribute("Expression", "FirstWideSmile")
					turnToRen()
				end)
			else
				task.wait(Config.Decorate.RenWaits)
				if count == 6 then
					ren:SetAttribute("Expression", "LookingAtPlayer")
				end
				turnToRen()
			end
			task.wait(Config.Decorate.RenTurn)
			stage.ui.play(lines)
			stage.ui.hide()
			if first then
				task.wait(Config.Decorate.RenSmile)
				ren:SetAttribute("Expression", "Neutral")
				stage.audio.hush(false, 0)
			end
			task.wait(Config.Decorate.RenAfter)
			stage.control.lookAt(nil)
			stage.control.holdWalking("scene", false)
		end
	end)

	task.wait(1)
	stage.control.holdWalking("scene", true)
	stage.fade.black(1.4)
	task.wait(1.6)
end

return Decorate
