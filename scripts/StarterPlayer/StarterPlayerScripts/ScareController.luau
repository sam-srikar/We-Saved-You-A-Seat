-- The three scare sounds. Volume 1 is full scare volume. Ren's is a little quieter than Mom's.
local SOUNDS = {
	MomNight1 = { Id = 71675408542700, Volume = 1 }, -- over the bed, cut off after 1 second
	MomNight2 = { Id = 89471755488707, Volume = 1 }, -- the 3 second one, loud for the first second
	Ren = { Id = 91310929818371, Volume = 0.9 }, -- 0.6 seconds, played once: his kitchen smile, and night 1
}
local SOFTER_VOLUME = 0.35 -- times the volume of all three, with "Softer scares"
local LEAN_VOLUME = 0.1 -- times the volume of Mom's night 2 sound, while she leans in

-- All scares go through here. Every timing is in this table, in seconds.
local TIMING = {
	QuietFade = 0.35, -- how fast the background sound drops away
	QuietBefore = 1.55, -- full silence before a scare can happen
	RandomDelay = 0.4, -- up to this much extra, so it never feels like clockwork
	Hold = 1.1, -- he just stands there before he speaks

	SmileQuiet = 2, -- silence in the kitchen before the view turns to his first wide smile

	EyesClosed = 1.9, -- silence in the dark, when the player went straight to bed

	FakeQuiet = 2, -- the fake-out: silence with nothing at the end
	FakeAfterTick = 0.5, -- the pipe ticks, then this long until sound returns
	FakeReturn = 0.7, -- how fast it returns
	FakeRest = 1.2, -- normal sound before the real silence may start

	-- Mom over the bed, at the end of night 1
	BedEyesClose = 0.5,
	BedSilence = 2, -- eyes closed, all sound gone
	BedEyesOpen = 0.5,
	BedCeiling = 2, -- eyes open, nothing there
	BedDark = 0.7, -- eyes closed again
	BedHold = 1, -- her face, then a cut to black
	BedBlackHold = 2, -- silence in the black

	-- Mom in the kitchen on night 2
	BigQuiet = 0.6, -- all sound gone, light still on
	Dark = 2, -- the light is out
	SeeEmpty = 0.7, -- at least this long to notice the empty chairs
	TurnLimit = 4, -- it happens by now, even if they never turn
	Still = 1, -- her face, and nothing moves
	LeanIn = 1.5, -- she leans in, with the sound almost gone
	Widen = 0.5, -- her smile widens, then a cut to black
	SoundDrop = 0.3, -- how long the sound takes to fall away when she starts to lean
	BlackHold = 2, -- silence in the black

	-- Breakfast, on "Who, dear?"
	RealEyes = 0.15, -- her eyes are real for this long, once, with no sound

	SettlePose = 1.3, -- off stage, to get him into his pose before anyone sees him
	LoadLimit = 6, -- longest wait for sounds to load
}

-- Where he stands and what counts as seeing him. Studs, degrees, parts of the screen.
local PLACING = {
	Behind = 2.9, -- one step behind the player
	BehindSofter = 4.6, -- further off with "Softer scares"
	TooClose = 2.1,
	TooFar = 5.5,
	Moved = 0.4, -- picks a new spot once the player has moved this far
	ScreenEdge = 0.16, -- he must be at least this far in from the side of the screen
	HeadHeight = 3.45,
	AimBelow = 4,

	Turned = 35, -- degrees the view has to turn to set off Mom's night 2 scare
	FaceTall = 0.8, -- studs of her face that fill the screen from top to bottom
	FaceWide = 0.8, -- and at least this much from side to side, on an upright phone
	FaceUp = 0.105, -- studs her face plate sits above the middle, so the face she shows is centered
	FaceSofter = 4.2, -- studs away with "Softer scares"
	LeanTo = 0.85, -- she ends this much of the way from the view that she started
	SmileWider = 1.07, -- times her smile's width, at the very end
	Aside = Vector3.new(40, 0, 0), -- from the off-stage spot to where she waits for the close-up
}

