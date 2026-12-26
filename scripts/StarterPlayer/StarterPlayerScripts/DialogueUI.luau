-- The text bar, the player's choices, and lines of text on a black screen.
-- Functions here wait until they are done, so a scene reads from top to bottom.
-- They only ever wait with task.wait, which lets SceneRunner cancel a scene cleanly.
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Dialogue = require(Shared:WaitForChild("Dialogue"))
local Palette = require(Shared:WaitForChild("Palette"))
local PlayerControl = require(script.Parent:WaitForChild("PlayerControl"))

local Inputs = ReplicatedStorage:WaitForChild("Inputs")
local textContext = Inputs:WaitForChild("TextContext") :: InputContext
local choiceContext = Inputs:WaitForChild("ChoiceContext") :: InputContext
local continueAction = textContext:WaitForChild("Continue") :: InputAction

local TEXT = Config.Text
local FONT = Font.fromEnum(TEXT.Font)
local MAX_CHOICES = 3

local DialogueUI = {}

---------------------------------------------------------------- building the screen

local function text(name: string, parent: Instance, color: Color3): TextLabel
	local label = Instance.new("TextLabel")
	label.Name = name
	label.BackgroundTransparency = 1
	label.BorderSizePixel = 0
	label.FontFace = FONT
	label.TextColor3 = color
	label.TextWrapped = true
	label.Text = ""
	label.Parent = parent
	return label
end

local gui = Instance.new("ScreenGui")
gui.Name = "Dialogue"
gui.ResetOnSpawn = false
gui.DisplayOrder = 10
gui.ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets

local bar = Instance.new("CanvasGroup")
bar.Name = "Bar"
bar.AnchorPoint = Vector2.new(0.5, 1)
bar.Position = UDim2.new(0.5, 0, 0.95, 0)
bar.Size = UDim2.fromScale(0.92, 0)
bar.AutomaticSize = Enum.AutomaticSize.Y
bar.BackgroundColor3 = Palette.Ink
bar.BackgroundTransparency = TEXT.BarSee
bar.BorderSizePixel = 0
bar.GroupTransparency = 1
bar.Visible = false
bar.Parent = gui
local barLimit = Instance.new("UISizeConstraint")
barLimit.MaxSize = Vector2.new(TEXT.BarWidth, math.huge)
barLimit.Parent = bar

local column = Instance.new("Frame")
column.Name = "Column"
column.BackgroundTransparency = 1
column.Size = UDim2.fromScale(1, 0)
column.AutomaticSize = Enum.AutomaticSize.Y
column.Parent = bar
local list = Instance.new("UIListLayout")
list.SortOrder = Enum.SortOrder.LayoutOrder
list.Padding = UDim.new(0, 4)
list.Parent = column
local padding = Instance.new("UIPadding")
padding.PaddingLeft, padding.PaddingRight = UDim.new(0, 24), UDim.new(0, 24)
padding.PaddingTop, padding.PaddingBottom = UDim.new(0, 14), UDim.new(0, 16)
padding.Parent = column

local nameLabel = text("Speaker", column, Palette.Fog)
nameLabel.LayoutOrder = 1
nameLabel.Size = UDim2.fromScale(1, 0)
nameLabel.AutomaticSize = Enum.AutomaticSize.Y
nameLabel.TextXAlignment = Enum.TextXAlignment.Left

local lineLabel = text("Line", column, Palette.Bone)
lineLabel.LayoutOrder = 2
lineLabel.Size = UDim2.fromScale(1, 0)
lineLabel.AutomaticSize = Enum.AutomaticSize.Y
lineLabel.TextXAlignment = Enum.TextXAlignment.Left
lineLabel.TextYAlignment = Enum.TextYAlignment.Top

local chooseLabel = text("ChooseHint", column, Palette.Fog)
chooseLabel.LayoutOrder = 3
chooseLabel.Size = UDim2.fromScale(1, 0)
chooseLabel.AutomaticSize = Enum.AutomaticSize.Y
chooseLabel.TextXAlignment = Enum.TextXAlignment.Left
chooseLabel.Visible = false

local choiceList = Instance.new("Frame")
choiceList.Name = "Choices"
choiceList.LayoutOrder = 4
choiceList.BackgroundTransparency = 1
choiceList.Size = UDim2.fromScale(1, 0)
choiceList.AutomaticSize = Enum.AutomaticSize.Y
choiceList.Visible = false
choiceList.Parent = column
local choiceLayout = Instance.new("UIListLayout")
choiceLayout.SortOrder = Enum.SortOrder.LayoutOrder
choiceLayout.Padding = UDim.new(0, 6)
choiceLayout.Parent = choiceList

