-- The photo from the closet: the family outside the house, all facing away.
-- Photo.draw draws it inside any frame, so the small one and the close-up match.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TextService = game:GetService("TextService")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Dialogue = require(Shared:WaitForChild("Dialogue"))
local Palette = require(Shared:WaitForChild("Palette"))

local textContext = ReplicatedStorage:WaitForChild("Inputs"):WaitForChild("TextContext") :: InputContext
local continueAction = textContext:WaitForChild("Continue") :: InputAction

local FADE = 0.35

-- Everyone from left to right. x is the middle, width and height are of the whole picture.
-- `long` is how far down the body the clothes reach.
local PEOPLE = {
	{ x = 0.28, width = 0.1, height = 0.5, head = 0.07, hair = "Ink", body = "Charcoal", long = 0.68 }, -- Dad
	{ x = 0.415, width = 0.088, height = 0.47, head = 0.068, hair = "Ink", body = "Slate", long = 0.86, apron = true }, -- Mom
	{ x = 0.54, width = 0.078, height = 0.41, head = 0.064, hair = "Slate", body = "DuskBlue", long = 0.8, hairLength = 0.13 }, -- Yuki
	{ x = 0.655, width = 0.074, height = 0.31, head = 0.066, hair = "Ash", body = "Charcoal", long = 0.74 }, -- Ren
}

-- Who is in it by the end. Same place, same day, one more.
local ONE_MORE = { x = 0.155, width = 0.086, height = 0.45, head = 0.066, hair = "Slate", body = "Ash", long = 0.7 }

local Photo = {}

local function box(parent: Instance, color: Color3, x: number, y: number, width: number, height: number, round: number?, layer: number?): Frame
	local frame = Instance.new("Frame")
	frame.BorderSizePixel = 0
	frame.BackgroundColor3 = color
	frame.Position = UDim2.fromScale(x, y)
	frame.Size = UDim2.fromScale(width, height)
	frame.ZIndex = layer or 1
	if round then
		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(round, 0)
		corner.Parent = frame
	end
	frame.Parent = parent
	return frame
end

-- `five` adds the fifth person.
function Photo.draw(parent: GuiObject | SurfaceGui, five: boolean?)
	local paper = box(parent, Palette.Bone, 0, 0, 1, 1)
	local picture = box(paper, Palette.Ash, 0.045, 0.06, 0.91, 0.88)
	picture.ClipsDescendants = true
	-- The house is pale, so every head stands out against it.
	box(picture, Palette.Charcoal, 0.09, 0.14, 0.82, 0.07, nil, 2)
	box(picture, Palette.Charcoal, 0.16, 0.06, 0.68, 0.09, nil, 2)
	box(picture, Palette.Fog, 0.14, 0.21, 0.72, 0.57, nil, 2)
	box(picture, Palette.Charcoal, 0.745, 0.42, 0.08, 0.36, nil, 3)
	for _, x in { 0.2, 0.52 } do
		box(picture, Palette.Slate, x, 0.27, 0.12, 0.12, nil, 3)
		box(picture, Palette.Fog, x + 0.056, 0.27, 0.008, 0.12, nil, 4)
	end
	box(picture, Palette.Ash, 0, 0.77, 1, 0.23, nil, 3)

	local people = table.clone(PEOPLE)
	if five then
		table.insert(people, ONE_MORE)
	end
	for _, person in people do
		local feet = 0.92
		local top = feet - person.height
		local head = person.head
		local tall = head * 1.55 -- the picture is wider than it is high
		local shoulders = top + tall * 1.08
		local left = person.x - person.width / 2
		-- Legs, neck, body, arms.
		for _, side in { 0.22, 0.56 } do
			box(picture, Palette.Ink, left + person.width * side, feet - person.height * 0.3, person.width * 0.22, person.height * 0.3, nil, 4)
		end
		box(picture, Palette.Bone, person.x - head * 0.17, top + tall * 0.8, head * 0.34, tall * 0.4, nil, 4)
		box(picture, Palette[person.body], left, shoulders, person.width, person.height * person.long - tall, 0.2, 5)
		for _, side in { -0.13, 0.95 } do
			box(picture, Palette[person.body], left + person.width * side, shoulders + 0.015, person.width * 0.18, person.height * 0.36, 0.5, 5)
		end
		-- Only hair: nobody is looking this way.
		box(picture, Palette[person.hair], person.x - head / 2, top, head, tall, 0.48, 7)
		if person.hairLength then
			box(picture, Palette[person.hair], person.x - head / 2, top + tall * 0.45, head, person.hairLength, 0.2, 7)
		end
		if person.apron then
			box(picture, Palette[person.hair], person.x - head * 0.26, top + tall * 0.72, head * 0.52, tall * 0.4, 0.5, 8)
			box(picture, Palette.Bone, left, shoulders + 0.11, person.width, 0.014, nil, 6)
			box(picture, Palette.Bone, person.x - 0.016, shoulders + 0.095, 0.032, 0.045, 0.4, 6)
		end
	end
	return paper
