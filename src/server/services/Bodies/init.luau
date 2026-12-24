--!strict
-- Bodies  (server service)  Skullduggery
--
-- OWNS: what everyone's body looks like. EVERYONE IS A SKELETON (StarterPlayer.StarterCharacter is
-- the skeleton), bare (no clothes since 2026-12-06: config/GameMode, services/Outfit), and every skeleton
-- has ITS OWN BONE COLOUR, no two alike in the server (the user, 2026-12-05: "make sure that with
-- the customization, people stand out for sure. And no one can look like another person exactly").
--   * A colour (config/Night.BoneColours) is handed out as a player joins and freed as they leave;
--     their player attribute "BoneColour" names it. Test bots take theirs with Bodies.take.
--   * Bodies.paint(model, colour) colours a skeleton's bones (not its black outlines, eyes or
--     sockets); every spawn of a player is painted.
--   * WHITE IN THE LOBBY, A COLOUR ON THE TOUR (the user, 2026-12-07: "in the lobby, everyone
--     should be white because there's no need for colors yet. Then when you enter a game, that's
--     when you're [a colour]"): the lobby paints every body plain bone (config/Night.LobbyBone);
--     each tour deals the colours out afresh (Bodies.deal, services/Night), so nobody is "always
--     Red" from one tour to the next, and coming back to the lobby turns you white again.
--     YOUR COLOUR SHOWS WHEN YOUR CARD DOES (the user, 2026-12-07: "I turn into the color I'm gonna
--     be before my card is up... I should turn to the color like yellow once I see it on my card"):
--     Bodies.deal only hands the colours out; services/Night paints everyone (Bodies.paint) the
--     moment the role cards flip (controllers/Night/reveal paints its own copy on the card).
--   * Every spawn WEARS ITS KNIFE AND REVOLVER (services/Night/hands), in the lobby too (the user,
--     2026-12-06: "the knives and the pistol should also be visible in the lobby as well, because
--     that's what people are flexing"): their skins show off before the tour.

local Players = game:GetService("Players")
local ReplicatedFirst = game:GetService("ReplicatedFirst")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Bones = require(ReplicatedStorage.Shared.util.Bones)
local Logger = require(ReplicatedStorage.Shared.util.Logger)
local NightConfig = require(ReplicatedStorage.Shared.config.Night)
local NightHands = require(script.Parent.Night.hands)

local log = Logger.new("Bodies")

local Bodies = {}

-- who holds each colour (a player's UserId as a string, or a bot's id)
local holder: { [string]: string } = {}

local function hexOf(name: string): Color3?
	for _, c in NightConfig.BoneColours do
		if c.name == name then
			return Color3.fromHex(c.hex)
		end
	end
	return nil
end

-- a free colour for `key` (the first unused, in the list's order but starting at a random place,
-- so the first player isn't always Red); nil when all are taken
function Bodies.take(key: string): string?
	for name, k in holder do
		if k == key then
			return name
		end
	end
	local list = NightConfig.BoneColours
	local start = math.random(1, #list)
	for i = 0, #list - 1 do
		local c = list[(start + i - 1) % #list + 1]
		if holder[c.name] == nil then
			holder[c.name] = key
			return c.name
		end
	end
	return nil
end

function Bodies.free(key: string)
	for name, k in holder do
		if k == key then
			holder[name] = nil
		end
	end
end

local isBone = Bones.isBone

function Bodies.paint(model: Model, colour: string)
	local c = hexOf(colour)
	if c == nil then
		return
	end
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") and isBone(d) then
			d.Color = c
		end
	end
	model:SetAttribute("BoneColour", colour)
end

-- plain bone, for the lobby
function Bodies.paintLobby(model: Model)
	local c = Color3.fromHex(NightConfig.LobbyBone)
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") and isBone(d) then
			d.Color = c
		end
	end
	model:SetAttribute("BoneColour", nil)
end

-- a tour starts: every player on it is dealt a colour afresh (painted when the cards flip)
function Bodies.deal(players: { Player })
	for _, p in players do
		Bodies.free(tostring(p.UserId))
	end
	-- (the Studio test panel's colour first: Night's onAdmin sets "DevColour")
	for _, p in players do
		local want = p:GetAttribute("DevColour")
		if type(want) == "string" and hexOf(want) then
			holder[want] = tostring(p.UserId)
		end
	end
	for _, p in players do
		p:SetAttribute("BoneColour", Bodies.take(tostring(p.UserId)))
	end
end

-- a skeleton for anything that isn't a player (a test bot): a copy of the players' own body
-- CHARACTERS PASS THROUGH EACH OTHER (2026-12-10, the user: the Foyer's crowd jostled your
-- camera about, and running bots "always climb above you"): every skeleton, player's or bot's, in
-- the "Guests" collision group, which doesn't collide with itself (the world still does). A ghost's
-- own group (services/Night/ghosts) is shut out of this one too.
local GUESTS = "Guests"
-- (and "Crowd", touching nothing, for each screen to put the bots in: controllers/ThirdPerson)
local CROWD = "Crowd"
function Bodies.guests(model: Model)
	local PhysicsService = game:GetService("PhysicsService")
	if not PhysicsService:IsCollisionGroupRegistered(GUESTS) then
		PhysicsService:RegisterCollisionGroup(GUESTS)
		PhysicsService:CollisionGroupSetCollidable(GUESTS, GUESTS, false)
	end
	if not PhysicsService:IsCollisionGroupRegistered(CROWD) then
		PhysicsService:RegisterCollisionGroup(CROWD)
		for _, g in PhysicsService:GetRegisteredCollisionGroups() do
			PhysicsService:CollisionGroupSetCollidable(CROWD, g.name, false)
		end
	end
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") and d.CollisionGroup == "Default" then
			d.CollisionGroup = GUESTS
		end
	end
	model.DescendantAdded:Connect(function(d)
		if d:IsA("BasePart") and d.CollisionGroup == "Default" then
			d.CollisionGroup = GUESTS
		end
	end)
end

function Bodies.skeleton(): Model?
	local template = game:GetService("StarterPlayer"):FindFirstChild("StarterCharacter")
	if template == nil or not template:IsA("Model") then
		log:warn("no StarterPlayer.StarterCharacter")
		return nil
	end
	local m = template:Clone()
	Bodies.guests(m)
	return m
end

-- EVERYONE SPAWNS AS THE SKELETON: the place's StarterCharacter is made the skeleton
-- (ReplicatedStorage.Characters.Skeleton) at server start, so it never rests on a saved place edit
local function skeletonStarter()
	local folder = ReplicatedStorage:FindFirstChild("Characters")
	local skeleton = folder and folder:FindFirstChild("Skeleton")
	local sp = game:GetService("StarterPlayer")
	local now = sp:FindFirstChild("StarterCharacter")
	if skeleton == nil or (now and now:FindFirstChild("EyeGlow", true)) then
		return
	end
	local m = skeleton:Clone()
	m.Name = "StarterCharacter"
	m:SetAttribute("Monster", nil)
	if now then
		now:Destroy()
	end
	m.Parent = sp
	log:info("skeleton starter character")
end

-- THE LOADING SCREEN'S RUNNER (src/replicatedfirst/LoadingScreen): the skeleton put in
-- ReplicatedFirst, which a joining client is sent before anything else, so the loading screen has
-- it at once; bare (no scripts), its Humanoid kept for the run animation
local function loadingSkeleton()
	local folder = ReplicatedStorage:FindFirstChild("Characters")
	local skeleton = folder and folder:FindFirstChild("Skeleton")
	if skeleton == nil or ReplicatedFirst:FindFirstChild("LoadingSkeleton") then
		return
	end
	local m = skeleton:Clone()
	m.Name = "LoadingSkeleton"
	for _, d in m:GetDescendants() do
		if d:IsA("LuaSourceContainer") then
			d:Destroy()
		end
	end
	m.Parent = ReplicatedFirst
end

function Bodies.init()
	skeletonStarter()
	loadingSkeleton()
end

function Bodies.start()
	local function watch(player: Player)
		local colour = Bodies.take(tostring(player.UserId))
		player:SetAttribute("BoneColour", colour)
		if colour == nil then
			log:warn("no bone colour left", { player = player.Name })
		end
		local function painted(character: Model)
			Bodies.guests(character)
			local name = player:GetAttribute("BoneColour")
			character:WaitForChild("Humanoid", 10)
			if
				type(name) == "string"
				and player:GetAttribute("InRound") == true
				and player:GetAttribute("Painted") == true
			then
				Bodies.paint(character, name)
			else
				Bodies.paintLobby(character)
			end
			if
				character:WaitForChild("RightHand", 10)
				and character:WaitForChild("LowerTorso", 10)
			then
				NightHands.give(character)
			end
		end
		player.CharacterAdded:Connect(painted)
		-- back in the lobby: white again
		player:GetAttributeChangedSignal("InRound"):Connect(function()
			if player:GetAttribute("InRound") ~= true then
				player:SetAttribute("Painted", nil)
				if player.Character then
					Bodies.paintLobby(player.Character)
				end
			end
		end)
		if player.Character then
			task.spawn(painted, player.Character)
		end
	end
	for _, p in Players:GetPlayers() do
		task.spawn(watch, p)
	end
	Players.PlayerAdded:Connect(watch)
	Players.PlayerRemoving:Connect(function(p)
		Bodies.free(tostring(p.UserId))
	end)
end

return Bodies
