-- Scene 7. Mom asks for a fifth chair. The player can fetch one, find the photo, or say no.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Dialogue = require(Shared:WaitForChild("Dialogue"))
local Lines = Dialogue.Request

local tuning = Config.Request
local Markers = workspace:WaitForChild("House"):WaitForChild("Markers")
local StoryNote = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("StoryNote")
local SINK = Vector3.new(-17.2, 0, 50)
local CLOSET_NORTH = 23.7 -- south of this is the closet
local MOM_WALK = { Vector3.new(-17.2, 0, 39.9), Vector3.new(-7.2, 0, 39.9), Vector3.new(-7.2, 0, 29), Vector3.new(-10.6, 0, 29) }

local Request = {}

local function show(model: Model, transparency: number, solid: boolean)
	for _, part in model:GetDescendants() do
		if part:IsA("BasePart") then
			part.Transparency = transparency
			part.CanCollide = solid
			part.CastShadow = transparency == 0
		end
	end
end

local function fadeIn(model: Model)
	for _, part in model:GetDescendants() do
		if part:IsA("BasePart") then
			TweenService:Create(part, TweenInfo.new(tuning.Fade), { Transparency = 0 }):Play()
			part.CastShadow = true
		end
	end
end

local function offScreen(point: Vector3): boolean
	local view = workspace.CurrentCamera.CFrame
	return math.deg(math.acos(math.clamp(view.LookVector:Dot((point - view.Position).Unit), -1, 1))) > tuning.OutOfView
end

local function face(point: Vector3): Vector3
	return point + Vector3.yAxis * 5.2
end

-- The soft dark patch under furniture, like the ones the other four chairs have.
local function shadowUnder(point: Vector3, parent: Instance)
	for _, shadow in workspace.House.Kitchen.ContactShadows:GetChildren() do
		if shadow.Size.X < 3 then
			local copy = shadow:Clone()
			copy.Position = Vector3.new(point.X, shadow.Position.Y, point.Z)
			copy.Parent = parent
			return
		end
	end
end

local function obey(stage, mom: Model, chair: Model, kind: string)
	local place = Markers.FifthChair.CFrame
	stage.interact.stop()
	stage.ui.goal(nil)
	stage.control.holdWalking("scene", true)
	stage.carry.stop()
	StoryNote:FireServer("obeyed", kind)
	stage.audio.play("ChairDown", { at = place.Position })
	fadeIn(chair)
	shadowUnder(place.Position, chair)
	stage.control.lookAt(place.Position + Vector3.new(0.6, 3.6, 0), 0)
	task.wait(1)

	-- She is normally here already. If the player never looked away, she walks over.
	local waits = Markers.MomWaits.Position
	if stage.distanceToPoint(mom, waits) > 1 then
		mom:SetAttribute("FollowPlayer", true)
		stage.walk.start(mom, MOM_WALK, tuning.MomWalk)
		while stage.distanceToPoint(mom, waits) > 0.3 do
			task.wait()
		end
		stage.walk.face(mom, waits - Vector3.xAxis * 5, 0.8)
		task.wait(0.9)
	end
	local top = math.min(chair:GetAttribute("Top"), 4.4)
	local touch = Vector3.new(place.X + 0.7, top + 0.08, place.Z - 0.72)
	mom:SetAttribute("LookAt", touch)
	mom:SetAttribute("HeadTime", 0.8)
	stage.reach.to(mom, touch, tuning.Touch)
	task.wait(tuning.Touch + 0.9)
	mom:SetAttribute("LookAt", nil)
	stage.ui.play(Lines.Obeyed)
	stage.ui.hide()
	stage.reach.release(mom, tuning.Touch)
	task.wait(1.2)
end

local function refuse(stage, mom: Model, ren: Model, chairs)
	stage.interact.stop()
	stage.ui.goal(nil)
	stage.control.holdWalking("scene", true)
	stage.walk.face(mom, stage.root().Position, 1)
	stage.control.lookAt(face(mom:GetPivot().Position), 6)
	task.wait(1.3)
	stage.ui.play(Lines.Refused)
	stage.ui.hide()
	StoryNote:FireServer("refused", "Tall")
	mom:SetAttribute("FollowPlayer", false)
	stage.walk.face(mom, SINK, tuning.Turn)
	ren:SetAttribute("LookDown", true)
	task.wait(tuning.Turn)
	stage.control.lookAt(nil)
	stage.control.holdWalking("scene", false)

	-- The chair is only ever added while the player is looking somewhere else. No sound.
	task.wait(tuning.FifthAfter)
	local place = Markers.FifthChair.CFrame
	local middle = place.Position + Vector3.yAxis * 2.5
	local waited = 0
	while not offScreen(middle) do
		waited += task.wait()
		if waited > tuning.Nudge then -- they can't stop watching the empty place, so turn them right away from it
			local eye = workspace.CurrentCamera.CFrame.Position
			local away = (eye - middle) * Vector3.new(1, 0, 1)
			stage.control.lookAt(eye + away.Unit * 10, 0)
		end
	end
	stage.control.lookAt(nil)
	local chair = chairs.Tall.model
	chair:PivotTo(place)
	show(chair, 0, true)
	shadowUnder(place.Position, chair)

	-- Wait until they have looked straight at it, then give them a moment.
	local camera = workspace.CurrentCamera
	waited = 0
	while true do
		waited += task.wait()
		if waited > tuning.Nudge then -- never looked back, so turn them round slowly
			stage.control.lookAt(middle, 0)
			if waited > tuning.Nudge + 1.5 then
				break
			end
		end
		local view = camera.CFrame
		local to = middle - view.Position
		local near = view.LookVector:Dot(to.Unit) > math.cos(math.rad(24))
		if near and stage.root().Position.Z > CLOSET_NORTH and stage.root().Position.X < -3 then
			break
		end
	end
	task.wait(tuning.Look)
	stage.control.holdWalking("scene", true)
