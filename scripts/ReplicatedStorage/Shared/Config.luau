-- Every number worth tuning lives here.
local Config = {}

Config.Movement = {
	WalkSpeed = 8, -- studs per second
	StartTime = 0.25, -- seconds to reach full speed
	StopTime = 0.18, -- seconds to come to rest
}

Config.Camera = {
	EyeHeight = 4.8, -- studs above the floor, the same for every avatar
	FieldOfView = 70,
	BobHeight = 0.045, -- studs; very slight
	BobStepLength = 5, -- studs walked per bob
}

-- Small signs of life. Times are in seconds, angles in degrees, distances in studs.
Config.Idle = {
	BreathTime = { Mom = 4.6, Ren = 3.6 }, -- one full breath
	BreathRise = 0.018,
	BreathLean = 0.8,
	BlinkGapMin = 3,
	BlinkGapMax = 5.5, -- plus the blink itself, so never more than 6 apart
	BlinkClose = 0.13,
	BlinkHold = 0.07,
	BlinkOpen = 0.24,
	HeadDelay = 0.4, -- the head reacts to where the player was this long ago
	HeadTime = 0.35, -- then eases round over roughly this long
	HeadYaw = 55, -- furthest turn to each side
	HeadPitch = 25, -- furthest tilt up or down
	LookDown = 28, -- degrees, when looking at the floor
	SmileTilt = 4, -- degrees Mom's head tips to one side in the too-wide smile
	LeanTime = 0.6,
	HeadGiveUp = 110, -- past this angle the player is behind them, so they face front
}

-- Lamp light: a dim, slightly warm white.
Config.LampColor = Color3.fromRGB(255, 244, 229)
Config.WindowLightColor = Color3.fromRGB(240, 240, 240)

-- Color names refer to Palette. Lights are keyed by the light's own name.
Config.Mood = {
	Day = {
		ClockTime = 16.5,
		Ambient = Color3.fromRGB(120, 117, 111), -- a touch warm, so Ash walls don't turn blue
		SunBrightness = 1,
		Exposure = 0.15,
		Contrast = -0.12, -- lifts the floor out of pure black
		FogColor = "Ash",
		FogStart = 12,
		FogEnd = 95,
		Surface = "Ash",
		WindowPane = "Fog",
		Lights = {
			HallNear = 1,
			HallFar = 0.8,
			Kitchen = 0.3,
			KitchenWindow = 0.9,
			Closet = 0.8,
			PlayerRoom = 0.25,
			PlayerRoomWindow = 0.9,
		},
	},
	Evening = {
		ClockTime = 18.5,
		Ambient = Color3.fromRGB(108, 105, 100),
		SunBrightness = 0,
		Exposure = 0.2,
		Contrast = -0.06,
		FogColor = "Slate",
		FogStart = 14,
		FogEnd = 80,
		Surface = "Ash",
		WindowPane = "Ash",
		Lights = {
			HallNear = 0.6,
			HallFar = 0.5,
			Kitchen = 1.1,
			KitchenWindow = 0.2,
			Closet = 0.5,
			PlayerRoom = 0.25,
			PlayerRoomWindow = 0.2,
		},
	},
	Night = {
		ClockTime = 0,
		Ambient = Color3.fromRGB(100, 100, 106),
		SunBrightness = 0,
		Exposure = 0.4,
		Contrast = 0,
		FogColor = "Ink",
		FogStart = 14,
		FogEnd = 62,
		Surface = "Slate",
		WindowPane = "Ash",
		Lights = {
			HallNear = 1.1,
			HallFar = 0.5,
			Kitchen = 1.5,
			KitchenWindow = 0.3,
			Closet = 1,
			PlayerRoom = 0.9,
			PlayerRoomWindow = 0.3,
		},
	},
}

-- Night 1: only the bedside lamp and a weak hallway. The kitchen is dark.
Config.Mood.FirstNight = table.clone(Config.Mood.Night)
Config.Mood.FirstNight.Lights = {
	HallNear = 0.9,
	HallFar = 0.5,
	Kitchen = 0,
	KitchenWindow = 0,
	Closet = 0,
	PlayerRoom = 0,
	PlayerRoomWindow = 0.3,
	BedsideLamp = 1.6,
}

