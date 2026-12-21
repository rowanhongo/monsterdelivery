--!strict
-- Emotes  (server service)  Skullduggery
--
-- ROBLOX'S OWN EMOTE WHEEL, ON THE SKELETONS (the user, 2026-12-17: "build emote wheel and put on a
-- common key like other roblox games"). Everyone is the skeleton (StarterPlayer.StarterCharacter,
-- services/Bodies), and a StarterCharacter gets no HumanoidDescription, so Roblox's emote menu had
-- nothing in it. Each spawn gets one, holding only emotes (the bones' look is never applied from
-- it): the player's own equipped emotes, the ones they bought on the Marketplace, then Roblox's
-- free ones to fill the wheel's 8 slots. The skeleton is R15 on Roblox's Animate script, so every
-- emote plays on it. "." opens the menu on a keyboard, as in every game; controllers/Emotes adds
-- a pad button and a phone button, and shuts it while revolvers are out.
-- https://create.roblox.com/docs/characters/emotes

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Logger = require(ReplicatedStorage.Shared.util.Logger)

local log = Logger.new("Emotes")

local Emotes = {}

-- Roblox's free emotes (the docs' set), in the wheel's order from the top, clockwise
local FREE: { { any } } = {
	{ "Hello", 3576686446 },
	{ "Point", 3576823880 },
	{ "Salute", 3360689775 },
	{ "Shrug", 3576968026 },
	{ "Tilt", 3360692915 },
	{ "Stadium", 3360686498 },
}
local SLOTS = 8

-- each player's own emotes, looked up once: names to their asset ids, and the equipped ones in
-- order
type Owned = { all: { [string]: { number } }, equipped: { string } }
local owned: { [number]: Owned } = {}

local function ownedBy(player: Player): Owned
	local had = owned[player.UserId]
	if had then
		return had
	end
	local mine: Owned = { all = {}, equipped = {} }
	if player.UserId > 0 then
		local ok, desc = pcall(function()
			return Players:GetHumanoidDescriptionFromUserId(player.UserId)
		end)
		if ok and desc then
			mine.all = desc:GetEmotes()
			local slots = desc:GetEquippedEmotes()
			table.sort(slots, function(a, b)
				return a.Slot < b.Slot
			end)
			for _, s in slots do
				if mine.all[s.Name] then
					table.insert(mine.equipped, s.Name)
				end
			end
			desc:Destroy()
		else
			log:warn("couldn't read emotes", { player = player.Name })
		end
	end
	owned[player.UserId] = mine
	return mine
end

local function give(player: Player, character: Model)
	local humanoid = character:WaitForChild("Humanoid", 10) :: Humanoid?
	if humanoid == nil or character.Parent == nil then
		return
	end
	local mine = ownedBy(player)
	local all: { [string]: { number } } = table.clone(mine.all)
	local wheel: { string } = table.clone(mine.equipped)
	for _, e in FREE do
		local name, id = e[1] :: string, e[2] :: number
		if all[name] == nil then
			all[name] = { id }
		end
		if #wheel < SLOTS and not table.find(wheel, name) then
			table.insert(wheel, name)
		end
	end
	local old = humanoid:FindFirstChildOfClass("HumanoidDescription")
	if old then
		old:Destroy()
	end
	local desc = Instance.new("HumanoidDescription")
	desc:SetEmotes(all)
	desc:SetEquippedEmotes(wheel)
	desc.Name = "HumanoidDescription"
	desc.Parent = humanoid
end

function Emotes.init() end

function Emotes.start()
	local function watch(player: Player)
		player.CharacterAdded:Connect(function(character)
			give(player, character)
		end)
		if player.Character then
			task.spawn(give, player, player.Character)
		end
	end
	for _, p in Players:GetPlayers() do
		task.spawn(watch, p)
	end
	Players.PlayerAdded:Connect(watch)
	Players.PlayerRemoving:Connect(function(p)
		owned[p.UserId] = nil
	end)
end

return Emotes
