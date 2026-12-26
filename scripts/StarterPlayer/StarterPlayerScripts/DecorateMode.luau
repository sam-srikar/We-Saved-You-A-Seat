-- Decorating: look at a spot, look through its three options, place one.
-- DecorateMode.run() waits until all six spots are filled. A filled spot can be changed
-- until then. The kitchen is the default; pass another set of spots for another room.
-- Like DialogueUI, it only waits with task.wait so a scene can be cancelled.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Decor = require(Shared:WaitForChild("Decor"))
local Palette = require(Shared:WaitForChild("Palette"))
local Audio = require(script.Parent:WaitForChild("Audio"))
local DialogueUI = require(script.Parent:WaitForChild("DialogueUI"))
local KitchenDecor = require(script.Parent:WaitForChild("KitchenDecor"))
local PlayerControl = require(script.Parent:WaitForChild("PlayerControl"))

local Inputs = ReplicatedStorage:WaitForChild("Inputs")
local spotContext = Inputs:WaitForChild("SpotContext") :: InputContext
local pickContext = Inputs:WaitForChild("PickContext") :: InputContext
local placed = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("DecorPlaced") :: RemoteEvent
local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local TUNE, TEXT = Config.Decorate, Config.Text
local FONT = Font.fromEnum(TEXT.Font)

local DecorateMode = {}

---------------------------------------------------------------- a dot on each spot

local dotGui = Instance.new("ScreenGui")
dotGui.Name = "DecorateDots"
dotGui.ResetOnSpawn = false
dotGui.DisplayOrder = 8
dotGui.ScreenInsets = Enum.ScreenInsets.None
dotGui.Enabled = false
local KITCHEN = {
	Spots = Decor.Spots,
	Styles = Decor.Styles,
	Goal = "Decorate",
	show = KitchenDecor.show,
	chosen = KitchenDecor.chosen,
}
local active = KITCHEN

local dots = {}
local function addDot(spot)
	local dot = Instance.new("Frame")
	dot.Name = spot.Name
	dot.AnchorPoint = Vector2.new(0.5, 0.5)
	dot.BorderSizePixel = 0
	local round = Instance.new("UICorner")
	round.CornerRadius = UDim.new(0.5, 0)
	round.Parent = dot
	local edge = Instance.new("UIStroke")
	edge.Color = Palette.Ink
	edge.Transparency = 0.3
	edge.Thickness = 2
	edge.Parent = dot
	dot.Parent = dotGui
	dots[spot.Name] = dot
end
for _, spot in Decor.Spots do
	addDot(spot)
end
for _, spot in Decor.RenRoom.Spots do
	addDot(spot)
end
dotGui.Parent = playerGui

local function followSpots()
	local camera = workspace.CurrentCamera
	for _, spot in active.Spots do
		local dot = dots[spot.Name]
		local at, onScreen = camera:WorldToViewportPoint(spot.Anchor)
		dot.Visible = onScreen
		dot.Position = UDim2.fromOffset(at.X, at.Y)
	end
end

local function drawDots(visible: boolean, focus)
	for _, spot in active.Spots do
		local dot = dots[spot.Name]
		local size = if focus == spot then 20 else 11
		dot.Size = UDim2.fromOffset(size, size)
		-- Filled spots go grey, but can still be changed.
		dot.BackgroundColor3 = if active.chosen(spot.Name) then Palette.Ash else Palette.Bone
	end
	if visible ~= dotGui.Enabled then
		dotGui.Enabled = visible
		if visible then
			RunService:BindToRenderStep("DecorateDots", Enum.RenderPriority.Camera.Value + 3, followSpots)
		else
			RunService:UnbindFromRenderStep("DecorateDots")
		end
	end
end

-- The spot nearest the middle of the view, if any is close enough.
local function lookedAt()
	local view = workspace.CurrentCamera.CFrame
	local best, bestAngle = nil, math.rad(TUNE.Aim)
	for _, spot in active.Spots do
		local to = spot.Anchor - view.Position
		if to.Magnitude <= TUNE.Reach then
			local angle = math.acos(math.clamp(view.LookVector:Dot(to.Unit), -1, 1))
			if angle < bestAngle then
				best, bestAngle = spot, angle
			end
		end
	end
	return best
