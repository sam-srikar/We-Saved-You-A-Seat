-- First-person view: fixed eye height, soft starts and stops, very slight head bob.
-- Set the player attribute "HeadBob" to false to turn the bob off.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local PlayerControl = require(script.Parent:WaitForChild("PlayerControl"))

local player = Players.LocalPlayer
local move, view = Config.Movement, Config.Camera

if player:GetAttribute("HeadBob") == nil then
	player:SetAttribute("HeadBob", true)
end

local humanoid: Humanoid? = nil
local root: BasePart? = nil
local speed = 0 -- 0 to 1
local heading = Vector3.zero
local walked = 0
local bobStrength = 0
local eyeY: number? = nil
local heldView: CFrame? = nil -- the view stays put while the cursor is free

local function onCharacter(character: Model)
	local newHumanoid = character:WaitForChild("Humanoid") :: Humanoid
	local newRoot = character:WaitForChild("HumanoidRootPart") :: BasePart
	newHumanoid:SetStateEnabled(Enum.HumanoidStateType.Jumping, false)
	newHumanoid:SetStateEnabled(Enum.HumanoidStateType.Climbing, false)
	humanoid, root = newHumanoid, newRoot
	speed, walked, bobStrength, eyeY = 0, 0, 0, nil
end

player.CharacterAdded:Connect(onCharacter)
if player.Character then
	task.spawn(onCharacter, player.Character)
end

-- Runs just after the default controls have set this frame's direction.
RunService:BindToRenderStep("SoftMovement", Enum.RenderPriority.Input.Value + 1, function(dt)
	if not humanoid or not root or humanoid.Health <= 0 then
		return
	end

	local wanted = if PlayerControl.walkingHeld() then Vector3.zero else humanoid.MoveDirection
	if wanted.Magnitude > 0.05 then
		heading = wanted
		speed = math.min(1, speed + dt / move.StartTime)
	else
		speed = math.max(0, speed - dt / move.StopTime)
		if speed > 0 then
			humanoid:Move(heading) -- keep gliding until the stop finishes
		end
	end
	humanoid.WalkSpeed = move.WalkSpeed * speed * (2 - speed)
end)

-- Runs just after the default camera, which still handles looking around.
RunService:BindToRenderStep("FirstPersonEye", Enum.RenderPriority.Camera.Value + 1, function(dt)
	local camera = workspace.CurrentCamera
	if not humanoid or not root or camera.CameraType ~= Enum.CameraType.Custom then
		return
	end

	local floorY = root.Position.Y - root.Size.Y / 2 - humanoid.HipHeight
	local wantedY = floorY + view.EyeHeight
	-- Ease height changes so stepping over a small edge never jolts the view.
	eyeY = if eyeY then eyeY + (wantedY - eyeY) * (1 - math.exp(-12 * dt)) else wantedY

	local velocity = root.AssemblyLinearVelocity
	local pace = Vector2.new(velocity.X, velocity.Z).Magnitude
	walked += pace * dt
	local wantedBob = if player:GetAttribute("HeadBob") then math.clamp(pace / move.WalkSpeed, 0, 1) else 0
	bobStrength += (wantedBob - bobStrength) * (1 - math.exp(-8 * dt))
	local bob = math.sin(walked / view.BobStepLength * 2 * math.pi) * view.BobHeight * bobStrength

	local facing = camera.CFrame.Rotation
	local point, below, cut = PlayerControl.lookingAt()
	if point or PlayerControl.mouseFree() then
		heldView = heldView or facing
		if point then
			local eye = Vector3.new(root.Position.X, eyeY :: number, root.Position.Z)
			local toward = CFrame.lookAt(eye, point).Rotation * CFrame.Angles(-math.rad(below or Config.Decorate.AimBelow), 0, 0)
			heldView = (heldView :: CFrame):Lerp(toward, if cut then 1 else 1 - math.exp(-Config.Decorate.TurnSpeed * dt))
		end
		facing = heldView :: CFrame
	else
		heldView = nil
	end

	camera.FieldOfView = view.FieldOfView
	camera.CFrame = CFrame.new(root.Position.X, eyeY :: number + bob, root.Position.Z) * facing
end)