-- The light in both of Mom's close-ups.
local LOOK = {
	Tint = Color3.new(1.62, 1.58, 1.5), -- above 1 brightens
	Contrast = 0, -- any more and her irises turn solid black
	Brightness = 0,
}

local ContentProvider = game:GetService("ContentProvider")
local Players = game:GetService("Players")
local GuiService = game:GetService("GuiService")
local Lighting = game:GetService("Lighting")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")

local CharacterFace = require(script.Parent:WaitForChild("CharacterFace"))
local Audio = require(script.Parent:WaitForChild("Audio"))
local PlayerControl = require(script.Parent:WaitForChild("PlayerControl"))
local Config = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Config"))

local ScareController = {}
ScareController.Timing = TIMING

-- The title screen's "Softer scares" option sets this attribute on the player.
local function softer(): boolean
	return Players.LocalPlayer:GetAttribute("SofterScares") == true
end

local function flat(v: Vector3): Vector3
	return Vector3.new(v.X, 0, v.Z)
end

-- The scare sounds sit in SoundService, not in the room, so they are equally loud everywhere.
local sounds: { [string]: Sound } = {}
local soundFolder = Instance.new("Folder")
soundFolder.Name = "ScareSounds"
for name, info in SOUNDS do
	local sound = Instance.new("Sound")
	sound.Name = name
	sound.SoundId = `rbxassetid://{info.Id}`
	sound.Volume = info.Volume
	sound.Parent = soundFolder
	sounds[name] = sound
end
soundFolder.Parent = SoundService

-- Fetched as soon as the game starts, long before the first scare.
task.spawn(function()
	local list = {}
	for _, sound in sounds do
		table.insert(list, sound)
	end
	ContentProvider:PreloadAsync(list, function(id: string, status: Enum.AssetFetchStatus)
		if status ~= Enum.AssetFetchStatus.Success then
			warn(`Scare sound {id} didn't load: {status.Name}`)
		end
	end)
end)

local function playScare(name: string)
	local sound = sounds[name]
	local master = Players.LocalPlayer:GetAttribute("Volume") or Config.Settings.Volume
	sound.Volume = SOUNDS[name].Volume * master * (if softer() then SOFTER_VOLUME else 1)
	sound.TimePosition = 0
	sound:Play()
end

-- Picture and sound in one frame. `show` runs just before the camera is worked out for that frame.
-- `priority` is where in the frame it happens. The default is just before the camera moves.
local function land(show: () -> (), sound: string, priority: number?)
	local landed = false
	RunService:BindToRenderStep("Scare", priority or Enum.RenderPriority.Camera.Value - 5, function()
		RunService:UnbindFromRenderStep("Scare")
		show()
		playScare(sound)
		landed = true
	end)
	repeat
		task.wait()
	until landed
end

-- Freezes a character with their face toward someone taller, `away` studs in front of them.
local function freeze(model: Model, away: number, eyeHeight: number)
	model:SetAttribute("Still", false)
	model:SetAttribute("Expression", "Blank")
	model:SetAttribute("LookAt", (model:GetPivot() * CFrame.new(0, eyeHeight, -away)).Position)
	task.wait(TIMING.SettlePose)
	model:SetAttribute("Still", true)
end

-- Waits until these sounds are in memory, scare sounds or any others. Call while the screen is black.
function ScareController.load(names: { string })
	local function ready(): boolean
		for _, name in names do
			local sound = sounds[name]
			if sound and not (sound.IsLoaded and sound.TimeLength > 0) or not sound and not Audio.ready({ name }) then
				return false
			end
		end
		return true
	end
	local waited = 0
	while not ready() and waited < TIMING.LoadLimit do
		waited += task.wait()
	end
end

