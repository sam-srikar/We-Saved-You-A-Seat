-- Draws and animates a character's face with UI: rounded Frames for the eyes,
-- Path2D for lashes, lids, brows, nose and mouth. All positions are in face units,
-- where the face plate is 1000 x 1000 and (500, 500) is its middle.
local ContentProvider = game:GetService("ContentProvider")
local Players = game:GetService("Players")
local Palette = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Palette"))

local CharacterFace = {}
CharacterFace.__index = CharacterFace

local PIXELS_PER_STUD = 800

-- What makes each person's face their own.
local STYLES = {
	Mom = {
		EyeSpacing = 188, -- from the middle of the face to the middle of an eye
		EyeY = 512,
		EyeWidth = 216,
		EyeHeight = 204,
		IrisWidth = 134,
		IrisHeight = 186,
		LashThickness = 24,
		LashWing = 20, -- how far the outer lash flicks out
		BrowY = 338,
		BrowWidth = 150,
		BrowThickness = 11,
		MouthY = 800,
		MouthScale = 1,
		BrowTilt = 0, -- how far the inner end of each brow lifts
		Uploaded = true, -- has the realEyes and longSmile pictures
	},
	Ren = {
		EyeSpacing = 200,
		EyeY = 560,
		EyeWidth = 240,
		EyeHeight = 266, -- taller than the iris, so his eyes look wide
		IrisWidth = 160,
		IrisHeight = 194,
		LashThickness = 15,
		LashWing = 4,
		BrowY = 372,
		BrowWidth = 112,
		BrowThickness = 13,
		MouthY = 822,
		MouthScale = 0.6,
		BrowTilt = 14,
	},
}

-- open: eyelids, 0 shut, 1 normal      lower: how far the lower lid lifts
-- browY: brow height (negative is up)  mouthWidth, mouthCurve: size and bend of the mouth
-- grin: 0 a line, 1 a full band of teeth
-- iris: iris size                      shine: the highlight in the eye
-- gaze: 0 looks straight ahead, 1 follows the player
-- solid: 1 fills the eyes with ink      crescent: 1 makes the grin a crescent of ink with a strip of teeth
-- real: 1 shows the uploaded eyes instead of the drawn ones      long: 1 shows the uploaded smile
-- bite: 1 opens the grin taller, with a line between the teeth
-- stare: 1 swaps the eyes for wide pale ones with small flat pupils, and the brows for straight lines
local EXPRESSIONS = {
	Neutral = { open = 0.95, lower = 0, browY = 0, mouthWidth = 96, mouthCurve = 3, grin = 0, iris = 1, shine = 1, gaze = 0 },
	Smile = { open = 0.9, lower = 0.05, browY = -6, mouthWidth = 184, mouthCurve = 40, grin = 0, iris = 1, shine = 1, gaze = 0 },
	-- The very first too-wide smile: everyday eyes gone wide, and a grin full of teeth,
	-- stretched wider than it first was.
	-- Only for Ren's first line while the player decorates the kitchen.
	FirstWideSmile = { open = 1.12, lower = 0, browY = -26, mouthWidth = 860, mouthCurve = 180, grin = 1, iris = 0.66, shine = 1, gaze = 0, bite = 1 },
	-- The first scare face, kept as it was.
	TooWideSmileOld = { open = 1, lower = 0, browY = 0, mouthWidth = 750, mouthCurve = 190, grin = 1, iris = 1, shine = 0, gaze = 1, stare = 1 },
	-- Mom leaning over the bed at the end of night 1, and nowhere else. The first scare face, but
	-- looking dead ahead, so nothing in it moves.
	BedScare = { open = 1, lower = 0, browY = 0, mouthWidth = 750, mouthCurve = 190, grin = 1, iris = 1, shine = 0, gaze = 0, stare = 1 },
	Blank = { open = 0.94, lower = 0, browY = 6, mouthWidth = 110, mouthCurve = 0, grin = 0, iris = 1, shine = 0, gaze = 0 },
	LookingAtPlayer = { open = 1.02, lower = 0, browY = -4, mouthWidth = 184, mouthCurve = 40, grin = 0, iris = 0.88, shine = 1, gaze = 1 },
}
-- Mom's scare faces are the everyday smile with only these things changed.
local function fromSmile(changes)
	local copy = table.clone(EXPRESSIONS.Smile)
	for key, value in changes do
		copy[key] = value
	end
	return copy