-- Day 2: lamps off, and a brighter window than the afternoon of day 1.
Config.Mood.Morning = table.clone(Config.Mood.Day)
Config.Mood.Morning.ClockTime = 8
Config.Mood.Morning.WindowPane = "Bone"
Config.Mood.Morning.Lights = {
	HallNear = 0.9,
	HallFar = 0.7,
	Kitchen = 0.15,
	KitchenWindow = 1.25,
	Closet = 0.8,
	PlayerRoom = 0.1,
	PlayerRoomWindow = 1.2,
	RenRoom = 0.1,
	RenRoomWindow = 1.2,
}

-- Night 2: darker than night 1, except the kitchen.
Config.Mood.SecondNight = table.clone(Config.Mood.Night)
Config.Mood.SecondNight.Lights = {
	HallNear = 0.45,
	HallFar = 0.35,
	Kitchen = 1.4,
	KitchenSpill = 7, -- the kitchen lamp falling through the doorway
	KitchenWindow = 0.3,
	Closet = 0,
	PlayerRoom = 0,
	PlayerRoomWindow = 0.2,
	BedsideLamp = 0.9,
}

-- Night 2 when the kitchen light goes out. Only the window shows.
Config.Mood.LightsOut = table.clone(Config.Mood.Night)
Config.Mood.LightsOut.Ambient = Color3.fromRGB(10, 10, 12)
Config.Mood.LightsOut.Lights = { KitchenWindow = 0.12 }

-- The last scene: as warm as this house gets.
Config.Mood.LastDinner = table.clone(Config.Mood.Evening)
Config.Mood.LastDinner.Ambient = Color3.fromRGB(120, 114, 104)
Config.Mood.LastDinner.Lights = { Kitchen = 1.5, KitchenWindow = 0.2 }

-- Behind the title: one lamp over the table.
Config.Mood.Title = table.clone(Config.Mood.Night)
Config.Mood.Title.Lights = { Kitchen = 1.2, KitchenWindow = 0.15 }

Config.Title = {
	Fade = 0.5, -- seconds for the menu to come and go
	Swap = 0.2, -- between the menu and its settings
	Leave = 1.6, -- fade to black after Start
	TitleSize = 0.085, -- of the screen's short side, kept between the two limits below
	TitleMin = 30,
	TitleMax = 76,
	Width = 380, -- pixels at most
	Edge = 0.86, -- of the screen's width, at most
}

-- What the settings start as. The player's own choices are attributes on the player.
Config.Settings = { Volume = 1, HeadBob = true, SofterScares = false, VolumeStep = 0.1 }

-- Words on screen. Times are in seconds.
Config.Text = {
	Font = Enum.Font.BuilderSans,
	Size = 0.034, -- of the screen height, kept between the two limits below
	SizeMin = 18,
	SizeMax = 30,
	BarWidth = 780, -- pixels at most
	ShortScreen = 500, -- screens shorter than this get a slimmer bar
	BarSee = 0.22, -- how see-through the bar is
	Speed = 42, -- letters per second
	Breath = 0.28, -- extra wait after a full stop or comma inside a line
	Fade = 0.25,
	HideAt = 0.8, -- pauses at least this long also hide the bar
	HintAfter = 0.8, -- how long a finished line waits before showing how to continue
	CardFade = 1.4,
	CardGap = 1.3,
	CardHold = 2,
}

Config.Arrival = {
	SpeakAt = 9, -- studs away when Mom starts talking
	GoalAfter = 0.6, -- seconds after the player can walk
	Lean = 42, -- degrees Ren leans out
}

Config.Decorate = {
	RenTurn = 0.8, -- seconds for the view to come round to Ren before he speaks
	RenSmile = 0.7, -- seconds his smile stays after his first line
	RenAfter = 0.4, -- seconds before the player gets the view back
	Reach = 18, -- studs; how far away a spot can be picked
	Aim = 13, -- degrees off centre that still counts as looking at a spot
	Ghost = 0.35, -- how see-through a piece is before it is placed
	Fade = 0.35,
	TurnSpeed = 7, -- how briskly the view turns to the spot
	AimBelow = 9, -- degrees; keeps the piece above the panel
	RenWaits = 0.9, -- seconds between a piece landing and Ren speaking
}

Config.Dinner = {
	LookTime = 1, -- Mom's head turns about this slowly while she looks around
	LookHold = 1.5, -- seconds on each thing
}

