-- Who is holding the player's controls right now. Several things can hold them at once,
-- and they come back only when everything has let go.
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local PlayerControl = {}
local walkHolds: { [string]: boolean } = {}
local mouseHolds: { [string]: boolean } = {}

-- While a Modal button is visible, first person lets go of the mouse.
local gui = Instance.new("ScreenGui")
gui.Name = "MouseRelease"
gui.ResetOnSpawn = false
local release = Instance.new("TextButton")
release.Size = UDim2.fromOffset(1, 1)
release.BackgroundTransparency = 1
release.Text = ""
release.Modal = true
release.Selectable = false
release.Visible = false
release.Parent = gui
gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")

function PlayerControl.holdWalking(reason: string, on: boolean)
	walkHolds[reason] = if on then true else nil
	-- No walking stick on a phone while it would do nothing.
	GuiService.TouchControlsEnabled = next(walkHolds) == nil
end

function PlayerControl.walkingHeld(): boolean
	return next(walkHolds) ~= nil
end

-- Frees the cursor and keeps the view still while it is free.
function PlayerControl.freeMouse(reason: string, on: boolean)
	mouseHolds[reason] = if on then true else nil
	local free = next(mouseHolds) ~= nil
	if free == release.Visible then
		return
	end
	release.Visible = free
	if free then
		-- The default camera locks the mouse again every frame, so this runs just after it.
		RunService:BindToRenderStep("FreeMouse", Enum.RenderPriority.Camera.Value + 2, function()
			UserInputService.MouseBehavior = Enum.MouseBehavior.Default
			UserInputService.MouseIconEnabled = true
		end)
	else
		RunService:UnbindFromRenderStep("FreeMouse")
	end
end

-- Takes over the view and eases it round to a point. Pass nil to give it back.
-- `below` aims this many degrees under the point. `cut` jumps there on the next frame drawn.
local lookPoint: Vector3? = nil
local lookBelow: number? = nil
local lookCut = false
function PlayerControl.lookAt(point: Vector3?, below: number?, cut: boolean?)
	lookPoint, lookBelow, lookCut = point, below, cut == true
end

function PlayerControl.lookingAt(): (Vector3?, number?, boolean)
	local cut = lookCut
	lookCut = false
	return lookPoint, lookBelow, cut
end

function PlayerControl.mouseFree(): boolean
	return release.Visible
end

return PlayerControl
