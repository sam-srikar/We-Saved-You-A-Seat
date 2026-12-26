-- Scene 9. Everything is normal. The view goes round to the back of the fifth chair.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TextService = game:GetService("TextService")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Palette = require(Shared:WaitForChild("Palette"))
local Lines = require(Shared:WaitForChild("Dialogue")).Chair

local tuning = Config.Chair
local SIDE = Vector3.new(-7.2, 4.5, 28.9) -- beside the chair, before its back can be seen
local SIDE_LOOK = Vector3.new(-11.5, 3, 30.1)
local PIXELS = 400 -- per stud
local GROW = 4 -- written small and scaled up sharp, because text size stops at 100

local Chair = {}

local function smooth(t: number): number
	return t * t * (3 - 2 * t)
end

-- Runs `step` with 0 to 1 over some seconds.
local function over(seconds: number, step: (number) -> ())
	local clock = 0
	while clock < seconds do
		clock += task.wait()
		step(smooth(math.min(1, clock / seconds)))
	end
end

local FONT = Font.fromEnum(Config.Text.Font)

-- Places something by the canvas's own units, 100 to a stud, measured from its middle. As parts of
-- the canvas, because pixel offsets round to whole numbers and thin scratches would vanish.
local function put(item: GuiObject, parent: Instance, x: number, y: number, wide: number, tall: number)
	local units = parent:GetAttribute("Units") :: Vector2
	item.AnchorPoint = Vector2.new(0.5, 0.5)
	item.Position = UDim2.fromScale(0.5 + x / units.X, 0.5 + y / units.Y)
	item.Size = UDim2.fromScale(wide / units.X, tall / units.Y)
end

local function writing(parent: Instance, text: string, size: number, color: Color3, see: number, x: number, y: number, turn: number, layer: number)
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	put(label, parent, x, y, size * 2 + #text * size, size * 2)
	label.Rotation = turn
	label.FontFace = FONT
	label.Text = text
	label.TextSize = size
	label.TextColor3 = color
	label.TextTransparency = see
	label.ZIndex = layer
	label.Parent = parent
end

-- One thin scratch. It fades to nothing at both ends, like a nail lifting off.
local function scratch(parent: Instance, color: Color3, see: number, x: number, y: number, long: number, thick: number, turn: number, layer: number, blunt: boolean?)
	local line = Instance.new("Frame")
	line.BorderSizePixel = 0
	line.BackgroundColor3 = color
	line.BackgroundTransparency = see
	put(line, parent, x, y, long, thick)
	line.Rotation = turn
	line.ZIndex = layer
	if not blunt then
		local taper = Instance.new("UIGradient")
		taper.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(0.14, 0.15),
			NumberSequenceKeypoint.new(0.6, 0),
			NumberSequenceKeypoint.new(1, 1),
		})
		taper.Parent = line
	end
	line.Parent = parent
end

local function width(text: string): number
	local ask = Instance.new("GetTextBoundsParams")
	ask.Font = FONT
	ask.Text = text
	ask.Size = 50
	ask.Width = 10000
	return TextService:GetTextBoundsAsync(ask).X / 50
end

-- The letters of a name and where the middle of each one falls, for text of size 1. Scripts whose
-- letters join up stay in one piece, or they would fall apart.
local function letters(name: string): { { text: string, x: number } }
	for _, code in utf8.codes(name) do
		if code >= 0x590 and (code < 0x3040 or code > 0xD7A3) then
			return { { text = name, x = 0 } }
		end
	end
	local found, all = {}, width(name)
	local before = 0
	for first, last in utf8.graphemes(name) do
		local after = width(name:sub(1, last))
		if name:sub(first, last) ~= " " then
			table.insert(found, { text = name:sub(first, last), x = (before + after - all) / 2 })
		end
		before = after
	end
	return found
end