end

-- Draws it on the front of a part.
function Photo.onto(part: BasePart, five: boolean?)
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
	gui.CanvasSize = Vector2.new(400, 300)
	gui.LightInfluence = 1
	gui.Parent = part
	Photo.draw(gui, five)
end

---------------------------------------------------------------- the close-up

-- Both sides are built here, once, long before the player finds the photo. The writing is not
-- inside the paper that turns: it has one fixed size and its own line breaks, and only fades in
-- once the photo is flat. So nothing about the text is ever measured or drawn again mid-turn.
local TURN = 0.4 -- seconds to turn it over
local WRITING_FADE = 0.3
local WAITING = 0.99 -- all but clear, yet still drawn, so the letters are ready before they show
local DIM = 0.12

local gui = Instance.new("ScreenGui")
gui.Name = "PhotoView"
gui.ResetOnSpawn = false
gui.DisplayOrder = 12
gui.IgnoreGuiInset = true
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Enabled = false
local backdrop = Instance.new("Frame")
backdrop.Name = "Backdrop"
backdrop.Size = UDim2.fromScale(1, 1)
backdrop.BackgroundColor3 = Palette.Ink
backdrop.BackgroundTransparency = 1
backdrop.BorderSizePixel = 0
backdrop.Parent = gui
-- Only as big as the photo, and that size never changes while it is open.
local group = Instance.new("CanvasGroup")
group.Name = "Photo"
group.AnchorPoint = Vector2.new(0.5, 0.5)
group.Position = UDim2.fromScale(0.5, 0.47)
group.BackgroundTransparency = 1
group.BorderSizePixel = 0
group.GroupTransparency = 1
group.Parent = gui

local function side(name: string): Frame
	local paper = Instance.new("Frame")
	paper.Name = name
	paper.AnchorPoint = Vector2.new(0.5, 0.5)
	paper.Position = UDim2.fromScale(0.5, 0.5)
	paper.Size = UDim2.fromScale(1, 1)
	paper.BackgroundColor3 = Palette.Bone
	paper.BorderSizePixel = 0
	paper.ZIndex = if name == "Front" then 3 else 1
	paper.Parent = group
	return paper
end
local front, back = side("Front"), side("Back")
Photo.draw(front)
back.Visible = false

local function label(parent: Instance, name: string, color: Color3): TextLabel
	local text = Instance.new("TextLabel")
	text.Name = name
	text.BackgroundTransparency = 1
	text.FontFace = Font.fromEnum(Config.Text.Font)
	text.TextColor3 = color
	text.Parent = parent
	return text
end
local writing = label(group, "Writing", Palette.Charcoal)
writing.AnchorPoint = Vector2.new(0.5, 0.5)
writing.Position = UDim2.fromScale(0.5, 0.5)
writing.TextWrapped = false
writing.TextTransparency = WAITING
writing.Text = Dialogue.Request.PhotoBack
writing.ZIndex = 2 -- over the back, under the front
local hint = label(gui, "Hint", Palette.Fog)
hint.AnchorPoint = Vector2.new(0.5, 1)
hint.Position = UDim2.fromScale(0.5, 0.95)
hint.Size = UDim2.fromScale(0.8, 0.06)
hint.TextTransparency = 1