end
EXPRESSIONS.TooWideSmile = fromSmile({ solid = 1, crescent = 1, grin = 1, mouthWidth = 740, mouthCurve = 100 })
EXPRESSIONS.InkEyesSmile = fromSmile({ solid = 1 })
-- The two that use the uploaded face image. Only for "Who, dear?" and her night 2 scare.
EXPRESSIONS.realEyes = fromSmile({ real = 1 })
EXPRESSIONS.longSmile = fromSmile({ real = 1, long = 1 })

for _, expression in EXPRESSIONS do
	for _, key in { "stare", "solid", "crescent", "real", "long", "bite" } do
		expression[key] = expression[key] or 0
	end
end

-- With these, nothing about the character moves at all. "tilt" also faces them forward with the
-- head tipped to one side; "hold" stops them exactly as they are.
CharacterFace.Frozen = {
	TooWideSmile = "tilt",
	InkEyesSmile = "tilt",
	TooWideSmileOld = "tilt",
	BedScare = "tilt",
	FirstWideSmile = "tilt",
	longSmile = "tilt",
	realEyes = "hold",
}
CharacterFace.Expressions = EXPRESSIONS

-- The eyes and brows of the too-wide smile.
local STARE = {
	EyeGrow = 1.4, -- times the everyday eye
	Pupil = 0.19, -- of the eye's width
	Rises = 122, -- how far the top edge arches above the corners
	Falls = 118, -- and the bottom edge below them
	Lid = 16, -- how thick the top edge gets in the middle; it tapers to points
	MouthOpen = 0.62, -- a thin, wide mouth: this much of a normal grin's height
	BrowThickness = 7,
	BrowGap = 26, -- between the brow and the top of the eye
}

-- The crescent mouth. Its top edge is the expression's own mouthCurve.
local CRESCENT = {
	CornerY = 690,
	Deep = 100, -- height of the ink in the middle
	TeethTop = 13, -- ink above the teeth
	Teeth = 22, -- height of the strip in the middle
	TeethInset = 0.09, -- how far in from the corners the strip ends, of the mouth's width
}

-- The uploaded face image: one 1024 x 1024 sheet. Rects are in its pixels.
local SHEET = {
	Image = "rbxassetid://128852563867068",
	White = { [-1] = Rect.new(0, 0, 512, 384), [1] = Rect.new(512, 0, 1024, 384) },
	Lids = { [-1] = Rect.new(0, 384, 512, 768), [1] = Rect.new(512, 384, 1024, 768) },
	Iris = Rect.new(0, 768, 256, 1024),
	Smile = Rect.new(256, 768, 1024, 1024),

	EyeWidth = 1.7, -- times the drawn upper lash line
	EyeShape = 4 / 3,
	IrisSize = 0.2724, -- of the eye frame's width
	IrisAt = Vector2.new(0.5, 0.489),
	IrisReach = Vector2.new(0.05, 0.04), -- the furthest it moves, of the frame's width and height
	IrisTime = 0.35, -- seconds; higher follows the player more slowly
	SmileWidth = 3.27, -- times the drawn upper lash line
	SmileShape = 3,
	Waiting = 0.99, -- nearly clear but still Visible, so Roblox keeps the picture in memory
}

local GAZE_REACH_X, GAZE_REACH_Y = 42, 24
-- Many thin arcs, so the corners end in points instead of blunt strokes.
local GRIN_DARK_ARCS, GRIN_TEETH_ARCS = 34, 26
local GRIN_LINE = 6

local function lerp(a: number, b: number, t: number): number
	return a + (b - a) * t
