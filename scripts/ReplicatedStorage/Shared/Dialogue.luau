-- Every word the player reads, in story order. Nothing here moves or draws anything.
--
-- A conversation is a list. Each entry is one of:
--   mom("...")              someone speaks (a second value says how: "quietly", "whisper", "through the door")
--                         (a third value names a scene cue that runs as the line is finished)
--   { pause = 1.5 }         silence, in seconds
--   { cue = "RenLeansOut" } the scene does something here
--   { choose = "...", options = { { id, say, reply } } }   the player answers
local function speaker(name: string)
	return function(text: string, how: string?, onSaid: string?)
		return { who = name, text = text, how = how, onSaid = onSaid }
	end
end
local mom, ren, yuki = speaker("Mom"), speaker("Ren"), speaker("Yuki")

local Dialogue = {}

Dialogue.Title = {
	Name = "We Saved You a Seat ♡",
	Start = "Start",
	Settings = "Settings",
	Back = "Back",
	Volume = "Volume",
	Less = "–",
	More = "+",
	HeadBob = "Head bob",
	Softer = "Softer scares",
	SofterNote = "Quieter, with no sudden close-up.",
	On = "On",
	Off = "Off",
}

Dialogue.Arrival = {
	Opening = {
		"A loving family is looking for a live-in designer.",
		"Your room is ready.",
		"You'll fit right in.",
		{ pause = 1.8 }, -- on top of the usual gap
		"We measured.",
	},
	Greeting = {
		mom("You're here. You're exactly on time."),
		mom("We've been looking forward to you."),
		{ pause = 0.9 },
		{ cue = "RenLeansOut" },
		ren("You're taller than the last one."),
		{ pause = 1 },
		mom("There wasn't a last one, sweetheart."),
		{ cue = "RenLooksDown" },
		{ pause = 2 },
		mom("Your bags are already in your room."),
		mom("Let's start with the kitchen. Make it cozy."),
	},
}

Dialogue.Decorate = {
	-- Ren speaks after this many pieces are placed.
	AfterPieces = {
		[2] = { ren("She likes it when things match.") },
		[4] = { ren("Dad's working late. He's always working late.") },
		[6] = { ren("It looked like this before, too.") },
	},
}

Dialogue.Dinner = {
	-- Picked by the style the player chose most.
	Reaction = {
		warm = { mom("Oh, it's just how I remember it.") },
		plain = { mom("Neat. Simple. We can grow into it.") },
		bare = { mom("You left so much room. How thoughtful.") },
	},
	Question = {
		mom("Yuki eats in her room. She's shy with guests."),
		{
			choose = "DinnerQuestion",
			options = {
				{
					id = "anyoneElse",
					say = "Is anyone else coming?",
					reply = {
						mom("Souta's working late. We're all home, though. We're always all home."),
					},
				},
				{ id = "grabChair", say = "Should I grab a chair?", reply = { mom("Not tonight.") } },
			},
		},
		{ pause = 1 },
		ren("Not tonight.", "quietly"),
		{ pause = 1 },
		mom("It's late. Your bed is made."),
	},
}

Dialogue.Night1 = {
	Bedtime = "Get some sleep.",
	-- After the three taps.
	Taps = {
		choose = "TapsQuestion",
		options = {
			{ id = "sleep", say = "Go to sleep", reply = {} },
			{ id = "look", say = "Check who's outside", reply = {} },
		},
	},
	YukiDoor = {
		yuki("You're the designer.", "through the door"),
		yuki("Has she asked about the chair yet?"),
		{
			choose = "YukiQuestion",
			options = {
				{ id = "whatChair", say = "What chair?", reply = { yuki("Okay. Good. Then there's still time.") } },
				{ id = "allRight", say = "Are you all right?", reply = { yuki("I'm just tired of being remembered.") } },
			},
		},
		yuki("If Dad comes home, don't turn around."),
		yuki("Do me a favor. Count the doors before you go to sleep."),
		yuki("Then count them again tomorrow."),
	},
	RenBehindYou = { ren("You're supposed to be asleep.") },
}

