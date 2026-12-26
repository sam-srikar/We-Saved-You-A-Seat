-- Press J in Studio to jump to any scene. In the published game this script stops on the
-- first check, and the server never creates the remote it needs.
local RunService = game:GetService("RunService")
if not RunService:IsStudio() then
	return
end

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Decor = require(Shared:WaitForChild("Decor"))
local Palette = require(Shared:WaitForChild("Palette"))
local PlayerControl = require(script.Parent:WaitForChild("PlayerControl"))
local SceneRunner = script.Parent:WaitForChild("SceneRunner")
local jump = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("StudioSceneJump") :: RemoteEvent

local FONT = Font.fromEnum(Config.Text.Font)

local gui = Instance.new("ScreenGui")
gui.Name = "StudioSceneJump"
gui.ResetOnSpawn = false
gui.DisplayOrder = 20
gui.Enabled = false
local panel = Instance.new("Frame")
panel.Name = "Panel"
panel.Position = UDim2.fromOffset(24, 24)
panel.Size = UDim2.fromOffset(280, 0)
panel.AutomaticSize = Enum.AutomaticSize.Y
panel.BackgroundColor3 = Palette.Ink
panel.BackgroundTransparency = 0.1
panel.BorderSizePixel = 0
panel.Parent = gui
local layout = Instance.new("UIListLayout")
layout.SortOrder = Enum.SortOrder.LayoutOrder
layout.Parent = panel
local padding = Instance.new("UIPadding")
padding.PaddingTop, padding.PaddingBottom = UDim.new(0, 12), UDim.new(0, 12)
padding.Parent = panel

local function show(on: boolean)
	gui.Enabled = on
	PlayerControl.freeMouse("sceneJump", on)
end

local rows = 0
local function row(label: string, sceneName: string?, style: string?, chair: string?)
	rows += 1
	local button = Instance.new("TextButton")
	button.Name = (sceneName or "Title") .. (style or "") .. (chair or "")
	button.LayoutOrder = rows
	button.Size = UDim2.new(1, 0, 0, 32)
	button.AutoButtonColor = false
	button.BackgroundColor3 = Palette.Slate
	button.BackgroundTransparency = 1
	button.BorderSizePixel = 0
	button.FontFace = FONT
	button.TextSize = 17
	button.TextXAlignment = Enum.TextXAlignment.Left
	button.Text = "    " .. label
	button.TextColor3 = if sceneName then Palette.Bone else Palette.Ash
	button.Interactable = sceneName ~= nil
	button.Parent = panel
	if sceneName then
		button.MouseEnter:Connect(function() button.BackgroundTransparency = 0.3 end)
		button.MouseLeave:Connect(function() button.BackgroundTransparency = 1 end)
		button.Activated:Connect(function()
			show(false)
			jump:FireServer(sceneName, style, chair)
		end)
	end
end

row("Jump to a scene (Studio only)")
row("0  Title screen", "Title")
for _, scene in Config.Scenes do
	if scene.Name == "Dinner" then
		-- One for each kitchen, to hear all of Mom's reactions.
		for _, style in Decor.Styles do
			row(`{scene.Title}, {style} kitchen`, scene.Name, style)
		end
	elseif scene.Name == "Chair" then
		row(`{scene.Title}, obeyed`, scene.Name, nil, "obeyed")
		row(`{scene.Title}, obeyed + photo`, scene.Name, nil, "photo")
		row(`{scene.Title}, refused`, scene.Name, nil, "refused")
	elseif SceneRunner:FindFirstChild(scene.Name) then
		row(scene.Title, scene.Name)
	else
		row(scene.Title .. "  (not built)")
	end
end
gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")

local context = Instance.new("InputContext")
context.Name = "StudioSceneJump"
local action = Instance.new("InputAction")
action.Name = "Toggle"
action.Type = Enum.InputActionType.Bool
local binding = Instance.new("InputBinding")
binding.KeyCode = Enum.KeyCode.J
binding.Parent = action
action.Pressed:Connect(function()
	show(not gui.Enabled)
end)
action.Parent = context
context.Parent = script