end

local function round(parent: Instance, name: string, color: Color3, z: number): Frame
	local frame = Instance.new("Frame")
	frame.Name = name
	frame.AnchorPoint = Vector2.new(0.5, 0.5)
	frame.BackgroundColor3 = color
	frame.BorderSizePixel = 0
	frame.ZIndex = z
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(1, 0)
	corner.Parent = frame
	frame.Parent = parent
	return frame
end

local attached = setmetatable({}, { __mode = "k" })

-- The face of a character, or nil if it isn't drawn yet.
function CharacterFace.of(model: Model)
	return attached[model]
end

local function picture(parent: Instance, name: string, rect: Rect, z: number): ImageLabel
	local label = Instance.new("ImageLabel")
	label.Name = name
	label.AnchorPoint = Vector2.new(0.5, 0.5)
	label.Position = UDim2.fromScale(0.5, 0.5)
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.BorderSizePixel = 0
	label.Image = SHEET.Image
	label.ImageRectOffset = rect.Min
	label.ImageRectSize = Vector2.new(rect.Width, rect.Height)
	label.ImageTransparency = SHEET.Waiting
	label.Visible = false
	label.ZIndex = z
	label.Parent = parent
	return label
end

function CharacterFace.attach(model: Model, styleName: string)
	local style = STYLES[styleName]
	assert(style, `No face style for "{styleName}"`)
	local plate = model:FindFirstChild("FacePlate", true) :: BasePart
	assert(plate, `{model.Name} has no FacePlate`)

	local old = plate:FindFirstChild("Face")
	if old then
		old:Destroy()
	end

	local gui = Instance.new("SurfaceGui")
	gui.Name = "Face"
	gui.Face = Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = PIXELS_PER_STUD
	gui.LightInfluence = 1
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Global

	local canvas = Instance.new("Frame")
	canvas.Name = "Canvas"
	canvas.Size = UDim2.fromScale(1, 1)
	canvas.BackgroundTransparency = 1
	canvas.Parent = gui

	local self = setmetatable({
		plate = plate,
		style = style,
		canvas = canvas,
		scale = plate.Size.X * PIXELS_PER_STUD / 1000,
		now = table.clone(EXPRESSIONS.Neutral),
		from = nil,
		target = EXPRESSIONS.Neutral,
		progress = 1,
		duration = 0,
		openness = 1, -- blinking multiplies the eyelids by this
		look = Vector2.zero,
		eyes = {},
		dirty = true,
	}, CharacterFace)

	for _, sideSign in { -1, 1 } do
		local eye = { side = sideSign }
		-- The window hides whatever the eyelids cover.
		eye.window = Instance.new("Frame")
		eye.window.Name = "EyeWindow"
		eye.window.BackgroundTransparency = 1
		eye.window.BorderSizePixel = 0
		eye.window.ClipsDescendants = true
		eye.window.Parent = canvas
		eye.iris = round(eye.window, "Iris", Palette.Slate, 2)
		eye.glint = round(eye.window, "Glint", Palette.Ash, 3)
		eye.pupil = round(eye.window, "Pupil", Palette.Ink, 4)
		eye.shine = round(eye.window, "Shine", Palette.Bone, 5)
		-- The wide eye is an outline with pointed corners around a small flat pupil.
		eye.point = self:_path("Point", Palette.Ink, 3)
		eye.edges = {}
		for i = 1, 5 do
			eye.edges[i] = self:_path("WideEye", Palette.Ink, 7)
		end
		-- Dots that close the corners of the outline.
		eye.tips = { round(canvas, "TipIn", Palette.Ink, 7), round(canvas, "TipOut", Palette.Ink, 7) }
		eye.ink = self:_path("InkEye", Palette.Ink, 5)
		eye.lash = self:_path("Lash", Palette.Ink, 7)
		eye.lowerLid = self:_path("LowerLid", Palette.Ash, 6)
		eye.brow = self:_path("Brow", Palette.Ink, 6)
		table.insert(self.eyes, eye)
	end
	self.nose = self:_path("Nose", Palette.Ash, 6)
	self.mouth = self:_path("Mouth", Palette.Ink, 6)
	-- Path2D only draws lines, so the grin is filled with overlapping arcs that
	-- share their end points. That gives it sharp, tapered corners.
	self.grinDark, self.grinTeeth = {}, {}
	for i = 1, GRIN_DARK_ARCS do
		self.grinDark[i] = self:_path("GrinDark", Palette.Ink, 7)
	end
	for i = 1, GRIN_TEETH_ARCS do
		self.grinTeeth[i] = self:_path("GrinTeeth", Palette.Bone, 8)
	end

	self.bite = self:_path("Bite", Palette.Ink, 9)

	if style.Uploaded then
		self:_addPictures()
	end

	-- Light from below, for the close-up: the face falls into shadow toward the forehead.
	local uplight = Instance.new("Frame")
	uplight.Name = "Uplight"
	uplight.Size = UDim2.fromScale(1, 1)
	uplight.BackgroundColor3 = Palette.Ink
	uplight.BorderSizePixel = 0
	uplight.ZIndex = 20
	uplight.Visible = false
	local falloff = Instance.new("UIGradient")
	falloff.Rotation = 90
	falloff.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.4),
		NumberSequenceKeypoint.new(0.3, 0.62),
		NumberSequenceKeypoint.new(0.45, 0.9), -- her eyes stay readable
		NumberSequenceKeypoint.new(0.75, 0.97),
		NumberSequenceKeypoint.new(0.95, 1),
		NumberSequenceKeypoint.new(1, 1),
	})
	falloff.Parent = uplight
	uplight.Parent = canvas

	self:_draw()
	gui.Parent = plate
	attached[model] = self
	return self
