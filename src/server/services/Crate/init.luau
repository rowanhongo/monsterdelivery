--!strict
-- Crate  (server service)  GREYBOX (D69; the Crank Crate of D50-D66 is gone)
--
-- OWNS: The basket restock shop and the delivery of what you bought. (Code says "crate" for
--   history; players only ever see BASKETS, D69: a crate read as gambling.)
--   CrateBuy(tierId) -> checks (policy, stock, Tips, crib room, one crate at a time) -> takes
--   the Tips, rolls the rarity from the tier's odds (config/Crate) and a baby from this
--   restock's babies (util/CrateLineup) -> CrateIncoming tells the owner's client to fly two
--   storks in -> the basket drops onto the pod, its blanket cycles through the rarity colours
--   and stops on the baby's (D70) -> it wiggles -> the
--   owner pulls the blanket (prompt) -> the baby springs out and goes to the crib (Crib.add).
--   The server decides everything; the client only asks to buy and draws.
--
--   Owner attributes: CrateState ("incoming" | "ready" | nil), Stock_<TierId> (remaining this
--   restock; -1 = unlimited), StockLucky (the lucky tier's id or nil), CratesRestricted.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Config = require(ReplicatedStorage.Shared.config.Crate)
local CrateLineup = require(ReplicatedStorage.Shared.util.CrateLineup)
local Greybox = require(ReplicatedStorage.Shared.util.Greybox)
local Logger = require(ReplicatedStorage.Shared.util.Logger)
local Net = require(ReplicatedStorage.Shared.net)
local Palette = require(ReplicatedStorage.Shared.config.Palette)
local Variants = require(ReplicatedStorage.Shared.config.Cocoons).Variants
local WorldLayout = require(ReplicatedStorage.Shared.config.WorldLayout)

local Crib = require(script.Parent.Crib) :: any
local Policy = require(script.Parent.Policy) :: any
local Session = require(script.Parent.Session) :: any
local Station = require(script.Parent.Station) :: any

local log = Logger.new("Crate")

local SIZE = 5
local HEIGHT = 3 -- the basket is lower than it is wide
local WIGGLE = 0.12 -- radians: the landed crate rocks this far while it waits for its bow

type Box = {
	Pod: any,
	Species: any,
	Variant: string?,
	Model: Model?,
	Body: Part?,
	Home: CFrame,
	Ready: boolean,
}

type Stock = { Quick: number, Big: number, Used: { [string]: number }, Base: CrateLineup.Stock }

local Crate = {}

local boxes: { [Player]: Box } = {}
local stocks: { [Player]: Stock } = {}
local rng = Random.new()

local function weld(a: BasePart, b: BasePart)
	local w = Instance.new("WeldConstraint")
	w.Part0, w.Part1 = a, b
	w.Parent = b
end

-- in front of the player when they stand in their pod, else the pod's crate spot
local function landing(player: Player, pod: any): CFrame
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	local frame: CFrame = pod.Frame
	local half = WorldLayout.Pods.Size / 2
	local limit = half - SIZE
	local inPod = false
	if root then
		local rel = frame:PointToObjectSpace(root.Position)
		inPod = math.abs(rel.X) <= half and math.abs(rel.Z) <= half and math.abs(rel.Y) < 12
	end
	local at = if root and inPod
		then root.Position + (root.CFrame.LookVector * Vector3.new(1, 0, 1)).Unit * Config.LandAhead
		else pod.CrateSpot.Position
	local rel = frame:PointToObjectSpace(at)
	local pos = frame
		* Vector3.new(
			math.clamp(rel.X, -limit, limit),
			HEIGHT / 2,
			math.clamp(rel.Z, -limit, limit)
		)
	local face = if root and inPod
		then Vector3.new(root.Position.X, pos.Y, root.Position.Z)
		else frame.Position
	if (face - pos).Magnitude < 0.1 then
		face = pos + frame.LookVector
	end
	return CFrame.lookAt(pos, Vector3.new(face.X, pos.Y, face.Z))
end

-- the basket: wicker sides, a rim, a carry handle, and a blanket in the rarity's colour with
-- a baby-shaped bump under it (D69: a basket, not a crate, so it reads as a delivery not a box)
local function build(b: Box, from: CFrame, colour: Color3)
	local m = Instance.new("Model")
	m.Name = "Crate"
	local body =
		Greybox.part(m, "Body", from, Vector3.new(SIZE, HEIGHT, SIZE), Palette.Core.ParcelKraft)
	body.Material = Enum.Material.Fabric
	local function add(
		name: string,
		offset: CFrame,
		size: Vector3,
		col: Color3,
		shape: Enum.PartType?
	)
		local p = Greybox.part(
			m,
			name,
			from * offset,
			size,
			col,
			{ Anchored = false, CanCollide = false }
		)
		if shape then
			p.Shape = shape
		end
		weld(body, p)
		return p
	end
	local rim = HEIGHT / 2 + 0.15
	add("Rim", CFrame.new(0, rim, SIZE / 2), Vector3.new(SIZE + 0.4, 0.4, 0.4), Palette.Core.Walnut)
	add(
		"Rim",
		CFrame.new(0, rim, -SIZE / 2),
		Vector3.new(SIZE + 0.4, 0.4, 0.4),
		Palette.Core.Walnut
	)
	add("Rim", CFrame.new(SIZE / 2, rim, 0), Vector3.new(0.4, 0.4, SIZE + 0.4), Palette.Core.Walnut)
	add(
		"Rim",
		CFrame.new(-SIZE / 2, rim, 0),
		Vector3.new(0.4, 0.4, SIZE + 0.4),
		Palette.Core.Walnut
	)
	-- carry handle: two posts and a bar across, over the blanket
	for _, side in { -1, 1 } do
		add(
			"Handle",
			CFrame.new(side * (SIZE / 2 - 0.1), rim + 1.4, 0),
			Vector3.new(0.35, 2.8, 0.35),
			Palette.Core.Walnut
		)
	end
	add("Handle", CFrame.new(0, rim + 2.8, 0), Vector3.new(SIZE, 0.35, 0.35), Palette.Core.Walnut)
	-- the blanket, draped a little over the rim, and the bump of the baby under it
	add("Blanket", CFrame.new(0, rim + 0.3, 0), Vector3.new(SIZE + 0.5, 0.35, SIZE + 0.5), colour)
	add(
		"Bump",
		CFrame.new(0, rim + 0.5, 0.4),
		Vector3.new(2.4, 2.4, 2.4),
		colour,
		Enum.PartType.Ball
	)
	m.PrimaryPart = body
	m.Parent = b.Pod.Folder
	b.Model, b.Body = m, body
end

-- After landing, the blanket flicks through the rarity colours, slowing down like a prize
-- wheel, and stops on the baby's rarity (D70). Yields until it stops. Everyone near sees it.
local CYCLE = { "Common", "Rare", "Epic", "Legendary", "Mythic" }
local function reveal(b: Box, rarity: string)
	local m = b.Model
	if m == nil then
		return
	end
	local cloth = {}
	for _, p in m:GetChildren() do
		if p.Name == "Blanket" or p.Name == "Bump" then
			table.insert(cloth, p)
		end
	end
	local final = table.find(CYCLE, rarity) or 1
	local i = rng:NextInteger(1, #CYCLE)
	local wait = 0.06
	-- spin fast, slow down, and make sure the last step lands on the real rarity
	while wait < 0.42 or i ~= final do
		i = i % #CYCLE + 1
		for _, p in cloth do
			p.Color = (Palette.Rarity :: any)[CYCLE[i]]
		end
		task.wait(wait)
		if m.Parent == nil then
			return
		end
		wait = math.min(wait * 1.16, 0.5)
	end
	Net.fireAllClients("Confetti", (b.Body :: Part).Position + Vector3.new(0, 3, 0))
end

-- ---------------------------------------------------------------- stock

local function refreshStock(player: Player)
	local now = os.time()
	local q, bg = CrateLineup.window(now, "Quick"), CrateLineup.window(now, "Big")
	local s = stocks[player]
	if s and s.Quick == q and s.Big == bg then
		return
	end
	local used = {}
	if s then
		-- a new Quick window resets the Quick shelf only; the Big shelf keeps its purchases
		for _, t in Config.Tiers do
			local same = if t.Shelf == "Big" then s.Big == bg else s.Quick == q
			if same then
				used[t.Id] = s.Used[t.Id]
			end
		end
	end
	s = { Quick = q, Big = bg, Used = used, Base = CrateLineup.stock(player.UserId, q, bg) }
	stocks[player] = s
	for _, t in Config.Tiers do
		local base = s.Base.Counts[t.Id]
		player:SetAttribute(
			"Stock_" .. t.Id,
			if base < 0 then -1 else math.max(0, base - (used[t.Id] or 0))
		)
	end
	player:SetAttribute("StockLucky", s.Base.Lucky)
end

local function remaining(player: Player, id: string): number
	local s = stocks[player]
	if s == nil then
		return 0
	end
	local base = s.Base.Counts[id] or 0
	return if base < 0 then math.huge else base - (s.Used[id] or 0)
end

-- ---------------------------------------------------------------- buy -> stork -> bow

local function refuse(player: Player, message: string)
	Net.fireClient("CrateOpened", player, { Message = message })
end

local function open(player: Player)
	local b = boxes[player]
	if b == nil or not b.Ready then
		return
	end
	boxes[player] = nil
	player:SetAttribute("CrateState", nil)
	local at = if b.Body then b.Body.Position else b.Home.Position
	if b.Model then
		b.Model:Destroy()
	end
	local species = b.Species
	Crib.add(player, b.Pod, species)
	Net.fireAllClients("Confetti", at + Vector3.new(0, 3, 0))
	-- jack-in-the-box: everyone sees the baby spring out of the lid (D66)
	Net.fireAllClients("CratePopped", at + Vector3.new(0, HEIGHT / 2, 0), species.Rarity)
	Net.fireClient("CrateOpened", player, {
		Rarity = species.Rarity,
		Name = species.Name,
		Variant = b.Variant,
	})
	if species.Rarity == "Mythic" then
		Net.fireAllClients("CrateOpened", {
			Message = player.DisplayName .. " got a MYTHIC " .. species.Name .. "!",
			Rarity = "Mythic",
		})
	end
end

local function buy(player: Player, id: any)
	if type(id) ~= "string" then
		return
	end
	local tier = Config.tier(id)
	local pod = Station.pod(player)
	local s = Session.get(player)
	if tier == nil or pod == nil or s == nil then
		return
	end
	-- paid random items (Tips can be boosted with Robux): fails closed until the policy says no
	if Policy.arePaidRandomItemsRestricted(player) then
		return refuse(player, "Baskets aren't available for your account")
	end
	refreshStock(player)
	if boxes[player] then
		return refuse(player, "Your stork is already on its way!")
	elseif remaining(player, id) <= 0 then
		return refuse(player, "Sold out! Wait for the restock")
	elseif #s.Crib >= Crib.SLOTS then
		return refuse(player, "Crib is full! Deliver a baby first")
	elseif s.Tips < tier.Price then
		return refuse(player, "Not enough Tips")
	end
	Session.addTips(player, -tier.Price)
	local st = stocks[player]
	st.Used[id] = (st.Used[id] or 0) + 1
	if st.Base.Counts[id] >= 0 then
		player:SetAttribute("Stock_" .. id, remaining(player, id))
	end

	local lucky = st.Base.Lucky
	local rarity = CrateLineup.roll(Config.odds(id, lucky), rng)
	local restock = CrateLineup.get(st.Quick)
	local species = CrateLineup.pick(restock, rarity, rng)
	local variant = nil
	local v = rng:NextNumber()
	if v < Variants.GoldenChance then
		variant = "Golden"
	elseif v < Variants.GoldenChance + Variants.ShinyChance then
		variant = "Shiny"
	end
	local home = landing(player, pod)
	local b: Box = { Pod = pod, Species = species, Variant = variant, Home = home, Ready = false }
	boxes[player] = b
	player:SetAttribute("CrateState", "incoming")
	local drop = home + Vector3.new(0, Config.FallHeight, 0)
	Net.fireClient("CrateIncoming", player, drop.Position, Config.ArriveSeconds)
	log:info("crate bought", {
		player = player.UserId,
		tier = id,
		lucky = lucky == id,
		rarity = species.Rarity,
		species = species.Id,
		variant = variant,
	})
	task.delay(Config.ArriveSeconds, function()
		if boxes[player] ~= b then
			return
		end
		build(b, drop, Palette.Core.CreamPaper)
		local tw = TweenService:Create(
			b.Body :: Part,
			TweenInfo.new(Config.FallSeconds, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
			{ CFrame = home }
		)
		tw:Play()
		tw.Completed:Connect(function()
			if boxes[player] ~= b or b.Body == nil then
				return
			end
			reveal(b, species.Rarity)
			if boxes[player] ~= b or b.Body == nil then
				return
			end
			b.Ready = true
			player:SetAttribute("CrateState", "ready")
			local prompt = Greybox.prompt(b.Body, "Pull the blanket", "Basket", Enum.KeyCode.E)
			prompt.MaxActivationDistance = 14
			prompt.RequiresLineOfSight = false
			prompt.Triggered:Connect(function(who)
				if who == player then
					open(player)
				end
			end)
		end)
	end)
end

-- landed baskets rock side to side, a little hop now and then, until the blanket is pulled
local function wiggle()
	local t = os.clock()
	for _, b in boxes do
		if b.Ready and b.Body then
			local rock = math.sin(t * 9) * WIGGLE * (0.6 + 0.4 * math.sin(t * 1.7))
			local hop = math.max(0, math.sin(t * 4.5)) ^ 6 * 0.5
			b.Body.CFrame = b.Home * CFrame.new(0, hop, 0) * CFrame.Angles(0, 0, rock)
		end
	end
end

function Crate.init()
	Net.listen("CrateBuy", buy)
	Players.PlayerRemoving:Connect(function(player)
		local b = boxes[player]
		if b and b.Model then
			b.Model:Destroy()
		end
		boxes[player] = nil
		stocks[player] = nil
	end)
end

function Crate.start()
	RunService.Heartbeat:Connect(wiggle)
	-- restock: re-roll each player's stock when a shelf's window turns over
	task.spawn(function()
		while true do
			for _, player in Players:GetPlayers() do
				refreshStock(player)
				player:SetAttribute("CratesRestricted", Policy.arePaidRandomItemsRestricted(player))
			end
			task.wait(1)
		end
	end)
end

return Crate