-- Mom never brings up Yuki first. Only the player does.
Dialogue.Breakfast = {
	-- If the player talked to Yuki.
	Morning = {
		mom("Good morning. Did you sleep?"),
		{
			choose = "BreakfastQuestion",
			options = {
				{
					id = "yukisDoor",
					say = "What happened to Yuki's door?",
					reply = {
						mom("Whose door?"),
						{ pause = 3 }, -- too long on purpose
						mom("That's only a wall. It's always been painted that way."),
					},
				},
				{
					id = "wheresYuki",
					say = "Where's Yuki?",
					reply = { mom("Who, dear?", nil, "WhoDear"), { pause = 1.5 }, mom("It's just the three of us. And you.") },
				},
				{
					id = "nothing",
					say = "Say nothing",
					reply = { mom("You're quiet today. That's all right. The house likes quiet.") },
				},
			},
		},
	},
	-- If the player went straight to bed.
	MorningSlept = {
		mom("Good morning. Did you sleep?"),
		{
			choose = "BreakfastQuestionSlept",
			options = {
				{
					id = "anotherDoor",
					say = "Wasn't there another door in the hallway?",
					reply = { mom("That's only a wall. It's always been painted that way.") },
				},
				{
					id = "yukiComing",
					say = "Is Yuki coming to breakfast?",
					reply = { mom("Who, dear?", nil, "WhoDear"), { pause = 1.5 }, mom("It's just the three of us. And you.") },
				},
				{
					id = "nothing",
					say = "Say nothing",
					reply = { mom("You're quiet today. That's all right. The house likes quiet.") },
				},
			},
		},
	},
	-- Once Mom has turned to the sink.
	RenWhispers = {
		ren("You counted, didn't you.", "whisper"),
		ren("Don't tell her you counted.", "whisper"),
	},
	RenWhispersSlept = {
		ren("She knocked, you know.", "whisper"),
		ren("You slept through it.", "whisper"),
	},
	-- After one knock from inside Mom and Dad's room.
	Knock = { mom("Souta's working late.", "without looking up") },
}

Dialogue.RenRoom = {
	Doorway = {
		ren("Can you do my room too?"),
		ren("I want a clear case. For my figures and my trading cards."),
		ren("So nobody goes missing."),
	},
	Filled = {
		ren("That's everybody."),
		{
			choose = "RenFigures",
			options = {
				{
					id = "facingWall",
					say = "Why is that one facing the wall?",
					reply = { { cue = "TurnToRen" }, ren("I'm not supposed to have that one.") },
				},
				{
					id = "emptyOne",
					say = "Who's the empty one for?",
					reply = { { cue = "TurnToRen" }, ren("It's not finished yet."), { cue = "RenStares" } },
				},
				{
					id = "lookGreat",
					say = "They look great.",
					reply = { { cue = "TurnToRen" }, ren("They don't move when you're looking.") },
				},
			},
		},
	},
	MomCalls = { mom("Ren. Let our guest work.", "from the hallway") },
}

Dialogue.Request = {
	Ask = {
		mom("One more small thing for today."),
		mom("Set a fifth chair, please. They don't like to be late."),
		{
			choose = "RequestQuestion",
			options = {
				{ id = "whoDoesnt", say = "Who doesn't?", reply = { mom("You'll feel silly when you see.") } },
				{ id = "allRight", say = "All right.", reply = { mom("Wonderful.") } },
				{ id = "onlyThree", say = "There are only three of you.", reply = { mom("Is that how many you see?") } },
			},
		},
	},
	Obeyed = { mom("Perfect. That's their favorite.") },
	Refused = { mom("Of course. How silly of me.") },
	PhotoBack = "Last day before the move.\nSay goodbye to the house!",
}

Dialogue.Night2 = {
	Bedtime = "Get some sleep.",
}

Dialogue.Chair = {
	Sit = { mom("Sit. It's getting cold.") },
	SavedSeat = { mom("We saved you a seat.") },
	NameOnChair = "{name}", -- the player's display name, shown here and nowhere else
	OnTime = { mom("You're exactly on time.") },
	OnlyWall = { mom("That's only the wall.") },
	SoutaHome = { mom("Oh, good. Souta's home.") },
	DontTurn = { yuki("Don't turn around.", "whisper") },
	Ending = {
		"WE SAVED YOU A SEAT ♡",
		"Night 3: Souta comes home.",
		{ note = "Coming soon", after = 2 },
	},
}

