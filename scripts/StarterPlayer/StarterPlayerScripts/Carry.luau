-- Holds a model low in the player's view while they walk with it.
local RunService = game:GetService("RunService")

local SCALE = 0.6
local HELD = CFrame.new(1.15, -3, -2.7) * CFrame.Angles(0, math.rad(155), 0)

local Carry = {}
local held: Model? = nil

function Carry.stop()
	RunService:UnbindFromRenderStep("Carry")
	if held then
		held:Destroy()
		held = nil
	end
end

-- Takes a copy, so the original is left alone.
function Carry.start(model: Model)
	Carry.stop()
	local copy = model:Clone()
	for _, part in copy:GetDescendants() do
		if part:IsA("BasePart") then
			part.CanCollide, part.CanQuery, part.CanTouch, part.CastShadow = false, false, false, false
			part.Transparency = 0
		end
	end
	copy:ScaleTo(SCALE)
	copy.Parent = workspace
	held = copy
	-- After the view has been placed for this frame, so it never lags behind.
	RunService:BindToRenderStep("Carry", Enum.RenderPriority.Camera.Value + 3, function()
		local view = workspace.CurrentCamera.CFrame
		local _, yaw = view:ToOrientation()
		copy:PivotTo(CFrame.new(view.Position) * CFrame.Angles(0, yaw, 0) * HELD)
	end)
end

return Carry
