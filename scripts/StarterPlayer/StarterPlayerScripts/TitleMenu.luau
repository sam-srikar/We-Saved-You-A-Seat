-- The title screen: Start, and settings for volume, head bob and softer scares.
-- The settings are attributes on the player, so whatever uses them follows along by itself.
-- TitleMenu.run() waits until the player presses Start.
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Palette = require(Shared:WaitForChild("Palette"))
local Words = require(Shared:WaitForChild("Dialogue")).Title
local Audio = require(script.Parent:WaitForChild("Audio"))
local PlayerControl = require(script.Parent:WaitForChild("PlayerControl"))

local player = Players.LocalPlayer
local TITLE, TEXT, SETTINGS = Config.Title, Config.Text, Config.Settings
local FONT = Font.fromEnum(TEXT.Font)
local GAP = 6

for _, name in { "Volume", "HeadBob", "SofterScares" } do
	if player:GetAttribute(name) == nil then
		player:SetAttribute(name, SETTINGS[name])
	end
end

local TitleMenu = {}

---------------------------------------------------------------- building it

local gui = Instance.new("ScreenGui")
gui.Name = "Title"
gui.ResetOnSpawn = false
gui.DisplayOrder = 9
gui.ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets
gui.Enabled = false

local all = Instance.new("CanvasGroup")
all.Name = "All"
all.Size = UDim2.fromScale(1, 1)
all.BackgroundTransparency = 1
all.GroupTransparency = 1
all.Parent = gui

local name = Instance.new("TextLabel")
name.Name = "GameName"
name.AnchorPoint = Vector2.new(0.5, 0.5)
name.BackgroundTransparency = 1
name.FontFace = FONT
name.TextColor3 = Palette.Bone
name.TextWrapped = true
name.Text = Words.Name
name.Parent = all

-- Hide Roblox's bright selection box; buttons show their own highlight.
local noBox = Instance.new("Frame")
noBox.BackgroundTransparency = 1

local sized = {} -- everything whose text and height follow the screen

local function page(pageName: string): CanvasGroup
	local group = Instance.new("CanvasGroup")
	group.Name = pageName
	group.AnchorPoint = Vector2.new(0.5, 0)
	group.BackgroundTransparency = 1
	group.AutomaticSize = Enum.AutomaticSize.Y
	group.Visible = false
	local list = Instance.new("UIListLayout")
	list.SortOrder = Enum.SortOrder.LayoutOrder
	list.Padding = UDim.new(0, GAP)
	list.Parent = group
	group.Parent = all
	return group
end

local function strip(object: GuiObject, order: number, parent: Instance)
	object.LayoutOrder = order
	object.BackgroundColor3 = Palette.Slate
	object.BackgroundTransparency = 0.1
	object.BorderSizePixel = 0
	object.Parent = parent
end

local function write(object: TextLabel | TextButton, text: string)
	object.FontFace = FONT
	object.TextColor3 = Palette.Bone
	object.Text = text
	table.insert(sized, object)
end

local function button(buttonName: string, text: string, order: number, parent: Instance, press: () -> ()): TextButton
	local made = Instance.new("TextButton")
	made.Name = buttonName
	made.AutoButtonColor = false
	made.SelectionImageObject = noBox
	made.Size = UDim2.fromScale(1, 0)
	write(made, text)
	strip(made, order, parent)
	local function light(on: boolean)
		TweenService:Create(made, TweenInfo.new(0.12), { BackgroundColor3 = if on then Palette.Ash else Palette.Slate }):Play()
	end
	made.MouseEnter:Connect(function() light(true) end)
	made.MouseLeave:Connect(function() light(false) end)
	made.SelectionGained:Connect(function() light(true) end)
	made.SelectionLost:Connect(function() light(false) end)
	made.Activated:Connect(press)
	return made
end

-- Words on the left of a strip, and what it is set to on the right.
local function label(text: string, parent: Instance, side: Enum.TextXAlignment): TextLabel
	local made = Instance.new("TextLabel")
	made.BackgroundTransparency = 1
	made.Size = UDim2.new(1, -28, 1, 0)
	made.Position = UDim2.fromOffset(14, 0)
	made.TextXAlignment = side
	write(made, text)
	made.Parent = parent
	return made
end

local main, settings = page("Main"), page("Settings")
local showing = main
local started = false

local function swap(to: CanvasGroup, first: GuiObject)
	if showing == to then
		return
	end
	local from = showing
	showing = to
	from.Visible = false
	to.GroupTransparency = 1
	to.Visible = true
	TweenService:Create(to, TweenInfo.new(TITLE.Swap, Enum.EasingStyle.Sine), { GroupTransparency = 0 }):Play()
	if UserInputService.PreferredInput == Enum.PreferredInput.Gamepad then
		GuiService.SelectedObject = first
	end
end

local startButton, openButton, backButton, moreButton
startButton = button("Start", Words.Start, 1, main, function()
	started = true
end)
openButton = button("OpenSettings", Words.Settings, 2, main, function()
	swap(settings, moreButton)
end)

local volumeRow = Instance.new("Frame")
volumeRow.Name = "Volume"
volumeRow.Size = UDim2.fromScale(1, 0)
strip(volumeRow, 1, settings)
table.insert(sized, volumeRow)
label(Words.Volume, volumeRow, Enum.TextXAlignment.Left)
local volumeValue = label("", volumeRow, Enum.TextXAlignment.Center)