-- Call while the screen is black. Loads the sounds and gets the character into his pose off stage.
function ScareController.prepare(model: Model)
	ScareController.load({ "Ren", "PipeTick" })
	freeze(model, PLACING.Behind, 4.8)
end

-- The same silence as a real scare, and then nothing but a pipe.
function ScareController.fakeOut(pipe: Vector3)
	Audio.hush(true, TIMING.QuietFade)
	task.wait(TIMING.QuietFade + TIMING.FakeQuiet)
	Audio.play("PipeTick", { at = pipe })
	task.wait(TIMING.FakeAfterTick)
	Audio.hush(false, TIMING.FakeReturn)
	task.wait(TIMING.FakeReturn + TIMING.FakeRest)
end

-- Drops the sound, then waits for the player to turn around or for `opened()` to return true.
-- `area` keeps him off the walls: { minX, maxX, minZ, maxZ }.
-- Returns once he has been seen. The view stays on him until PlayerControl.lookAt(nil).
function ScareController.behindPlayer(model: Model, area, opened: () -> boolean, onShow: () -> ())
	local camera = workspace.CurrentCamera
	local distance = if softer() then PLACING.BehindSofter else PLACING.Behind
	local spot, pickedFrom = nil, nil

	local function pick()
		local eye = camera.CFrame.Position
		local look = flat(camera.CFrame.LookVector).Unit
		local want = eye - look * distance
		local x = math.clamp(want.X, area.minX, area.maxX)
		local z = math.clamp(want.Z, area.minZ, area.maxZ)
		local short = distance * distance - (x - eye.X) ^ 2
		if (Vector2.new(x, z) - Vector2.new(eye.X, eye.Z)).Magnitude < distance - 0.3 and short > 0 then
			-- The hallway is narrow, so he stands further along it instead.
			local side = if look.Z > 0 then -1 else 1
			if eye.Z + side * distance > area.maxZ or eye.Z + side * distance < area.minZ then
				side = -side
			end
			z = eye.Z + side * math.sqrt(short)
		end
		spot, pickedFrom = Vector3.new(x, 0, z), eye
	end
	local function gap(): number
		return flat(spot - camera.CFrame.Position).Magnitude
	end
	local function inView(): boolean
		local at = camera:WorldToViewportPoint(spot + Vector3.yAxis * PLACING.HeadHeight)
		local across = at.X / camera.ViewportSize.X
		return at.Z > 0 and across > PLACING.ScreenEdge and across < 1 - PLACING.ScreenEdge
	end
	local function visibleAtAll(): boolean
		local at = camera:WorldToViewportPoint(spot + Vector3.yAxis * PLACING.HeadHeight)
		return at.Z > 0 and at.X > -40 and at.X < camera.ViewportSize.X + 40
	end

	pick()
	Audio.hush(true, TIMING.QuietFade)
	local quiet, wasOpened = 0, false
	while true do
		quiet += task.wait()
		wasOpened = wasOpened or opened()
		local armed = quiet >= TIMING.QuietFade + TIMING.QuietBefore

		-- He is always behind them until the silence has done its work.
		local seen = visibleAtAll()
		if (seen and not armed) or (not seen and (camera.CFrame.Position - pickedFrom).Magnitude > PLACING.Moved) then
			pick()
		elseif gap() < PLACING.TooClose or gap() > PLACING.TooFar then
			pick()
		end

		if armed and (wasOpened or inView()) then
			task.wait(math.random() * TIMING.RandomDelay)
			PlayerControl.holdWalking("scene", true)
			if wasOpened and softer() then
				-- No sudden cut: the view comes round to him first.
				PlayerControl.lookAt(spot + Vector3.yAxis * PLACING.HeadHeight, PLACING.AimBelow)
				repeat
					task.wait()
				until inView()
			end
			if (wasOpened or inView()) and gap() >= PLACING.TooClose then
				break
			end
			PlayerControl.holdWalking("scene", false)
		end
	end

	local cut = wasOpened and not inView()
	land(function()
		local eye = flat(camera.CFrame.Position)
		model:PivotTo(CFrame.lookAt(spot, eye))
		PlayerControl.lookAt(spot + Vector3.yAxis * PLACING.HeadHeight, PLACING.AimBelow, cut)
		onShow()
	end, "Ren")
	task.wait(TIMING.Hold)
