-- Switches the whole house between day and night.
-- Finds things by tag: "HouseSurface" (walls, ceilings), "HouseLight", "WindowPane".
local CollectionService = game:GetService("CollectionService")
local Lighting = game:GetService("Lighting")

local Config = require(script.Parent.Config)
local Palette = require(script.Parent.Palette)

local TimeOfDay = {}

local function paint(instance: Instance, mood)
	if instance:HasTag("HouseSurface") then
		(instance :: BasePart).Color = Palette[mood.Surface]
	elseif instance:HasTag("HouseLight") then
		local light = instance :: Light
		light.Brightness = mood.Lights[light.Name] or 0
		light.Enabled = light.Brightness > 0
	elseif instance:HasTag("WindowPane") then
		(instance :: Frame).BackgroundColor3 = Palette[mood.WindowPane]
	end
end

local TAGS = { "HouseSurface", "HouseLight", "WindowPane" }

function TimeOfDay.apply(name: string)
	local mood = Config.Mood[name]
	assert(mood, `Unknown time of day "{name}". Use Day or Night.`)

	Lighting.ClockTime = mood.ClockTime
	Lighting.Ambient = mood.Ambient
	Lighting.OutdoorAmbient = mood.Ambient
	Lighting.Brightness = mood.SunBrightness
	Lighting.ExposureCompensation = mood.Exposure
	Lighting.FogColor = Palette[mood.FogColor]
	Lighting.FogStart = mood.FogStart
	Lighting.FogEnd = mood.FogEnd

	local faded = Lighting:FindFirstChild("FadedColor") :: ColorCorrectionEffect?
	if faded then
		faded.Contrast = mood.Contrast
	end

	for _, tag in TAGS do
		for _, instance in CollectionService:GetTagged(tag) do
			paint(instance, mood)
		end
	end
end

-- Follows the Workspace attribute "TimeOfDay", and paints anything that streams in late.
function TimeOfDay.follow()
	local function current(): string
		local name = workspace:GetAttribute("TimeOfDay")
		return if Config.Mood[name] then name else "Day"
	end

	for _, tag in TAGS do
		CollectionService:GetInstanceAddedSignal(tag):Connect(function(instance)
			paint(instance, Config.Mood[current()])
		end)
	end
	workspace:GetAttributeChangedSignal("TimeOfDay"):Connect(function()
		TimeOfDay.apply(current())
	end)
	TimeOfDay.apply(current())
end

return TimeOfDay
