--!strict
-- Night/aimcam  (client)  Skullduggery
--
-- THE VIEW WHILE A WEAPON'S OUT (the user, 2026-12-27: "it should be at least behind me perfectly... it's
-- very easy to miss the shots"): the camera squarely behind you, looking over your skull, and the ring in the
-- middle of the screen. The ring's line passes through one point just above your head (`AimCam.pivot`), and
-- the server fires from that same point (services/Night/darkfight), so a shot goes where the ring is, near
-- or far, even when a wall pulls the camera in. A mouse is held to the middle and turns the view; a
-- thumb and a stick turn it as ever: this only moves Roblox's own camera (after it, each frame), and
-- turns you to face the way it looks.

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Config = require(ReplicatedStorage.Shared.config.Night)
local Device = require(ReplicatedStorage.Shared.util.Device)
local ThirdPerson = require(script.Parent.Parent.ThirdPerson)
local Cursor = require(script.Parent.Parent.Parent.ui.Cursor)

local AimCam = {}

local BACK = 9 -- studs behind that point
local EASE = 0.25 -- seconds to get there, and back

local player = Players.LocalPlayer
local wants: { [string]: boolean } = {}
local on, locked = false, false
local k = 0
local turning: { target: Vector3, from: CFrame, at: number, seconds: number }? = nil

local function root(): BasePart?
	local c = player.Character
	return c and c:FindFirstChild("HumanoidRootPart") :: BasePart?
end

-- what no aim is stopped by: everybody's bones
function AimCam.bodies(): { Instance }
	local out: { Instance } = {}
	for _, p in Players:GetPlayers() do
		if p.Character then
			table.insert(out, p.Character)
		end
	end
	for _, name in { "NightBots", "NightBodies", "PracticeActors", "SkeletonArms", "Curator" } do
		local x = workspace:FindFirstChild(name)
		if x then
			table.insert(out, x)
		end
	end
	return out
end

local rays = RaycastParams.new()
rays.FilterType = Enum.RaycastFilterType.Exclude
rays.RespectCanCollide = true

-- where a shot starts (under a low ceiling, as high as there's room; the server does the same)
function AimCam.pivot(): Vector3?
	local r = root()
	if r == nil then
		return nil
	end
	rays.FilterDescendantsInstances = AimCam.bodies()
	local up = Config.Guns.eye
	local hit = workspace:Raycast(r.Position, Vector3.new(0, up, 0), rays)
	return r.Position + Vector3.new(0, if hit then math.max(hit.Distance - 0.3, 1) else up, 0)
end

-- `who` wants it, or not any more
function AimCam.want(who: string, yes: boolean)
	wants[who] = if yes then true else nil
end

function AimCam.on(): boolean
	return on
end

-- look at `target` over `seconds` (the tutorial)
function AimCam.turn(target: Vector3, seconds: number)
	turning = {
		target = target,
		from = workspace.CurrentCamera.CFrame.Rotation,
		at = os.clock(),
		seconds = seconds,
	}
end

local function autoRotate(yes: boolean)
	local h = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	if h then
		h.AutoRotate = yes
	end
end

function AimCam.start()
	RunService:BindToRenderStep("AimCam", Enum.RenderPriority.Camera.Value + 2, function(dt: number)
		local r = root()
		local yes = next(wants) ~= nil and r ~= nil and player:GetAttribute("InSafe") == nil
		if yes ~= on then
			on = yes
			autoRotate(not on)
			if not on and turning then
				turning = nil
				workspace.CurrentCamera.CameraType = Enum.CameraType.Custom
			end
		end
		-- the mouse: held in the middle, unless something needs its pointer
		local hold = on
			and Device.mode() == "Keys"
			and not Cursor.needed()
			and not GuiService.MenuIsOpen
		if hold then
			UserInputService.MouseBehavior = Enum.MouseBehavior.LockCenter
			UserInputService.MouseIconEnabled = false
		elseif locked then
			UserInputService.MouseBehavior = Enum.MouseBehavior.Default
			UserInputService.MouseIconEnabled = true
		end
		locked = hold
		k = math.clamp(k + (if on then dt else -dt) / EASE, 0, 1)
		local cam = workspace.CurrentCamera
		local t = turning
		if k <= 0 or r == nil or (cam.CameraType ~= Enum.CameraType.Custom and t == nil) then
			return
		end
		local pivot = AimCam.pivot()
		if pivot == nil then
			return
		end
		local look = cam.CFrame.Rotation
		-- (Roblox's camera puts back any turn it didn't make itself, unless it's stopped for it)
		if t then
			local u = math.min((os.clock() - t.at) / t.seconds, 1)
			look = t.from:Lerp(CFrame.lookAt(pivot, t.target).Rotation, u * u * (3 - 2 * u))
			cam.CameraType = if u < 1 then Enum.CameraType.Scriptable else Enum.CameraType.Custom
			if u >= 1 then
				turning = nil
			end
		end
		local at = ThirdPerson.clear(pivot, pivot - look.LookVector * BACK)
		local e = k * k * (3 - 2 * k)
		cam.CFrame = look + cam.CFrame.Position:Lerp(at, e)
		if on and not r.Anchored then
			local flat = look.LookVector * Vector3.new(1, 0, 1)
			if flat.Magnitude > 0.05 then
				r.CFrame = CFrame.lookAlong(r.Position, flat)
			end
		end
	end)
end

return AimCam
