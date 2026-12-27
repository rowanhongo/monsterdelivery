--!strict
-- RoundHud/stay  (client)  Skullduggery
--
-- STAY IN LOBBY, or PLAY: one big button at the bottom middle of the lobby (the user, 2026-12-27: "they
-- don't know [the] sit out button is what's supposed to keep them there... make the button more
-- obvious"; it was a small chair card on the side menu saying LOBBY: OFF). Everyone goes into rounds
-- unless they press it; pressed, it turns into a green PLAY that puts them back in the next one.
-- services/Rounds keeps it ("Afk"). P does it on a keyboard. It stays up over the shop and the
-- inventory, small and out of their way on a phone; a round, its end screens, the arrival and the
-- tutorial have no use for it.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Device = require(ReplicatedStorage.Shared.util.Device)
local Net = require(ReplicatedStorage.Shared.net)
local UiSound = require(ReplicatedStorage.Shared.util.UiSound)
local Chunky = require(script.Parent.Parent.Night.chunky)
local Paper = require(script.Parent.Parent.Night.paper)
local S = require(script.Parent.Parent.Night.state)
local Windows = require(script.Parent.Parent.Parent.ui.Windows)

local Stay = {}

local player = Players.LocalPlayer

function Stay.start()
	local gui = Paper.make("ScreenGui", {
		Name = "StayInLobby",
		ResetOnSpawn = false,
		IgnoreGuiInset = true,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
		DisplayOrder = 38, -- (over the shop's and the inventory's windows, under a pop-up's)
		Enabled = false,
	}, player:WaitForChild("PlayerGui"))
	local hold = Paper.make("Frame", {
		Name = "Hold",
		AnchorPoint = Vector2.new(0.5, 1),
		Size = UDim2.fromOffset(270, 62),
		BackgroundTransparency = 1,
	}, gui)
	local size = Paper.make("UIScale", {}, hold)
	local b = Chunky.new(hold, "Stay", "STAY IN LOBBY", "red", 30)
	b.button.Position = UDim2.fromScale(0.5, 0.5)
	b.button.Size = UDim2.fromScale(1, 1)
	-- its key, on a keyboard
	local cap = Paper.make("TextLabel", {
		Name = "Key",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(1, 0),
		Size = UDim2.fromOffset(28, 28),
		BackgroundColor3 = Paper.PAPER,
		BorderSizePixel = 0,
		FontFace = Paper.LABEL,
		TextSize = 19,
		TextColor3 = Paper.INK,
		Text = "P",
		ZIndex = 6,
	}, b.button)
	Paper.make("UICorner", { CornerRadius = UDim.new(0, 6) }, cap)
	Paper.make("UIStroke", {
		Color = Paper.INK,
		Thickness = 2,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
	}, cap)

	local function sitting(): boolean
		return player:GetAttribute("Afk") == true
	end
	local function draw()
		if sitting() then
			b.set("PLAY", "green")
		else
			b.set("STAY IN LOBBY", "red")
		end
	end
	player:GetAttributeChangedSignal("Afk"):Connect(draw)
	draw()

	local function up(): boolean
		return player:GetAttribute("InRound") ~= true
			and player:GetAttribute("TourShown") ~= true
			and player:GetAttribute("Arriving") == false
			and player:GetAttribute("Practising") == nil
	end
	local function toggle()
		if up() then
			UiSound.play(UiSound.CLICK, 1)
			Net.fire("SetAfk", not sitting())
		end
	end
	b.button.Activated:Connect(toggle)
	UserInputService.InputBegan:Connect(function(input, processed)
		if not processed and input.KeyCode == Enum.KeyCode.P then
			toggle()
		end
	end)

	RunService.RenderStepped:Connect(function()
		local on = up()
		if gui.Enabled ~= on then
			gui.Enabled = on
		end
		if not on then
			return
		end
		cap.Visible = Device.mode() == "Keys"
		local phone = S.phone()
		-- PLAY breathes while a round's about to start without you
		local calling = sitting() and workspace:GetAttribute("RoundState") == "Intermission"
		local breath = if calling then 1 + 0.05 * math.sin(os.clock() * 6) else 1
		if phone and Windows.busy() then
			-- (a window fills a phone's middle: small, in the corner the thumbstick leaves free)
			hold.AnchorPoint = Vector2.new(0, 1)
			hold.Position = UDim2.new(0, 12, 1, -10)
			size.Scale = 0.52
		else
			hold.AnchorPoint = Vector2.new(0.5, 1)
			hold.Position = UDim2.new(0.5, 0, 1, if phone then -14 else -22)
			size.Scale = (if phone then 0.72 else S.scale()) * breath
		end
	end)
end

return Stay