local continueLabel = text("ContinueHint", bar, Palette.Fog)
continueLabel.AnchorPoint = Vector2.new(1, 0)
continueLabel.Position = UDim2.new(1, -24, 0, 14)
continueLabel.Size = UDim2.fromOffset(200, 0)
continueLabel.AutomaticSize = Enum.AutomaticSize.Y
continueLabel.TextXAlignment = Enum.TextXAlignment.Right
continueLabel.TextTransparency = 1

-- On a phone, tapping the bar continues. The rest of the screen stays free for looking around.
local tapArea = Instance.new("TextButton")
tapArea.Name = "TapToContinue"
tapArea.BackgroundTransparency = 1
tapArea.Text = ""
tapArea.Size = UDim2.fromScale(1, 1)
tapArea.ZIndex = 5
tapArea.Selectable = false
tapArea.Parent = bar
local tapBinding = Instance.new("InputBinding")
tapBinding.Name = "TapBar"
tapBinding.UIButton = tapArea
tapBinding.Parent = continueAction

local cardHolder = Instance.new("Frame")
cardHolder.Name = "Cards"
cardHolder.BackgroundTransparency = 1
cardHolder.AnchorPoint = Vector2.new(0.5, 0.5)
cardHolder.Position = UDim2.fromScale(0.5, 0.5)
cardHolder.Size = UDim2.fromScale(0.86, 0)
cardHolder.AutomaticSize = Enum.AutomaticSize.Y
cardHolder.Parent = gui
local cardLayout = Instance.new("UIListLayout")
cardLayout.SortOrder = Enum.SortOrder.LayoutOrder
cardLayout.Padding = UDim.new(0, 18)
cardLayout.Parent = cardHolder

-- What to do next, with the controls underneath until the player has used them.
local goal = Instance.new("CanvasGroup")
goal.Name = "Goal"
goal.AnchorPoint = Vector2.new(0.5, 1)
goal.Position = UDim2.fromScale(0.5, 0.95)
goal.AutomaticSize = Enum.AutomaticSize.XY
goal.BackgroundColor3 = Palette.Ink
goal.BackgroundTransparency = TEXT.BarSee
goal.BorderSizePixel = 0
goal.GroupTransparency = 1
goal.Visible = false
goal.Parent = gui
local goalLayout = Instance.new("UIListLayout")
goalLayout.SortOrder = Enum.SortOrder.LayoutOrder
goalLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
goalLayout.Padding = UDim.new(0, 4)
local goalColumn = Instance.new("Frame")
goalColumn.Name = "Column"
goalColumn.BackgroundTransparency = 1
goalColumn.AutomaticSize = Enum.AutomaticSize.XY
goalColumn.Parent = goal
goalLayout.Parent = goalColumn
local goalPadding = Instance.new("UIPadding")
goalPadding.PaddingLeft, goalPadding.PaddingRight = UDim.new(0, 24), UDim.new(0, 24)
goalPadding.PaddingTop, goalPadding.PaddingBottom = UDim.new(0, 12), UDim.new(0, 12)
goalPadding.Parent = goalColumn
local goalLabel = text("Text", goalColumn, Palette.Bone)
goalLabel.LayoutOrder = 1
local controlLabel = text("Controls", goalColumn, Palette.Fog)
controlLabel.LayoutOrder = 2
-- On a phone, tapping the goal picks the spot the player is looking at.
local goalTap = Instance.new("TextButton")
goalTap.Name = "TapToUse"
goalTap.BackgroundTransparency = 1
goalTap.Text = ""
goalTap.Size = UDim2.fromScale(1, 1)
goalTap.ZIndex = 5
goalTap.Selectable = false
goalTap.Parent = goal
local goalBinding = Instance.new("InputBinding")
goalBinding.Name = "TapGoal"
goalBinding.UIButton = goalTap
goalBinding.Parent = Inputs:WaitForChild("SpotContext"):WaitForChild("Use")
for _, label in { goalLabel, controlLabel } do
	label.TextWrapped = false
	label.AutomaticSize = Enum.AutomaticSize.XY
end

-- Hide Roblox's bright selection box; choices show their own highlight.
local noBox = Instance.new("Frame")
noBox.BackgroundTransparency = 1

-- Options always sit on a filled strip, so they read as something to press. The one
-- being pointed at is lighter.
local OPTION = { BackgroundColor3 = Palette.Slate, BackgroundTransparency = 0.1 }
local OPTION_LIT = { BackgroundColor3 = Palette.Ash, BackgroundTransparency = 0.1 }

