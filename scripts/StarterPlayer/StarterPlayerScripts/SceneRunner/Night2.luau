-- Scene 8. One long scrape from the kitchen, a hallway with one real door left, and Mom.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))

local tuning = Config.Night2
local DOOR = { at = Vector3.new(-3.2, 3.7, 7), reach = tuning.DoorReach, hint = "OpenDoor" }
local SCRAPE = Vector3.new(-8, 1, 24)
local KITCHEN_SOUTH = 24.5
local YUKI = Vector3.new(2.7, 0, 14)

local Night2 = {}

local function unseen(point: Vector3): boolean
	local view = workspace.CurrentCamera.CFrame
	return math.deg(math.acos(math.clamp(view.LookVector:Dot((point - view.Position).Unit), -1, 1))) > tuning.OutOfView
end

function Night2.play(stage)
	stage.control.holdWalking("scene", true)
	stage.fade.black(0)
	-- There is still light under a door that is only paint. It keeps the real door's place.
	local underLight = workspace.House.Hallway:WaitForChild("DoorYuki"):WaitForChild("UnderLight"):Clone()
	underLight.Position -= Vector3.new(0.04, 0, 0) -- in front of the baseboard
	underLight.Line.Enabled = true
	underLight.Spill.Light.Enabled = true
	underLight.Parent = workspace.SceneProps
	for _, name in { "DoorYuki", "DoorRen", "DoorParents" } do
		stage.painted.paint(name)
	end
	stage.doors.set("DoorPlayer", 0)
	stage.prop("DinnerPlaces")
	stage.prop("FifthPlace")
	stage.fifthChair("FifthPulledOut")
	local closeUp = stage.prop("CloseUp")
	local mom = stage.place("Mom", "MomBack", "Smile", "Sit")
	local ren = stage.place("Ren", "RenBack", "Neutral", "Sit")
	mom:SetAttribute("FollowPlayer", false)
	ren:SetAttribute("FollowPlayer", false)
	stage.placePlayer("PlayerBedroom")
	stage.scare.load({ "ChairScrape", "BigScare", "BigScareRing" })
	stage.scare.loadFace(mom)
	stage.audio.ambience("NightTone", 2.5)
	task.wait(1.6)
	-- Not breathing.
	mom:SetAttribute("Still", true)
	ren:SetAttribute("Still", true)
	stage.placePlayer("PlayerBedroom") -- the mouse can turn the view while it is black
	stage.fade.clear(2.2)
	task.wait(1.4)
	stage.control.holdWalking("scene", false)

	local look = stage.watch(tuning.Aim)
	stage.interact.start()
	local clock, scraped, open, sealed = 0, false, false, false
	while true do
		clock += task.wait()
		if not scraped and clock > tuning.ScrapeAfter then
			scraped = true
			stage.audio.play("ChairScrape", { at = SCRAPE })
		end
		local at = stage.root().Position
		if at.X < tuning.StepIn and at.Z > KITCHEN_SOUTH then
			break
		end

		if underLight.Line.Enabled and ((at - YUKI) * Vector3.new(1, 0, 1)).Magnitude < tuning.YukiLight then
			underLight.Line.Enabled = false
			underLight.Spill.Light.Enabled = false
		end

		-- The bed is no use tonight.
		local focus = look(if clock > tuning.ScrapeAfter + 2.5 then "ChairMoved" else "Bedtime", if open then {} else { DOOR })
		if stage.interact.used() and focus == DOOR then
			open = true
			stage.audio.play("DoorOpen", { at = DOOR.at })
			stage.doors.swing("DoorPlayer", 1, 1.5)
		end
		-- Once they have left it behind, their own door is only paint too.
		if open and not sealed and at.X > -2.2 and (at - DOOR.at).Magnitude > tuning.SealAt and unseen(DOOR.at) then
			sealed = true
			stage.painted.paint("DoorPlayer")
		end
	end
	stage.interact.stop()
	stage.ui.goal(nil)

	stage.scare.emptyChairs(mom, closeUp, {
		dark = function()
			stage.light("LightsOut")
		end,
		light = function()
			stage.light(nil)
		end,
		vanish = function()
			stage.hide("Mom")
			stage.hide("Ren")
		end,
		black = function()
			stage.fade.black(0)
		end,
	})
end

return Night2
