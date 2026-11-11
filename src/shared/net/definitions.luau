--!strict
-- definitions
--
-- The single list of every remote in the game. Both sides read it, so client and server
-- cannot drift out of sync -- a typo becomes a boot-time error rather than a call that
-- silently goes nowhere. Remotes are NEVER created by hand in the Explorer; the server
-- builds them from this table at startup (Net.init).
--
-- Naming: verbs from the CLIENT's point of view -- the client is always the one asking.
--
-- Every handler bound to one of these validates its arguments on the server (shape in the
-- handler via Net.is*, meaning in the service behind it). Assume every argument is forged.

local Definitions = {}

--   "Function" -- RemoteFunction, CLIENT -> SERVER ONLY. The client yields for a reply
--                 (did my purchase go through? what hatched?).
--   "Event"    -- RemoteEvent. Server -> client pushes, or client -> server fire-and-forget.
--
-- HARD RULE: never invoke a RemoteFunction from server to client. If the client never
-- returns, the server yields forever -- an exploiter would simply never return.
export type Kind = "Function" | "Event"

local remotes: { [string]: Kind } = {
	-- EXAMPLE of how an entry is added (commented out until CocoonShop exists):
	--
	--   -- Buy one cocoon from the current stock: `BuyCocoon(slot: number)`, slot 1..6.
	--   -- Server checks the slot is in this restock, the player can afford it, and has room.
	--   BuyCocoon = "Function",

	-- Data: the client asks for its own profile at start (the push below can land before
	-- the client is listening). Contentless: the server knows who is asking.
	GetProfile = "Function",
	-- Server -> owner: the client-safe profile snapshot, after load and after any change.
	ProfileUpdated = "Event",

	-- Policy: the client asks once so it knows what to DRAW (e.g. hide Mystery Parcels).
	-- The server re-checks its own cache on every gated path.
	GetContentPolicy = "Function",

	-- Audio: server -> clients, `SoundCue(soundId: string, params: table?)`. The server
	-- only says what and where; each client plays it on its own SFX bus.
	SoundCue = "Event",

	-- Tube (HQ updraft): server -> owner `TubeMenuOpened(currentFloor: number)` when they use
	-- the "Choose floor" prompt; client -> server `RideTube(floor: number)`, 1..4. The server
	-- checks the rider is standing in the tube before carrying them.
	TubeMenuOpened = "Event",
	RideTube = "Event",

	-- RouteRun (greybox loop, D28): server -> runner `RunStarted(T: number)` on landing and
	-- `RunFinished(result: table)` at the door; client -> server `RouteHit()` when a car hits.
	RunStarted = "Event",
	RunFinished = "Event",
	RouteHit = "Event",
	-- Vfx cues, server -> all clients: `Confetti(position: Vector3)` on a hatch or a delivery;
	-- `Dizzy(player: Player, seconds: number)` draws stars round that player's head.
	Confetti = "Event",
	-- Baby Workshop (D74): server -> owner `WorkshopOpen(request, opts?)` at the bench (opts.Event
	-- = the Server Request build, opts.Ends = server time); client -> server `WorkshopBuild(look)`;
	-- server -> owner `WorkshopResult({Stars, Tips, Event})`; server -> owner `Notice(text)`.
	WorkshopOpen = "Event",
	WorkshopBuild = "Event",
	WorkshopResult = "Event",
	Notice = "Event",
	-- Stork drop (D75): server -> all `StorkDrop({UserId, Look, At, Lands})` (two storks fly the
	-- built baby to the pod and set it down at server time Lands); server -> owner
	-- `BabyLanded(at | nil)`; client -> server `WorkshopPickup()` near the baby.
	StorkDrop = "Event",
	BabyLanded = "Event",
	WorkshopPickup = "Event",
	-- Server Request event (D74): server -> all `ServerRequest(phase, payload)` with phase
	-- "Join" | "Build" | "Vote" | "Race" | "Results" | "Idle"; client -> server `RequestJoin()`
	-- in the Join phase and `RequestVote(userId)` in the Vote phase.
	ServerRequest = "Event",
	RequestJoin = "Event",
	RequestVote = "Event",
	-- Top bar (D65): client -> server `GoHome()` to warp to your pod.
	GoHome = "Event",
	-- Top bar (D66): client -> server `GoDeploy()` to warp to the Route Board room (Floor 1).
	GoDeploy = "Event",
	Dizzy = "Event",
}
Definitions.Remotes = remotes

-- Folder name under ReplicatedStorage.
Definitions.FOLDER_NAME = "Net"

return Definitions
