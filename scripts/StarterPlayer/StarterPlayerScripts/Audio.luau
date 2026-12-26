-- Every sound in the game. The list, volumes and trims are in Config.Sounds.
-- The player attribute "Volume" (0 to 1) turns everything up or down, footsteps included.
-- Audio.play(name) plays straight to the speakers; Audio.play(name, { at = position }) plays from a place.
local ContentProvider = game:GetService("ContentProvider")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))

local Audio = {}
local players: { [string]: AudioPlayer } = {}
local wires: { [string]: Wire } = {}

local folder = Instance.new("Folder")
folder.Name = "Audio"
local speaker = Instance.new("AudioDeviceOutput")
speaker.Parent = folder

-- Every sound passes through one of two faders, so the volume setting never touches the mix.
local function fader(name: string, target: Instance): AudioFader
	local made = Instance.new("AudioFader")
	made.Name = name
	local wire = Instance.new("Wire")
	wire.SourceInstance, wire.TargetInstance = made, target
	wire.Parent = made
	made.Parent = folder
	return made
end
local flatFader = fader("FlatFader", speaker)

-- One spot in the world that sounds can play from. SoundService already puts a listener on the camera.
local spot = Instance.new("Part")
spot.Name = "SoundSpot"
spot.Anchored, spot.CanCollide, spot.CanQuery, spot.CanTouch = true, false, false, false
spot.Transparency = 1
spot.Size = Vector3.one * 0.2
local emitter = Instance.new("AudioEmitter")
emitter:SetDistanceAttenuation({ [0] = 1, [6] = 0.9, [20] = 0.45, [60] = 0 })
emitter.Parent = spot
spot.Parent = workspace
local placedFader = fader("PlacedFader", emitter)

for name, sound in Config.Sounds do
	local player = Instance.new("AudioPlayer")
	player.Name = name
	player.Asset = sound.Asset
	player.Volume = sound.Volume
	player.PlaybackSpeed = sound.Speed or 1
	player.Looping = sound.Loop == true
	if sound.Stop then
		player.PlaybackRegion = NumberRange.new(sound.Start or 0, sound.Stop)
	end
	player.Parent = folder
	local wire = Instance.new("Wire")
	wire.SourceInstance = player
	wire.TargetInstance = flatFader
	wire.Parent = player
	players[name], wires[name] = player, wire
end
folder.Parent = SoundService

-- Footsteps come from Roblox's own character sounds, which need a SoundGroup instead.
local steps = Instance.new("SoundGroup")
steps.Name = "Footsteps"
steps.Parent = SoundService
local function onCharacter(character: Model)
	local function add(item: Instance)
		if item:IsA("Sound") then
			item.SoundGroup = steps
		end
	end
	character.DescendantAdded:Connect(add)
	for _, item in character:GetDescendants() do
		add(item)
	end
end
Players.LocalPlayer.CharacterAdded:Connect(onCharacter)
if Players.LocalPlayer.Character then
	onCharacter(Players.LocalPlayer.Character)
end

local function applyVolume()
	local volume = Players.LocalPlayer:GetAttribute("Volume") or Config.Settings.Volume
	flatFader.Volume, placedFader.Volume, steps.Volume = volume, volume, volume
end
Players.LocalPlayer:GetAttributeChangedSignal("Volume"):Connect(applyVolume)
applyVolume()

-- Loads sounds ahead of time so they start the moment they are asked for.
task.spawn(function()
	local list = {}
	for _, player in players do
		table.insert(list, player)
	end
	ContentProvider:PreloadAsync(list)
end)

-- True once every named sound is in memory.
function Audio.ready(names: { string }): boolean
	for _, name in names do
		if not players[name].IsReady then
			return false
		end
	end
	return true
end

-- options.at plays from a position, options.scale multiplies the volume.
function Audio.play(name: string, options: { at: Vector3?, scale: number? }?)
	local player, sound = players[name], Config.Sounds[name]
	assert(player, `No sound named "{name}"`)
	local at = options and options.at
	if at then
		spot.Position = at
	end
	wires[name].TargetInstance = if at then placedFader else flatFader
	player.Volume = sound.Volume * (options and options.scale or 1)
	player.TimePosition = sound.Start or 0
	player:Play()
end

---------------------------------------------------------------- background sound, and taking it away

local tone: string? = nil
local toneTween: Tween? = nil
local mutedSteps: { [Sound]: number } = {}

local function fadeTone(volume: number, duration: number)
	if toneTween then
		toneTween:Cancel()
		toneTween = nil
	end
	if tone then
		local tween = TweenService:Create(players[tone], TweenInfo.new(duration, Enum.EasingStyle.Linear), { Volume = volume })
		toneTween = tween
		tween:Play()
	end
end

-- Starts a looping background sound softly.
function Audio.ambience(name: string, fade: number)
	tone = name
	players[name].TimePosition = 0
	players[name].Volume = 0
	players[name]:Play()
	fadeTone(Config.Sounds[name].Volume, fade)
end

-- Drops everything, including the player's own footsteps, or brings it all back.
function Audio.hush(on: boolean, fade: number)
	if tone then
		fadeTone(if on then 0 else Config.Sounds[tone].Volume, fade)
	end
	local character = Players.LocalPlayer.Character
	if on and character then
		for _, sound in character:GetDescendants() do
			if sound:IsA("Sound") and not mutedSteps[sound] then
				mutedSteps[sound] = sound.Volume
				sound.Volume = 0
			end
		end
	elseif not on then
		for sound, volume in mutedSteps do
			sound.Volume = volume
		end
		table.clear(mutedSteps)
	end
end

-- Turns sounds that are playing down to this much of their volume. The next play is normal again.
function Audio.duck(names: { string }, scale: number, duration: number)
	for _, name in names do
		TweenService:Create(players[name], TweenInfo.new(duration, Enum.EasingStyle.Linear), { Volume = players[name].Volume * scale }):Play()
	end
end

-- Cuts sounds off at once.
function Audio.stop(names: { string })
	for _, name in names do
		players[name]:Stop()
	end
end

function Audio.stopAll()
	Audio.hush(false, 0)
	if toneTween then
		toneTween:Cancel()
		toneTween = nil
	end
	tone = nil
	for _, player in players do
		player:Stop()
	end
end

return Audio
