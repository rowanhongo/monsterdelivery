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

	-- RouteRun: server -> runner `RunStarted(T: number, house: number)` on landing and
	-- `RunFinished(result: table)` at the door.
	RunStarted = "Event",
	RunFinished = "Event",
	-- D78: client -> server a course pickup (BottleId); server -> client the time added so far
	RunPickup = "Event",
	-- client -> server `RunBump()` hit something (the clock loses BumpSeconds) and `NearMiss()`
	-- a close dodge (CLOSE!, +NearMissGems)
	RunBump = "Event",
	NearMiss = "Event",
	-- Nap: client -> server `Wake()` when a napping player moves or jumps (the nest's prompt
	-- starts the nap)
	Wake = "Event",
	-- client -> server `PickStop(stop: number)`: the stop picked on the Route Board's map.
	PickStop = "Event",
	-- client -> server `BuyStop(stop: number)`: pay gems to open the next stop on the map.
	BuyStop = "Event",
	-- server -> player `TrampolineOpen()`: you got on your Sky Trampoline
	TrampolineOpen = "Event",
	-- client -> server `TrampolineLand(kind: "Auto"|"Good"|"Perfect", streak: number)`
	TrampolineLand = "Event",
	-- server -> all `LaunchFx(player, "Charge" | "Kick" | "Fire" | "Land" | "Stop", toward?)`: the
	-- launch tube's aura, the boot that kicks you out (toward = where you fly), the boom, the landing.
	LaunchFx = "Event",
	-- Warp: server -> player `OpenRouteMap()` after DELIVER puts you at the Route Board: the map opens
	OpenRouteMap = "Event",
	-- client -> server `Skate()`: get on / off your vehicle during a run (Q)
	Skate = "Event",
	RunBonus = "Event",
	-- Vfx cues, server -> all clients: `Confetti(position: Vector3)` on a hatch or a delivery;
	-- `Dizzy(player: Player, seconds: number)` draws stars round that player's head.
	Confetti = "Event",
	-- Baby Workshop (D74): server -> owner `WorkshopOpen(request, opts?)` at the bench (opts.Event
	-- = the Server Request build, opts.Ends = server time); client -> server `WorkshopBuild(look)`;
	-- server -> owner `WorkshopResult({Stars, Tips, Event})`; server -> owner `Notice(text)`.
	WorkshopOpen = "Event",
	WorkshopBuild = "Event",
	WorkshopResult = "Event",
	-- client -> server `WorkshopPreview(look | nil)` while building: the bubble over your pod
	WorkshopPreview = "Event",
	-- Babydex: client `GetBabydex()` -> {Found = {id}, Paid = {index}}; server -> owner
	-- `BabydexFound(id)` the first time you build a combo
	GetBabydex = "Function",
	BabydexFound = "Event",
	-- Order board (Orders service): client `GetOrders()` -> {Ok, Ends, Orders}; server -> all
	-- `OrdersUpdated()` when a new batch comes; client -> server `TakeOrder(id)`.
	GetOrders = "Function",
	OrdersUpdated = "Event",
	-- server -> owner `OrderRewards{Xp, Level?, Island?}` when a board order is delivered
	OrderRewards = "Event",
	TakeOrder = "Event",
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
	-- Vehicle stall (Vehicles service): client `BuyVehicle(id)` -> {Ok, Reason?}
	BuyVehicle = "Function",
	-- Rebirth (D81): client `Rebirth()` -> {Ok, Reason?}; pays stars, resets gems
	Rebirth = "Function",
	-- Unboxer (D81): client `BuyBoxSlot()` -> {Ok, Reason?}; `OpenBox()` -> {Ok, Drop?}
	BuyBoxSlot = "Function",
	OpenBox = "Function",
	-- client `EquipItem(id?)` -> {Ok}: the one item taken on your next run (nil = none)
	EquipItem = "Function",
	-- GemShop (Floor 2): the stall opens the gem packs screen
	GemShopOpen = "Event",
	-- server -> player `Inventory(items: {[id]: count})`: the inventory bar's contents
	Inventory = "Event",
	-- server -> player `UnboxerOpen()`: you pressed E at your Unboxer cloud
	UnboxerOpen = "Event",
	-- Skullduggery: the security desk's head counts (services/Cctv -> controllers/Cctv); nil stops
	CctvFeed = "Event",
	CctvStop = "Event", -- the watcher's STOP WATCHING (controllers/Cctv -> services/Cctv)
	-- Rounds: SIT OUT the next rounds, or stop sitting out: `SetAfk(on: boolean)`
	-- (controllers/RoundHud/stay -> services/Rounds)
	SetAfk = "Event",
	-- client -> server `VoteMap(name)`: this player's vote for the next round's map (config/Maps;
	-- controllers/MapVote -> services/MapVote)
	VoteMap = "Event",
	-- client -> server `Arrived()`: this player's arrival (controllers/Arrival: the walk to the gate,
	-- the treasure map the first time) is over; services/Rounds may now put them in a tour
	Arrived = "Event",
	-- client -> server `Landed()`: this player's loading screen is over (controllers/Arrival), so
	-- services/Rounds may start a tour; they're put in one only once Arrived
	Landed = "Event",
	-- client -> server `Dressing(step: string)`: the lesson on putting your things on (controllers/
	-- Arrival/dressing) is about to start ("hold"), at a step, or "over"; no round takes them in it
	Dressing = "Event",
	-- client -> server `Taught(lesson: "on" | "soon" | "predict" | "equip")`: the arrival guide showed this
	-- lesson; it isn't shown again (services/Rounds keeps it in the profile's Taught)
	Taught = "Event",

	-- THE NIGHT, the murder tour (services/Night <-> controllers/Night). Roles are secret, so a
	-- player's own role goes to that player only; public state is on workspace attributes
	-- (NightPhase, NightStage, NightStageEndsAt).
	-- server -> player `NightRole(info: {role, colour})` at the start; {gone = true} as a ghost goes
	-- back to the lobby
	NightRole = "Event",
	-- client -> server `NightStab(target: Model?)`: a swing of your knife (only the murderer's
	-- kills, only in the dark, only up close; the server picks and checks)
	NightStab = "Event",
	-- client -> server `NightThrow(at: Vector3, sent: number)`: the murderer's knife, thrown that way (in
	-- the dark); `sent`: the server's time on their screen, to judge it by what they saw
	NightThrow = "Event",
	-- client -> server `NightShoot(at: Vector3, sent: number)`: a guest's revolver fired in the dark (3 a
	-- round)
	NightShoot = "Event",
	-- client -> server `NightAim(target: Model?, sure: boolean)`: who your revolver points at in the
	-- vote, and whether you've pressed LOCK IN
	NightAim = "Event",
	-- client -> server `NightAccuse(target: Model)`: the meeting's caller says who they think it is
	NightAccuse = "Event",
	-- client -> server `NightMeeting()`: EMERGENCY MEETING pressed
	NightMeeting = "Event",
	-- client -> server `NightLights()`: LIGHTS OUT pressed (the murderer's; the server checks)
	NightLights = "Event",
	-- client -> server `NightLeave()`: a ghost's BACK TO LOBBY
	NightLeave = "Event",
	-- client -> server `NightTask(what: "done" | "stop")`: the task I started at a station (its E)
	NightTask = "Event",
	-- client -> server `NightBet(who: Model)`: a ghost's guess at who dies next
	NightBet = "Event",
	-- client -> server `NightCoin(index: number)`: you walked into one of your own floating coins
	-- (services/Night/coins checks you're near it and pays one doubloon)
	NightCoin = "Event",
	-- client -> server `Wardrobe(action: "buy" | "equip" | "off" | "gift", kind: string, id: string)`: buy (the
	-- shop: only today's stock), wear (the inventory). services/Wardrobe; what's owned and worn comes
	-- back on player attributes
	Wardrobe = "Event",
	-- server -> player `WardrobeSaid(what: "done" | "short" | "gone", info: table)`: how that went; or
	-- `"new"`, `{ kind, id, worn, also }`: something new is theirs (controllers/Equipped)
	WardrobeSaid = "Event",
	-- client -> server `Rewards(action: "daily" | "mission" | "back" | "favorite" | "group" |
	-- "asked" | "free", record: string?)`: claim today's daily reward, a record's next mission step,
	-- the welcome back gift, or the free gun ("favorite", "group": its steps; "asked": it came up)
	-- (services/Rewards; the state is on player attributes)
	Rewards = "Event",
	-- server -> player `RewardsSaid(what: "daily" | "mission" | "back", got: table)`: what that paid
	RewardsSaid = "Event",
	-- client -> server `Club(action: "claim")`: the SKULL CLUB's month's doubloons (services/Club)
	Club = "Event",
	-- server -> player `ClubSaid(what: "claimed", got: { doubloons: number })`
	ClubSaid = "Event",
	-- client -> server `LobbyGo(where: "Inventory" | "Shop")`: the side menu's buttons take you to
	-- that pad in the lobby (services/Lobby)
	LobbyGo = "Event",
	-- client -> server `ShopPack(id: string)`: prompt a doubloon pack's Robux purchase (services/Shop)
	ShopPack = "Event",
	-- client -> server `ShopBoost()`: prompt the murderer boost's Robux purchase (services/Night/boost)
	ShopBoost = "Event",
	-- client -> server `Practice(what: "asked" | "start" | "done" | "skip" | "knife" | "belt" |
	-- "stab" | "throw" | "gun" | "shoot" | "step", step: string or where it's aimed)`: the tutorial (services/Practice)
	Practice = "Event",
	-- client -> server `ShopTurn()`: prompt the purchase of a sure turn as the murderer (the same)
	ShopTurn = "Event",
	-- client -> server `Spectate()`: watch the tour going on now as a ghost (services/Rounds)
	Spectate = "Event",
	-- server -> all `NightEvent(kind: string, data: table)`: curator, killed, shot, verdict,
	-- result... (each client decides what to draw)
	NightEvent = "Event",
	-- STUDIO ONLY: the test panel (controllers/Night/admin -> services/Night):
	-- `NightAdmin(action: string, arg: any?)`; refused outside Studio
	NightAdmin = "Event",
	-- client -> server `Track(what: string, a: any?, b: any?)`: what the screen saw, for the game's
	-- analytics (ui/Track -> services/Analytics/track, which checks every message)
	Track = "Event",
}
Definitions.Remotes = remotes

-- Folder name under ReplicatedStorage.
Definitions.FOLDER_NAME = "Net"

return Definitions