-- Claws the name into the wood. Every letter is torn out in passes that don't line up, then left
-- standing slivers of wood split it into strokes, all raked the same way, and single scratches
-- overshoot its ends. `deep` is the refused chair.
local RAKE = -64 -- degrees; the way the hand was moving
local function claw(canvas: Frame, pieces, size: number, wood: Color3, deep: boolean, random: Random)
	local groove = size * (if deep then 0.05 else 0.03)
	local function near(amount: number): number
		return random:NextNumber(-amount, amount) * size
	end
	for _, letter in pieces do
		local x, y = letter.x * size + near(0.02), near(0.07)
		local turn = random:NextNumber(-7, 7)
		local tall = size * random:NextNumber(0.94, 1.1)
		-- The dark inside of the cut, then raw pale wood where it tore.
		writing(canvas, letter.text, tall, Palette.Ink, 0, x + groove * 0.6, y + groove, turn, 10)
		writing(canvas, letter.text, tall, Palette.Ink, 0, x - groove * 0.6, y - groove * 0.5, turn - 2, 10)
		for pass = 1, 3 do
			local main = pass == 2
			writing(canvas, letter.text, tall * random:NextNumber(0.95, 1.05), if main then Palette.Bone else Palette.Fog, if main then 0.1 else 0.4, x + near(if main then 0 else 0.035), y + near(if main then 0 else 0.035), turn + (if main then 0 else random:NextNumber(-5, 5)), 10 + pass)
		end
		-- Slivers of wood left standing, spread evenly so no letter is lost.
		local count = if size < 20 then 4 elseif deep then 6 else 7 -- small letters lose less
		for i = 1, count do
			local along = (i - 0.5) / count - 0.5
			scratch(canvas, wood, 0, x + along * size * 0.95 + near(0.03), y + near(0.16), size * random:NextNumber(0.35, 0.95), size * random:NextNumber(0.014, 0.034), RAKE + random:NextNumber(-9, 9), 14)
		end
		-- Nicks along the top and bottom edges.
		for _ = 1, 5 do
			local edge = if random:NextNumber() < 0.5 then -0.24 else 0.27
			scratch(canvas, wood, 0, x + near(0.25), y + edge * size + near(0.06), size * random:NextNumber(0.08, 0.2), size * random:NextNumber(0.03, 0.06), random:NextNumber(-80, -20), 14, true)
		end
		-- Where a nail went past the end of a stroke.
		for _ = 1, 3 do
			-- Mostly beyond the letter, so it doesn't cross out what it belongs to.
			local up = if random:NextNumber() < 0.5 then -1 else 1
			local px, py, long = x + near(0.2) - up * size * 0.16, y + up * size * random:NextNumber(0.28, 0.42), size * random:NextNumber(0.5, 0.95)
			local tilt, thick = RAKE + random:NextNumber(-10, 10), size * random:NextNumber(0.014, 0.03)
			scratch(canvas, Palette.Ink, 0, px + thick, py + thick, long, thick * 1.4, tilt, 8)
			scratch(canvas, if deep then Palette.Bone else Palette.Fog, 0.1, px, py, long, thick, tilt, 9)
		end
	end
end

-- Four nails dragged along together, further than the letters go. They run under the letters, so
-- a long name in small writing can still be read.
local function drag(canvas: Frame, x: number, y: number, long: number, gap: number, turn: number, layer: number, random: Random)
	for nail = 0, 3 do
		local at = y + (nail - 1.5) * gap + random:NextNumber(-0.1, 0.1) * gap
		local length = long * random:NextNumber(0.75, 1)
		local tilt = turn + random:NextNumber(-1.5, 1.5)
		local slide = x + random:NextNumber(-0.05, 0.05) * long
		local thick = random:NextNumber(0.5, 0.95)
		scratch(canvas, Palette.Ink, 0, slide, at + 0.6, length, thick + 0.7, tilt, layer)
		scratch(canvas, Palette.Fog, 0.15, slide, at, length, thick, tilt, layer + 1)
	end
end

-- The flat pieces of the chair's back, highest first, and the side that faces away from the table.
local function backOf(chair: Model): ({ BasePart }, Enum.NormalId)
	local pieces = {}
	for _, part in chair:GetChildren() do
		if part.Name == "BackPanel" or part.Name == "Slat" then
			table.insert(pieces, part)
		end
	end
	table.sort(pieces, function(a, b)
		return a.Position.Y > b.Position.Y
	end)
	local away = -chair:GetPivot().LookVector
	for _, side in { Enum.NormalId.Front, Enum.NormalId.Back } do
		if pieces[1].CFrame:VectorToWorldSpace(Vector3.fromNormalId(side)):Dot(away) > 0.9 then
			return pieces, side
		end
	end
	error("The chair has no back to write on")
end

