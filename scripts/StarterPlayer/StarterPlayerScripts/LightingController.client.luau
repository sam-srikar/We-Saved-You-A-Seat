-- Day and night run on the player's device. The server only sets the
-- Workspace attribute "TimeOfDay" to "Day" or "Night".
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
require(Shared:WaitForChild("TimeOfDay")).follow()
