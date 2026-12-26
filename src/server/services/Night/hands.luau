--!strict
-- Night/hands  (server)  Skullduggery
--
-- THE KNIFE AND THE REVOLVER every skeleton carries on the tour (the user, 2026-12-05: "the
-- skeletons can carry around a knife and a revolver, no problem"). The models: Night/weapons.
-- WORN, the same on everyone so nothing tells the murderer apart (the user, 2026-12-06: "they
-- should be on the hips of the people so that you can't tell who's it... the gun should maybe be on
-- the hip and the knife on the back"): both on the back, the revolver slanted across the shoulder
-- blades and the knife level across the small of the back below it since 2026-12-17 (an X the day
-- before, the knife half hidden behind the revolver; ON_BACK below; the revolver was on the right hip until 2026-12-07: at 1.3x its barrel hung through the
-- thigh, "the gun is just going through the characters legs... put it on the back"), both BARE, no
-- holster or sheath, so their skins show (the user, same day). Bots carry them too, lobby and tour.
-- DRAWN: services/Night says when, for everyone at once
-- (Hands.hold: "None", "Knife" in the blackout, "Revolver" in the vote); the weapon's weld moves
-- from the belt to the right hand. The arm is posed here, on the server, by the right shoulder's
-- C0, so every screen sees it: a stab is a quick jab forward; in the vote the revolver hangs at
-- the side (the user, 2026-12-10: "they can be holding the gun and have it to the side"), and at
-- the reveal the arm comes up, the barrel on whoever that skeleton voted for.

-- THE WEAPONS LIVE OUTSIDE THE BODY (the user, 2026-12-07: "Don't outline the guns with the colors
-- of the players even during selection. Just outline the players... it spoils the whole purpose of
-- the guns having skins"): a Highlight outlines everything inside the model it is on, so the
-- weapons sit in workspace.SkeletonArms (welded to the body all the same), and the body keeps an
-- ObjectValue "Arms" pointing at them (the shot's muzzle, the mirror's copy).

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Aim = require(ReplicatedStorage.Shared.util.Aim)
local Cosmetics = require(ReplicatedStorage.Shared.config.Cosmetics)
local Lamp = require(ReplicatedStorage.Shared.util.Lamp)
local Weapons = require(ReplicatedStorage.Shared.util.Weapons)

local Hands = {}

type Kit = {
	model: Model,
	shoulder: Motor6D?,
	c0: CFrame, -- the shoulder's own C0
	hand: BasePart,
	hips: BasePart,
	k: number,
	knife: Model,
	gun: Model,
	knifeModel: string?, -- the modelled weapon each one is (util/Weapons), nil: built from parts
	gunModel: string?,
	gunMid: Vector3,
	holder: Folder,
	stabbing: boolean,
	up: boolean, -- the revolver held out ahead (in the dark)
	lamp: Model?, -- in the left hand, on the tour
	left: Motor6D?, -- the left shoulder, and its own C0
	leftC0: CFrame,
}

local kits: { [Model]: Kit } = {}

-- the revolver's size against the hand it was measured on: 1.3 from 2026-12-07 ("the guns need to
-- be a bit bigger on the side because they're not visible as much"), 1.0 since the modelled one
-- came (2026-12-16: "adjust that revolver size. It's too big"), 0.9 the same day ("reduce your gun
-- size again by 10%"), then 15% under that ("Still a bit too big. Make sure to adjust it so when
-- they hold it, it's also realistic": one size, worn and held)
local GUN_SIZE = 0.765
-- the knife a smidge bigger (the user, 2026-12-07: "increase the size of the knife also by a smidge")
local KNIFE_SIZE = 1.15

-- WEAPON SKINS (config/Cosmetics.Knife / .Revolver; services/Wardrobe says whose is which): a skin
-- has a `model`, the modelled weapon it is (util/Weapons: WeaponModels "<Shape>_<Skin>"). `skinOf`
-- answers, for a body, its knife's and revolver's skins. Nobody's (a bot's, a skin not loaded yet)
-- is each kind's first, the basic one everybody has, so a bot carries what a new player carries.
type Skin = Cosmetics.Skin
local skinOf: ((Model) -> (Skin?, Skin?))? = nil

function Hands.skins(source: (Model) -> (Skin?, Skin?))
	skinOf = source
end

local function skins(model: Model): (Skin, Skin)
	local knife, gun = nil, nil
	if skinOf then
		knife, gun = skinOf(model)
	end
	return knife or (Cosmetics.Knife :: { Skin })[1], gun or (Cosmetics.Revolver :: { Skin })[1]
end

-- a weapon's middle, from its fist: the middle of the box round everything seen (a weapon built
-- from parts is only put together by its welds once it's in the world, so a part with a weld to the
-- fist is where the weld says)
local function middle(m: Model): Vector3
	local r = m:FindFirstChild("Root") :: BasePart
	local lo, hi = Vector3.one * math.huge, -Vector3.one * math.huge
	for _, p in m:GetDescendants() do
		if p:IsA("BasePart") and p ~= r and p.Transparency < 1 then
			local cf = r.CFrame:ToObjectSpace(p.CFrame)
			for _, w in p:GetChildren() do
				if w:IsA("Weld") and w.Part0 == r and w.Part1 == p then
					cf = w.C0 * w.C1:Inverse()
				end
			end
			for _, c in { -1, 1 } do
				for _, d in { -1, 1 } do
					for _, e in { -1, 1 } do
						local at = cf * (p.Size / 2 * Vector3.new(c, d, e))
						lo, hi = lo:Min(at), hi:Max(at)
					end
				end
			end
		end
	end
	return if lo.X <= hi.X then (lo + hi) / 2 else Vector3.zero
end

-- dress a body's weapons in its skins (its owner changed them): a skin of another model swaps the
-- weapon for that one, held where the old one was
function Hands.reskin(model: Model)
	local kit = kits[model]
	if kit == nil then
		return
	end
	local knife, gun = skins(model)
	local swapped = false
	if knife.model ~= kit.knifeModel then
		kit.knife:Destroy()
		kit.knife = Weapons.knife(kit.k * KNIFE_SIZE, knife.model)
		kit.knife.Parent = kit.holder
		kit.knifeModel = knife.model
		swapped = true
	end
	if gun.model ~= kit.gunModel then
		kit.gun:Destroy()
		kit.gun = Weapons.revolver(kit.k * GUN_SIZE, gun.model)
		kit.gun.Parent = kit.holder
		kit.gunModel = gun.model
		kit.gunMid = middle(kit.gun)
		swapped = true
	end
	if swapped then
		Hands.hold(model, (model:GetAttribute("Holding") or "None") :: string)
	end
end

local function armsFolder(): Folder
	local f = workspace:FindFirstChild("SkeletonArms")
	if f == nil then
		f = Instance.new("Folder")
		f.Name = "SkeletonArms"
		f.Parent = workspace
	end
	return f :: Folder
end

-- (the skeleton's hand at scale 1.6 is 0.877 long: everything was measured against that)
local HAND_LENGTH = 0.877

-- where each one is held, worn, in the space of the hand or the hips (studs at k = 1)
local IN_HAND = {
	-- the grip's middle in the fist, the barrel on along the hand
	Revolver = CFrame.new(0, -0.2, 0),
	-- the handle's middle in the fist, the blade on past it
	Knife = CFrame.new(0, -0.18, 0),
}
-- CROSSED IN AN X ON THE BACK (the user, 2026-12-16: "can you make them do like an X? I think that
-- would be cool on the back"; before that Dante's sword-and-pistols, then the revolver muzzle-down
-- at the small of the back). In the hips' space at k = 1 (the skeleton: the lower torso 1.07 tall,
-- the ribs' back at z 0.6, the shoulders' top at y 2.8, the legs below y -0.1). Both 35 degrees off
-- upright, mirrored, each one's middle (`middle`, measured on the weapon itself) on the spine at
-- y 1.9, so the X sits square whatever the skin: the Steel knife is 2.4 long, the revolver 2.0, the
-- knives built from parts about 1. ON_BACK/ON_BACK_GUN are where each one's middle goes.
-- THE KNIFE: LEVEL ACROSS THE SMALL OF THE BACK, below the revolver (the user, 2026-12-17: "the
-- knife, move it like have it be horizontal and move it towards like the hip bone, well below the
-- gun, so that it's also visible properly... just in that space between the ribs and the hip
-- bones"; till then the other stroke of the X, mostly hidden behind the revolver): its middle on the
-- spine at y 0.85, between the ribcage's foot and the pelvis's top (the revolver's muzzle comes
-- down to about 1.25), the handle out to the right (for the right hand), its flat against the back
local ON_BACK = CFrame.new(0, 0.85, 0.62)
	* CFrame.Angles(0, 0, math.rad(-90)) -- the handle out to the right, level
	* CFrame.Angles(0, math.rad(90), 0) -- the blade's flat against the back
-- THE REVOLVER the other way, over the knife where they cross: the grip up over the left shoulder,
-- the muzzle down to the right, the grip's butt (+Z) turned to the left (the user, 2026-12-16:
-- "turn the handle of the revolver facing left"; it pointed up and right till then), flat to the
-- back
-- (0.3 nearer the bones since 2026-12-17, the user: "the gun is just floating like too far back":
-- its near side was 0.3 to 0.6 off the ribs; now it rests on the shoulder blades)
local ON_BACK_GUN = CFrame.new(0, 1.9, 0.72)
	* CFrame.Angles(0, 0, math.rad(35)) -- the muzzle down to the right
	* CFrame.fromMatrix(Vector3.zero, Vector3.zAxis, Vector3.yAxis, -Vector3.xAxis)

-- WORN, THE KNIFE IS BIGGER (the user, 2026-12-17: "the knives on the back look great. Increase their
-- size by like 20%, just they're more visible, but make sure it doesn't overlap with the pistol"):
-- level across the small of the back it has the width to spare; in the hand it's as before
local BACK_GROW = 1.2

local function weld(m: Model, to: BasePart, c0: CFrame)
	local r = m:FindFirstChild("Root") :: BasePart
	local w = r:FindFirstChild("Hold") :: Weld?
	if w == nil then
		w = Instance.new("Weld")
		w.Name = "Hold"
		w.Part1 = r
		w.Parent = r
	end
	(w :: Weld).Part0 = to;
	(w :: Weld).C0 = c0
end

local function scaled(cf: CFrame, k: number): CFrame
	return CFrame.new(cf.Position * k) * cf.Rotation
end

-- arm the body: the knife and the revolver bare, crossed on the back
function Hands.give(model: Model)
	if kits[model] then
		return
	end
	local hand = model:FindFirstChild("RightHand") :: BasePart?
	local hips = model:FindFirstChild("LowerTorso") :: BasePart?
	local arm = model:FindFirstChild("RightUpperArm")
	local shoulder = arm and arm:FindFirstChild("RightShoulder") :: Motor6D?
	if hand == nil or hips == nil then
		return
	end
	local k = hand.Size.Y / HAND_LENGTH
	local holder = Instance.new("Folder")
	holder.Name = "Hands"
	local knifeSkin, gunSkin = skins(model)
	local knife = Weapons.knife(k * KNIFE_SIZE, knifeSkin.model)
	knife.Parent = holder
	local gun = Weapons.revolver(k * GUN_SIZE, gunSkin.model)
	gun.Parent = holder
	local kit: Kit = {
		model = model,
		shoulder = shoulder,
		c0 = if shoulder then shoulder.C0 else CFrame.identity,
		hand = hand,
		hips = hips,
		k = k,
		knife = knife,
		gun = gun,
		knifeModel = knifeSkin.model,
		gunModel = gunSkin.model,
		gunMid = middle(gun),
		holder = holder,
		stabbing = false,
		up = false,
		lamp = nil,
		left = nil,
		leftC0 = CFrame.identity,
	}
	kits[model] = kit
	Hands.reskin(model)
	Hands.hold(model, "None")
	holder.Name = model.Name
	holder.Parent = armsFolder()
	local ref = Instance.new("ObjectValue")
	ref.Name = "Arms"
	ref.Value = holder
	ref.Parent = model
	model.AncestryChanged:Connect(function(_, parent)
		if parent == nil and kits[model] == kit then
			kits[model] = nil
			holder:Destroy()
		end
	end)
end

-- "AimAt" (an ObjectValue: the guest aimed at) and the tag "Aiming" tell every screen to hold the arm
-- on them itself, each frame (controllers/Night/hands, shared/util/Aim)
local function aimAt(model: Model, who: Model?)
	local ref = model:FindFirstChild("AimAt") :: ObjectValue?
	if who == nil then
		if ref then
			ref:Destroy()
		end
		CollectionService:RemoveTag(model, "Aiming")
		return
	end
	if ref == nil then
		local made = Instance.new("ObjectValue")
		made.Name = "AimAt"
		made.Parent = model
		ref = made
	end
	(ref :: ObjectValue).Value = who
	CollectionService:AddTag(model, "Aiming")
end

-- THE LAMP (shared/util/Lamp), held out in the left hand for the whole tour (the user, 2026-12-26:
-- "people run around with the lamp"); controllers/Night/lamps hangs it straight and burns it
local LAMP_ARM = 42 -- degrees the arm is raised
function Hands.lamp(model: Model, on: boolean)
	local kit = kits[model]
	if kit == nil or (kit.lamp ~= nil) == on then
		return
	end
	if not on then
		(kit.lamp :: Model):Destroy()
		kit.lamp = nil
		if kit.left and kit.left.Parent then
			kit.left.C0 = kit.leftC0
		end
		return
	end
	local hand = model:FindFirstChild("LeftHand") :: BasePart?
	local arm = model:FindFirstChild("LeftUpperArm")
	local shoulder = arm and arm:FindFirstChild("LeftShoulder")
	if hand == nil or shoulder == nil or not shoulder:IsA("Motor6D") then
		return
	end
	kit.left, kit.leftC0 = shoulder, shoulder.C0
	shoulder.C0 = shoulder.C0 * CFrame.Angles(math.rad(LAMP_ARM), 0, 0)
	local made = Lamp.new(kit.k)
	local at = CFrame.new(0, -0.2 * kit.k, 0)
	weld(made.model, hand, at * CFrame.Angles(math.rad(-LAMP_ARM), 0, 0));
	(made.root:FindFirstChild("Hold") :: Weld):SetAttribute("At", at)
	kit.lamp = made.model
	made.model.Parent = kit.holder
	CollectionService:AddTag(made.model, "NightLamp")
end

function Hands.drop(model: Model)
	local kit = kits[model]
	if kit then
		Hands.lamp(model, false)
		kits[model] = nil
		aimAt(model, nil)
		if kit.shoulder then
			kit.shoulder.C0 = kit.c0
		end
		kit.holder:Destroy()
		local ref = model:FindFirstChild("Arms")
		if ref then
			ref:Destroy()
		end
	end
end

-- "None" (both worn), "Knife" or "Revolver" (that one in the right hand)
function Hands.hold(model: Model, what: string)
	local kit = kits[model]
	if kit == nil then
		return
	end
	-- a body gone mid-tour (its player left or reset) took its weapons with it: forget its kit
	if
		model.Parent == nil
		or kit.knife:FindFirstChild("Root") == nil
		or kit.gun:FindFirstChild("Root") == nil
	then
		kits[model] = nil
		return
	end
	model:SetAttribute("Holding", what)
	-- (a knife that plays in the hand, OBSIDIAN's flip, plays only while it's there:
	-- controllers/KnifeFlip)
	kit.knife:SetAttribute("Held", what == "Knife")
	-- (just thrown: back at once, or the one bare back as the lights come on is the murderer's)
	if what ~= "Knife" and kit.knife.Parent ~= kit.holder then
		kit.knife.Parent = kit.holder
	end
	-- (its size for where it goes: BACK_GROW on the back; its middle measured as it now is)
	local grow = if what == "Knife" then 1 else BACK_GROW
	local was = kit.knife:GetAttribute("Grown")
	was = if type(was) == "number" then was else 1
	if grow ~= was then
		kit.knife:ScaleTo(kit.knife:GetScale() * grow / was)
		kit.knife:SetAttribute("Grown", grow)
	end
	weld(
		kit.knife,
		if what == "Knife" then kit.hand else kit.hips,
		if what == "Knife"
			then scaled(IN_HAND.Knife, kit.k * KNIFE_SIZE)
			else scaled(ON_BACK, kit.k) * CFrame.new(-middle(kit.knife))
	)
	weld(
		kit.gun,
		if what == "Revolver" then kit.hand else kit.hips,
		if what == "Revolver"
			then scaled(IN_HAND.Revolver, kit.k * GUN_SIZE)
			else scaled(ON_BACK_GUN, kit.k) * CFrame.new(-kit.gunMid)
	)
	if what ~= "Revolver" then
		kit.up = false
		aimAt(model, nil)
		if kit.shoulder and not kit.stabbing then
			kit.shoulder.C0 = kit.c0
		end
	end
end

-- the shoulder's C0 that points the arm (which hangs along -Y) along `dir` (world)
local function pointing(kit: Kit, dir: Vector3): CFrame?
	local shoulder = kit.shoulder
	local torso = shoulder and shoulder.Part0
	if shoulder == nil or torso == nil or dir.Magnitude < 1e-3 then
		return nil
	end
	local d = torso.CFrame:VectorToObjectSpace(dir.Unit)
	local up = if math.abs(d.Y) > 0.98 then Vector3.zAxis else Vector3.yAxis
	local r = CFrame.lookAt(Vector3.zero, d, up) * CFrame.Angles(math.pi / 2, 0, 0)
	return CFrame.new(kit.c0.Position) * r
end

-- the arm at rest: hanging, or the revolver held out ahead (`up`)
local function rest(kit: Kit): CFrame
	return if kit.up then kit.c0 * CFrame.Angles(math.rad(78), 0, 0) else kit.c0
end

-- the same, reaching for it first: the arm goes back to the belt, the weapon comes into the hand,
-- and the arm comes back down (a draw, not a pop)
-- (`up`: held out ahead once it's drawn, the revolver in the dark)
function Hands.draw(model: Model, what: string, up: boolean?)
	local kit = kits[model]
	if kit == nil then
		return
	end
	kit.up = up == true
	local shoulder = kit.shoulder
	local torso = shoulder and shoulder.Part0 :: BasePart?
	if shoulder == nil or torso == nil or kit.stabbing then
		Hands.hold(model, what)
		return
	end
	-- back to where each one is worn: the revolver's grip over the left shoulder, the knife's handle
	-- at the right of the small of the back
	local reach = pointing(
		kit,
		if what == "Revolver"
			then torso.CFrame.LookVector * -0.5 + torso.CFrame.UpVector - torso.CFrame.RightVector * 0.15
			else torso.CFrame.LookVector * -0.6
				- torso.CFrame.UpVector * 0.5
				+ torso.CFrame.RightVector * 0.5
	)
	kit.stabbing = true -- (the arm is busy)
	task.spawn(function()
		if reach then
			shoulder.C0 = kit.c0:Lerp(reach, 0.5)
			task.wait(0.06)
			shoulder.C0 = reach
		end
		task.wait(0.1)
		kit.stabbing = false
		if kits[model] == kit then
			Hands.hold(model, what)
			if shoulder.Parent and reach then
				shoulder.C0 = reach:Lerp(rest(kit), 0.5)
				task.wait(0.06)
			end
			if shoulder.Parent and model:GetAttribute("Holding") == what and not kit.stabbing then
				shoulder.C0 = rest(kit)
			end
		end
	end)
end

-- THE BARREL ON THE CHEST, not the arm (the user, 2026-12-10: "the guns for the skeletons are
-- still pointing too high. It should point at the chest"). The revolver sits in the fist at an
-- angle to the arm, and the idle animation turns the shoulder, elbow and wrist a little more, so
-- the arm can't simply point at the mark. Worked out, not chased: where the barrel lies relative
-- to the shoulder's own frame (the animation's turn, the arm, the hand, the grip: none of it
-- depends on where the shoulder is posed) is measured, and the shoulder is turned so THAT line
-- runs from the muzzle to the mark.
-- (Chasing it, measuring the barrel after each pose and turning the arm by what was off, made the
-- arms judder up and down: the barrel read a pose behind, so every correction overshot the other
-- way; the user, 2026-12-10: "some of them are tweaking up and down". Measured in Studio: the arm
-- flipped between two angles every 0.05 s.)
local function aimC0(kit: Kit, at: Vector3): CFrame?
	local shoulder = kit.shoulder
	local torso = shoulder and shoulder.Part0 :: BasePart?
	local arm = shoulder and shoulder.Part1 :: BasePart?
	if shoulder == nil or torso == nil or arm == nil then
		return nil
	end
	local target = torso.CFrame:PointToObjectSpace(at)
	local pivot = kit.c0.Position
	local barrel = kit.gun:FindFirstChild("Barrel") :: BasePart?
	if barrel == nil or kit.model:GetAttribute("Holding") ~= "Revolver" then
		return pointing(kit, torso.CFrame:VectorToWorldSpace(target - pivot))
	end
	-- (worked out with the arm straight, as every screen works it out: shared/util/Aim)
	return Aim.c0(kit.model, pivot, at)
end

-- in the vote: the revolver's barrel on `at` (a world point: their chest), or, with nobody picked,
-- the arm hanging at the side, the revolver in hand pointing at the floor (the user, 2026-12-10:
-- "when I've not selected someone, you're having me do like point out, which doesn't look good")
function Hands.aim(model: Model, chest: BasePart?)
	local kit = kits[model]
	if kit == nil or kit.shoulder == nil or kit.stabbing then
		return
	end
	if chest == nil then
		aimAt(model, nil)
		kit.shoulder.C0 = kit.c0
		return
	end
	aimAt(model, chest.Parent :: Model)
	local at = chest.Position
	local c0 = aimC0(kit, at)
	if c0 then
		kit.shoulder.C0 = c0
	end
end

-- a jab forward with the knife (anyone can swing; only the murderer's kills)
function Hands.stab(model: Model)
	local kit = kits[model]
	if kit == nil or kit.shoulder == nil or kit.stabbing then
		return
	end
	kit.stabbing = true
	local torso = kit.shoulder.Part0 :: BasePart
	local back = pointing(
		kit,
		torso.CFrame.LookVector * 0.3 + torso.CFrame.UpVector * 0.9 + torso.CFrame.RightVector * 0.2
	)
	local out = pointing(kit, torso.CFrame.LookVector + torso.CFrame.UpVector * -0.1)
	task.spawn(function()
		if back then
			kit.shoulder.C0 = back
		end
		task.wait(0.1)
		if out and kit.shoulder.Parent then
			kit.shoulder.C0 = out
		end
		task.wait(0.22)
		if kit.shoulder.Parent then
			kit.shoulder.C0 = kit.c0
		end
		kit.stabbing = false
	end)
end

-- the knife leaves the hand: the arm of a stab, and the next knife there a moment later
function Hands.throw(model: Model)
	local kit = kits[model]
	if kit == nil then
		return
	end
	Hands.stab(model)
	local knife = kit.knife
	task.delay(0.1, function()
		-- (put away already: the dark's over)
		if kits[model] ~= kit or kit.knife ~= knife or model:GetAttribute("Holding") ~= "Knife" then
			return
		end
		knife.Parent = nil
		task.wait(0.6)
		if kits[model] == kit and kit.knife == knife then
			knife.Parent = kit.holder
		end
	end)
end

-- a shot: the arm on `dir`, a kick up, and back
function Hands.shoot(model: Model, dir: Vector3)
	local kit = kits[model]
	if kit == nil or kit.shoulder == nil or kit.stabbing then
		return
	end
	local on = pointing(kit, dir)
	if on == nil then
		return
	end
	kit.stabbing = true
	local shoulder = kit.shoulder :: Motor6D
	shoulder.C0 = on
	task.spawn(function()
		task.wait(0.07)
		if shoulder.Parent then
			shoulder.C0 = on * CFrame.Angles(math.rad(26), 0, 0)
		end
		task.wait(0.12)
		if shoulder.Parent then
			shoulder.C0 = on
		end
		task.wait(0.25)
		kit.stabbing = false
		if shoulder.Parent and kits[model] == kit then
			shoulder.C0 = rest(kit)
		end
	end)
end

-- the revolver's muzzle, for the shot's flash
function Hands.muzzle(model: Model): Vector3?
	local kit = kits[model]
	local barrel = kit and kit.gun:FindFirstChild("Barrel") :: BasePart?
	if barrel == nil then
		return nil
	end
	return (barrel.CFrame * CFrame.new(-barrel.Size.X / 2, 0, 0)).Position
end

function Hands.clear()
	for model in kits do
		Hands.drop(model)
	end
end

-- the server's own copy of each aiming arm held straight too (its animation turns the arm down
-- otherwise: measured 2026-12-10, every bot's arm 100 degrees off here while every screen had it
-- on the chest), so the server's bodies and every screen's agree
RunService.PreSimulation:Connect(function()
	for _, m in CollectionService:GetTagged("Aiming") do
		if m:IsA("Model") and kits[m] then
			local shoulder, elbow, wrist = Aim.parts(m)
			if shoulder and elbow and wrist then
				shoulder.Transform = CFrame.identity
				elbow.Transform = CFrame.identity
				wrist.Transform = CFrame.identity
			end
		end
	end
end)

return Hands
