--!strict
-- MuseumLighting  (client controller)
--
-- OWNS: the Bone Museum's look on this screen: the night look, or the day map's
--   (MuseumLayout.MapMode, DayLighting) over it. While the camera is inside the museum
--   the Lighting properties and the Sky service's effects switch to MuseumLayout.Lighting /
--   LightingEffects (matched in Play against the Blender renders, the user 2026-11-24); on the
--   way out the values the game had before are put back, so Monster Delivery keeps its
--   daylight. Nothing else lights the rooms: their lamps glow but cast no light (services/Museum).

local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Logger = require(ReplicatedStorage.Shared.util.Logger)
local Layout = require(ReplicatedStorage.Shared.config.MuseumLayout)
local LobbyLayout = require(ReplicatedStorage.Shared.config.LobbyLayout)
local YachtLayout = require(ReplicatedStorage.Shared.config.YachtLayout)

local log = Logger.new("MuseumLighting")

local CHECK_EVERY = 0.25
local FADE = TweenInfo.new(0.6, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)

-- the museum's box: the plan's footprint, from just under its floor to above its roofs
local S = Layout.Scale
local LO = Layout.Origin + Vector3.new(0, -10, 0)
local HI = Layout.Origin + Vector3.new(680 * S, 80, 480 * S)

-- the yacht (map 2, config/YachtLayout): the ship and the sea round it

local MuseumLighting = {}

local saved: { [Instance]: { [string]: any } }? = nil

-- the lobby courtyard and its hall: the night look with the day brightness over it
-- (LobbyLayout.DayBright; the user, 2026-11-25: "the lobby can be a bit brighter. Use the day
-- brightness that we have")
local LOBBY_LO = LobbyLayout.Centre + LobbyLayout.Extent.min
local LOBBY_HI = LobbyLayout.Centre + LobbyLayout.Extent.max

local function inBox(p: Vector3, lo: Vector3, hi: Vector3): boolean
	return p.X >= lo.X
		and p.X <= hi.X
		and p.Y >= lo.Y
		and p.Y <= hi.Y
		and p.Z >= lo.Z
		and p.Z <= hi.Z
end

local function inMuseum(p: Vector3): boolean
	return p.X >= LO.X
		and p.X <= HI.X
		and p.Y >= LO.Y
		and p.Y <= HI.Y
		and p.Z >= LO.Z
		and p.Z <= HI.Z
end

-- which look the camera is in: "museum", "lobby", or nil (Monster Delivery's own). A screen
-- may pin one with the player attribute "LookZone": the arrival's run starts outside the lobby's
-- box, and it was daylight till the camera crossed in (controllers/Arrival; the user, 2026-12-10:
-- "when I'm far away, like when I start the run, it's light")
local function zoneAt(p: Vector3): string?
	local pinned = Players.LocalPlayer:GetAttribute("LookZone")
	if type(pinned) == "string" then
		return pinned
	end
	if inMuseum(p) then
		return "museum"
	elseif inBox(p, YachtLayout.Look.lo, YachtLayout.Look.hi) then
		return "yacht"
	elseif inBox(p, LOBBY_LO, LOBBY_HI) then
		return "lobby"
	end
	return nil
end

-- every (instance, property table) this look changes
local function targets(zone: string): { [Instance]: { [string]: any } }
	-- the night look, with the day brightness over it in the lobby, or in the museum when the
	-- place shows the day map
	local look: { [string]: any } = table.clone(Layout.Lighting :: any)
	local day = if zone == "lobby" then LobbyLayout.DayBright else Layout.MapMode == "Day"
	if day then
		for k, v in Layout.DayLighting :: any do
			look[k] = v
		end
	end
	-- inside the museum, the murder tour's brighter look over it (MuseumLayout.TourLighting)
	local effects: { [string]: { [string]: any } } = {}
	for name, props in Layout.LightingEffects :: any do
		effects[name] = table.clone(props)
	end
	if zone == "museum" or zone == "yacht" or zone == "practice" then
		for k, v in Layout.TourLighting :: any do
			look[k] = v
		end
		for name, props in Layout.TourLightingEffects :: any do
			effects[name] = effects[name] or {}
			for k, v in props do
				effects[name][k] = v
			end
		end
	end
	-- the tutorial's room (controllers/Practice): brighter, so lights on and lights out are plainly
	-- different to somebody who's never seen either
	if zone == "practice" then
		for k, v in Layout.PracticeLighting :: any do
			look[k] = v
		end
	end
	-- the yacht: the tour's look, with moonlight on open water over it (YachtLayout.Lighting)
	if zone == "yacht" then
		for k, v in YachtLayout.Lighting :: any do
			look[k] = v
		end
		for name, props in YachtLayout.LightingEffects :: any do
			effects[name] = effects[name] or {}
			for k, v in props do
				effects[name][k] = v
			end
		end
	end
	local t: { [Instance]: { [string]: any } } = { [Lighting] = look }
	for name, props in effects do
		local e = Lighting:FindFirstChild(name)
		if e then
			t[e] = props
		end
	end
	return t
end

local function apply(look: { [Instance]: { [string]: any } })
	for inst, props in look do
		local tweenable, instant = {}, {}
		for k, v in props do
			if typeof(v) == "number" or typeof(v) == "Color3" then
				tweenable[k] = v
			else
				instant[k] = v
			end
		end
		for k, v in instant do
			(inst :: any)[k] = v
		end
		TweenService:Create(inst, FADE, tweenable):Play()
	end
end

local current: string? = nil

local function enter(zone: string)
	current = zone
	local look = targets(zone)
	local before: { [Instance]: { [string]: any } } = {}
	for inst, props in look do
		before[inst] = {}
		for k in props do
			before[inst][k] = (inst :: any)[k]
		end
	end
	saved = before
	apply(look)
	log:debug("entered", { zone = zone })
end

local function leave()
	if saved then
		apply(saved)
		saved = nil
		log:debug("left", { zone = current })
		current = nil
	end
end

function MuseumLighting.start()
	task.spawn(function()
		while true do
			local cam = workspace.CurrentCamera
			if cam then
				local zone = zoneAt(cam.CFrame.Position)
				if zone ~= current then
					if zone == nil then
						leave()
					elseif current == nil then
						enter(zone)
					else
						-- from one look straight to the other (the gate's teleport): keep the
						-- values saved on the way in, so leaving still restores the game's own
						current = zone
						apply(targets(zone))
						log:debug("entered", { zone = zone })
					end
				end
				-- this screen only: the museum's music follows it (not in the lobby)
				-- (the yacht is a tour map too: the same music, and the loading screen's wait)
				local museum = inMuseum(cam.CFrame.Position)
					or zone == "yacht"
					or zone == "practice"
				if Players.LocalPlayer:GetAttribute("InMuseum") ~= museum then
					Players.LocalPlayer:SetAttribute("InMuseum", museum)
				end
				-- and the lobby's (its music; the loading screen waits for one or the other)
				local lobby = zone == "lobby"
				if Players.LocalPlayer:GetAttribute("InLobby") ~= lobby then
					Players.LocalPlayer:SetAttribute("InLobby", lobby)
				end
			end
			task.wait(CHECK_EVERY)
		end
	end)
end

return MuseumLighting