end

-- His first wide smile, in the kitchen. `turn` puts the smile on and starts turning the view to him.
-- The sound lands on the frame his face comes into view. Doesn't wait for that.
-- Call Audio.hush(false) afterwards to bring the footsteps back.
function ScareController.smile(model: Model, turn: () -> ())
	Audio.hush(true, TIMING.QuietFade)
	task.wait(TIMING.SmileQuiet)
	turn()
	local camera = workspace.CurrentCamera
	-- Just after FirstPerson has set the view for this frame.
	RunService:BindToRenderStep("Scare", Enum.RenderPriority.Camera.Value + 2, function()
		local at = camera:WorldToViewportPoint(model.Head.Position)
		local across, down = at.X / camera.ViewportSize.X, at.Y / camera.ViewportSize.Y
		if at.Z > 0 and across > PLACING.ScreenEdge and across < 1 - PLACING.ScreenEdge and down > 0 and down < 1 then
			RunService:UnbindFromRenderStep("Scare")
			playScare("Ren")
		end
	end)
end

-- The player went straight to bed. The screen is black and he is already standing there.
function ScareController.openEyes(model: Model, onShow: () -> ())
	Audio.hush(true, TIMING.QuietFade)
	local camera = workspace.CurrentCamera
	local away = flat(camera.CFrame.Position - model:GetPivot().Position).Magnitude
	freeze(model, away, camera.CFrame.Position.Y)
	task.wait(math.max(0, TIMING.QuietFade + TIMING.EyesClosed - TIMING.SettlePose) + math.random() * TIMING.RandomDelay)
	land(onShow, "Ren")
	task.wait(TIMING.Hold)
end

-- Loads Mom's uploaded eyes and smile and keeps them in memory, or lets them go.
function ScareController.keepFace(mom: Model, keep: boolean)
	local face = CharacterFace.of(mom)
	if face then
		face:keepPictures(keep)
	end
end

-- The same, and waits for them. Call while the screen is black.
function ScareController.loadFace(mom: Model)
	local waited = 0
	while waited < TIMING.LoadLimit do
		local face = CharacterFace.of(mom)
		if face then
			face:keepPictures(true)
			if face:picturesLoaded() then
				return
			end
		end
		waited += task.wait()
	end
end

local slip: { mom: Model, before: string, thread: thread? }? = nil

local function endSlip()
	if slip then
		slip.mom:SetAttribute("Expression", slip.before)
		slip = nil
	end
end

-- Her eyes are real for a moment, then nothing happened. Doesn't wait. Does nothing if the
-- pictures aren't in memory.
function ScareController.eyesSlip(mom: Model)
	local face = CharacterFace.of(mom)
	if slip or not face or not face:picturesLoaded(true) then
		return
	end
	local this = { mom = mom, before = mom:GetAttribute("Expression") }
	slip = this
	mom:SetAttribute("Expression", "realEyes")
	task.delay(TIMING.RealEyes, function()
		if slip == this then
			endSlip()
		end
	end)
end

local shade: ColorCorrectionEffect? = nil
local uplight: GuiObject? = nil
local hidden: { BasePart } = {}
local widened: any = nil

