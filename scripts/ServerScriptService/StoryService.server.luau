-- Keeps story progress in one place: the current scene, the player's answers, and what the game remembers.
-- Scenes themselves play on the player's device. The player's "Scene" attribute names the scene, and
-- "SceneRun" goes up each time one starts, so the same scene can be played twice.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config)
local Decor = require(ReplicatedStorage.Shared.Decor)
local Dialogue = require(ReplicatedStorage.Shared.Dialogue)
local Remotes = ReplicatedStorage.Remotes

local TITLE = "Title" -- comes before scene 1 and isn't part of the story
local stories = {}

local function newStory()
	return {
		scene = nil,
		run = 0,
		answers = {}, -- by choice name
		flags = { talkedToYuki = false, sawPhoto = false },
		decor = {}, -- style by spot name
		decorOrder = {}, -- spot names, most recently placed last
		renDecor = {}, -- Ren's room, which never counts toward the style
		style = nil, -- warm, plain or bare: whichever was picked most
		chair = nil, -- obeyed or refused
		chairKind = nil, -- Tall, Plain or Low: the one now at the table
	}
end

local function sceneNumber(name: any): number?
	for number, scene in Config.Scenes do
		if scene.Name == name then
			return number
		end
	end
	return nil
end

local function start(player: Player, name: string, time: string)
	local story = stories[player]
	story.scene = name
	story.run += 1
	workspace:SetAttribute("TimeOfDay", time)
	player:SetAttribute("Scene", name)
	player:SetAttribute("SceneRun", story.run)
end

-- The player's device draws the kitchen from these attributes.
local function placeDecor(player: Player, spot: string, style: string)
	local story = stories[player]
	story.decor[spot] = style
	local before = table.find(story.decorOrder, spot)
	if before then
		table.remove(story.decorOrder, before)
	end
	table.insert(story.decorOrder, spot)
	story.style = Decor.mostChosen(story.decor, story.decorOrder)
	player:SetAttribute("Decor" .. spot, style)
	player:SetAttribute("Style", story.style)
end

local function clearDecor(player: Player)
	local story = stories[player]
	story.decor, story.decorOrder, story.style = {}, {}, nil
	for _, spot in Decor.Spots do
		player:SetAttribute("Decor" .. spot.Name, nil)
	end
	player:SetAttribute("Style", nil)
end

local function clearRenDecor(player: Player)
	stories[player].renDecor = {}
	for _, spot in Decor.RenRoom.Spots do
		player:SetAttribute("RenDecor" .. spot.Name, nil)
	end
end

local function setChair(player: Player, choice: string?, kind: string?)
	stories[player].chair, stories[player].chairKind = choice, kind
	player:SetAttribute("Chair", choice)
	player:SetAttribute("ChairKind", kind)
end

-- `jumpStyle` is only used by the Studio scene jump, to try a finished kitchen.
-- `jumpChair` does the same for how the fifth chair was handled.
local function startNumber(player: Player, number: number, jumpStyle: string?, jumpChair: string?)
	local scene = Config.Scenes[number]
	if scene then
		if number <= sceneNumber("Night1") :: number then
			stories[player].flags.talkedToYuki = false
			player:SetAttribute("TalkedToYuki", false)
		end
		if number <= sceneNumber("RenRoom") :: number then
			clearRenDecor(player)
		end
		if number <= sceneNumber("Request") :: number then
			stories[player].flags.sawPhoto = false
			player:SetAttribute("SawPhoto", false)
			setChair(player, nil, nil)
		elseif jumpChair or not stories[player].chair then
			local refused = jumpChair == "refused"
			setChair(player, if refused then "refused" else "obeyed", if refused then "Tall" else "Plain")
			stories[player].flags.sawPhoto = jumpChair == "photo"
			player:SetAttribute("SawPhoto", jumpChair == "photo")
		end
		if number <= sceneNumber("Decorate") :: number then
			clearDecor(player)
		elseif jumpStyle or not stories[player].style then
			for _, spot in Decor.Spots do
				placeDecor(player, spot.Name, jumpStyle or "plain")
			end
		end
		start(player, scene.Name, scene.Time)
	end
end

local function onPlayer(player: Player)
	stories[player] = newStory()
	-- Wait until their device has loaded, and any ad is over, so nobody misses the opening.
	while player.Presence ~= Enum.PlayerPresence.Connected do
		player:GetPropertyChangedSignal("Presence"):Wait()
	end
	if player.Parent then
		start(player, TITLE, "Night")
	end
end

Players.PlayerAdded:Connect(onPlayer)
for _, player in Players:GetPlayers() do
	task.spawn(onPlayer, player)
end
Players.PlayerRemoving:Connect(function(player)
	stories[player] = nil
end)

Remotes.SceneFinished.OnServerEvent:Connect(function(player, name)
	local story = stories[player]
	local number = if name == TITLE then 0 else sceneNumber(name)
	if story and number and story.scene == name then
		if name == "Decorate" and #story.decorOrder < #Decor.Spots then
			return
		end
		if name == "RenRoom" then
			for _, spot in Decor.RenRoom.Spots do
				if not story.renDecor[spot.Name] then
					return
				end
			end
		end
		startNumber(player, number + 1)
	end
end)

Remotes.ChoiceMade.OnServerEvent:Connect(function(player, choice, answer)
	local story = stories[player]
	if story and Dialogue.isAnswer(choice, answer) then
		story.answers[choice] = answer
		if choice == "YukiQuestion" and story.scene == "Night1" then
			story.flags.talkedToYuki = true
			player:SetAttribute("TalkedToYuki", true) -- breakfast needs to know
		end
	end
end)

Remotes.DecorPlaced.OnServerEvent:Connect(function(player, spot, style)
	local story = stories[player]
	if story and story.scene == "Decorate" and Decor.spot(spot) and table.find(Decor.Styles, style) then
		placeDecor(player, spot, style)
	elseif story and story.scene == "RenRoom" and table.find(Decor.RenRoom.Styles, style) then
		for _, known in Decor.RenRoom.Spots do
			if known.Name == spot then
				story.renDecor[spot] = style
				player:SetAttribute("RenDecor" .. spot, style)
			end
		end
	end
end)

-- Things the player does in the request scene that later scenes remember.
Remotes.StoryNote.OnServerEvent:Connect(function(player, note, kind)
	local story = stories[player]
	if not story or story.scene ~= "Request" then
		return
	end
	if note == "sawPhoto" then
		story.flags.sawPhoto = true
		player:SetAttribute("SawPhoto", true)
	elseif (note == "obeyed" or note == "refused") and not story.chair and type(kind) == "string" and Dialogue.ChairNames[kind] then
		setChair(player, note, kind)
	end
end)

-- Developer only. In the published game IsStudio() is false on the server, so this
-- remote is never created and there is nothing for anyone to call.
if RunService:IsStudio() then
	local jump = Instance.new("RemoteEvent")
	jump.Name = "StudioSceneJump"
	jump.OnServerEvent:Connect(function(player, name, style, chair)
		if not stories[player] then
			return
		end
		local number = sceneNumber(name)
		if name == TITLE then
			start(player, TITLE, "Night")
		elseif number then
			startNumber(player, number, if table.find(Decor.Styles, style) then style else nil, if table.find({ "obeyed", "refused", "photo" }, chair) then chair else nil)
		end
	end)
	jump.Parent = Remotes
end