-- Something to write on, 100 units to a stud.
local function surface(part: BasePart, side: Enum.NormalId): Frame
	local gui = Instance.new("SurfaceGui")
	gui.Name = "NameOnChair"
	gui.Face = side
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = PIXELS
	gui.LightInfluence = 1
	gui.ClipsDescendants = true
	local canvas = Instance.new("Frame")
	canvas.BackgroundTransparency = 1
	canvas.AnchorPoint = Vector2.new(0.5, 0.5)
	canvas.Position = UDim2.fromScale(0.5, 0.5)
	canvas.Size = UDim2.fromScale(1 / GROW, 1 / GROW)
	canvas:SetAttribute("Units", Vector2.new(part.Size.X, part.Size.Y) * 100)
	canvas.Parent = gui
	local grow = Instance.new("UIScale")
	grow.Scale = GROW
	grow.Parent = canvas
	gui.Parent = part
	return canvas
end

-- Only this player, on this device, ever sees their own display name here.
local function putName(chair: Model, refused: boolean): BasePart
	local pieces, side = backOf(chair)
	local name = Lines.NameOnChair:gsub("{name}", function()
		return Players.LocalPlayer.DisplayName
	end)

	-- As large as fits on the top piece, however long the name is.
	local across, tall = pieces[1].Size.X * 100, pieces[1].Size.Y * 100
	local wide = width(name)
	local size = math.min(across * 0.8 / wide, tall * (if refused then 1 else 0.75), 62)
	local cut = letters(name)
	local wood = pieces[1].Color
	local random = Random.new(5)
	local canvas = surface(pieces[1], side)

	if not refused then
		claw(canvas, cut, size, wood, false, random)
		local reach = math.min(across * 0.98, wide * size * 1.5 + 14)
		drag(canvas, across * 0.03, size * 0.18, reach, math.max(size * 0.17, 4), -9, 6, random)
		return pieces[1]
	end

	-- Deeper, and over itself: older tries underneath, then the one that can be read.
	for i = 1, 5 do
		writing(canvas, name, size * random:NextNumber(0.88, 1.08), if i % 2 == 0 then Palette.Ash else Palette.Ink, random:NextNumber(0.35, 0.6), random:NextNumber(-0.09, 0.09) * across, random:NextNumber(-0.16, 0.16) * tall, random:NextNumber(-9, 9), i)
	end
	claw(canvas, cut, size, wood, true, random)
	drag(canvas, -across * 0.06, size * 0.1, across * 0.98, math.max(size * 0.2, 4), -12, 6, random)
	drag(canvas, across * 0.14, -size * 0.12, across * 0.7, math.max(size * 0.14, 3), 14, 6, random)
	drag(canvas, across * 0.05, size * 0.3, across * 0.8, math.max(size * 0.09, 2.5), -6, 7, random)

	-- And again on every piece below.
	for index = 2, #pieces do
		local piece = pieces[index]
		local below = surface(piece, side)
		local half, high = piece.Size.X * 50, piece.Size.Y * 50
		local slide = math.max(4, half - wide * size * 0.35)
		for i = 1, 5 do
			writing(below, name, size * random:NextNumber(0.6, 0.95), if i % 2 == 0 then Palette.Fog else Palette.Ash, random:NextNumber(0.25, 0.55), random:NextNumber(-slide, slide), random:NextNumber(-high, high) * 0.5, random:NextNumber(-10, 10), i)
		end
		for _ = 1, 26 do
			scratch(below, piece.Color, 0, random:NextNumber(-half, half), random:NextNumber(-high, high) * 0.6, size * random:NextNumber(0.4, 1), size * random:NextNumber(0.02, 0.05), RAKE + random:NextNumber(-12, 12), 9)
		end
		drag(below, random:NextNumber(-10, 10), 0, half * 1.7, high * 0.3, random:NextNumber(-12, 12), 17, random)
	end
	return pieces[1]
end

---------------------------------------------------------------- someone behind the chair

-- A long shadow lying on the table: shoulders first, then a head at the far end. Three soft layers,
-- drawn before the scene starts. Returns a function that brings it in: 0 is nothing, 1 is all of it.
-- Turned so the top of the drawing points away from the player.
local SHADOW = { at = CFrame.new(-12.25, 2.984, 34) * CFrame.Angles(0, math.pi / 2, 0), size = Vector3.new(7, 0.004, 3.8) }
local PLACE_REACH = 36 -- anything along the middle of the table, south of this, is under the shadow

