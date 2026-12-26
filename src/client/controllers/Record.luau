--!strict
-- Record  (client controller)  Skullduggery
--
-- THE CLEAN SCREEN, for filming (the user, 2026-12-23: "I now want to record the video... I don't
-- want any UI. The game can go on, but no timer UI, no anything like that. Just the screen... Maybe
-- the timer in the lobby it's okay... The instructor text can remain"). R turns it on and off, for
-- the game's owner and in Studio; nobody else has it. The game plays on exactly as normal.
--   STAYS  the Curator's box; the lobby's countdown, until the tour starts; what is the film and not
--          UI: the blink to black before a meeting, the black when you die, the intro's bars and flash
--   GOES   everything else: the tour bar, cards, map, sight, predict panel, side menu,
--          prompts, vote counts, coloured outlines, chat and its bubbles, Roblox's bar, the mouse
-- (Roblox's own menu button can't be hidden by a game: crop it, or Ctrl+Shift+C in the client.)

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local StarterGui = game:GetService("StarterGui")
local TextChatService = game:GetService("TextChatService")
local UserInputService = game:GetService("UserInputService")

local Logger = require(ReplicatedStorage.Shared.util.Logger)

local KEY = Enum.KeyCode.R

-- the screens that stay, and what stays in them (true: all of it)
local STAYS: { [string]: any } = {
	TourCurator = true,
	TourDeath = true,
	TourBlink = { Black = true },
	TourIntro = { Top = true, Bottom = true, Flash = true },
	RoundHud = { State = true },
}

-- the screens their own code opens and shuts: one that was open when the recording began isn't put
-- back after it, since it may have shut meanwhile (they show again the next time they open)
local COME_AND_GO = {
	["MurdererBoost"] = true,
	["Invite"] = true,
	SideMenu = true, -- (put back by its own rule, in `stop`)
	ClubGift = true,
	CctvStop = true,
	MapVote = true,
	Rewards = true,
	RoleReveal = true,
	Shop = true,
	TourFinale = true,
	TourVerdict = true,
	Wardrobe = true,
	WelcomeBack = true,
	MyPick = true,
}

local log = Logger.new("Record")

local Record = {}

local player = Players.LocalPlayer
local on = false
local held: { [Instance]: { property: string, back: boolean, watch: RBXScriptConnection } } = {}
local watches: { RBXScriptConnection } = {}

local function mayRecord(): boolean
	if RunService:IsStudio() then
		return true
	end
	if game.CreatorType == Enum.CreatorType.User then
		return player.UserId == game.CreatorId
	end
	local ok, rank = pcall(function()
		return player:GetRankInGroupAsync(game.CreatorId)
	end)
	return ok and rank == 255
end

-- keep `inst` off (its Enabled or Visible) until the recording ends, however often its code turns
-- it on
local function hold(inst: Instance, property: string)
	if held[inst] then
		return
	end
	local i = inst :: any
	local h = { property = property, back = i[property] } :: any
	held[inst] = h
	h.watch = inst:GetPropertyChangedSignal(property):Connect(function()
		if i[property] then
			h.back = true
			i[property] = false
		end
	end)
	i[property] = false
end

local function consider(d: Instance)
	if d:IsA("ScreenGui") then
		if STAYS[d.Name] == nil then
			hold(d, "Enabled")
		end
	elseif d:IsA("Highlight") or d:IsA("BillboardGui") then
		hold(d, "Enabled")
	elseif d:IsA("GuiObject") and d.Parent and d.Parent:IsA("ScreenGui") then
		local stays = STAYS[d.Parent.Name]
		if type(stays) == "table" and not stays[d.Name] then
			hold(d, "Visible")
		end
	end
end

local function lobbyTimer(gui: Instance)
	-- (the countdown only while there's no tour on)
	local g = gui:FindFirstChild("RoundHud") :: ScreenGui?
	if g then
		local phase = workspace:GetAttribute("NightPhase")
		g.Enabled = not on or (phase ~= "Night" and phase ~= "Over")
	end
end

local function roblox(shown: boolean)
	pcall(function()
		StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.All, shown)
		StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.PlayerList, false) -- (always off: RoundHud)
	end)
	pcall(function()
		StarterGui:SetCore("TopbarEnabled", shown)
	end)
	local bubbles = TextChatService:FindFirstChildOfClass("BubbleChatConfiguration")
	if bubbles then
		bubbles.Enabled = shown
	end
end

local function start(gui: Instance)
	on = true
	for _, d in gui:GetDescendants() do
		consider(d)
	end
	table.insert(watches, gui.DescendantAdded:Connect(consider))
	table.insert(
		watches,
		gui.DescendantRemoving:Connect(function(d)
			local h = held[d]
			if h then
				h.watch:Disconnect()
				held[d] = nil
			end
		end)
	)
	table.insert(
		watches,
		workspace:GetAttributeChangedSignal("NightPhase"):Connect(function()
			lobbyTimer(gui)
		end)
	)
	-- (last in the frame: the vote and the panels show and hide the mouse themselves)
	RunService:BindToRenderStep("RecordMouse", Enum.RenderPriority.Last.Value + 1, function()
		UserInputService.MouseIconEnabled = false
	end)
	lobbyTimer(gui)
	roblox(false)
end

local function stop(gui: Instance)
	on = false
	RunService:UnbindFromRenderStep("RecordMouse")
	UserInputService.MouseIconEnabled = true
	for _, w in watches do
		w:Disconnect()
	end
	table.clear(watches)
	for inst, h in held do
		h.watch:Disconnect()
		if h.back and not COME_AND_GO[inst.Name] then
			(inst :: any)[h.property] = true
		end
	end
	table.clear(held)
	-- (the side menu is the lobby's: controllers/SideMenu's own rule)
	local menu = gui:FindFirstChild("SideMenu") :: ScreenGui?
	if menu then
		menu.Enabled = player:GetAttribute("InRound") ~= true
			and player:GetAttribute("TourShown") ~= true
	end
	lobbyTimer(gui)
	roblox(true)
end

function Record.start()
	if not mayRecord() then
		return
	end
	local gui = player:WaitForChild("PlayerGui")
	UserInputService.InputBegan:Connect(function(input, processed)
		if processed or input.KeyCode ~= KEY then
			return
		end
		if on then
			stop(gui)
		else
			start(gui)
		end
		log:info("clean screen", { on = on })
	end)
end

return Record