-- Scare timings are not here: they sit at the top of ScareController.
Config.Night1 = {
	TapsAfter = 1.6, -- seconds in the room before the three taps
	TapGap = 0.62, -- seconds between taps
	DoorReach = 6,
	Aim = 26, -- degrees off centre that still counts as looking at the door
	YukiHears = 4.6, -- studs from her door when she starts talking
	WalkBack = 1.5, -- studs from where they talked before the fake-out begins
	NearDoor = 5, -- studs from the player's own door when the real silence begins
	RenWalk = 3.2, -- studs per second
	InBed = 2, -- seconds lying down before the player's eyes close
}

Config.Breakfast = {
	KnockAfter = 1.6, -- seconds between Ren's whisper and the knock
	KnockHold = 1.8, -- silence after it, before Mom speaks
	SpeakAt = 10.5, -- studs from Mom when she says good morning
	Aim = 26, -- degrees off centre that still counts as looking at something
	DoorReach = 5, -- studs, to touch the painted door
	Turn = 1.8, -- seconds Mom takes to turn round
}

Config.RenRoom = {
	SpeakAt = 7, -- studs from Ren when he asks
	Inside = 5.2, -- how far into the room (X) before decorating starts
	RenWalk = 3.2,
	Fill = 0.9, -- seconds for the figures to appear
	SeeCase = 3.4, -- seconds the player gets with the filled case before Ren speaks
	Stare = 2.8, -- seconds, a little too long
	Doorway = 5.4, -- closer to the hallway than this (X), the figures may turn
	Margin = 0.12, -- of the screen, around it: a figure this close still counts as on screen
}

Config.Request = {
	Aim = 30,
	ChairReach = 6.5, -- studs, to take a spare chair
	PhotoReach = 6,
	PlaceReach = 8.5, -- studs, to set the chair down
	MomReach = 13, -- studs, to tell Mom no
	Ghost = 0.35, -- how see-through the chair is before it is set down
	Fade = 0.35,
	Turn = 1.8,
	OutOfView = 62, -- degrees from the middle of the view that is safely off screen
	FifthAfter = 1.2, -- seconds after Mom turns away before the fifth chair can be there
	Nudge = 14, -- seconds before the view turns by itself, so nobody gets stuck
	Look = 3.2, -- seconds the player gets with the five chairs
	MomWalk = 3.6,
	Touch = 1.3, -- seconds for her hand to reach the chair
}

-- Mom's face in her night 2 scare. If the uploaded pictures haven't loaded, the drawn one is used.
-- Other drawn ones: "InkEyesSmile", "TooWideSmileOld".
Config.ScareFace = "longSmile"
Config.ScareFaceDrawn = "TooWideSmile"

Config.Night2 = {
	ScrapeAfter = 3, -- seconds in the room before the chair moves
	DoorReach = 6,
	Aim = 26,
	SealAt = 5, -- studs from the player's own door before it can turn to paint, unseen
	OutOfView = 62, -- degrees from the middle of the view that is safely off screen
	StepIn = -7.2, -- how far into the kitchen (X) counts as stepping toward the table
	YukiLight = 5, -- studs from Yuki's painted door when the light under it goes out
}

Config.Chair = {
	Start = 2.6, -- seconds before Mom speaks
	ToSide = 6, -- seconds for the view to reach the side of the chair
	ToBack = 4.5, -- seconds to come round behind it
	Pause = 1, -- after "We saved you a seat."
	Hold = 3, -- on the name
	Black = 1.5, -- after the cut, before the last words

	-- After "You're exactly on time."
	ToSeat = 3.2, -- seconds for the view to settle into the fifth chair
	TapGap = 0.62, -- the same as night 1
	AfterTaps = 1.2,
	WallSilence = 2, -- after "That's only the wall."
	DoorWait = 2.4, -- from the door opening to the first footstep
	StepGap = 1.15, -- between footsteps
	StepsStop = 0.9, -- from the last footstep to the shadow
	ShadowTime = 1.8, -- for the shadow to reach across the table
	SeeShadow = 1.2, -- before Mom speaks
	HomeHold = 2, -- after "Souta's home."
	Turn = 0.9, -- the view starts to turn, then the cut
	TurnAngle = 40, -- degrees
}