-- Not story: how to do things, by input device.
Dialogue.Hints = {
	Walk = { Keyboard = "W A S D to walk", Gamepad = "Left stick to walk", Touch = "Drag on the left to walk" },
	FindSpot = {
		Keyboard = "Look at a white dot to choose something",
		Gamepad = "Look at a white dot to choose something",
		Touch = "Look at a white dot to choose something",
	},
	UseSpot = { Keyboard = "{spot}: click or press E", Gamepad = "{spot}: press X", Touch = "{spot}: tap here" },
	OpenDoor = { Keyboard = "Click or press E to open the door", Gamepad = "X to open the door", Touch = "Tap here to open the door" },
	TouchDoor = { Keyboard = "Click or press E to try the handle", Gamepad = "X to try the handle", Touch = "Tap here to try the handle" },
	TakeChair = { Keyboard = "{chair}: click or press E to take it", Gamepad = "{chair}: X to take it", Touch = "{chair}: tap here to take it" },
	ReturnChair = { Keyboard = "Click or press E to put it back", Gamepad = "X to put it back", Touch = "Tap here to put it back" },
	SetChair = { Keyboard = "Click or press E to set it down", Gamepad = "X to set it down", Touch = "Tap here to set it down" },
	LookPhoto = { Keyboard = "Click or press E to look at the photo", Gamepad = "X to look at the photo", Touch = "Tap here to look at the photo" },
	TurnPhoto = { Keyboard = "Click or Space to turn it over", Gamepad = "A to turn it over", Touch = "Tap to turn it over" },
	PutPhotoBack = { Keyboard = "Click or Space to put it back", Gamepad = "A to put it back", Touch = "Tap to put it back" },
	TellNo = { Keyboard = "Click or press E to tell Mom no", Gamepad = "X to tell Mom no", Touch = "Tap here to tell Mom no" },
	PickOption = {
		Keyboard = "click one, or use the arrow keys",
		Gamepad = "D-pad to look through them",
		Touch = "tap one to see it",
	},
	PlaceOption = { Keyboard = "Place it  (Space)", Gamepad = "Place it  (A)", Touch = "Place it" },
	Choose = {
		Keyboard = "Choose an answer: click it, or press its number",
		Gamepad = "Choose an answer: A to pick",
		Touch = "Choose an answer: tap it",
	},
	Continue = { Keyboard = "Click or Space", Gamepad = "A", Touch = "Tap here" },
}

-- What the player should do next, shown while they are free to walk.
Dialogue.Goals = {
	MeetMom = "Walk down the hall and say hello to Mom",
	Decorate = "Make the kitchen cozy: {done} of 6",
	Bedtime = Dialogue.Night1.Bedtime,
	CheckHallway = "Check who's outside",
	CountDoors = "Count the doors, then go to sleep",
	Breakfast = "Go to the kitchen",
	RenWaits = "See what Ren wants",
	RenRoom = "Go into Ren's room",
	DecorateRen = "Set up Ren's case: {done} of 3",
	LeaveRen = "Go back to the kitchen",
	FetchChair = "Get a chair from the closet, or tell Mom no",
	SetChair = "Set the chair at the end of the table",
	ChairMoved = "See what moved in the kitchen",
}

Dialogue.ChairNames = { Tall = "Tall chair", Plain = "Plain chair", Low = "Low chair" }

-- Finds a choice by name anywhere in the script, so the server can check answers.
local choices = {}
local function index(node)
	if type(node) ~= "table" then
		return
	end
	if node.choose then
		choices[node.choose] = node
	end
	for _, child in node do
		index(child)
	end
end
index(Dialogue)

function Dialogue.isAnswer(choice: any, answer: any): boolean
	local entry = type(choice) == "string" and choices[choice]
	if entry then
		for _, option in entry.options do
			if option.id == answer then
				return true
			end
		end
	end
	return false
end

return Dialogue
