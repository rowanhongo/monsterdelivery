--!strict
-- Night/state  (server)  Skullduggery
--
-- The one tour in progress, shared by every part of services/Night. A PARTICIPANT is anyone in the
-- round: a player, or (in Studio) a test bot. Ids are "p<UserId>" for players and "b<n>" for bots,
-- so every part of the tour treats both the same way.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Net = require(ReplicatedStorage.Shared.net)

export type Role = "Murderer" | "Innocent"

export type Participant = {
	id: string,
	name: string,
	userId: number, -- 0 for a bot
	player: Player?,
	model: Model?, -- their body this tour
	alive: boolean,
	role: Role,
	colour: string, -- their bone colour's name (config/Night.BoneColours)
	bot: any?, -- services/Night/bots's own record
	outAt: number?, -- os.clock when they did
	outWhy: string?, -- why they left the tour ("killed", "shot", "left", "spectating")
	-- joined while the tour was on: a ghost from the start, watching (Night.spectate); never paid
	-- for playing, never counted as a win
	spectator: boolean?,
	-- a ghost who went back to the lobby (Night's leave); they may float in again
	gone: boolean?,
}

local State = {}

State.on = false
State.phase = "Idle" :: "Idle" | "Night" | "Over"
State.stage = "" -- "welcome", "roles", "roam", "flicker", "blackout", "body", "called", "ring", "talk",
-- "vote", "shot", "verdict"
State.room = "" -- the first room, where the meetings are
State.lit = 0 -- counts every time the lights come on (the bots plan afresh each time)
State.participants = {} :: { [string]: Participant }
State.order = {} :: { string } -- ids in join order
State.murdererId = nil :: string?
State.winner = nil :: string? -- "Murderer" or "Innocents"
State.reason = ""

function State.reset()
	State.on = false
	State.phase = "Idle"
	State.stage = ""
	State.room = ""
	State.participants = {}
	State.order = {}
	State.murdererId = nil
	State.winner = nil
	State.reason = ""
end

function State.get(id: string?): Participant?
	return if id then State.participants[id] else nil
end

function State.ofPlayer(player: Player): Participant?
	return State.participants["p" .. player.UserId]
end

function State.ofModel(model: Instance?): Participant?
	if model == nil then
		return nil
	end
	for _, p in State.participants do
		if p.model == model then
			return p
		end
	end
	return nil
end

function State.murderer(): Participant?
	return State.get(State.murdererId)
end

function State.root(p: Participant?): BasePart?
	local m = p and p.model
	local r = m and m.Parent and m:FindFirstChild("HumanoidRootPart")
	return if r and r:IsA("BasePart") then r else nil
end

function State.living(): { Participant }
	local out = {}
	for _, id in State.order do
		local p = State.participants[id]
		if p and p.alive then
			table.insert(out, p)
		end
	end
	return out
end

function State.tell(p: Participant?, remote: string, ...: any)
	if p and p.player and p.player.Parent then
		Net.fireClient(remote, p.player, ...)
	end
end

function State.tellAll(remote: string, ...: any)
	for _, p in State.participants do
		State.tell(p, remote, ...)
	end
end

return State