-- Story order. "Time" is the lighting the scene starts with.
Config.Scenes = {
	{ Name = "Arrival", Title = "1  Arrival", Time = "Day" },
	{ Name = "Decorate", Title = "2  Decorate the kitchen", Time = "Day" },
	{ Name = "Dinner", Title = "3  Dinner", Time = "Evening" },
	{ Name = "Night1", Title = "4  Night 1", Time = "FirstNight" },
	{ Name = "Breakfast", Title = "5  Breakfast", Time = "Morning" },
	{ Name = "RenRoom", Title = "6  Ren's room", Time = "Morning" },
	{ Name = "Request", Title = "7  The request", Time = "Morning" },
	{ Name = "Night2", Title = "8  Night 2", Time = "SecondNight" },
	{ Name = "Chair", Title = "9  The chair", Time = "LastDinner" },
}

-- Creator Store sounds, all by Pro Sound Effects. DoorOpen: "Door Creak 1 (SFX)".
--   Start    skips silence at the front of the file, in seconds
--   Stop     where to end, in seconds
--   Speed    below 1 is lower and slower
--   Loop     keeps playing: use Audio.ambience, not Audio.play
Config.Sounds = {
	-- "Storm Drain Presence 1 (SFX)": a very quiet, wind-like drone.
	NightTone = { Asset = "rbxassetid://9119643864", Volume = 2.2, Loop = true },
	-- "Wood Impact 1 (SFX)": one muted bump, played three times.
	Tap = { Asset = "rbxassetid://9120898595", Volume = 1.6, Stop = 0.4 },
	-- "Hotel Light Switch (SFX)"
	LightOff = { Asset = "rbxassetid://9125610009", Volume = 1.6, Start = 0.17 },
	-- "Toggle Switch Metal (SFX)", slowed until it sounds like a pipe cooling.
	PipeTick = { Asset = "rbxassetid://9120098166", Volume = 0.8, Speed = 0.7 },
	-- "Fist Pounds Table 5 (SFX)", slowed. The hit is 0.127 seconds into the file, so
	-- Start puts it right at the front. Loudest point is about 0.55 of full volume.
	Scare = { Asset = "rbxassetid://9114460188", Volume = 0.6, Start = 0.126, Speed = 0.6 },
	-- "Chair Scrape 3 (SFX)", slowed so one short push becomes one long scrape.
	ChairScrape = { Asset = "rbxassetid://9113776775", Volume = 2.2, Start = 0.09, Stop = 0.72, Speed = 0.36 },
	-- Mom on night 2: the same hit as scare 1, deepest of the three, over "Sting Striking Metal Spoke (SFX)".
	BigScare = { Asset = "rbxassetid://9114460188", Volume = 0.8, Start = 0.126, Speed = 0.45 },
	BigScareRing = { Asset = "rbxassetid://9126008046", Volume = 4, Start = 0.13 },
	-- The same soft bump as Yuki's taps, slowed until it sounds like a solid wall.
	WallTouch = { Asset = "rbxassetid://9120898595", Volume = 1.3, Stop = 0.4, Speed = 0.65 },
	-- One heavy knock, and footsteps: the same wood impact, slowed until it has weight.
	HeavyKnock = { Asset = "rbxassetid://9120898595", Volume = 3.4, Speed = 0.5 },
	HeavyStep = { Asset = "rbxassetid://9120898595", Volume = 2.4, Speed = 0.42 },
	-- The house's own door creak, slower.
	SlowDoor = { Asset = "rbxassetid://9114135682", Volume = 0.8, Speed = 0.7 },
	-- Mom over the bed: the same hit as scare 1, between the other two in depth.
	BedScare = { Asset = "rbxassetid://9114460188", Volume = 0.75, Start = 0.126, Speed = 0.52 },
	ChairDown = { Asset = "rbxassetid://9120898595", Volume = 1.5, Speed = 0.85 },
	-- "Scrapbook Open And Turn Pages 5 (SFX)"
	Paper = { Asset = "rbxassetid://9118835637", Volume = 0.6 },
	-- "Thermos Set Down 2 (SFX)", very soft, by Pro Sound Effects.
	Place = { Asset = "rbxassetid://9119999017", Volume = 0.8 },
	DoorOpen = { Asset = "rbxassetid://9114135682", Volume = 0.45 },
}

return Config
