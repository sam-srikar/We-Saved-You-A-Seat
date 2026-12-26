-- Scene 6. Ren wants a case for his figures. His door is open for this scene only: the room is
-- a prop, and it takes the place of the solid wall and the shut door until the scene ends.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Lines = require(Shared:WaitForChild("Dialogue")).RenRoom

local tuning = Config.RenRoom
local Hallway = workspace:WaitForChild("House"):WaitForChild("Hallway")
local Markers = workspace.House:WaitForChild("Markers")
local CASE = Vector3.new(12.6, 3.9, 25.4)
local WAY_IN = Vector3.new(8.4, 0, 25.2)
local KITCHEN_EDGE = -3.6 -- west of this is the kitchen
local KITCHEN_SOUTH = 24.5

local RenRoom = {}
local away: { Instance } = {} -- what the open room replaces

local function openRoom(stage)
	for _, item in Hallway:GetChildren() do
		if item.Name == "DoorRen" or item:GetAttribute("RenSide") then
			table.insert(away, item)
		end
	end
	stage.prop("RenRoom")
	for _, item in away do
		item.Parent = nil
	end
end

function RenRoom.cleanup()
	for _, item in away do
		item.Parent = Hallway
	end
	table.clear(away)
end

function RenRoom.play(stage)
	-- Breakfast is still on the table while it fades.
	stage.control.holdWalking("scene", true)
	stage.painted.paint("DoorYuki")
	stage.prop("BreakfastPlaces")
	stage.prop("ClosetThings")
	if stage.cameFrom == "Breakfast" then
		stage.fade.black(0.9)
		task.wait(1.1)
	else
		stage.fade.black(0)
	end

	openRoom(stage)
	stage.renDecor.start(workspace.SceneProps)
	local ren = stage.place("Ren", "RenDoorway", "Neutral")
	local mom = stage.place("Mom", "MomSink", "Smile")
	mom:SetAttribute("FollowPlayer", false)
	stage.placePlayer("PlayerRenHall")
	task.wait(1)
	stage.placePlayer("PlayerRenHall") -- the mouse can turn the view while it is black
	stage.fade.clear(1.4)
	task.wait(1)
	stage.control.holdWalking("scene", false)
	stage.ui.goal("RenWaits")
	while stage.distanceTo(ren) > tuning.SpeakAt do
		task.wait()
	end

	stage.ui.goal(nil)
	stage.control.holdWalking("scene", true)
	stage.control.lookAt(ren.Head.Position, 6)
	task.wait(0.8)
	stage.ui.play(Lines.Doorway)
	stage.ui.hide()
	local corner = Markers.RenByCase
	stage.walk.start(ren, { WAY_IN, corner.Position }, tuning.RenWalk)
	task.wait(1.2)
	stage.control.lookAt(nil)
	stage.control.holdWalking("scene", false)
	stage.ui.goal("RenRoom")
	local settled = false
	local function settleRen()
		if not settled and stage.distanceToPoint(ren, corner.Position) < 0.3 then
			settled = true
			stage.walk.face(ren, corner.Position + corner.CFrame.LookVector * 5, 0.8)
		end
	end
	while stage.root().Position.X < tuning.Inside or not settled do
		settleRen()
		task.wait()
	end

	stage.decorate.run(function() end, stage.renDecor)

	-- The third piece is in, so the case fills.
	stage.control.holdWalking("scene", true)
	stage.control.lookAt(CASE, 4)
	task.wait(1.3)
	stage.renDecor.fill(tuning.Fill)
	stage.audio.play("Place")
	task.wait(tuning.Fill + tuning.SeeCase)
	stage.ui.play(Lines.Filled, {
		TurnToRen = function()
			stage.control.lookAt(ren.Head.Position, 5)
			task.wait(0.8)
		end,
		RenStares = function()
			ren:SetAttribute("Expression", "LookingAtPlayer")
			task.wait(0.4)
			ren:SetAttribute("Still", true)
			task.wait(tuning.Stare)
			ren:SetAttribute("Still", false)
			ren:SetAttribute("Expression", "Neutral")
		end,
	})
	stage.ui.hide()
	task.wait(1.1)
	stage.ui.play(Lines.MomCalls)
	stage.ui.hide()
	ren:SetAttribute("LookDown", true)
	task.wait(0.6)
	stage.control.lookAt(nil)
	stage.control.holdWalking("scene", false)
	stage.ui.goal("LeaveRen")

	-- From the doorway on, the figures face the player whenever nobody can see them move.
	while true do
		task.wait()
		local at = stage.root().Position
		if at.X < KITCHEN_EDGE and at.Z > KITCHEN_SOUTH then
			break
		end
		if at.X < tuning.Doorway and not stage.renDecor.anyOnScreen(tuning.Margin) then
			stage.renDecor.turnTo(at)
		end
	end
	stage.ui.goal(nil)
	stage.control.holdWalking("scene", true)
	stage.fade.black(1.2)
	task.wait(1.4)
end

return RenRoom
