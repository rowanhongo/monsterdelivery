--!strict
-- config/GameMode
--
-- Which game this place runs. The place started as Monster Delivery; it now runs
-- Skullduggery (the user, 2026-11-24). Only the services and controllers listed here are
-- loaded (src/server/init.server.luau, src/client/init.client.luau); the rest of Monster
-- Delivery's code stays in the repo, unloaded, and its world assets sit in
-- ServerStorage.Archive.MonsterDelivery, kept for future maps (a jungle map, etc.).
-- To bring a Monster Delivery system back, add its name here and restore its assets.

local GameMode = {}

GameMode.name = "Skullduggery"

GameMode.services = {
	"Data",
	"Policy",
	"Analytics",
	"Audio",
	"AntiCheat",
	"Museum",
	"Yacht", -- map 2, the yacht Nocturne at sea (config/YachtLayout; it replaced the night forest)
	"MapVote", -- the lobby's map vote: the most votes pick the round's map (config/Maps)
	"Bodies", -- everyone a skeleton, each with its own bone colour
	-- (no "Outfit": everyone is a BARE skeleton from the start, told apart by bone colour alone,
	-- like Among Us's crewmates. The user, 2026-12-06: "from the beginning, just have everyone be
	-- bare skeletons". services/Outfit, which dressed skeletons in their avatar's hats and 3D tops,
	-- stays in the repo unloaded, for cosmetics later)
	"Lobby", -- the courtyard everyone spawns in (config/LobbyLayout)
	"Sky",
	"Doubloons", -- the doubloon balance and the museum's floor spots
	"Night", -- the murder tour: the murderer, the blackouts, the revolver vote (config/Night)
	"Wardrobe", -- hats and weapon skins: bought with doubloons, worn (config/Cosmetics)
	"Shop", -- the stall: today's stock (changes daily) and the doubloon packs
	"Records", -- everyone's records (kills, wins, doubloons, murderers caught) and the lobby's leaderboards
	"Rewards", -- the daily rewards (7 days, the Mini Skull first) and the missions' pay (config/Rewards)
	"Badges", -- the game's Roblox badges: WELCOME, for everyone who joins
	"Club", -- the SKULL CLUB subscription: who's a member, its months' doubloons (config/Club)
	"Voice", -- who hears whom on voice chat: quiet in the dark and on the move, ghosts to ghosts
	"Rounds", -- the whole server's rounds: intermission in the lobby, then the map (config/Rounds)
	"Practice", -- the tutorial: a private copy of the Foyer for whoever's playing it
	"Matchmaking", -- tells Roblox's matchmaker which servers are about to start a tour
	"Doors",
	"Cctv",
	"Emotes", -- Roblox's emote wheel on the skeletons: the player's own emotes, then the free ones
}

GameMode.controllers = {
	"Input",
	"Analytics", -- the device and the frame rate, for the game's analytics (services/Analytics)
	"Audio",
	"BoneSounds",
	"Doors",
	"ThirdPerson", -- third person for everyone (the user, 2026-12-06: your own bones blocked the view)
	"Mirror",
	"MuseumLighting",
	"YachtSail", -- the yacht sailing on your screen: the wake, the coast going by, the sea's look
	"Music",
	"RoomLabels",
	"GlowEyes",
	"OutlineLod",
	"Cctv",
	"RoundHud",
	"Wardrobe", -- the INVENTORY pad at the lobby's mirror (wear what you own)
	"Shop", -- the SHOP pad at the stall: today's stock and the doubloon packs
	"MapVote", -- the MAP VOTE: a photo of each map to click, in the lobby (services/MapVote counts)
	"SideMenu", -- the lobby's side buttons, Society of Suspects' order (shop, rewards, items...)
	"Rewards", -- the REWARDS (daily) and RECORDS (missions) window, from the side menu
	"FreeGun", -- the FREE GUN stand in the lobby, and its page: the GLACIER for a like and a favorite
	"Club", -- the SKULL CLUB's chat tag and its month's doubloons (the shop sells it)
	"LobbyWisps", -- wind wisps blowing through the lobby
	"GateEyes", -- yellow eyes in the trees past the gate, opening the longer you look
	"Equipped", -- the card with each new thing you get: KRAMPUS EQUIPPED!
	"UpdateGift", -- FREE GUNS!: the window that says what the update gave you (config/Cosmetics.Gift)
	"NewItems", -- the shop's new things: shown in the sky as you come in, then floating over the stall
	"RunPace", -- the skeleton's run clip timed to its stride, not Animate's 1.4x
	"Night", -- the tour on your screen: role card, knife, revolver vote, blackouts, ghosts
	"KnifeFlip", -- the Godly butterfly knife's flip in the hand (WeaponModels.Butterfly_Obsidian)
	"CosmeticMotion", -- the hats' moving pieces and OBSIDIAN's rolling cylinder
	"Boards", -- the lobby's leaderboards made scrollable on your screen (services/Records draws them)
	"LobbyLife", -- fireflies, chimney smoke, flickering lanterns in the lobby (config/LobbyLayout.Life)
	"Practice", -- THE TUTORIAL: a minute as the murderer, then as a guest; asked the first time you join
	"Arrival", -- after the loading screen: straight into the lobby, then the curator's first lessons
	"Emotes", -- Roblox's emote wheel: "." / D-pad down / its button; shut in the vote
	"Controls", -- a controller's buttons pictured (D-pad right), and the lobby's menus on it (D-pad left)
	"Record", -- R: a clean screen for filming, the owner and Studio only (2026-12-23)
	"DebugStats", -- FPS and ping at the top (the user, 2026-11-25); live too FOR NOW (2026-12-20)
}

return GameMode
