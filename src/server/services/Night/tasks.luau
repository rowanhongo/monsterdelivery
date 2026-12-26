--!strict
-- Night/tasks  (server)  Skullduggery
--
-- THE TASKS (the user, 2026-12-24: "every time the lights come on, people need to do the tasks so
-- that the safe zones open. If they don't complete the tasks when the lights are on, the safe
-- zones don't open"). A few of the map's stations break (config/Night.tasksFor); anyone mends any of
-- them in a few seconds, and once all are mended the safes unlock. Ones still broken when the lights
-- go (or a meeting's called) wait for the next lights-on: what's done stays done.
--   * E at a station starts it on that player's screen (controllers/Night/tasks plays it there and
--     says when it's done); the server only checks they're there, and took a fair time over it.
--   * More than one may be at the same station: whoever finishes first mends it for everyone.
--   * THE MURDERER CAN FAKE one: they play it like anyone, but it stays broken after. Someone who
--     walks away from a station that's still broken is worth remembering.
-- Each station's "Broken" is what every screen draws from; workspace "NightTasksLeft" and
-- "NightTasks" (how many this lights-on had) are the counter.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.config.Night)
local Logger = require(ReplicatedStorage.Shared.util.Logger)
local Maps = require(ReplicatedStorage.Shared.config.Maps)
local Net = require(ReplicatedStorage.Shared.net)
local TourPlaces = require(ReplicatedStorage.Shared.config.TourPlaces)

local Parts = require(script.Parent.parts)
local Props = require(script.Parent.taskProps)
local Analytics = require(script.Parent.Parent.Analytics) :: any
local Records = require(script.Parent.Parent.Records) :: any
local State = require(script.Parent.state)

local log = Logger.new("Tasks")

local Tasks = {}

type Participant = State.Participant
export type Station = {
	id: string,
	room: string,
	model: Model,
	base: CFrame,
	prompt: ProximityPrompt,
	broken: boolean,
}

local folder: Folder? = nil
local stations: { Station } = {}
local begun: { [string]: { station: Station, at: number } } = {} -- who is at which, since when
local lastIds: { [string]: boolean } = {}
local rng = Random.new()
local whenDone: (() -> ())? = nil

local function left(): number
	local n = 0
	for _, s in stations do
		if s.broken then
			n += 1
		end
	end
	return n
end

local function publish(total: number?)
	workspace:SetAttribute("NightTasksLeft", left())
	if total then
		workspace:SetAttribute("NightTasks", total)
	end
end

local function mark(s: Station, broken: boolean)
	s.broken = broken
	s.model:SetAttribute("Broken", if broken then true else nil)
	s.prompt.Enabled = broken
end

-- the map's stations, all mended, for a new tour
function Tasks.build()
	Tasks.clear()
	local map = Maps.current()
	local places = TourPlaces.of(map.name)
	if places == nil then
		return
	end
	local f = Instance.new("Folder")
	f.Name = "NightTasks"
	f.Parent = workspace
	folder = f
	for _, spot in places.tasks do
		local base = Parts.ground(map, spot.at)
		local model, grip = Props.station(spot.id, base, f)
		if model and grip then
			model:SetAttribute("Task", spot.id)
			model:SetAttribute("Room", spot.room)
			local s: Station = {
				id = spot.id,
				room = spot.room,
				model = model,
				base = base,
				prompt = Parts.prompt(grip, "Task", Config.TaskWords[spot.id].prompt, 11),
				broken = false,
			}
			s.prompt.Triggered:Connect(function(player: Player)
				local p = State.ofPlayer(player)
				if p and p.alive and s.broken and State.stage == "roam" then
					begun[p.id] = { station = s, at = os.clock() }
					State.tell(p, "NightEvent", "task", { model = s.model, id = s.id })
				end
			end)
			table.insert(stations, s)
		end
	end
end

-- `count` stations break for this lights-on (not the ones that just did); `done` once all are mended
function Tasks.deal(count: number, done: () -> ())
	Tasks.shut()
	local pool, again = {}, {}
	for _, s in stations do
		table.insert(if lastIds[s.id] then again else pool, s)
	end
	rng:Shuffle(pool)
	rng:Shuffle(again)
	for _, s in again do
		table.insert(pool, s)
	end
	table.clear(lastIds)
	local n = math.min(count, #pool)
	for k = 1, n do
		mark(pool[k], true)
		lastIds[pool[k].id] = true
	end
	whenDone = if n > 0 then done else nil
	publish(n)
	log:info("dealt", { count = n })
end

-- the lights are going, or a meeting: nobody carries on with one, but it's still to do after
function Tasks.pause()
	for id in begun do
		State.tell(State.get(id), "NightEvent", "taskOver", {})
	end
	table.clear(begun)
	for _, s in stations do
		s.prompt.Enabled = false
	end
end

-- the lights are on again with some undone: on with them, `count` in all at most (fewer are left)
function Tasks.resume(count: number)
	local total = tonumber(workspace:GetAttribute("NightTasks")) or 0
	for _, s in stations do
		if s.broken and total > count then
			mark(s, false)
			total -= 1
		elseif s.broken then
			s.prompt.Enabled = true
		end
	end
	publish(total)
	if left() == 0 and whenDone then
		local f = whenDone
		whenDone = nil
		f()
	end
end

-- no more at all
function Tasks.shut()
	whenDone = nil
	Tasks.pause()
	for _, s in stations do
		if s.broken then
			mark(s, false)
		end
	end
end

function Tasks.waiting(): { Station }
	local out = {}
	for _, s in stations do
		if s.broken then
			table.insert(out, s)
		end
	end
	return out
end

-- `p` has finished at `s`: mended for everyone, unless `p` is the murderer
function Tasks.finish(p: Participant, s: Station)
	if not p.alive or not s.broken or State.stage ~= "roam" then
		return
	end
	Analytics.acted(p.player)
	if p.role == "Murderer" then
		State.tell(p, "NightEvent", "taskFaked", {})
		return
	end
	mark(s, false)
	publish()
	Records.add(p.player, "Tasks", 1, true) -- (told at the end: it proves they're a guest)
	log:info("done", { who = p.id, task = s.id, left = left() })
	Net.fireAllClients("NightEvent", "taskDone", { model = s.model, left = left() })
	for id, b in begun do
		if b.station == s then
			if id ~= p.id then
				State.tell(State.get(id), "NightEvent", "taskOver", { mended = true })
			end
			begun[id] = nil
		end
	end
	if left() == 0 and whenDone then
		local f = whenDone
		whenDone = nil
		f()
	end
end

function Tasks.clear()
	Tasks.shut()
	table.clear(stations)
	if folder then
		folder:Destroy()
		folder = nil
	end
	workspace:SetAttribute("NightTasks", nil)
	workspace:SetAttribute("NightTasksLeft", nil)
end

function Tasks.init()
	Net.listen("NightTask", function(player: Player, what: any)
		local p = State.ofPlayer(player)
		local b = p and begun[p.id]
		if p == nil or b == nil then
			return
		end
		begun[p.id] = nil
		if what ~= "done" then
			return
		end
		local root = State.root(p)
		if
			root
			and os.clock() - b.at >= Config.TaskLeast
			and (root.Position - b.station.base.Position).Magnitude <= 20
		then
			Tasks.finish(p, b.station)
		end
	end)
end

return Tasks