-- Puts Mom off stage in front of the small dark set, posed and lit, before anyone sees her.
-- Call with her already out of the house, then give her a moment before `closeUpView`.
local function poseCloseUp(mom: Model, expression: string)
	local tint = Instance.new("ColorCorrectionEffect")
	tint.Name = "CloseUpShade"
	tint.TintColor = LOOK.Tint
	tint.Contrast = LOOK.Contrast
	tint.Brightness = LOOK.Brightness
	tint.Enabled = false
	tint.Parent = Lighting
	shade = tint
	mom:PivotTo(mom:GetPivot() + PLACING.Aside)
	mom:SetAttribute("Pose", "Stand")
	mom:SetAttribute("Still", false)
	mom:SetAttribute("LookAt", mom.Head.FacePlate.Position + mom:GetPivot().LookVector * 20)
	mom:SetAttribute("Expression", expression)
	-- Only her face may catch the light, so everything else that is bone-colored goes, until the scene ends.
	-- LocalTransparencyModifier, because changing pose sets the ordinary Transparency.
	for _, part in mom:GetDescendants() do
		if part:IsA("BasePart") and part.Name ~= "Head" and part.Color == mom.Head.Color then
			table.insert(hidden, part)
			part.LocalTransparencyModifier = 1
		end
	end
	uplight = mom.Head.FacePlate.Face.Canvas.Uplight
	uplight.Visible = true
end

-- Moves the set behind her. Returns the middle of her face, the way she faces, and a function
-- that cuts the view to her. That one runs inside `land`; it returns how far away the view is.
local function closeUpView(mom: Model, closeUp: Model): (Vector3, Vector3, () -> number)
	local camera = workspace.CurrentCamera
	local forward = mom:GetPivot().LookVector
	local middle = mom.Head.FacePlate.Position - Vector3.new(0, PLACING.FaceUp, 0)
	closeUp:PivotTo(CFrame.lookAt(middle, middle + forward))
	return middle, forward, function()
		local view = 2 * math.tan(math.rad(camera.FieldOfView / 2))
		local aspect = camera.ViewportSize.X / camera.ViewportSize.Y
		local away = math.max(PLACING.FaceTall / view, PLACING.FaceWide / (view * aspect))
		if softer() then
			away = PLACING.FaceSofter
		end
		-- After the game's own camera, so nothing the player does can pull the view off her.
		RunService:BindToRenderStep("ScareView", Enum.RenderPriority.Last.Value, function()
			camera.CFrame = CFrame.lookAt(middle + forward * away, middle)
		end)
		shade.Enabled = true
		GuiService.TouchControlsEnabled = false -- the thumbstick on a phone would shine in the dark
		return away
	end
end

-- When a scare really began: the frame it was shown in, or later if that frame was slow to draw.
local function began(shown: number): number
	return math.max(shown, os.clock() - 1 / 60)
end

-- Runs `step` with 0 to 1 until `seconds` after `from`, give or take half a frame.
local function untilTime(from: number, seconds: number, step: ((number) -> ())?)
	local start = os.clock()
	local span = math.max(0.001, from + seconds - start)
	while os.clock() - from < seconds - 1 / 120 do
		task.wait()
		if step then
			local t = math.clamp((os.clock() - start) / span, 0, 1)
			step(t * t * (3 - 2 * t))
		end
	end
end

-- Mom over the bed. Call with the player lying down and Mom out of the house. `room` has the
-- scene's own actions: close(seconds) and open(seconds) are the player's eyes, ceiling() points
-- the view straight up, black() cuts to black. `closeUp` is the same small dark set as on night 2.
function ScareController.overBed(mom: Model, closeUp: Model, room)
	room.close(TIMING.BedEyesClose)
	task.wait(TIMING.BedEyesClose)
	Audio.hush(true, TIMING.QuietFade)
	poseCloseUp(mom, "BedScare")
	task.wait(TIMING.QuietFade + TIMING.BedSilence)
	local _, _, cut = closeUpView(mom, closeUp)

	room.ceiling()
	room.open(TIMING.BedEyesOpen)
	task.wait(TIMING.BedEyesOpen + TIMING.BedCeiling)
	room.close(TIMING.BedEyesClose)
	task.wait(TIMING.BedEyesClose)
	-- Behind closed eyes the view is already on her, so nothing is drawn for the first time in the scare.
	cut()
	task.wait(TIMING.BedDark + math.random() * TIMING.RandomDelay)

	local landed = 0
	land(function()
		room.open(0)
		landed = os.clock()
	end, "MomNight1", Enum.RenderPriority.Last.Value - 1)
	untilTime(began(landed), TIMING.BedHold)
	room.black()
	RunService:UnbindFromRenderStep("ScareView")
	sounds.MomNight1:Stop()
	task.wait(TIMING.BedBlackHold)
