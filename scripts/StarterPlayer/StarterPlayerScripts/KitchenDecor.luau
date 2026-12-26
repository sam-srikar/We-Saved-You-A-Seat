-- Draws the chosen pieces in the kitchen. The server keeps the choices as player attributes
-- ("DecorCeiling" and so on); this follows them, and can also show a piece before it is chosen.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Decor = require(Shared:WaitForChild("Decor"))

local pieces = ReplicatedStorage:WaitForChild("DecorPieces")
local kitchen = workspace:WaitForChild("House"):WaitForChild("Kitchen")
local oldLamp = kitchen:WaitForChild("CeilingLight") :: BasePart
local shadows = kitchen:WaitForChild("ContactShadows")
local player = Players.LocalPlayer

local folder = Instance.new("Folder")
folder.Name = "Decor"
folder.Parent = kitchen

local KitchenDecor = {}
local shown: { [string]: { style: string, model: Model } } = {}
local shadowHeights = {}

local function fade(model: Model, transparency: number, duration: number)
	for _, part in model:GetDescendants() do
		if part:IsA("BasePart") then
			if duration > 0 then
				TweenService:Create(part, TweenInfo.new(duration, Enum.EasingStyle.Sine), { Transparency = transparency }):Play()
			else
				part.Transparency = transparency
			end
		end
	end
end

-- The drawn shadows lie on the floor, so a rug has to lift them. They were drawn for the
-- dark floor, so they are also softer on a pale rug.
local function liftShadows(height: number)
	for _, shadow in shadows:GetChildren() do
		if shadow.Name ~= "ContactShadow" then
			continue
		end
		for _, layer in shadow:FindFirstChildOfClass("SurfaceGui"):GetChildren() do
			if layer:IsA("Frame") then
				local drawn = layer:GetAttribute("Drawn") or layer.BackgroundTransparency
				layer:SetAttribute("Drawn", drawn)
				layer.BackgroundTransparency = if height > 0 then 1 - (1 - drawn) * 0.3 else drawn
			end
		end
		local y = shadowHeights[shadow] or shadow.Position.Y
		shadowHeights[shadow] = y
		shadow.Position = Vector3.new(shadow.Position.X, y + height, shadow.Position.Z)
	end
end

-- Shows one option at a spot, or nothing chosen yet if `style` is nil.
function KitchenDecor.show(spot: string, style: string?, transparency: number?, duration: number?)
	local see, time = transparency or 0, duration or 0
	local current = shown[spot]
	if current and current.style ~= style then
		shown[spot] = nil
		fade(current.model, 1, time / 2)
		task.delay(time / 2, current.model.Destroy, current.model)
		current = nil
	end
	if style and not current then
		local model = pieces:WaitForChild(spot):WaitForChild(style):Clone()
		fade(model, 1, 0)
		model.Name = spot
		model.Parent = folder
		current = { style = style, model = model }
		shown[spot] = current
	end
	if current then
		fade(current.model, see, time)
	end
	if spot == "Ceiling" then
		oldLamp.Transparency = if style then 1 else 0
	elseif spot == "Floor" then
		liftShadows(if current then current.model:GetAttribute("Raises") or 0 else 0)
	end
end

function KitchenDecor.chosen(spot: string): string?
	return player:GetAttribute("Decor" .. spot)
end

-- Puts every spot back to what has really been chosen.
function KitchenDecor.sync()
	for _, spot in Decor.Spots do
		KitchenDecor.show(spot.Name, KitchenDecor.chosen(spot.Name))
	end
end

for _, spot in Decor.Spots do
	player:GetAttributeChangedSignal("Decor" .. spot.Name):Connect(function()
		local style = KitchenDecor.chosen(spot.Name)
		-- A piece the player just placed is already fading in here.
		if not shown[spot.Name] or shown[spot.Name].style ~= style then
			KitchenDecor.show(spot.Name, style)
		end
	end)
end
KitchenDecor.sync()

return KitchenDecor