local function changeVolume(by: number)
	local steps = math.round((player:GetAttribute("Volume") + by) / SETTINGS.VolumeStep)
	player:SetAttribute("Volume", math.clamp(steps * SETTINGS.VolumeStep, 0, 1))
	Audio.play("Place") -- so they can hear it
end
local lessButton = button("Less", Words.Less, 1, volumeRow, function()
	changeVolume(-SETTINGS.VolumeStep)
end)
moreButton = button("More", Words.More, 2, volumeRow, function()
	changeVolume(SETTINGS.VolumeStep)
end)

local function toggle(text: string, attribute: string, order: number)
	local made = button(attribute, "", order, settings, function()
		player:SetAttribute(attribute, not player:GetAttribute(attribute))
	end)
	label(text, made, Enum.TextXAlignment.Left)
	local value = label("", made, Enum.TextXAlignment.Right)
	local function follow()
		value.Text = if player:GetAttribute(attribute) then Words.On else Words.Off
	end
	player:GetAttributeChangedSignal(attribute):Connect(follow)
	follow()
end
toggle(Words.HeadBob, "HeadBob", 2)
toggle(Words.Softer, "SofterScares", 3)

local note = Instance.new("TextLabel")
note.Name = "SofterNote"
note.LayoutOrder = 4
note.BackgroundTransparency = 1
note.FontFace = FONT
note.TextColor3 = Palette.Fog
note.Text = Words.SofterNote
note.Parent = settings
backButton = button("Back", Words.Back, 5, settings, function()
	swap(main, openButton)
end)

local function followVolume()
	volumeValue.Text = tostring(math.round(player:GetAttribute("Volume") * 100))
end
player:GetAttributeChangedSignal("Volume"):Connect(followVolume)
followVolume()

local function resize()
	local view = gui.AbsoluteSize
	if view.X < 1 then
		return
	end
	local shortSide = math.min(view.X, view.Y)
	local size = math.floor(math.clamp(shortSide * TEXT.Size, TEXT.SizeMin, TEXT.SizeMax))
	local height = math.max(44, math.floor(size * 1.8))
	local width = math.min(TITLE.Width, view.X * TITLE.Edge)
	for _, object in sized do
		if object:IsA("TextLabel") or object:IsA("TextButton") then
			object.TextSize = size
		end
		if object.Parent == main or object.Parent == settings then
			object.Size = UDim2.new(1, 0, 0, height)
		end
	end
	-- Minus, the number and plus sit together at the right end.
	lessButton.AnchorPoint, moreButton.AnchorPoint = Vector2.new(1, 0), Vector2.new(1, 0)
	lessButton.Size, moreButton.Size = UDim2.new(0, height, 1, 0), UDim2.new(0, height, 1, 0)
	lessButton.Position, moreButton.Position = UDim2.new(1, -height - size * 3, 0, 0), UDim2.fromScale(1, 0)
	volumeValue.AnchorPoint = Vector2.new(1, 0)
	volumeValue.Position = UDim2.new(1, -height, 0, 0)
	volumeValue.Size = UDim2.new(0, size * 3, 1, 0)
	note.TextSize = math.floor(size * 0.8)
	note.Size = UDim2.new(1, 0, 0, math.floor(size * 1.3))

	-- Low on the screen, so the table shows. On short screens the taller settings start higher.
	local tall = height * 4 + size * 1.3 + GAP * 4
	local top = math.min(view.Y * 0.7, view.Y - tall - 14)
	settings.Position = UDim2.fromOffset(view.X / 2, top)
	main.Position = UDim2.fromOffset(view.X / 2, math.min(view.Y * 0.7, view.Y - height * 2 - GAP - 14))
	settings.Size, main.Size = UDim2.fromOffset(width, 0), UDim2.fromOffset(width, 0)
	name.TextSize = math.floor(math.clamp(shortSide * TITLE.TitleSize, TITLE.TitleMin, TITLE.TitleMax))
	name.Size = UDim2.fromOffset(view.X * 0.9, name.TextSize * 2.6)
	name.Position = UDim2.fromOffset(view.X / 2, math.min(view.Y * 0.17, top / 2))
end
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(resize)
gui.Parent = player:WaitForChild("PlayerGui")
resize()

---------------------------------------------------------------- what the title scene uses

local fading: Tween? = nil
local function fade(to: number)
	if fading then
		fading:Cancel()
	end
	fading = TweenService:Create(all, TweenInfo.new(TITLE.Fade, Enum.EasingStyle.Sine), { GroupTransparency = to })
	fading:Play()
end

-- With a controller something always has to be selected, even if it is picked up later.
local function pickUpController()
	if gui.Enabled and UserInputService.PreferredInput == Enum.PreferredInput.Gamepad then
		GuiService.SelectedObject = if showing == main then startButton else moreButton
	end
end
UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(pickUpController)

-- Shows the menu and waits for Start. The menu is gone when this returns.
function TitleMenu.run()
	started = false
	showing = main
	main.Visible, main.GroupTransparency, settings.Visible = true, 0, false
	gui.Enabled = true
	resize()
	PlayerControl.freeMouse("title", true)
	pickUpController()
	fade(0)
	while not started do
		task.wait()
	end
	fade(1)
	task.wait(TITLE.Fade)
	TitleMenu.close()
end

-- Takes it away at once and gives the controls back.
function TitleMenu.close()
	if fading then
		fading:Cancel()
	end
	all.GroupTransparency = 1
	gui.Enabled = false
	if GuiService.SelectedObject and GuiService.SelectedObject:IsDescendantOf(gui) then
		GuiService.SelectedObject = nil
	end
	PlayerControl.freeMouse("title", false)
end

return TitleMenu