end

-- The uploaded eyes and smile. They sit behind everything drawn, so they never cover the
-- everyday face while they wait.
function CharacterFace:_addPictures()
	local style, s = self.style, self.scale
	local lash = style.EyeWidth * 0.96 + style.LashWing * 0.5 -- the drawn upper lash line, end to end
	self.pictures = { eyes = {}, irises = {}, all = {} }
	for _, side in { -1, 1 } do
		local width = lash * SHEET.EyeWidth
		local frame = Instance.new("Frame")
		frame.Name = if side < 0 then "RealEyeLeft" else "RealEyeRight"
		frame.AnchorPoint = Vector2.new(0.5, 0.5)
		frame.BackgroundTransparency = 1
		frame.BorderSizePixel = 0
		frame.Position = UDim2.fromOffset((500 + side * style.EyeSpacing) * s, style.EyeY * s)
		frame.Size = UDim2.fromOffset(width * s, width / SHEET.EyeShape * s)
		frame.Parent = self.canvas
		local white = picture(frame, "White", SHEET.White[side], -3)
		local iris = picture(frame, "Iris", SHEET.Iris, -2)
		local lids = picture(frame, "Lids", SHEET.Lids[side], -1)
		iris.Size = UDim2.fromScale(SHEET.IrisSize, SHEET.IrisSize * SHEET.EyeShape)
		table.insert(self.pictures.irises, iris)
		for _, label in { white, iris, lids } do
			table.insert(self.pictures.eyes, label)
			table.insert(self.pictures.all, label)
		end
	end
	local width = lash * SHEET.SmileWidth
	local smile = picture(self.canvas, "LongSmile", SHEET.Smile, -1)
	smile.Position = UDim2.fromOffset(500 * s, style.MouthY * s)
	smile.Size = UDim2.fromOffset(width * s, width / SHEET.SmileShape * s)
	self.smileWidth = width
	self.pictures.smile = smile
	table.insert(self.pictures.all, smile)
	self.irisLook = Vector2.zero
	self:_placeIrises()
end

function CharacterFace:_placeIrises()
	local at = SHEET.IrisAt + self.irisLook * SHEET.IrisReach
	for _, iris in self.pictures.irises do
		iris.Position = UDim2.fromScale(at.X, at.Y)
	end