end

-- Mom on night 2. Call when the player steps toward the table. `room` has the scene's own actions:
-- dark() and light() switch the light, vanish() empties the chairs, black() cuts to black.
-- `closeUp` is a small, almost black hallway from ReplicatedStorage.SceneProps. She waits in it
-- off stage, already posed and lit, and the view cuts to her.
function ScareController.emptyChairs(mom: Model, closeUp: Model, room)
	local camera = workspace.CurrentCamera
	PlayerControl.holdWalking("scene", true)
	Audio.hush(true, TIMING.QuietFade)
	task.wait(TIMING.QuietFade + TIMING.BigQuiet)

	room.dark()
	room.vanish()
	local face = CharacterFace.of(mom)
	local ready = face ~= nil and face:picturesLoaded()
	poseCloseUp(mom, mom:GetAttribute("ScareFace") or if ready then Config.ScareFace else Config.ScareFaceDrawn)
	widened = face
	task.wait(TIMING.Dark)
	local middle, forward, cut = closeUpView(mom, closeUp)
	local pivot = mom:GetPivot()

	room.light()
	local from = flat(camera.CFrame.LookVector).Unit
	local waited = 0
	while waited < TIMING.TurnLimit do
		waited += task.wait()
		local turned = math.deg(math.acos(math.clamp(flat(camera.CFrame.LookVector).Unit:Dot(from), -1, 1)))
		if waited > TIMING.SeeEmpty and turned > PLACING.Turned then
			break
		end
	end
	task.wait(math.random() * TIMING.RandomDelay)

	local landed, away = 0, 0
	land(function()
		away = cut()
		if face then
			face:settleEyes(middle + forward * away)
		end
		landed = os.clock()
	end, "MomNight2", Enum.RenderPriority.Last.Value - 1)
	landed = began(landed)
	untilTime(landed, TIMING.Still)
	local sound = sounds.MomNight2
	TweenService:Create(sound, TweenInfo.new(TIMING.SoundDrop, Enum.EasingStyle.Linear), { Volume = sound.Volume * LEAN_VOLUME }):Play()
	untilTime(landed, TIMING.Still + TIMING.LeanIn, function(t)
		mom:PivotTo(pivot + forward * away * (1 - PLACING.LeanTo) * t)
	end)
	untilTime(landed, TIMING.Still + TIMING.LeanIn + TIMING.Widen, function(t)
		if face then
			face:widen(1 + (PLACING.SmileWider - 1) * t)
		end
	end)
	room.black()
	RunService:UnbindFromRenderStep("ScareView")
	sound:Stop()
	task.wait(TIMING.BlackHold)
end

-- Lets go of everything, when a scene ends or is cut short.
function ScareController.reset()
	RunService:UnbindFromRenderStep("Scare")
	RunService:UnbindFromRenderStep("ScareView")
	for _, sound in sounds do
		sound:Stop()
	end
	PlayerControl.lookAt(nil)
	endSlip()
	GuiService.TouchControlsEnabled = true
	for _, part in hidden do
		part.LocalTransparencyModifier = 0
	end
	table.clear(hidden)
	if shade then
		shade:Destroy()
		shade = nil
	end
	if widened then
		widened:widen(1)
		widened = nil
	end
	if uplight then
		uplight.Visible = false
		uplight = nil
	end
end

return ScareController
