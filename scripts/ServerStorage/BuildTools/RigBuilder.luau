-- Edit-time tool for shaping characters. Not used while the game runs.
-- Shapes are convex solids cut from a block, so they stay clean and flat colored.
-- Everything is built facing -Z with the feet at y = 0.
local GeometryService = game:GetService("GeometryService")
local Palette = require(game:GetService("ReplicatedStorage").Shared.Palette)

local Rig = {}

export type Plane = { p: Vector3, n: Vector3 }

local function cutter(plane: Plane): Part
	local size = 8
	local up = if math.abs(plane.n.Y) > 0.95 then Vector3.xAxis else Vector3.yAxis
	local part = Instance.new("Part")
	part.Size = Vector3.one * size
	part.CFrame = CFrame.lookAt(plane.p, plane.p + plane.n, up) * CFrame.new(0, 0, -size / 2)
	return part
end

function Rig.style(part: BasePart, name: string, color: string)
	part.Name = name
	part.Color = Palette[color]
	part.Material = Enum.Material.SmoothPlastic
	part.Anchored = false
	part.CanCollide = false
	part.CanTouch = false
	part.Massless = true
end

-- A block with everything outside the planes removed. `holes` are extra parts to cut away.
function Rig.solid(name, color, low: Vector3, high: Vector3, planes: { Plane }, holes: { BasePart }?, smooth: number?)
	local block = Instance.new("Part")
	block.Size = high - low
	block.Position = (high + low) / 2
	local cuts = {}
	for _, plane in planes do
		table.insert(cuts, cutter(plane))
	end
	for _, hole in holes or {} do
		table.insert(cuts, hole)
	end
	local result = GeometryService:SubtractAsync(block, cuts, {
		CollisionFidelity = Enum.CollisionFidelity.Box,
		RenderFidelity = Enum.RenderFidelity.Precise,
		SplitApart = false,
	})
	local part = result[1]
	assert(part, name .. " vanished")
	part.UsePartColor = true
	part.SmoothingAngle = smooth or 40
	Rig.style(part, name, color)
	return part
end

-- Side planes for a tapered round shape: half widths a (x) and b (z) at two heights.
function Rig.taper(y0, a0, b0, y1, a1, b1, sides: number?, center: Vector3?): { Plane }
	local planes = {}
	local count = sides or 16
	local c = center or Vector3.zero
	for i = 0, count - 1 do
		local t = i / count * 2 * math.pi
		local x, z = math.cos(t), math.sin(t)
		local h0 = math.sqrt((a0 * x) ^ 2 + (b0 * z) ^ 2)
		local h1 = math.sqrt((a1 * x) ^ 2 + (b1 * z) ^ 2)
		table.insert(planes, {
			p = c + Vector3.new(x * h0, y0, z * h0),
			n = Vector3.new(x * (y1 - y0), h0 - h1, z * (y1 - y0)).Unit,
		})
	end
	return planes
end

-- Planes for a convex outline drawn in 2D and pushed through along the third axis.
-- `points` run around the outline; `lift` maps (u, v) into 3D; `grow` inflates the outline.
function Rig.outline(points: { { number } }, lift: (number, number) -> Vector3, grow: number?): { Plane }
	local planes = {}
	local cu, cv = 0, 0
	for _, q in points do
		cu += q[1] / #points
		cv += q[2] / #points
	end
	for i, a in points do
		local b = points[i % #points + 1]
		local nu, nv = b[2] - a[2], a[1] - b[1]
		if nu * (a[1] - cu) + nv * (a[2] - cv) < 0 then
			nu, nv = -nu, -nv
		end
		local length = math.sqrt(nu * nu + nv * nv)
		if length > 1e-4 then
			nu, nv = nu / length, nv / length
			local g = grow or 0
			table.insert(planes, { p = lift(a[1] + nu * g, a[2] + nv * g), n = lift(nu, nv) - lift(0, 0) })
		end
	end
	return planes
end

function Rig.block(name, color, size: Vector3, cf: CFrame): Part
	local part = Instance.new("Part")
	part.Size = size
	part.CFrame = cf
	Rig.style(part, name, color)
	return part
end

function Rig.ball(name, color, diameter: number, position: Vector3): Part
	local part = Rig.block(name, color, Vector3.one * diameter, CFrame.new(position))
	part.Shape = Enum.PartType.Ball
	return part
end

function Rig.weld(part: BasePart, to: BasePart)
	local weld = Instance.new("WeldConstraint")
	weld.Part0 = to
	weld.Part1 = part
	weld.Parent = part
	part.Parent = to
end

-- Joins two body parts at a point, using the current R15 joint type.
function Rig.joint(jointName: string, parent: BasePart, child: BasePart, at: Vector3)
	local ends = {}
	for i, part in { parent, child } do
		local attachment = Instance.new("Attachment")
		attachment.Name = jointName .. "RigAttachment"
		attachment.CFrame = part.CFrame:ToObjectSpace(CFrame.new(at))
		attachment.Parent = part
		ends[i] = attachment
	end
	local joint = Instance.new("AnimationConstraint")
	joint.Name = jointName
	joint.Attachment0 = ends[1]
	joint.Attachment1 = ends[2]
	joint.IsKinematic = true
	joint.Parent = child
end

return Rig
