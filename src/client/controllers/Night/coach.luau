--!strict
-- Night/coach  (client)  Skullduggery
--
-- WHAT TO PRESS, ON SCREEN (the user, 2026-12-27: "new players are also struggling with how do they
-- kill, how do they throw"; every new player's first round is as the murderer):
--   * Coach.big()        are you still learning this side? Its buttons are big and breathe for your first
--                        few rounds of it, then small. (The tutorial's are always big.)
--   * Coach.mouse()      a mouse with its left button lit, beside LEFT CLICK
--   * Coach.reach(gui)   CLICK! (or TAP STAB!) over whoever your knife reaches now
--   * Coach.strip/line   the murderer's own words, where the guests are told about the tasks and safes:
--                        their tasks are only pretend (the marks stay: they need them to pretend with)

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Own = require(ReplicatedStorage.Shared.util.Own)
local Keys = require(script.Parent.Parent.Parent.ui.Keys)
local Paper = require(script.Parent.paper)
local S = require(script.Parent.state)

local Coach = {}

local player = Players.LocalPlayer
local make = Paper.make

local KILLER_ROUNDS = 3 -- big for this many rounds as the murderer
local GUEST_ROUNDS = 4 -- and this many rounds in all, as a guest

function Coach.big(): boolean
	if S.role == "Murderer" then
		return (tonumber(Own.get(player, "MurdererTimes")) or 1) <= KILLER_ROUNDS
	elseif S.role == "Innocent" then
		return (tonumber(player:GetAttribute("RecTours")) or 0) < GUEST_ROUNDS
	end
	return true
end

function Coach.mouse(parent: Instance, props: { [string]: any }): Frame
	local body = make("Frame", {
		Name = "Mouse",
		Size = UDim2.fromOffset(25, 36),
		BackgroundColor3 = Color3.new(1, 1, 1),
		BorderSizePixel = 0,
	}, parent)
	for k, v in props do
		(body :: any)[k] = v
	end
	make("UICorner", { CornerRadius = UDim.new(0, 12) }, body)
	make("UIStroke", { Color = Paper.INK, Thickness = 2 }, body)
	local gold = Color3.fromHex("#FFC94A")
	make("UIGradient", {
		Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, gold),
			ColorSequenceKeypoint.new(0.5, gold),
			ColorSequenceKeypoint.new(0.501, Paper.PAPER),
			ColorSequenceKeypoint.new(1, Paper.PAPER),
		}),
	}, body)
	local z = body.ZIndex + 1
	local function piece(y: number, h: number, round: number)
		local p = make("Frame", {
			Position = UDim2.fromScale(0, y),
			Size = UDim2.fromScale(1, h),
			BackgroundColor3 = Paper.PAPER,
			BorderSizePixel = 0,
			ZIndex = z,
		}, body)
		make("UICorner", { CornerRadius = UDim.new(0, round) }, p)
	end
	piece(0.44, 0.56, 12)
	piece(0.44, 0.22, 0)
	make("Frame", {
		Position = UDim2.new(0, 0, 0.44, -1),
		Size = UDim2.new(1, 0, 0, 2),
		BackgroundColor3 = Paper.INK,
		BorderSizePixel = 0,
		ZIndex = z,
	}, body)
	make("Frame", {
		Position = UDim2.new(0.5, -1, 0, 0),
		Size = UDim2.new(0, 2, 0.44, 0),
		BackgroundColor3 = Paper.INK,
		BorderSizePixel = 0,
		ZIndex = z,
	}, body)
	return body
end

-- over whoever is in reach: call it every frame with them, or nil
function Coach.reach(gui: ScreenGui): (Model?) -> ()
	local words = Paper.words(gui, {
		Name = "InReach",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Size = UDim2.fromOffset(260, 60),
		FontFace = Paper.LABEL,
		TextColor3 = Color3.fromHex("#FFD23F"),
		Visible = false,
		ZIndex = 4,
	})
	make("UIStroke", { Color = Paper.INK, Thickness = 3.5 }, words)
	return function(who: Model?)
		local head = who and who:FindFirstChild("Head")
		if head == nil then
			words.Visible = false
			return
		end
		local cam = workspace.CurrentCamera
		local at, ahead =
			cam:WorldToViewportPoint((head :: BasePart).Position + Vector3.new(0, 1.5, 0))
		words.Visible = ahead
		-- (kept on the screen, clear of what's along its top and foot)
		local all = cam.ViewportSize
		words.Position = UDim2.fromOffset(
			math.clamp(at.X, 140, all.X - 140),
			math.clamp(at.Y, all.Y * 0.62, all.Y * 0.74) -- (under the ring, never on it)
		)
		words.Text = Keys.pick("TAP STAB!", "%s!", "CLICK", Enum.KeyCode.ButtonR2, "PRESS ")
		words.TextSize = (if Coach.big() then 38 else 24) + 3 * math.sin(os.clock() * 10)
	end
end

-- the strip under the clock, for the murderer
function Coach.strip(stage: any, safes: any): string?
	if stage == "roam" then
		return if safes == "ready"
			then "SAFES UNLOCKED  ·  YOUR TASKS ARE FAKE"
			elseif safes == "locked" then "SAFES LOCKED  ·  YOUR TASKS ARE FAKE"
			else "NO SAFES LEFT  ·  YOUR TASKS ARE FAKE"
	elseif stage == "flicker" or stage == "blackout" then
		return Keys.pick("TAP STAB OR THROW!", "%s: STAB", "LEFT CLICK", Enum.KeyCode.ButtonR2)
			.. Keys.pick("", "   ·   %s: THROW", "Q", Enum.KeyCode.ButtonL2)
	end
	return nil
end

-- the Curator's, for the murderer (`job`: what the guests' line is about, services/Night)
function Coach.line(job: string): string?
	if job == "tasks" then
		return Keys.pick(
			"Your tasks are fake: just pretend! Tap LIGHTS OUT when nobody's watching.",
			"Your tasks are fake: just pretend! Press %s for LIGHTS OUT when nobody's watching.",
			"F",
			Enum.KeyCode.ButtonY
		)
	elseif job == "unlocked" then
		return "The guests unlocked the safes! Catch whoever's far from one."
	elseif job == "lights" then
		return "Quick, before they reach a safe!"
	elseif job == "locked" then
		return "The safes are locked. They can't hide!"
	elseif job == "none" then
		return "No safes left. They can't hide from you!"
	elseif job == "late" then
		return "30 seconds left! Finish them, or the guests win!"
	end
	return nil
end

return Coach