end

function CharacterFace:_showPictures(eyes: boolean, smile: boolean)
	local function show(label: ImageLabel, on: boolean)
		label.ImageTransparency = if on then 0 else SHEET.Waiting
		label.Visible = on or self.keeping == true
	end
	for _, label in self.pictures.eyes do
		show(label, eyes)
	end
	show(self.pictures.smile, smile)
end

-- Loads the pictures and keeps them in memory until this is called with false.
function CharacterFace:keepPictures(keep: boolean)
	if not self.pictures or keep == (self.keeping == true) then
		return
	end
	self.keeping = keep
	self:_draw()
	if keep then
		-- Pictures on a character only count as loaded while she is in view, and in her night 2 scare she isn't
		-- until the cut. So a speck of the same sheet stays on the player's own screen.
		local gui = Instance.new("ScreenGui")
		gui.Name = "FaceImageKeeper"
		gui.ResetOnSpawn = false
		local speck = picture(gui, "Sheet", Rect.new(0, 0, 0, 0), 1) -- an empty rect is the whole sheet
		speck.AnchorPoint = Vector2.zero
		speck.Position = UDim2.fromOffset(0, 0)
		speck.Size = UDim2.fromOffset(4, 4)
		speck.Visible = true
		gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
		self.keeper = speck
		task.spawn(function()
			local labels = table.clone(self.pictures.all)
			table.insert(labels, speck)
			ContentProvider:PreloadAsync(labels)
		end)
	elseif self.keeper then
		self.keeper.Parent:Destroy()
		self.keeper = nil
	end
end

-- Stretches the mouth sideways, drawn or uploaded. 1 is its normal width.
function CharacterFace:widen(amount: number)
	self.wider = amount
	if self.pictures then
		local s = self.scale
		self.pictures.smile.Size = UDim2.fromOffset(self.smileWidth * amount * s, self.smileWidth / SHEET.SmileShape * s)
	end
	self.dirty = true
end

-- Whether the sheet is in memory. With `inView`, every picture on the face has to be ready too.
function CharacterFace:picturesLoaded(inView: boolean?): boolean
	if not self.keeper or not self.keeper.IsLoaded then
		return false
	end
	if inView then
		for _, label in self.pictures.all do
			if not label.IsLoaded then
				return false
			end
		end
	end
	return true
end

-- Where someone at `point` is, as seen from the face: right and down are positive, up to 1.
function CharacterFace:_toward(point: Vector3): Vector2
	local eye = self.plate.CFrame:PointToObjectSpace(point)
	local depth = math.max(0.5, -eye.Z)
	return Vector2.new(math.clamp(-eye.X / depth * 1.4, -1, 1), math.clamp(-eye.Y / depth * 1.4, -1, 1))
end

-- Has the uploaded eyes already on `point`, for when they are about to be seen.
function CharacterFace:settleEyes(point: Vector3)
	if self.pictures then
		self.irisLook = self:_toward(point)
		self:_placeIrises()
	end
end

function CharacterFace:_path(name: string, color: Color3, z: number): Path2D
	local path = Instance.new("Path2D")
	path.Name = name
	path.Color3 = color
	path.ZIndex = z
	path.Parent = self.canvas
	return path
end

-- A smooth arc between two points. `bend` moves its middle down (positive) or up.
function CharacterFace:_arc(path: Path2D, x0: number, y0: number, x1: number, y1: number, bend: number, thickness: number)
	local s = self.scale
	local half = (x1 - x0) / 2
	local slope = (y1 - y0) / 2
	local function at(x: number, y: number): UDim2
		return UDim2.fromOffset(x * s, y * s)
	end
	path:SetControlPoints({
		Path2DControlPoint.new(at(x0, y0), at(0, 0), at(half / 3, slope / 3 + bend * 2 / 3)),
		Path2DControlPoint.new(at((x0 + x1) / 2, (y0 + y1) / 2 + bend), at(-half / 3, -slope / 3), at(half / 3, slope / 3)),
		Path2DControlPoint.new(at(x1, y1), at(-half / 3, -slope / 3 + bend * 2 / 3), at(0, 0)),
	})
	path.Thickness = thickness * s