local function shadowOnTable(stage, things: { Instance }): (number) -> ()
	local sheet = Instance.new("Part")
	sheet.Name = "TableShadow"
	sheet.Anchored, sheet.CanCollide, sheet.CanQuery, sheet.CanTouch = true, false, false, false
	sheet.CastShadow = false
	sheet.Transparency = 1
	sheet.Size, sheet.CFrame = SHADOW.size, SHADOW.at
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Top
	gui.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
	gui.CanvasSize = Vector2.new(380, 700) -- 100 to a stud; the bottom edge is nearest the player
	gui.LightInfluence = 1
	gui.Parent = sheet
	local layers = {}
	for i = 1, 3 do
		local soft = (i - 1) * 12
		local layer = Instance.new("Frame")
		layer.BackgroundTransparency = 1
		layer.Size = UDim2.fromScale(1, 1)
		layer.Parent = gui
		local function shape(x: number, y: number, wide: number, long: number, round: number)
			local frame = Instance.new("Frame")
			frame.BorderSizePixel = 0
			frame.BackgroundColor3 = Palette.Ink
			frame.BackgroundTransparency = 1
			frame.AnchorPoint = Vector2.new(0.5, 0)
			frame.Position = UDim2.fromOffset(x, y - soft / 2)
			frame.Size = UDim2.fromOffset(wide + soft, long + soft)
			local corner = Instance.new("UICorner")
			corner.CornerRadius = UDim.new(0, round + soft / 2)
			corner.Parent = frame
			frame.Parent = layer
		end
		shape(190, 150, 88, 134, 44) -- head
		shape(190, 284, 190, 480, 62) -- shoulders and down past the table's edge
		layers[i] = layer
	end
	sheet.Parent = workspace.SceneProps

	-- What stands on the table goes dark with it.
	local dark = {}
	for _, thing in things do
		for _, part in thing:GetDescendants() do
			if part:IsA("BasePart") and part.Position.Z < PLACE_REACH and math.abs(part.Position.X - SHADOW.at.X) < 0.95 then
				dark[part] = part.Color
			end
		end
	end
	return function(t: number)
		for _, layer in layers do
			for _, shape in layer:GetChildren() do
				shape.BackgroundTransparency = 1 - 0.36 * t
			end
			layer.Position = UDim2.fromScale(0, 0.5 * (1 - t))
		end
		for part, color in dark do
			part.Color = color:Lerp(Palette.Ink, 0.72 * t)
		end
	end
end

local TAPS = Vector3.new(2.7, 3, 14) -- Yuki's door, as on night 1
local DOORWAY = Vector3.new(-3, 4.4, 34)
local FAR_DOOR = Vector3.new(0, 3.7, 43.5)
-- Up the hall, through the kitchen doorway and round to the back of the player's chair.
local STEPS = {
	Vector3.new(0, 0.5, 42), Vector3.new(0, 0.5, 39.5), Vector3.new(0, 0.5, 37), Vector3.new(-1, 0.5, 34.6),
	Vector3.new(-4, 0.5, 33), Vector3.new(-6.4, 0.5, 30.8), Vector3.new(-8.6, 0.5, 28.8), Vector3.new(-10.6, 0.5, 27.4),
	Vector3.new(-12.2, 0.5, 26.8),
}
local SEAT = Vector3.new(-12.25, 4.6, 29.1) -- the player's eyes, sitting down
local SEAT_LOOK = Vector3.new(-13, 3.35, 33.1)

