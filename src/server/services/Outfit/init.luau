--!strict
-- Outfit  (server service)  Skullduggery
--
-- OWNS: dressing each skeleton in its player's own hats, shirts and jackets, and nothing
--   else (the user, 2026-11-24: "it would be funny if the skeletons wore the shirts, jackets
--   and hats of players ... but only those").
-- HOW: read the player's avatar (GetHumanoidDescriptionFromUserId), keep only those
--   accessories, and have Roblox build them on a stock R15 body
--   (CreateHumanoidModelFromDescription). Then, on the skeleton:
--   * 3D (layered) tops fit any avatar the way Roblox fits them to every body: each body part
--     carries an invisible CAGE (a WrapTarget, made from Roblox's template), and the garment's
--     own cage (WrapLayer) is stretched onto it. Bones have no cage, so the skeleton gets the
--     stock body's parts as invisible, welded copies, scaled up to the skeleton's height and
--     lined up joint to joint with its bones:
--     every player's shirt or jacket then wraps a body-shaped space around the bones (checked
--     in Play, 2026-11-24). Roblox attaches and fits it (AddAccessory).
--   * Hats sit on the skull the way they sit on a stock head: same place in the head's
--     space, with the head's shape squeezed to the skull's, welded under our own names so
--     Roblox never re-places it.
--   Classic 2D shirts are a picture painted onto a body's UV template (most custom avatars
--   don't support them either); bones aren't mapped that way, so they're left out.
-- Avatars are fetched once per player per server and the accessories cached.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Logger = require(ReplicatedStorage.Shared.util.Logger)

local log = Logger.new("Outfit")

-- what a skeleton may wear: hats, and 3D tops
local WEAR: { [Enum.AccessoryType]: boolean } = {
	[Enum.AccessoryType.Hat] = true,
	[Enum.AccessoryType.Shirt] = true,
	[Enum.AccessoryType.TShirt] = true,
	[Enum.AccessoryType.Sweater] = true,
	[Enum.AccessoryType.Jacket] = true,
}

-- how thick an arm cage is, against the skeleton-scaled stock arm (sleeve slimness)
local ARM_THIN = 0.6
-- how long a forearm cage is, against the skeleton-scaled stock forearm (sleeve length)
local FOREARM_SLEEVE = 0.55

local Outfit = {}

type Kit = { model: Model, accessories: { Accessory } }

local kits: { [number]: Kit | false } = {} -- userId -> the stock-body model, or false if none

local function fetch(userId: number): Kit | false
	local cached = kits[userId]
	if cached ~= nil then
		return cached
	end
	kits[userId] = false
	if userId <= 0 then
		return false -- Studio test players have no avatar
	end
	local ok, desc = pcall(Players.GetHumanoidDescriptionFromUserId, Players, userId)
	if not ok or desc == nil then
		log:warn("no avatar", { user = userId, err = tostring(desc) })
		return false
	end
	local keep = {}
	for _, a in desc:GetAccessories(true) do
		if WEAR[a.AccessoryType] then
			table.insert(keep, a)
		end
	end
	if #keep == 0 then
		return false
	end
	local only = Instance.new("HumanoidDescription")
	only:SetAccessories(keep, true)
	local built, model = pcall(Players.CreateHumanoidModelFromDescription, Players, only, Enum.HumanoidRigType.R15)
	if not built or model == nil then
		log:warn("could not build the avatar's items", { user = userId, err = tostring(model) })
		return false
	end
	local list: { Accessory } = {}
	for _, c in model:GetChildren() do
		if c:IsA("Accessory") then
			table.insert(list, c)
		end
	end
	local kit: Kit = { model = model, accessories = list }
	kits[userId] = kit
	log:info("avatar items", { user = userId, count = #list })
	return kit
end

-- the stock body part an attachment hangs on, by name
local function stockAttachment(model: Model, name: string): Attachment?
	for _, d in model:GetDescendants() do
		if d:IsA("Attachment") and d.Name == name and d.Parent and d.Parent.Parent == model then
			return d
		end
	end
	return nil
end

-- height from the feet to the top of the head
local function bodyHeight(model: Model): number?
	local head = model:FindFirstChild("Head") :: BasePart?
	local root = model:FindFirstChild("HumanoidRootPart") :: BasePart?
	local humanoid = model:FindFirstChildOfClass("Humanoid")
	if head == nil or root == nil or humanoid == nil then
		return nil
	end
	local feet = root.Position.Y - root.Size.Y / 2 - humanoid.HipHeight
	return head.Position.Y + head.Size.Y / 2 - feet
end

-- the joint that holds a bone to its parent
local function jointOf(character: Model, bone: BasePart): Motor6D?
	for _, d in character:GetDescendants() do
		if d:IsA("Motor6D") and d.Part1 == bone then
			return d
		end
	end
	return nil
end

-- invisible copies of the stock body's caged parts, scaled to the skeleton and welded to its
-- bones, so layered clothing has a body to wrap (once per character)
local function addCages(character: Model, kit: Kit)
	if character:FindFirstChild("UpperTorsoCage") then
		return
	end
	local mine, stock = bodyHeight(character), bodyHeight(kit.model)
	local k = if mine and stock then mine / stock else 1.5
	for _, part in kit.model:GetChildren() do
		local bone = character:FindFirstChild(part.Name)
		if
			part:IsA("MeshPart")
			and part.Name ~= "Head"
			and part:FindFirstChildWhichIsA("WrapTarget")
			and bone
			and bone:IsA("BasePart")
		then
			-- arms are bones, not limbs: their cages keep the full length but are thinner, so
			-- sleeves hang slim instead of puffed out round a stock arm's thickness
			local limb = string.find(part.Name, "Arm") ~= nil or string.find(part.Name, "Hand") ~= nil
			local kv = if limb then Vector3.new(k * ARM_THIN, k, k * ARM_THIN) else Vector3.one * k
			-- forearm cages are shorter (hung from the elbow), so a sleeve ends partway down
			-- the forearm and the bony wrist and hand always show (the user, 2026-11-24: in
			-- first person a swinging arm showed only sleeve, never the hand)
			if string.find(part.Name, "LowerArm") then
				kv = Vector3.new(kv.X, kv.Y * FOREARM_SLEEVE, kv.Z)
			end
			local cage = part:Clone()
			for _, d in cage:GetChildren() do
				if d:IsA("Attachment") then
					d.CFrame = CFrame.new(d.Position * kv) * d.CFrame.Rotation -- where clothes hook on
				elseif not d:IsA("WrapTarget") then
					d:Destroy()
				end
			end
			cage.Name = part.Name .. "Cage"
			cage.Size = part.Size * kv
			cage.Transparency = 1
			cage.CanCollide = false
			cage.CanQuery = false
			cage.CanTouch = false
			cage.Massless = true
			cage.Anchored = false
			-- line the cage up joint to joint, not centre to centre: its joint to its parent
			-- (shoulder, elbow, wrist...) on the skeleton's same joint, so a sleeve goes where
			-- the arm bone is (centre to centre left the sleeves out where a stock arm hangs)
			local offset = CFrame.new()
			local ourJoint = jointOf(character, bone)
			local theirs = part:FindFirstChildWhichIsA("Motor6D")
			if ourJoint and theirs then
				offset = ourJoint.C1 * CFrame.new(theirs.C1.Position * kv):Inverse()
			end
			cage.CFrame = bone.CFrame * offset
			local weld = Instance.new("Weld")
			weld.Part0 = bone
			weld.Part1 = cage
			weld.C0 = offset
			weld.Parent = cage
			cage.Parent = character
		end
	end
end

-- a hat on the skull: placed where it sits on a stock head, with the head's shape squeezed to
-- the skull's (per axis), so it sits down over the skull instead of perching on top
local function wearHat(character: Model, kit: Kit, acc: Accessory, handle: BasePart, hook: Attachment)
	local stock = stockAttachment(kit.model, hook.Name)
	local stockPart = stock and stock.Parent :: BasePart?
	local bone = stockPart and character:FindFirstChild(stockPart.Name) :: BasePart?
	if stock == nil or stockPart == nil or bone == nil then
		acc:Destroy()
		return
	end
	local ratio = bone.Size / stockPart.Size
	-- the hat in the stock head's space: the head's hat point, less the hat's own hook
	local sit = stock.CFrame * hook.CFrame:Inverse()
	local place = CFrame.new(sit.Position * ratio) * sit.Rotation
	for _, d in handle:GetDescendants() do
		if
			d:IsA("JointInstance") -- the joint to the stock body it was built on
			or d:IsA("Constraint")
			or (d:IsA("Vector3Value") and (d.Name == "OriginalSize" or d.Name == "OriginalPosition"))
		then
			d:Destroy()
		end
	end
	-- renamed, so Roblox never auto-attaches it to the skull's own hat point and re-places it
	hook.Name = "OutfitItem_" .. hook.Name
	handle.Size = handle.Size * ratio
	local weld = Instance.new("Weld")
	weld.Name = "OutfitWeld"
	weld.Part0 = bone
	weld.Part1 = handle
	weld.C0 = place
	weld.Parent = handle
	acc.Parent = character
end

local function wear(character: Model, kit: Kit)
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if humanoid == nil then
		return
	end
	for _, template in kit.accessories do
		local acc = template:Clone()
		local handle = acc:FindFirstChild("Handle") :: BasePart?
		local hook = handle and handle:FindFirstChildWhichIsA("Attachment")
		if handle == nil then
			acc:Destroy()
			continue
		end
		handle.CanCollide = false
		handle.CanQuery = false
		handle.Massless = true
		if handle:FindFirstChildWhichIsA("WrapLayer") then
			addCages(character, kit)
			for _, d in handle:GetDescendants() do
				if d:IsA("JointInstance") or d:IsA("Constraint") then
					d:Destroy() -- the joint to the stock body it was built on
				end
			end
			humanoid:AddAccessory(acc)
		elseif hook then
			wearHat(character, kit, acc, handle, hook)
		else
			acc:Destroy()
		end
	end
end

-- dress any skeleton in the hats and tops of any Roblox user (players on spawn; also usable
-- for skeletons that aren't players). Yields while the avatar loads.
function Outfit.dress(character: Model, userId: number)
	local kit = fetch(userId)
	if kit and character.Parent then
		wear(character, kit)
	end
end

local function dress(player: Player, character: Model)
	Outfit.dress(character, player.UserId)
end

function Outfit.init() end

function Outfit.start()
	local function watch(player: Player)
		player.CharacterAdded:Connect(function(character)
			character:WaitForChild("Humanoid", 10)
			task.spawn(dress, player, character)
		end)
		if player.Character then
			task.spawn(dress, player, player.Character)
		end
	end
	for _, p in Players:GetPlayers() do
		watch(p)
	end
	Players.PlayerAdded:Connect(watch)
	Players.PlayerRemoving:Connect(function(player)
		local kit = kits[player.UserId]
		if kit then
			kit.model:Destroy()
		end
		kits[player.UserId] = nil
	end)
end

return Outfit