end

-- A solid dot, drawn as a ring with no hole. Drawn as a path like the rest of the wide eye,
-- because rounded Frames show up one frame late the first time a face is seen.
function CharacterFace:_disc(path: Path2D, x: number, y: number, size: number)
	local s = self.scale
	local r = size / 4 * s
	local k = r * 0.5523
	local cx, cy = x * s, y * s
	local at = UDim2.fromOffset
	path.Closed = true
	path:SetControlPoints({
		Path2DControlPoint.new(at(cx, cy - r), at(-k, 0), at(k, 0)),
		Path2DControlPoint.new(at(cx + r, cy), at(0, -k), at(0, k)),
		Path2DControlPoint.new(at(cx, cy + r), at(k, 0), at(-k, 0)),
		Path2DControlPoint.new(at(cx - r, cy), at(0, k), at(0, -k)),
	})
	path.Thickness = size / 2 * s
end

-- A solid upright oval with straight sides, the same shape as the iris. Also a ring with no hole.
function CharacterFace:_oval(path: Path2D, x: number, y: number, width: number, height: number)
	local s = self.scale
	local r = width / 4 * s
	local k = r * 0.5523
	local cx, cy, long = x * s, y * s, (height - width) / 2 * s
	local at = UDim2.fromOffset
	path.Closed = true
	path:SetControlPoints({
		Path2DControlPoint.new(at(cx, cy - long - r), at(-k, 0), at(k, 0)),
		Path2DControlPoint.new(at(cx + r, cy - long), at(0, -k), at(0, 0)),
		Path2DControlPoint.new(at(cx + r, cy + long), at(0, 0), at(0, k)),
		Path2DControlPoint.new(at(cx, cy + long + r), at(k, 0), at(-k, 0)),
		Path2DControlPoint.new(at(cx - r, cy + long), at(0, k), at(0, 0)),
		Path2DControlPoint.new(at(cx - r, cy - long), at(0, 0), at(0, -k)),
	})
	path.Thickness = width / 2 * s
end

function CharacterFace:_crescent(x0: number, x1: number, curve: number)
	local y = CRESCENT.CornerY
	for index, path in self.grinDark do
		path.Visible = true
		self:_arc(path, x0, y, x1, y, curve + (index - 1) / (GRIN_DARK_ARCS - 1) * CRESCENT.Deep, GRIN_LINE)
	end
	local first = curve + CRESCENT.TeethTop
	local inset = (x1 - x0) * CRESCENT.TeethInset
	local drop = 4 * (first + CRESCENT.Teeth / 2) * CRESCENT.TeethInset * (1 - CRESCENT.TeethInset)
	for index, path in self.grinTeeth do
		path.Visible = true
		self:_arc(path, x0 + inset, y + drop, x1 - inset, y + drop, first - drop + (index - 1) / (GRIN_TEETH_ARCS - 1) * CRESCENT.Teeth, 3)
	end
end

