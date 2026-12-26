-- Draws the chosen pieces in Ren's room, and the figures that fill his case.
-- The pieces are in ReplicatedStorage.RenPieces. The server keeps the choices as player
-- attributes ("RenDecorCase" and so on). RenDecor works as a room for DecorateMode.run.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Decor = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Decor"))
local pieces = ReplicatedStorage:WaitForChild("RenPieces")
local player = Players.LocalPlayer

local BEFORE_CASE = "third" -- where a light hangs if it is looked at before the case

-- Who stands where, and how far each is turned from facing the room, in degrees.
local FIGURES = { { "Dad", -20 }, { "Mom", 10 }, { "Ren", -30 }, { "Yuki", 180 } }

local RenDecor = {
	Spots = Decor.RenRoom.Spots,
	Styles = Decor.RenRoom.Styles,
	Goal = "DecorateRen",
}
local shown: { [string]: { style: string, model: Model } } = {}
local figures: { Model } = {}
local folder: Folder? = nil

-- Some pieces are clear, so each part fades toward its own see-through amount.
local function fade(root: Instance, see: number, duration: number)
	local function set(object: Instance, property: string)
		local own = object:GetAttribute("Own")
		if not own then
			own = (object :: any)[property]
			object:SetAttribute("Own", own)
		end
		local goal = 1 - (1 - own) * (1 - see)
		if duration > 0 then
			TweenService:Create(object, TweenInfo.new(duration, Enum.EasingStyle.Sine), { [property] = goal }):Play()
		else
			(object :: any)[property] = goal
		end
	end
	for _, object in root:GetDescendants() do
		if object:IsA("BasePart") then
			set(object, "Transparency")
		elseif object:IsA("Frame") then
			set(object, "BackgroundTransparency")
		end
	end
end

-- The light bar sits just inside the top or bottom of whichever case is there.
local function fitLight()
	local light = shown.Light
	local bar = light and light.model:FindFirstChild("Bar") :: BasePart?
	if not bar then
		return
	end
	local case = if shown.Case then shown.Case.model else pieces.Case[BEFORE_CASE]
	local above = light.style == "first"
	local y = if above then case:GetAttribute("Top") - 0.12 else case:GetAttribute("Bottom") + 0.1
	local x = if above then 12.3 else 13
	local long = case:GetAttribute("Width") - 0.5
	local housing = light.model:FindFirstChild("Housing") :: BasePart
	bar.Size = Vector3.new(bar.Size.X, bar.Size.Y, long)
	housing.Size = Vector3.new(housing.Size.X, housing.Size.Y, long + 0.1)
	bar.Position = Vector3.new(x, y, bar.Position.Z)
	housing.Position = Vector3.new(x, y + (if above then 0.045 else -0.045), housing.Position.Z)
end

function RenDecor.start(parent: Instance)
	table.clear(shown)
	table.clear(figures)
	local made = Instance.new("Folder")
	made.Name = "RenDecor"
	made.Parent = parent
	folder = made
end

function RenDecor.show(spot: string, style: string?, transparency: number?, duration: number?)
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
		current = { style = style, model = model }
		shown[spot] = current
		fitLight()
		model.Parent = folder
	end
	if current then
		fade(current.model, see, time)
	end
end

function RenDecor.chosen(spot: string): string?
	return player:GetAttribute("RenDecor" .. spot)
end

-- Fills the case: four figures, and an edge around the stand with nobody on it.
function RenDecor.fill(duration: number)
	local case = shown.Case.model
	local function top(index: number): Vector3
		local stand = case:FindFirstChild("Stand" .. index) :: BasePart
		return stand.Position + Vector3.yAxis * stand.Size.X / 2
	end
	for index, who in FIGURES do
		local figure = pieces.Figures[who[1]]:Clone()
		-- 90 degrees faces the room.
		figure:PivotTo(CFrame.new(top(index)) * CFrame.Angles(0, math.rad(90 + who[2]), 0))
		fade(figure, 1, 0)
		figure.Parent = folder
		fade(figure, 0, duration)
		table.insert(figures, figure)
	end
	local edge = pieces.Figures.EmptyEdge:Clone()
	edge.CFrame = CFrame.new(top(5) - Vector3.yAxis * 0.05) * CFrame.Angles(0, 0, math.pi / 2)
	edge.Transparency = 1
	edge.Parent = folder
	TweenService:Create(edge, TweenInfo.new(duration, Enum.EasingStyle.Sine), { Transparency = 0 }):Play()
end

-- True if any figure is on screen, or within `margin` of its edge. Walls don't count as cover.
function RenDecor.anyOnScreen(margin: number): boolean
	local camera = workspace.CurrentCamera
	local size = camera.ViewportSize
	for _, figure in figures do
		for _, height in { 0, 1.2 } do
			local at = camera:WorldToViewportPoint(figure:GetPivot().Position + Vector3.yAxis * height)
			if at.Z > -0.5 and at.X > -margin * size.X and at.X < (1 + margin) * size.X and at.Y > -margin * size.Y and at.Y < (1 + margin) * size.Y then
				return true
			end
		end
	end
	return false
end

-- Turns every figure to a point, at once.
function RenDecor.turnTo(point: Vector3)
	for _, figure in figures do
		local at = figure:GetPivot().Position
		figure:PivotTo(CFrame.lookAt(at, Vector3.new(point.X, at.Y, point.Z)))
	end
end

return RenDecor