end

---------------------------------------------------------------- the panel of options

local gui = Instance.new("ScreenGui")
gui.Name = "DecorateMode"
gui.ResetOnSpawn = false
gui.DisplayOrder = 11
gui.ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets
gui.Enabled = false

local panel = Instance.new("Frame")
panel.Name = "Panel"
panel.AnchorPoint = Vector2.new(0.5, 1)
panel.Size = UDim2.fromScale(0.92, 0)
panel.AutomaticSize = Enum.AutomaticSize.Y
panel.BackgroundColor3 = Palette.Ink
panel.BackgroundTransparency = TEXT.BarSee
panel.BorderSizePixel = 0
panel.Parent = gui
local limit = Instance.new("UISizeConstraint")
limit.MaxSize = Vector2.new(TEXT.BarWidth, math.huge)
limit.Parent = panel
local padding = Instance.new("UIPadding")
padding.PaddingLeft, padding.PaddingRight = UDim.new(0, 18), UDim.new(0, 18)
padding.PaddingTop, padding.PaddingBottom = UDim.new(0, 10), UDim.new(0, 12)
padding.Parent = panel
local rows = Instance.new("UIListLayout")
rows.SortOrder = Enum.SortOrder.LayoutOrder
rows.Padding = UDim.new(0, 6)
rows.Parent = panel

local title = Instance.new("TextLabel")
title.Name = "Title"
title.LayoutOrder = 1
title.BackgroundTransparency = 1
title.FontFace = FONT
title.TextColor3 = Palette.Fog
title.TextXAlignment = Enum.TextXAlignment.Left
title.Size = UDim2.fromScale(1, 0)
title.AutomaticSize = Enum.AutomaticSize.Y
title.Parent = panel

local optionRow = Instance.new("Frame")
optionRow.Name = "Options"
optionRow.LayoutOrder = 2
optionRow.BackgroundTransparency = 1
optionRow.Size = UDim2.fromScale(1, 0)
optionRow.AutomaticSize = Enum.AutomaticSize.Y
optionRow.Parent = panel
local across = Instance.new("UIListLayout")
across.FillDirection = Enum.FillDirection.Horizontal
across.SortOrder = Enum.SortOrder.LayoutOrder
across.Padding = UDim.new(0, 6)
across.Parent = optionRow

local function strip(name: string, order: number, parent: Instance): TextButton
	local button = Instance.new("TextButton")
	button.Name = name
	button.LayoutOrder = order
	button.AutoButtonColor = false
	button.BackgroundColor3 = Palette.Slate
	button.BackgroundTransparency = 0.1
	button.BorderSizePixel = 0
	button.FontFace = FONT
	button.TextColor3 = Palette.Bone
	button.TextWrapped = true
	button.Selectable = false
	local sides = Instance.new("UIPadding")
	sides.PaddingLeft, sides.PaddingRight = UDim.new(0, 8), UDim.new(0, 8)
	sides.Parent = button
	button.Parent = parent
	return button
end

local index, confirmed = 1, false
local optionButtons = {}
for i in Decor.Styles do
	local button = strip("Option" .. i, i, optionRow)
	button.Activated:Connect(function()
		index = i
	end)
	optionButtons[i] = button;
	(pickContext:WaitForChild("Option" .. i) :: InputAction).Pressed:Connect(function()
		index = i
	end)
end
local placeButton = strip("Place", 3, panel)
placeButton.MouseEnter:Connect(function()
	placeButton.BackgroundColor3 = Palette.Ash
end)
placeButton.MouseLeave:Connect(function()
	placeButton.BackgroundColor3 = Palette.Slate
end)
placeButton.Activated:Connect(function()
	confirmed = true
end)
gui.Parent = playerGui

local function onPress(name: string, callback: () -> ())
	(pickContext:WaitForChild(name) :: InputAction).Pressed:Connect(callback)