function CharacterFace:_draw()
	local e, style, s = self.now, self.style, self.scale
	local open = math.max(0, e.open * self.openness)
	local shut = 1 - math.clamp(open / 0.35, 0, 1) -- lash curve flips as the eye closes

	local bottom = style.EyeY + style.EyeHeight / 2
	local top = lerp(bottom - 14, bottom - style.EyeHeight, open)
	local lidY = bottom - e.lower * style.EyeHeight * math.min(open, 1)

	for _, eye in self.eyes do
		local side = eye.side
		local cx = 500 + side * style.EyeSpacing
		local left = cx - style.EyeWidth / 2

		eye.window.Position = UDim2.fromOffset(left * s, top * s)
		eye.window.Size = UDim2.fromOffset(style.EyeWidth * s, math.max(0, lidY - top) * s)
		eye.window.Visible = open > 0.06

		local ix = cx + self.look.X * GAZE_REACH_X * e.gaze - left
		local iy = bottom - 8 - style.IrisHeight / 2 + self.look.Y * GAZE_REACH_Y * e.gaze - top
		local iw, ih = style.IrisWidth * e.iris, style.IrisHeight * e.iris
		local function place(frame: Frame, x: number, y: number, w: number, h: number)
			frame.Position = UDim2.fromOffset(x * s, y * s)
			frame.Size = UDim2.fromOffset(w * s, h * s)
		end
		place(eye.iris, ix, iy, iw, ih)
		place(eye.pupil, ix, iy - ih * 0.08, iw * 0.62, ih * 0.62)
		place(eye.glint, ix, iy + ih * 0.3, iw * 0.5, ih * 0.2)
		place(eye.shine, ix + iw * 0.17, iy - ih * 0.14, iw * 0.3, iw * 0.3)
		eye.shine.BackgroundTransparency = 1 - e.shine
		eye.glint.BackgroundTransparency = 1 - e.shine
		eye.iris.BackgroundColor3 = Palette.Ink:Lerp(Palette.Slate, e.shine)

		-- Upper lash: inner corner to outer corner, with a small flick outside.
		local inner = cx - side * style.EyeWidth * 0.46
		local outer = cx + side * (style.EyeWidth * 0.5 + style.LashWing * 0.5)
		local innerY = top + lerp(26, -4, shut)
		local outerY = top + lerp(20, -6, shut)
		local bend = lerp(-28, 20, shut)
		if side < 0 then
			self:_arc(eye.lash, outer, outerY, inner, innerY, bend, style.LashThickness)
		else
			self:_arc(eye.lash, inner, innerY, outer, outerY, bend, style.LashThickness)
		end

		self:_arc(eye.lowerLid, cx - style.EyeWidth * 0.27, lidY, cx + style.EyeWidth * 0.27, lidY, lerp(8, -10, math.clamp(e.lower * 4, 0, 1)), 7)
		local staring = e.stare > 0.5
		local real = e.real > 0.5 and self.pictures ~= nil
		eye.lowerLid.Visible = open > 0.25 and not staring and not real
		local solid = e.solid > 0.5
		eye.window.Visible = open > 0.06 and not staring and not solid and not real
		eye.ink.Visible = solid
		if solid then
			self:_oval(eye.ink, left + ix, top + iy, iw, ih)
		end
		eye.lash.Visible = not staring and not real
		eye.point.Visible = staring and open > 0.2
		for _, edge in eye.edges do
			edge.Visible = staring
		end
		for _, tip in eye.tips do
			tip.Visible = staring
		end

		local browY = style.BrowY + e.browY
		local tilt = side * style.BrowTilt / 2
		if staring then
			local width = style.EyeWidth * STARE.EyeGrow
			local pupil = width * STARE.Pupil
			self:_disc(eye.point, cx + self.look.X * 10, style.EyeY + self.look.Y * 10, pupil)
			local x, y = width / 2, style.EyeY
			place(eye.tips[1], cx - x, y, 7, 7)
			place(eye.tips[2], cx + x, y, 7, 7)
			for i, edge in eye.edges do
				if i == 5 then
					self:_arc(edge, cx - x, y, cx + x, y, STARE.Falls * open, 6)
				else
					self:_arc(edge, cx - x, y, cx + x, y, -(STARE.Rises + (i - 1) / 3 * (STARE.Lid - 6)) * open, 6)
				end
			end
			local flat = style.EyeY - STARE.Rises - STARE.Lid - STARE.BrowGap
			self:_arc(eye.brow, cx - style.BrowWidth / 2, flat, cx + style.BrowWidth / 2, flat, 0, STARE.BrowThickness)
		else
			self:_arc(eye.brow, cx - style.BrowWidth / 2, browY - tilt, cx + style.BrowWidth / 2, browY + tilt, -14, style.BrowThickness)
		end
	end

	self:_arc(self.nose, 492, 672, 508, 672, 5, 7)

	local mouthWidth, mouthCurve = e.mouthWidth * style.MouthScale * (self.wider or 1), e.mouthCurve * style.MouthScale
	local x0, x1 = 500 - mouthWidth / 2, 500 + mouthWidth / 2
	local my = style.MouthY - mouthCurve / 2
	self:_arc(self.mouth, x0, my, x1, my, mouthCurve, 11)
	local long = e.long > 0.5 and self.pictures ~= nil
	self.mouth.Visible = e.grin < 0.5 and not long
	if self.pictures then
		self:_showPictures(e.real > 0.5, long)
	end

	self.bite.Visible = e.bite > 0.5
	if self.bite.Visible then
		self:_arc(self.bite, x0, my, x1, my, mouthCurve, 6)
	end

	if e.crescent > 0.5 then
		self:_crescent(x0, x1, mouthCurve)
		self.dirty = false
		return
	end

	local grinning = e.grin > 0.02
	local spread = 62 * lerp(STARE.MouthOpen, 1, e.bite) * style.MouthScale * e.grin -- half the height of the open mouth
	for index, path in self.grinDark do
		path.Visible = grinning
		if grinning then
			local across = (index - 1) / (GRIN_DARK_ARCS - 1) * 2 - 1
			self:_arc(path, x0, my, x1, my, mouthCurve + across * spread, GRIN_LINE)
		end
	end
	local inset = mouthWidth * 0.08
	local drop = 4 * mouthCurve * 0.08 * (1 - 0.08) -- where the inset ends sit on the curve
	for index, path in self.grinTeeth do
		path.Visible = grinning
		if grinning then
			local across = (index - 1) / (GRIN_TEETH_ARCS - 1) * 2 - 1
			local bend = mouthCurve - drop + across * math.max(0, spread - 12 * style.MouthScale)
			self:_arc(path, x0 + inset, my + drop, x1 - inset, my + drop, bend, GRIN_LINE)
		end
	end
	self.dirty = false
