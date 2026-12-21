--!strict
-- Voice  (server service)  Skullduggery
--
-- OWNS: WHO HEARS WHOM on voice chat (Roblox's proximity voice, the new audio API: each player's
--   AudioDeviceInput, which the server can open or shut per listener). The user, 2026-12-10: "you
--   don't want the murderer to accidentally expose themselves... when the person is killed, they
--   automatically go on... once it's revealed... People can also speak and be like, 'Oh no, no,
--   no, don't pick me'". So:
--   * THE LOBBY, and a tour's talking stages (mingling in the light, the body, the bell, the vote,
--     the reveal and the shot, the verdict): everyone's heard, by distance.
--   * QUIET: your role card, the walk between rooms, the Curator's "watch your back" and the dark
--     (roles, travel, settle, flicker, blackout): a living guest isn't heard at all, so the
--     murderer can't give themselves away and nobody narrates the kill as it happens.
--   * GHOSTS: heard by the other ghosts only (a ghost could just say who killed them); they still
--     hear the living.
--   * PRIVATE SERVERS ONLY (the user, 2026-12-16: "voice chat will only be available on private
--     servers... in the normal lobbies, no voice chat"). Roblox switches voice on for a whole game,
--     never per server, so in a public server every mic is shut here ("off"): nobody's heard. A
--     private server (one somebody bought: PrivateServerOwnerId set) keeps the rules above.
--   "Voice" on each player ("open", "quiet", "ghosts" or "off") says which. Its paper tag at the
--   top right went the same day ("remove those voice chat tags"). Voice can't be heard in Studio:
--   try it in a live private server.

local Players = game:GetService("Players")

local Voice = {}

local QUIET = { roles = true, travel = true, settle = true, flicker = true, blackout = true }

-- a private server somebody owns (a reserved server has no owner)
local PRIVATE = game.PrivateServerId ~= "" and game.PrivateServerOwnerId ~= 0

local function modeOf(p: Player): string
	if not PRIVATE then
		return "off"
	end
	if p:GetAttribute("Ghost") == true then
		return "ghosts"
	end
	if
		p:GetAttribute("InRound") == true
		and workspace:GetAttribute("NightPhase") == "Night"
		and QUIET[workspace:GetAttribute("NightStage") :: any]
	then
		return "quiet"
	end
	return "open"
end

local function apply()
	local ghosts: { number } = {}
	for _, p in Players:GetPlayers() do
		if p:GetAttribute("Ghost") == true then
			table.insert(ghosts, p.UserId)
		end
	end
	for _, p in Players:GetPlayers() do
		local mode = modeOf(p)
		p:SetAttribute("Voice", mode)
		local input = p:FindFirstChildWhichIsA("AudioDeviceInput")
		if input then
			if mode == "open" then
				-- (no one left out)
				input.AccessType = Enum.AccessModifierType.Deny
				input:SetUserIdAccessList({})
			elseif mode == "ghosts" then
				local others = table.clone(ghosts)
				local at = table.find(others, p.UserId)
				if at then
					table.remove(others, at)
				end
				input.AccessType = Enum.AccessModifierType.Allow
				input:SetUserIdAccessList(others)
			else
				-- (no one at all)
				input.AccessType = Enum.AccessModifierType.Allow
				input:SetUserIdAccessList({})
			end
		end
	end
end

function Voice.start()
	local queued = false
	-- (several changes at once, one pass)
	local function soon()
		if not queued then
			queued = true
			task.defer(function()
				queued = false
				apply()
			end)
		end
	end
	local function watch(p: Player)
		p:GetAttributeChangedSignal("Ghost"):Connect(soon)
		p:GetAttributeChangedSignal("InRound"):Connect(soon)
		-- (the voice input arrives with the player, or a beat after)
		p.ChildAdded:Connect(function(c)
			if c:IsA("AudioDeviceInput") then
				soon()
			end
		end)
		soon()
	end
	for _, p in Players:GetPlayers() do
		watch(p)
	end
	Players.PlayerAdded:Connect(watch)
	Players.PlayerRemoving:Connect(soon)
	workspace:GetAttributeChangedSignal("NightStage"):Connect(soon)
	workspace:GetAttributeChangedSignal("NightPhase"):Connect(soon)
end

return Voice