end
onPress("Previous", function()
	index = (index - 2) % #Decor.Styles + 1
end)
onPress("Next", function()
	index = index % #Decor.Styles + 1
end)
onPress("Place", function()
	confirmed = true
end)

local function resize()
	local view = workspace.CurrentCamera.ViewportSize
	local size = math.floor(math.clamp(math.min(view.X, view.Y) * TEXT.Size, TEXT.SizeMin, TEXT.SizeMax))
	local short = view.Y < TEXT.ShortScreen
	panel.Position = UDim2.fromScale(0.5, if short then 0.99 else 0.95)
	title.TextSize = math.floor(size * 0.74)
	-- Narrow phones wrap the longer names onto a second line.
	local height = if view.X < 600 then math.ceil(size * 2.6) else math.max(44, math.floor(size * 1.8))
	for _, button in optionButtons do
		button.TextSize = size
		button.Size = UDim2.new(1 / #Decor.Styles, -4, 0, height)
	end
	placeButton.TextSize = size
	placeButton.Size = UDim2.new(1, 0, 0, math.max(44, math.floor(size * 1.7)))
end
resize()
workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(resize)

local usePresses = 0;
(spotContext:WaitForChild("Use") :: InputAction).Pressed:Connect(function()
	usePresses += 1
end)

-- Hands the controls back and hides the panel.
local function closePanel()
	pickContext.Enabled = false
	gui.Enabled = false
	PlayerControl.lookAt(nil)
	PlayerControl.freeMouse("decorate", false)
	PlayerControl.holdWalking("decorate", false)
end

-- Looks through the options for one spot. Returns the style that was placed.
local function pick(spot): string
	spotContext.Enabled = false
	DialogueUI.goal(nil)
	drawDots(false)
	PlayerControl.holdWalking("decorate", true)
	PlayerControl.freeMouse("decorate", true)
	PlayerControl.lookAt(spot.Look or spot.Anchor)

	title.Text = `{spot.Label}: {DialogueUI.controlText("PickOption")}`
	placeButton.Text = DialogueUI.controlText("PlaceOption")
	placeButton.BackgroundColor3 = Palette.Slate
	for i, style in active.Styles do
		optionButtons[i].Text = spot.Options[style]
	end
	index = table.find(active.Styles, active.chosen(spot.Name)) or 1
	confirmed = false
	pickContext.Enabled = true
	gui.Enabled = true

	local showing = nil
	while not confirmed do
		if showing ~= index then
			showing = index
			active.show(spot.Name, active.Styles[index], TUNE.Ghost, TUNE.Fade)
			for i, button in optionButtons do
				button.BackgroundColor3 = if i == index then Palette.Ash else Palette.Slate
			end
		end
		task.wait()
	end

	local style = active.Styles[index]
	active.show(spot.Name, style, 0, TUNE.Fade)
	Audio.play("Place")
	closePanel()
	return style
end

---------------------------------------------------------------- what scenes use

-- Calls `onPlaced(count)` each time a new spot is filled.
function DecorateMode.run(onPlaced: (number) -> (), room: any?)
	active = room or KITCHEN
	for _, dot in dots do
		dot.Visible = false
	end
	local filled = {}
	local count = 0
	while count < #active.Spots do
		local focus, before = nil, usePresses
		local first = true
		spotContext.Enabled = true
		repeat
			local now = lookedAt()
			if now ~= focus or first then
				focus, first = now, false
				DialogueUI.goal(active.Goal, if focus then "UseSpot" else "FindSpot", {
					done = count,
					spot = if focus then focus.Label else nil,
				})
				drawDots(true, focus)
			end
			if not focus then
				before = usePresses -- a click at nothing doesn't count later
			end
			task.wait()
		until focus and usePresses ~= before

		local spot = focus
		local style = pick(spot)
		placed:FireServer(spot.Name, style)
		if not filled[spot.Name] then
			filled[spot.Name] = true
			count += 1
			onPlaced(count)
		end
	end
	DecorateMode.reset()
end

function DecorateMode.reset()
	spotContext.Enabled = false
	drawDots(false)
	closePanel()
end

return DecorateMode