local buttons = {}
local picked: number? = nil
for i = 1, MAX_CHOICES do
	local button = Instance.new("TextButton")
	button.Name = "Choice" .. i
	button.LayoutOrder = i
	button.AutoButtonColor = false
	button.BackgroundColor3 = Palette.Slate
	button.BorderSizePixel = 0
	button.FontFace = FONT
	button.TextColor3 = Palette.Bone
	button.TextXAlignment = Enum.TextXAlignment.Left
	button.TextWrapped = true
	button.ZIndex = 6
	button.SelectionImageObject = noBox
	button.Visible = false
	local inner = Instance.new("UIPadding")
	inner.PaddingLeft, inner.PaddingRight = UDim.new(0, 12), UDim.new(0, 12)
	inner.Parent = button
	button.Parent = choiceList
	buttons[i] = button

	local function highlight(on: boolean)
		TweenService:Create(button, TweenInfo.new(0.12), if on then OPTION_LIT else OPTION):Play()
	end
	button.MouseEnter:Connect(function() highlight(true) end)
	button.MouseLeave:Connect(function() highlight(false) end)
	button.SelectionGained:Connect(function() highlight(true) end)
	button.SelectionLost:Connect(function() highlight(false) end)
	button.Activated:Connect(function() picked = i end)
	local key = choiceContext:WaitForChild("Choice" .. i) :: InputAction
	key.Pressed:Connect(function()
		if button.Visible then
			picked = i
		end
	end)
end

local optionCount = 1
local function resize()
	local camera = workspace.CurrentCamera
	if not camera then
		return
	end
	local view = camera.ViewportSize
	-- The short side, so a phone held upright doesn't get giant letters.
	local size = math.floor(math.clamp(math.min(view.X, view.Y) * TEXT.Size, TEXT.SizeMin, TEXT.SizeMax))
	local small = math.floor(size * 0.74)
	-- A phone held sideways is short: a slimmer, lower bar keeps faces visible above it.
	local short = view.Y < TEXT.ShortScreen
	local edge = if short then 9 else 14
	bar.Position = UDim2.fromScale(0.5, if short then 0.99 else 0.95)
	padding.PaddingTop, padding.PaddingBottom = UDim.new(0, edge), UDim.new(0, edge + 2)
	continueLabel.Position = UDim2.new(1, -24, 0, edge)
	lineLabel.TextSize = size
	lineLabel.Size = UDim2.new(1, 0, 0, math.ceil(size * 1.2) * (if short then 1 else 2)) -- grows when a line needs more room
	nameLabel.TextSize, continueLabel.TextSize, chooseLabel.TextSize = small, small, small
	-- Shrinks to stay on one line on a phone held upright.
	goalLabel.TextSize = math.min(size, math.floor(view.X / 21))
	controlLabel.TextSize = small
	-- Held upright, the walking stick sits at the bottom, so the goal goes above it.
	goal.Position = UDim2.fromScale(0.5, if view.Y > view.X then 0.78 else 0.95)
	-- Options stack up, or sit side by side on a short screen so they don't cover faces.
	choiceLayout.FillDirection = if short then Enum.FillDirection.Horizontal else Enum.FillDirection.Vertical
	local height = math.max(44, math.floor(size * 1.7))
	for _, button in buttons do
		button.TextSize = size
		if short then
			button.Size = UDim2.new(1 / optionCount, -6, 0, math.max(height, math.ceil(size * 1.2) * 2 + 4))
		else
			button.Size = UDim2.new(1, 0, 0, height)
		end
	end
end
resize()
workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(resize)
gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")

---------------------------------------------------------------- small helpers

local presses = 0
continueAction.Pressed:Connect(function()
	presses += 1
end)

local function fade(object: Instance, duration: number, goal)
	TweenService:Create(object, TweenInfo.new(duration, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut), goal):Play()
end

local function device(): string
	local preferred = UserInputService.PreferredInput
	if preferred == Enum.PreferredInput.Touch then
		return "Touch"
	elseif preferred == Enum.PreferredInput.Gamepad then
		return "Gamepad"
	end
	return "Keyboard"
end

-- Waits, but a press ends the wait early.
local function waitOrPress(duration: number)
	local before, waited = presses, 0
	while waited < duration and presses == before do
		waited += task.wait()
	end
end