end

function Request.play(stage)
	stage.control.holdWalking("scene", true)
	local jumped = stage.cameFrom ~= "Breakfast"
	if jumped then
		stage.fade.black(0)
	end
	stage.painted.paint("DoorYuki")
	stage.prop("BreakfastPlaces")
	local things = stage.prop("ClosetThings")
	stage.photo.onto(things.Photo)
	local mom = stage.place("Mom", "MomSink", "Smile")
	mom:SetAttribute("FollowPlayer", false)
	local ren = stage.place("Ren", "RenDinner", "Neutral", "Sit")
	if jumped then
		stage.placePlayer("PlayerKitchen")
		task.wait(1)
		stage.placePlayer("PlayerKitchen")
		stage.fade.clear(1.4)
	end

	local chairs = {}
	for kind, name in Dialogue.ChairNames do
		local model = things:WaitForChild(kind)
		chairs[kind] = {
			kind = kind,
			model = model,
			home = model:GetPivot(),
			at = model:GetPivot().Position + Vector3.yAxis * model:GetAttribute("Top") * 0.75,
			reach = tuning.ChairReach,
			hint = "TakeChair",
			values = { chair = name },
		}
	end

	stage.control.lookAt(face(Markers.MomSink.Position), 6)
	task.wait(1.3)
	mom:SetAttribute("FollowPlayer", true)
	stage.walk.face(mom, stage.root().Position, tuning.Turn)
	task.wait(tuning.Turn + 0.3)
	stage.ui.play(Lines.Ask)
	stage.ui.hide()
	stage.control.lookAt(nil)
	stage.control.holdWalking("scene", false)

	local place = Markers.FifthChair.CFrame
	local spot = { at = place.Position + Vector3.yAxis * 2, reach = tuning.PlaceReach, hint = "SetChair" }
	local photo = { at = things.Photo.Position, reach = tuning.PhotoReach, hint = "LookPhoto" }
	local tellNo = { at = Vector3.zero, reach = tuning.MomReach, hint = "TellNo" }
	local held: any = nil
	local ghost: Model? = nil

	local function putBack()
		if held then
			stage.carry.stop()
			show(held.model, 0, true)
			held = nil
			if ghost then
				ghost:Destroy()
				ghost = nil
			end
		end
	end
	local function take(chair)
		putBack()
		held = chair
		show(chair.model, 1, false)
		stage.carry.start(chair.model)
		local copy = chair.model:Clone()
		show(copy, tuning.Ghost, false)
		copy:PivotTo(place)
		copy.Parent = things
		ghost = copy
	end

	-- While they hold a chair she waits beside the empty place. She only moves unseen.
	local function settleMom()
		local want = if held then Markers.MomWaits else Markers.MomMorning
		if stage.distanceToPoint(mom, want.Position) > 1 and stage.root().Position.Z < CLOSET_NORTH then
			if offScreen(want.Position + Vector3.yAxis * 3) and offScreen(mom:GetPivot().Position + Vector3.yAxis * 3) then
				stage.place("Mom", want.Name, "Smile")
			end
		end
	end

	local look = stage.watch(tuning.Aim)
	stage.interact.start()
	while true do
		task.wait()
		settleMom()
		local options = {}
		for _, chair in chairs do
			if chair ~= held then
				table.insert(options, chair)
			end
		end
		table.insert(options, photo)
		if held then
			held.back = held.back or { at = held.at, reach = tuning.ChairReach, hint = "ReturnChair" }
			table.insert(options, held.back)
			table.insert(options, spot)
		else
			tellNo.at = mom:GetPivot().Position + Vector3.yAxis * 4.2
			table.insert(options, tellNo)
		end
		local focus = look(if held then "SetChair" else "FetchChair", options)
		if stage.interact.used() and focus then
			if focus == spot then
				local model, kind = ghost :: Model, held.kind
				obey(stage, mom, model, kind)
				break
			elseif focus == tellNo then
				refuse(stage, mom, ren, chairs)
				break
			elseif focus == photo then
				stage.interact.stop()
				stage.ui.goal(nil)
				stage.control.holdWalking("scene", true)
				stage.control.lookAt(photo.at, 0)
				stage.audio.play("Paper")
				stage.photo.view(stage.ui, function()
					stage.audio.play("Paper")
					StoryNote:FireServer("sawPhoto")
				end)
				stage.control.lookAt(nil)
				stage.control.holdWalking("scene", false)
				look = stage.watch(tuning.Aim)
				stage.interact.start()
			elseif held and focus == held.back then
				putBack()
				stage.audio.play("ChairDown", { at = focus.at, scale = 0.7 })
			else
				take(focus)
			end
		end
	end

	stage.fade.black(1.8)
	task.wait(2.4)
end

return Request
