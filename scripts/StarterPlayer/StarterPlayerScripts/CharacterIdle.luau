-- Breathing, blinking, and a head that follows the player a little late.
-- Set the model's "Still" attribute to true to take all of it away at once.
-- Set "FollowPlayer" to false to keep breathing and blinking but face front.
-- Set "LookAt" to a position to look there instead of at the player, and "HeadTime" to turn slower.
-- The too-wide smile stops everything too, with the head tipped a little to one side.
-- Set "LookDown" to true to look at the floor, and "Lean" to a number of degrees to lean sideways.
local Config = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Config"))
local IDLE = Config.Idle

local CharacterFace = require(script.Parent:WaitForChild("CharacterFace"))

local CharacterIdle = {}
CharacterIdle.__index = CharacterIdle

local function smooth(t: number): number
	return t * t * (3 - 2 * t)
end

function CharacterIdle.attach(model: Model, face)
	local torso = model:WaitForChild("UpperTorso") :: BasePart
	local head = model:WaitForChild("Head") :: BasePart
	local waist = torso:WaitForChild("Waist") :: AnimationConstraint
	local neck = head:WaitForChild("Neck") :: AnimationConstraint

	return setmetatable({
		model = model,
		face = face,
		torso = torso,
		waist = waist,
		neck = neck,
		-- Idle motion is added on top of the pose the model was built with.
		waistPose = waist.Transform,
		neckPose = neck.Transform,
		eyeHeight = head.Size.Y / 2,
		breathTime = IDLE.BreathTime[model.Name] or 4,
		breath = math.random() * 4,
		blinkIn = IDLE.BlinkGapMin + math.random() * (IDLE.BlinkGapMax - IDLE.BlinkGapMin),
		blink = nil :: number?,
		clock = 0,
		seen = {}, -- recent player directions, oldest first
		goal = Vector2.zero,
		angle = Vector2.zero, -- x is yaw, y is pitch, in radians
		speed = Vector2.zero,
		lean = 0,
		leanSpeed = 0,
	}, CharacterIdle)
end

-- Where the head would have to point to face the player right now.
function CharacterIdle:_wanted(): Vector2
	if self.model:GetAttribute("LookDown") then
		return Vector2.new(0, -math.rad(IDLE.LookDown))
	end
	local lookAt = self.model:GetAttribute("LookAt")
	if not lookAt and self.model:GetAttribute("FollowPlayer") == false then
		return Vector2.zero
	end
	local pivot = self.neck.Attachment0.Position + Vector3.yAxis * self.eyeHeight
	local to = self.torso.CFrame:PointToObjectSpace(lookAt or workspace.CurrentCamera.CFrame.Position) - pivot
	local yaw = math.atan2(-to.X, -to.Z)
	if not lookAt and math.abs(yaw) > math.rad(IDLE.HeadGiveUp) then
		return Vector2.zero
	end
	local pitch = math.atan2(to.Y, math.sqrt(to.X * to.X + to.Z * to.Z))
	local maxYaw, maxPitch = math.rad(IDLE.HeadYaw), math.rad(IDLE.HeadPitch)
	return Vector2.new(math.clamp(yaw, -maxYaw, maxYaw), math.clamp(pitch, -maxPitch, maxPitch))
end

function CharacterIdle:_blink(dt: number)
	if not self.blink then
		self.blinkIn -= dt
		if self.blinkIn > 0 then
			return
		end
		self.blink = 0
	end
	self.blink += dt
	local t = self.blink
	if t < IDLE.BlinkClose then
		self.face:setOpenness(1 - smooth(t / IDLE.BlinkClose))
	elseif t < IDLE.BlinkClose + IDLE.BlinkHold then
		self.face:setOpenness(0)
	elseif t < IDLE.BlinkClose + IDLE.BlinkHold + IDLE.BlinkOpen then
		self.face:setOpenness(smooth((t - IDLE.BlinkClose - IDLE.BlinkHold) / IDLE.BlinkOpen))
	else
		self:_openEyes()
	end
end

function CharacterIdle:_openEyes()
	self.blink = nil
	self.blinkIn = IDLE.BlinkGapMin + math.random() * (IDLE.BlinkGapMax - IDLE.BlinkGapMin)
	self.face:setOpenness(1)
end

-- No breath, no blink, no sway. The head turns to whoever is watching once, then never again.
function CharacterIdle:_freezeSmile()
	if not self.smiling then
		self.smiling = true
		self:_openEyes()
		local angle = self:_wanted()
		self.waist.Transform = self.waistPose
		self.neck.Transform = self.neckPose * CFrame.fromOrientation(angle.Y, angle.X, math.rad(IDLE.SmileTilt))
		self.angle, self.speed, self.lean = angle, Vector2.zero, 0
		table.clear(self.seen)
	end
end

function CharacterIdle:step(dt: number)
	local frozen = CharacterFace.Frozen[self.model:GetAttribute("Expression")]
	if frozen == "tilt" then
		self:_freezeSmile()
		return
	end
	self.smiling = false
	if frozen == "hold" or self.model:GetAttribute("Still") then
		-- Hold everything exactly where it is, eyes open.
		if self.blink then
			self:_openEyes()
		end
		self.speed = Vector2.zero
		table.clear(self.seen)
		return
	end

	self:_blink(dt)

	self.clock += dt
	table.insert(self.seen, { at = self.clock, angle = self:_wanted() })
	while self.seen[1] and self.seen[1].at <= self.clock - IDLE.HeadDelay do
		self.goal = table.remove(self.seen, 1).angle
	end

	-- A spring with no bounce: starts softly and settles softly.
	local step = math.min(dt, 1 / 20)
	local stiffness = 2 / (self.model:GetAttribute("HeadTime") or IDLE.HeadTime)
	local pull = (self.goal - self.angle) * stiffness * stiffness - self.speed * 2 * stiffness
	self.speed += pull * step
	self.angle += self.speed * step

	local leanStiffness = 2 / IDLE.LeanTime
	local leanGoal = math.rad(self.model:GetAttribute("Lean") or 0)
	local leanPull = (leanGoal - self.lean) * leanStiffness * leanStiffness - self.leanSpeed * 2 * leanStiffness
	self.leanSpeed += leanPull * step
	self.lean += self.leanSpeed * step

	self.breath += dt / self.breathTime
	local lift = math.sin(self.breath * 2 * math.pi)
	local lean = math.rad(IDLE.BreathLean) * lift
	self.waist.Transform = self.waistPose * CFrame.new(0, IDLE.BreathRise * lift, 0) * CFrame.Angles(lean, 0, -self.lean)
	self.neck.Transform = self.neckPose * CFrame.Angles(0, 0, self.lean * 0.3) * CFrame.fromOrientation(self.angle.Y - lean, self.angle.X, 0)
end

return CharacterIdle