local shown = false
local function showBar()
	textContext.Enabled = true
	if not shown then
		shown = true
		bar.Visible = true
		-- On a phone the walking stick would sit under the words.
		PlayerControl.holdWalking("talk", device() == "Touch")
		fade(bar, TEXT.Fade, { GroupTransparency = 0 })
	end
end

---------------------------------------------------------------- what scenes use

function DialogueUI.hide()
	textContext.Enabled = false
	if shown then
		shown = false
		PlayerControl.holdWalking("talk", false)
		fade(bar, TEXT.Fade, { GroupTransparency = 1 })
		task.wait(TEXT.Fade)
		bar.Visible = false
	end
end

-- One spoken line. The first press finishes the line, the next one moves on.
-- If the line has `onSaid`, that cue runs as its last letter appears. The line stays up.
function DialogueUI.say(entry, cues)
	nameLabel.Visible, lineLabel.Visible = true, true
	nameLabel.Text = entry.who
	-- Quiet and whispered lines are dimmer.
	lineLabel.TextColor3 = if entry.how == "quietly" or entry.how == "whisper" then Palette.Fog else Palette.Bone
	lineLabel.Text = entry.text
	lineLabel.MaxVisibleGraphemes = 0
	continueLabel.TextTransparency = 1
	showBar()

	local before = presses
	local letters = {}
	for first, last in utf8.graphemes(entry.text) do
		table.insert(letters, entry.text:sub(first, last))
	end
	local due = 0
	local clock = 0
	for i, letter in letters do
		due += 1 / TEXT.Speed
		while clock < due and presses == before do
			clock += task.wait()
		end
		if presses ~= before then
			break
		end
		lineLabel.MaxVisibleGraphemes = i
		if letters[i + 1] == " " and (letter == "." or letter == "," or letter == "?" or letter == "!") then
			due += TEXT.Breath
		end
	end
	lineLabel.MaxVisibleGraphemes = -1
	if entry.onSaid then
		local action = cues and cues[entry.onSaid]
		assert(action, `The scene has no cue named "{entry.onSaid}"`)
		task.spawn(action)
	end

	before = presses
	local waited, hinted = 0, false
	while presses == before do
		waited += task.wait()
		if not hinted and waited > TEXT.HintAfter then
			hinted = true
			continueLabel.Text = Dialogue.Hints.Continue[device()]
			fade(continueLabel, 0.5, { TextTransparency = 0.35 })
		end
	end
	if hinted then
		fade(continueLabel, 0.1, { TextTransparency = 1 })
	end
end