local function soutaComesHome(stage, mom: Model, ren: Model, chairTop: number, shadow: (number) -> ())
	local camera = workspace.CurrentCamera
	-- Over the back of the chair and down into it.
	local from = camera.CFrame
	local lookFrom = from.Position + from.LookVector * 3
	local lift = math.max(0, chairTop + 0.7 - (from.Position.Y + SEAT.Y) / 2) * 1.3
	over(tuning.ToSeat, function(t)
		local rise = math.sin(math.min(1, t * 1.1) * math.pi) * lift
		camera.CFrame = CFrame.lookAt(from.Position:Lerp(SEAT, t) + Vector3.yAxis * rise, lookFrom:Lerp(SEAT_LOOK, t))
	end)
	task.wait(0.6)

	for i = 1, 3 do
		stage.audio.play("Tap", { at = TAPS })
		if i == 2 then
			ren:SetAttribute("LookAt", DOORWAY)
		end
		task.wait(tuning.TapGap)
	end
	task.wait(tuning.AfterTaps)
	stage.ui.play(Lines.OnlyWall)
	stage.ui.hide()
	task.wait(tuning.WallSilence)

	stage.audio.play("SlowDoor", { at = FAR_DOOR })
	task.wait(tuning.DoorWait)
	for i, point in STEPS do
		stage.audio.play("HeavyStep", { at = point })
		task.wait(if i < #STEPS then tuning.StepGap else tuning.StepsStop)
	end
	over(tuning.ShadowTime, shadow)
	ren:SetAttribute("LookAt", nil)
	ren:SetAttribute("LookDown", true)
	task.wait(tuning.SeeShadow)
	stage.ui.play(Lines.SoutaHome)
	stage.ui.hide()
	task.wait(tuning.HomeHold)
	stage.ui.play(Lines.DontTurn)
	stage.ui.hide()

	-- The view turns anyway. There is nothing back there to see, and the cut comes first.
	local seat = camera.CFrame
	local clock = 0
	while clock < tuning.Turn do
		clock += task.wait()
		local t = math.min(1, clock / tuning.Turn)
		camera.CFrame = CFrame.new(seat.Position) * CFrame.Angles(0, -math.rad(tuning.TurnAngle) * t * t, 0) * seat.Rotation
	end
end

function Chair.play(stage)
	local player = Players.LocalPlayer
	local camera = workspace.CurrentCamera
	stage.control.holdWalking("scene", true)
	stage.fade.black(0)
	stage.doors.set("DoorKitchen", 0)
	local mom = stage.place("Mom", "MomDinner", "Smile", "Sit")
	local ren = stage.place("Ren", "RenDinner", "Neutral", "Sit")
	stage.prop("DinnerPlaces")
	local shadow = shadowOnTable(stage, { stage.prop("FifthPlace"), stage.prop("Food") })
	stage.scare.load({ "Tap", "SlowDoor", "HeavyStep" })
	local chair = stage.fifthChair("FifthChair")
	local panel = putName(chair, player:GetAttribute("Chair") == "refused")
	if player:GetAttribute("SawPhoto") then
		stage.photo.onto(stage.prop("TablePhoto"), true)
	end

	-- From here on it is only a camera. The player's body waits out of sight in the hallway.
	stage.placePlayer("PlayerArrival")
	camera.CameraType = Enum.CameraType.Scriptable
	local first = workspace.House.Markers.PlayerDinner.CFrame
	camera.CFrame = first
	task.wait(1.4)
	stage.fade.clear(2.2)
	task.wait(tuning.Start)
	stage.ui.play(Lines.Sit)
	stage.ui.hide()

	local firstLook = first.Position + first.LookVector * 6
	over(tuning.ToSide, function(t)
		camera.CFrame = CFrame.lookAt(first.Position:Lerp(SIDE, t), firstLook:Lerp(SIDE_LOOK, t))
	end)
	stage.ui.play(Lines.SavedSeat)
	stage.ui.hide()
	task.wait(tuning.Pause)

	-- Round to the back, close enough to read but far enough for the whole name to fit.
	local target = panel.Position
	local view = 2 * math.tan(math.rad(camera.FieldOfView / 2))
	local close = math.clamp(1.6 / (view * camera.ViewportSize.X / camera.ViewportSize.Y), 1.8, 3.9)
	local from = SIDE - target
	local radius, angle = Vector2.new(from.X, from.Z).Magnitude, math.atan2(from.Z, from.X)
	over(tuning.ToBack, function(t)
		local r = radius + (close - radius) * t
		local a = angle + (-math.pi / 2 - angle) * t
		local up = from.Y + (0.3 - from.Y) * t
		camera.CFrame = CFrame.lookAt(target + Vector3.new(math.cos(a) * r, up, math.sin(a) * r), SIDE_LOOK:Lerp(target, math.min(1, t * 1.4)))
	end)
	task.wait(tuning.Hold)
	stage.ui.play(Lines.OnTime)
	stage.ui.hide()
	soutaComesHome(stage, mom, ren, chair:GetAttribute("Top"), shadow)
	stage.fade.black(0)
	stage.ui.reset()
	stage.audio.stopAll()
	task.wait(tuning.Black)
	stage.ui.cards(Lines.Ending, true)
	-- The end of this version. The words stay up.
	while true do
		task.wait(1)
	end
end

return Chair