end

-- Changes expression. A duration of 0 switches within the same frame.
function CharacterFace:setExpression(name: string, duration: number?)
	local target = EXPRESSIONS[name]
	assert(target, `Unknown expression "{name}"`)
	self.target = target
	if target.real > 0.5 or self.now.real > 0 then
		duration = 0 -- the uploaded eyes come and go in one frame
	end
	self.from = table.clone(self.now)
	self.duration = duration or 0.25
	self.progress = 0
	if self.duration <= 0 then
		self:step(0)
	end
end

-- 1 is open, 0 is shut. Used for blinking.
function CharacterFace:setOpenness(value: number)
	if value ~= self.openness then
		self.openness = value
		self.dirty = true
	end
end

-- Call once per frame. Redraws only when something changed.
function CharacterFace:step(dt: number)
	if self.progress < 1 then
		self.progress = if self.duration > 0 then math.min(1, self.progress + dt / self.duration) else 1
		local t = self.progress * self.progress * (3 - 2 * self.progress)
		for key, value in self.target do
			self.now[key] = lerp(self.from[key], value, t)
		end
		self.dirty = true
	end

	if self.now.gaze > 0 then
		local look = self:_toward(workspace.CurrentCamera.CFrame.Position)
		if (look - self.look).Magnitude > 0.01 then
			self.look = look
			self.dirty = true
		end
	end

	-- The uploaded eyes always know where the player is, so they are never caught looking elsewhere.
	if self.pictures and (self.keeping or self.now.real > 0.5) then
		local gap = self:_toward(workspace.CurrentCamera.CFrame.Position) - self.irisLook
		if gap.Magnitude > 0.005 then
			self.irisLook += gap * (1 - math.exp(-dt / SHEET.IrisTime))
			self:_placeIrises()
		end
	end

	if self.dirty then
		self:_draw()
	end
end

return CharacterFace