-- On a phone, tap anywhere.
local tap = Instance.new("TextButton")
tap.BackgroundTransparency = 1
tap.Text = ""
tap.Size = UDim2.fromScale(1, 1)
tap.ZIndex = 20
tap.Selectable = false
tap.Parent = gui
local tapBinding = Instance.new("InputBinding")
tapBinding.Name = "TapPhoto"
tapBinding.UIButton = tap
tapBinding.Parent = continueAction
gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")

local presses = 0
continueAction.Pressed:Connect(function()
	presses += 1
end)

local function tween(object: Instance, duration: number, goal)
	TweenService:Create(object, TweenInfo.new(duration, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut), goal):Play()
end

local function waitForPress()
	local before = presses
	while presses == before do
		task.wait()
	end
end

-- Sizes everything for this screen. Called once, before the photo is shown.
local function fit()
	local view = workspace.CurrentCamera.ViewportSize
	local width = math.floor(math.min(view.X * 0.86, view.Y * 0.7 * 4 / 3))
	group.Size = UDim2.fromOffset(width, math.floor(width * 3 / 4))
	local letters = math.clamp(math.min(view.X, view.Y) * Config.Text.Size, Config.Text.SizeMin, Config.Text.SizeMax)
	hint.TextSize = math.floor(letters * 0.74)

	-- The longest line has to fit with room to spare.
	local size = math.floor(letters * 1.15)
	local ask = Instance.new("GetTextBoundsParams")
	ask.Font = writing.FontFace
	ask.Text = writing.Text
	ask.Size = size
	ask.Width = 10000
	local wide = TextService:GetTextBoundsAsync(ask).X
	writing.TextSize = math.floor(size * math.min(1, width * 0.84 / wide))
	writing.Size = UDim2.fromOffset(width, math.floor(width * 3 / 4))
end

local function showSide(isBack: boolean)
	front.Visible, back.Visible = not isBack, isBack
	front.Size, back.Size = UDim2.fromScale(1, 1), UDim2.fromScale(1, 1)
end

-- Turns the photo about its upright middle. The sides change over when it is edge-on.
function Photo.turn(toBack: boolean)
	writing.TextTransparency = WAITING
	local clock = 0
	while clock < TURN do
		clock += task.wait()
		local t = math.min(1, clock / TURN)
		local angle = t * t * (3 - 2 * t) * math.pi
		local past = angle >= math.pi / 2
		local paper = if past == toBack then back else front
		front.Visible, back.Visible = paper == front, paper == back
		paper.Size = UDim2.fromScale(math.abs(math.cos(angle)), 1)
	end
	showSide(toBack)
	if toBack then
		tween(writing, WRITING_FADE, { TextTransparency = 0 })
		task.wait(WRITING_FADE)
	end
end

-- Front, then back, then away. Waits until the player is done. `onTurn` runs as it is turned over.
function Photo.view(ui, onTurn)
	fit()
	hint.Text = ui.controlText("TurnPhoto")
	showSide(false)
	gui.Enabled = true
	tween(group, FADE, { GroupTransparency = 0 })
	tween(backdrop, FADE, { BackgroundTransparency = DIM })
	tween(hint, FADE, { TextTransparency = 0 })
	task.wait(FADE)
	textContext.Enabled = true
	waitForPress()
	textContext.Enabled = false
	onTurn()
	hint.TextTransparency = 1
	Photo.turn(true)
	hint.Text = ui.controlText("PutPhotoBack")
	hint.TextTransparency = 0
	textContext.Enabled = true
	waitForPress()
	textContext.Enabled = false
	tween(group, FADE, { GroupTransparency = 1 })
	tween(backdrop, FADE, { BackgroundTransparency = 1 })
	tween(hint, FADE, { TextTransparency = 1 })
	task.wait(FADE)
	Photo.close()
end

function Photo.close()
	gui.Enabled = false
	group.GroupTransparency = 1
	backdrop.BackgroundTransparency = 1
	hint.TextTransparency = 1
	writing.TextTransparency = WAITING
	showSide(false)
end

return Photo
