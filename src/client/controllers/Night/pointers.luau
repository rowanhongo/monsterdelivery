--!strict
-- Night/pointers  (client)  Skullduggery
--
-- WHERE THE TASKS ARE (the user, 2026-12-24: "direct people where the tasks are on the boat or the
-- museum itself"): the minimap's own yellow "!" floating over each task still to do, a point under
-- it, seen through the walls. The nearest one you're facing is bigger, and the task itself glows.
--   * ONLY WHERE YOU'RE LOOKING. They were white triangles, and the ones out of view sat round the
--     screen's edges pointing the way to turn (the user, 2026-12-25: "very weird... they should only
--     show [when] I'm looking straight so I can see them. Or maybe... a different color or
--     highlighted better"). Which way to turn is the minimap's to say.
--   * Only for the living, with the lights on, and not while doing a task or in a meeting. The
--     murderer has them too, to fake with.
--   * Up close it goes: the task's own E is there. The glow stays.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Paper = require(script.Parent.paper)
local S = require(script.Parent.state)
local TaskMark = require(script.Parent.taskmark)

local Pointers = {}

local player = Players.LocalPlayer
local make = Paper.make

local SIZE = TaskMark.SIZE -- px across, at S.scale() 1
local REST = 0.66 -- the size of all but the nearest
local OVER = 0.6 -- studs over the task's top
local NEAR = 12 -- studs: closer than this it goes
local GLOW = 110 -- studs: further than this the task doesn't glow
local SIDE, TOP = 0.03, 0.24 -- of the screen: in from its sides, and down from its top (the HUD)

type Pointer = { mark: Frame, size: UIScale, tall: number } -- (tall: the task's, from its foot)

function Pointers.start()
	local gui = make("ScreenGui", {
		Name = "TaskPointers",
		ResetOnSpawn = false,
		IgnoreGuiInset = true,
		-- (as the camera counts its pixels, inside a phone's notch: Night/names)
		ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets,
		ClipToDeviceSafeArea = false,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
		DisplayOrder = 3,
		Enabled = false,
	}, player:WaitForChild("PlayerGui"))
	local glow = TaskMark.glow(gui)
	local all: { [Model]: Pointer } = {}

	local function pointer(m: Model): Pointer
		local box, size = m:GetBoundingBox()
		local mark = TaskMark.badge(gui)
		mark.Visible = false
		return {
			mark = mark,
			size = make("UIScale", {}, mark),
			tall = box.Position.Y + size.Y / 2 - m:GetPivot().Position.Y,
		}
	end

	local function up(): boolean
		return S.role ~= nil
			and not S.out
			and not S.busy
			and workspace:GetAttribute("NightPhase") == "Night"
			and workspace:GetAttribute("NightStage") == "roam"
	end

	RunService:BindToRenderStep("TourPointers", Enum.RenderPriority.Camera.Value + 4, function()
		local c = player.Character
		local root = c and c:FindFirstChild("HumanoidRootPart") :: BasePart?
		local cam = workspace.CurrentCamera
		local folder = workspace:FindFirstChild("NightTasks")
		local on = up() and root ~= nil and folder ~= nil
		gui.Enabled = on
		if not on or root == nil or folder == nil then
			glow.Enabled = false
			return
		end
		local screen = cam.ViewportSize
		local scale = math.max(S.scale(), 0.85) -- (a phone's words shrink more: Night/state)
		local away: { [Model]: number } = {}
		local order: { Model } = {}
		for _, m in folder:GetChildren() do
			if m:IsA("Model") and m:GetAttribute("Broken") == true then
				away[m] = (m:GetPivot().Position - root.Position).Magnitude
				table.insert(order, m)
			end
		end
		for m, p in all do
			if away[m] == nil then
				p.mark:Destroy()
				all[m] = nil
			end
		end
		table.sort(order, function(a, b)
			return away[a] < away[b]
		end)
		-- (nearest first: one that would sit on a nearer one's badge stays off)
		local first: Model? = nil
		local drawn: { Vector2 } = {}
		for _, m in order do
			local d = away[m]
			local p = all[m]
			if p == nil then
				p = pointer(m)
				all[m] = p
			end
			local foot = m:GetPivot().Position -- (a task's pivot is on the floor)
			local seen = cam:WorldToViewportPoint(foot + Vector3.new(0, p.tall / 2, 0))
			local inView = seen.Z > 0
				and seen.X > screen.X * SIDE
				and seen.X < screen.X * (1 - SIDE)
				and seen.Y > 0
				and seen.Y < screen.Y
			if inView and first == nil then
				first = m
			end
			local size = scale * (if m == first then 1 else REST)
			local at = cam:WorldToViewportPoint(foot + Vector3.new(0, p.tall + OVER, 0))
			-- (one right in front of you has its top off the screen: the badge stays under the HUD)
			local here = Vector2.new(at.X, math.max(at.Y, screen.Y * TOP))
			local clear = true
			for _, q in drawn do
				clear = clear and (q - here).Magnitude > SIZE * scale
			end
			local show = inView and clear and d > NEAR
			p.mark.Visible = show
			if show then
				table.insert(drawn, here)
				local bob = if m == first then math.sin(os.clock() * 5) * 4 * scale else 0
				p.size.Scale = size
				p.mark.Position = UDim2.fromOffset(here.X, here.Y + bob)
				p.mark.ZIndex = if m == first then 2 else 1
			end
		end
		glow.Enabled = first ~= nil and away[first] < GLOW
		if glow.Adornee ~= first then
			glow.Adornee = first
		end
	end)
end

return Pointers
