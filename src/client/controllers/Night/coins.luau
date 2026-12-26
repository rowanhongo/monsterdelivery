--!strict
-- Night/coins  (client)  Skullduggery
--
-- YOUR OWN FLOATING DOUBLOONS in each room (services/Night/coins deals them, only to you; the
-- user, 2026-12-07: "everyone sees their own... one coin is just one coin"). Each is the game's
-- doubloon (the user's model, its mesh and texture), standing on edge a little off the floor,
-- spinning and bobbing, with a soft gold glow so it reads in a dim room, and A SHINE (the
-- fifteenth pass, 2026-12-07; the user: "Even in the map, the coin should get a bit of a shine"):
-- every so often it flashes bright as it turns and a white star winks on its rim, each coin in its
-- own time. Walk into one: it pops up
-- and away with the coin chime, the server pays one doubloon. Only while you're on the tour and
-- alive (a ghost has no pockets).
-- WHILE THE EVENT IS ON some of them are CANDY CANES (`data.canes`: which): the same bob and pop,
-- drawn by the user's model (a Model "CandyCane" in ReplicatedStorage) or, till there is one, the
-- drawn cane (ui/Cane) facing you.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Config = require(ReplicatedStorage.Shared.config.Night)
local Net = require(ReplicatedStorage.Shared.net)
local UiSound = require(ReplicatedStorage.Shared.util.UiSound)
local Cane = require(script.Parent.Parent.Parent.ui.Cane)
local S = require(script.Parent.state)

local Coins = {}

local player = Players.LocalPlayer

-- the doubloon (the user's model: a MeshPart 2.03 across, lying flat)
local MESH = "rbxassetid://74135454623472"
local TEXTURE = "rbxassetid://138974986179618"
local SIZE = 1.05 -- of its own size: 2.1 studs across (was 0.8; the user, 2026-12-07: bigger)
local GOLD = Color3.fromHex("#FFC94A")
local SPIN = 2.6 -- radians a second
local BOB = 0.25 -- studs up and down
-- LIT LIKE THE WEAPONS (the user, 2026-12-16: "you see how we added the light to the gun and knife
-- model so they look good. The coins also look very flat. So if the darkness wasn't affecting them
-- too"): the mesh's colour past white (util/Weapons' VertexColor glow), so the dark room doesn't
-- dull it; the shine flashes on top of that
local COIN_GLOW = 1.8
local SHINE = 0.9
local LIT = 90 -- studs from the camera: past it a coin keeps still, unlit (40 of them on a phone)

type Coin = {
	part: BasePart,
	mesh: SpecialMesh,
	star: UIScale,
	glow: PointLight?,
	at: Vector3,
	phase: number,
	taken: boolean,
	cane: Model?, -- a candy cane's own model, carried by its (unseen) part
}

-- how bright a coin's shine is at `t`: a short flash about every 3 s
local function shine(t: number, phase: number): number
	return math.max(0, math.sin(t * 1.9 + phase * 2.3)) ^ 14
end

function Coins.start()
	local folder = Instance.new("Folder")
	folder.Name = "MyCoins"
	folder.Parent = workspace
	local coins: { [number]: Coin } = {}

	local function clear()
		for _, c in coins do
			c.part:Destroy()
		end
		table.clear(coins)
	end

	local function make(at: Vector3, k: number): (BasePart, SpecialMesh, UIScale)
		local p = Instance.new("Part")
		p.Name = "Coin"
		p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch = true, false, false, false
		p.CastShadow = false
		p.Size = Vector3.new(2.03, 0.37, 2.03) * SIZE
		p.Transparency = 0
		p.Color = GOLD
		local mesh = Instance.new("SpecialMesh")
		mesh.MeshType = Enum.MeshType.FileMesh
		mesh.MeshId = MESH
		mesh.TextureId = TEXTURE
		mesh.Scale = Vector3.one * SIZE
		mesh.VertexColor = Vector3.one * COIN_GLOW
		mesh.Parent = p
		local glow = Instance.new("PointLight")
		glow.Color = GOLD
		glow.Range = 6
		glow.Brightness = 0.8
		glow.Shadows = false
		glow.Parent = p
		-- the star that winks on its rim (on a billboard, a little toward the camera so the coin's
		-- face never hides it)
		local bb = Instance.new("BillboardGui")
		bb.Name = "Shine"
		bb.Size = UDim2.fromScale(1.5, 1.5)
		bb.StudsOffset = Vector3.new(0.55, 0.6, 1.2)
		bb.LightInfluence = 0
		bb.MaxDistance = 90
		bb.Adornee = p
		local star = Instance.new("Frame")
		star.AnchorPoint = Vector2.new(0.5, 0.5)
		star.Position = UDim2.fromScale(0.5, 0.5)
		star.Size = UDim2.fromScale(1, 1)
		star.BackgroundTransparency = 1
		star.Parent = bb
		local wink = Instance.new("UIScale")
		wink.Scale = 0
		wink.Parent = star
		for _, ray in { { 0.12, 1, 0 }, { 1, 0.12, 0 }, { 0.08, 0.55, 45 }, { 0.08, 0.55, -45 } } do
			local f = Instance.new("Frame")
			f.AnchorPoint = Vector2.new(0.5, 0.5)
			f.Position = UDim2.fromScale(0.5, 0.5)
			f.Size = UDim2.fromScale(ray[1], ray[2])
			f.Rotation = ray[3]
			f.BackgroundColor3 = Color3.new(1, 1, 1)
			f.BorderSizePixel = 0
			local round = Instance.new("UICorner")
			round.CornerRadius = UDim.new(1, 0)
			round.Parent = f
			f.Parent = star
		end
		bb.Parent = p
		p.CFrame = CFrame.new(at)
		p.Parent = folder
		local _ = k
		return p, mesh, wink
	end

	-- a candy cane in place of the doubloon: the same part, unseen, carrying it
	local function sweeten(p: BasePart, mesh: SpecialMesh): Model?
		mesh.TextureId = ""
		mesh.MeshId = ""
		p.Transparency = 1
		local glow = p:FindFirstChildOfClass("PointLight")
		if glow then
			glow.Color = Color3.fromHex("#FFB9B0")
		end
		local template = ReplicatedStorage:FindFirstChild("CandyCane")
		if template and template:IsA("Model") then
			local m = template:Clone()
			for _, d in m:GetDescendants() do
				if d:IsA("BasePart") then
					d.Anchored, d.CanCollide, d.CanQuery, d.CanTouch = true, false, false, false
				end
			end
			m:PivotTo(p.CFrame)
			m.Parent = p
			return m
		end
		local bb = Instance.new("BillboardGui")
		bb.Name = "Cane"
		bb.Size = UDim2.fromScale(2.6, 2.6)
		bb.LightInfluence = 0
		bb.MaxDistance = 90
		bb.Adornee = p
		Cane.icon(bb, { Size = UDim2.fromScale(1, 1) })
		bb.Parent = p
		return nil
	end

	local function take(k: number, c: Coin)
		c.taken = true
		Net.fire("NightCoin", k)
		UiSound.play(UiSound.COIN, 0.6)
		local p = c.part
		local up = p.CFrame + Vector3.new(0, 3, 0)
		TweenService
			:Create(p, TweenInfo.new(0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
				CFrame = up,
				Size = p.Size * 0.2,
				Transparency = 1,
			})
			:Play()
		TweenService:Create(c.mesh, TweenInfo.new(0.3), { Scale = Vector3.one * SIZE * 0.2 }):Play()
		c.star.Scale = 0
		if c.cane then
			c.cane:Destroy()
		end
		local flat = p:FindFirstChild("Cane") :: BillboardGui?
		if flat then
			TweenService:Create(flat, TweenInfo.new(0.3), { Size = UDim2.fromScale(0, 0) }):Play()
		end
		task.delay(0.35, function()
			p:Destroy()
		end)
	end

	S.changed:Connect(function(what: string, kind: any, data: any)
		if what == "reset" or what == "out" then
			clear()
		elseif what == "event" and kind == "coins" and type(data) == "table" then
			clear()
			local canes = if type(data.canes) == "table" then data.canes else {}
			if type(data.list) == "table" then
				for k, at in data.list do
					if typeof(at) == "Vector3" then
						local part, mesh, star = make(at, k)
						coins[k] = {
							part = part,
							mesh = mesh,
							star = star,
							glow = part:FindFirstChildOfClass("PointLight"),
							at = at,
							phase = k * 1.7,
							taken = false,
							cane = if table.find(canes, k) then sweeten(part, mesh) else nil,
						}
					end
				end
			end
		end
	end)

	RunService.RenderStepped:Connect(function()
		if next(coins) == nil then
			return
		end
		local t = os.clock()
		local char = player.Character
		local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
		local alive = S.role ~= nil and not S.out
		local eye = workspace.CurrentCamera.CFrame.Position
		for k, c in coins do
			local close = (c.at - eye).Magnitude < LIT
			if c.glow and c.glow.Enabled ~= close then
				c.glow.Enabled = close
			end
			if not c.taken and close then
				local y = math.sin(t * 2 + c.phase) * BOB
				-- on its edge, spinning round the up axis
				c.part.CFrame = CFrame.new(c.at + Vector3.new(0, y, 0))
					* CFrame.Angles(0, t * SPIN + c.phase, 0)
					* CFrame.Angles(math.pi / 2, 0, 0)
				if c.cane then
					c.cane:PivotTo(
						CFrame.new(c.at + Vector3.new(0, y, 0))
							* CFrame.Angles(0, t * SPIN + c.phase, 0)
					)
				end
				-- its shine: brighter for a moment (the texture lit past white), the star out
				local s = shine(t, c.phase)
				c.mesh.VertexColor = Vector3.one * (COIN_GLOW + SHINE * s)
				c.star.Scale = s
				if alive and root then
					local d = root.Position - c.at
					-- (level distance, and the body's height round the coin's)
					if
						Vector3.new(d.X, 0, d.Z).Magnitude <= Config.Coins.touch
						and math.abs(d.Y) < 5
					then
						take(k, c)
					end
				end
			end
		end
	end)
end

return Coins