-- Shows the options under the last line and waits for an answer. Returns the chosen option.
function DialogueUI.choose(options)
	assert(#options <= MAX_CHOICES, "Too many options")
	local usingKeys = device() == "Keyboard"
	textContext.Enabled = false
	tapArea.Visible = false
	picked = nil
	optionCount = #options
	resize()
	for i, option in options do
		local button = buttons[i]
		button.Text = if usingKeys then `{i}   {option.say}` else option.say
		button.BackgroundColor3 = OPTION.BackgroundColor3
		button.BackgroundTransparency = OPTION.BackgroundTransparency
		button.Visible = true
	end
	chooseLabel.Text = Dialogue.Hints.Choose[device()]
	chooseLabel.Visible = true
	choiceList.Visible = true
	if not shown then
		-- Nobody is speaking, so there is no room left for words.
		nameLabel.Visible, lineLabel.Visible = false, false
		showBar()
		textContext.Enabled = false
	end
	choiceContext.Enabled = true
	PlayerControl.freeMouse("choice", true)
	if device() == "Gamepad" then
		GuiService.SelectedObject = buttons[1]
	end

	while not picked do
		task.wait()
	end
	local answer = options[picked]
	DialogueUI._closeChoices()
	return answer
end

function DialogueUI._closeChoices()
	choiceContext.Enabled = false
	PlayerControl.freeMouse("choice", false)
	if GuiService.SelectedObject and GuiService.SelectedObject:IsDescendantOf(choiceList) then
		GuiService.SelectedObject = nil
	end
	chooseLabel.Visible = false
	choiceList.Visible = false
	for _, button in buttons do
		button.Visible = false
	end
	tapArea.Visible = true
end

-- Plays a conversation from the Dialogue module. `cues` holds the scene's own actions by name.
function DialogueUI.play(conversation, cues)
	for _, entry in conversation do
		if entry.who then
			DialogueUI.say(entry, cues)
		elseif entry.pause then
			if entry.pause >= TEXT.HideAt then
				DialogueUI.hide()
			end
			task.wait(entry.pause)
		elseif entry.cue then
			local action = cues and cues[entry.cue]
			assert(action, `The scene has no cue named "{entry.cue}"`)
			DialogueUI.hide()
			action()
		elseif entry.choose then
			local answer = DialogueUI.choose(entry.options)
			ReplicatedStorage.Remotes.ChoiceMade:FireServer(entry.choose, answer.id)
			DialogueUI.play(answer.reply, cues)
		end
	end
end

-- Lines in the middle of the screen, one at a time, then all fade away together.
-- { pause = 1.8 } between two lines waits that much longer before the next one.
-- { note = "...", after = 2 } last is a smaller line that fades in below, that long after the others.
-- `stay` leaves them up, for the very end.
function DialogueUI.cards(lines: { any }, stay: boolean?)
	textContext.Enabled = true
	cardHolder:ClearAllChildren()
	cardLayout = cardLayout:Clone()
	cardLayout.Parent = cardHolder
	local labels, extra = {}, {}
	local note, noteAfter = nil, 0
	for _, line in lines do
		if type(line) == "table" and line.note then
			note = text("Note", cardHolder, Palette.Fog)
			note.LayoutOrder = 100
			note.Size = UDim2.fromScale(1, 0)
			note.AutomaticSize = Enum.AutomaticSize.Y
			note.TextSize = math.floor(lineLabel.TextSize * 0.8)
			note.TextTransparency = 1
			note.Text = line.note
			noteAfter = line.after
			continue
		elseif type(line) == "table" then
			extra[#labels] = line.pause
			continue
		end
		local i = #labels + 1
		local label = text("Card" .. i, cardHolder, Palette.Bone)
		label.LayoutOrder = i
		label.Size = UDim2.fromScale(1, 0)
		label.AutomaticSize = Enum.AutomaticSize.Y
		label.TextSize = math.floor(lineLabel.TextSize * 1.1)
		label.TextTransparency = 1
		label.Text = line
		labels[i] = label
	end
	for i, label in labels do
		fade(label, TEXT.CardFade, { TextTransparency = 0 })
		if note and i == #labels then
			task.wait(TEXT.CardFade + noteAfter)
			fade(note, TEXT.CardFade, { TextTransparency = 0 })
			task.wait(TEXT.CardFade)
			break
		end
		waitOrPress(TEXT.CardFade + (if i < #labels then TEXT.CardGap else TEXT.CardHold) + (extra[i] or 0))
	end
	if stay then
		textContext.Enabled = false
		return
	end
	if note then
		table.insert(labels, note)
	end
	for _, label in labels do
		fade(label, TEXT.CardFade * 0.7, { TextTransparency = 1 })
	end
	task.wait(TEXT.CardFade * 0.7)
	cardHolder:ClearAllChildren()
	textContext.Enabled = false
end

local function fill(line: string, values: { [string]: any }?): string
	return (line:gsub("{(%w+)}", function(key)
		return tostring(values and values[key] or "")
	end))
end

-- A line from Dialogue.Hints for the input the player is using.
function DialogueUI.controlText(name: string, values: { [string]: any }?): string
	return fill(Dialogue.Hints[name][device()], values)
end

-- Tells the player what to do next. Pass nil to fade it away. `controls` names a line in
-- Dialogue.Hints to show underneath, and `values` fills in any {blanks}.
local goalTween: Tween? = nil
function DialogueUI.goal(name: string?, controls: string?, values: { [string]: any }?)
	if name then
		goalLabel.Text = fill(Dialogue.Goals[name], values)
		controlLabel.Visible = controls ~= nil
		if controls then
			controlLabel.Text = DialogueUI.controlText(controls, values)
		end
	end
	if goalTween then
		goalTween:Cancel()
	end
	goal.Visible = goal.Visible or name ~= nil
	local tween = TweenService:Create(goal, TweenInfo.new(0.6, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut), {
		GroupTransparency = if name then 0 else 1,
	})
	goalTween = tween
	-- A fully faded group can still leave a faint ghost on screen, so take it away.
	tween.Completed:Connect(function(state)
		if state == Enum.PlaybackState.Completed and not name then
			goal.Visible = false
		end
	end)
	tween:Play()
end

-- Clears everything at once, when a scene ends or is cut short.
function DialogueUI.reset()
	DialogueUI._closeChoices()
	textContext.Enabled = false
	shown = false
	PlayerControl.holdWalking("talk", false)
	bar.Visible = false
	bar.GroupTransparency = 1
	if goalTween then
		goalTween:Cancel()
	end
	goal.GroupTransparency = 1
	goal.Visible = false
	cardHolder:ClearAllChildren()
end

return DialogueUI
