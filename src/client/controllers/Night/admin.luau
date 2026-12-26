--!strict
-- Night/admin  (client)  Skullduggery  -- STUDIO ONLY
--
-- THE TEST PANEL (the user, 2026-11-25: "only me in Studio... switching between the roles...
-- jump direct to voting... so I don't have to wait or jump to the end of the round to see the
-- ending screen"). T opens it (or the TEST tab at the left edge, once the mouse is free: first
-- person held it in the middle of the screen). The ` key it had first never reached the game
-- on the user's keyboard ("I'm not allowed to use that test panel", 2026-11-26); P is SIT OUT.
-- It only exists in Studio, and the server refuses every one of its requests anywhere else
-- (services/Night).
--   THIS TOUR   end it with either side winning (the result screen)
--   NEXT TOUR   start it now (skip the lobby countdown); be the murderer or a guest in it

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local UiFont = require(ReplicatedStorage.Shared.util.UiFont)
local Net = require(ReplicatedStorage.Shared.net)
local UiSound = require(ReplicatedStorage.Shared.util.UiSound)
local Config = require(ReplicatedStorage.Shared.config.Night)
local S = require(script.Parent.state)
local Cursor = require(script.Parent.Parent.Parent.ui.Cursor)

local Admin = {}

local player = Players.LocalPlayer

local function button(parent: Instance, text: string, order: number, onClick: () -> ()): TextButton
	local b = Instance.new("TextButton")
	b.Name = text
	b.LayoutOrder = order
	b.BackgroundColor3 = S.INK
	b.BackgroundTransparency = 0.05
	b.AutoButtonColor = true
	b.FontFace = UiFont.BOLD
	b.Text = text
	b.TextSize = 12
	b.TextWrapped = true
	b.TextColor3 = S.BONE
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, 6)
	c.Parent = b
	local st = Instance.new("UIStroke")
	st.Color = S.GOLD
	st.Thickness = 1
	st.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	st.Parent = b
	b.Activated:Connect(function()
		UiSound.play(UiSound.CLICK, 1)
		onClick()
	end)
	b.Parent = parent
	return b
end

function Admin.start()
	if not RunService:IsStudio() or not Config.TestPanel then
		return
	end
	local gui = Instance.new("ScreenGui")
	gui.Name = "NightTestPanel"
	gui.IgnoreGuiInset = true
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 90
	gui.Parent = player:WaitForChild("PlayerGui")

	local open = Instance.new("TextButton")
	open.Name = "Open"
	-- (low on the left edge: the lobby's side buttons, controllers/SideMenu, sit mid-left)
	open.AnchorPoint = Vector2.new(0, 1)
	open.Position = UDim2.new(0, 0, 1, -120)
	open.Size = UDim2.fromOffset(30, 96)
	open.BackgroundColor3 = S.INK
	open.BackgroundTransparency = 0.1
	open.FontFace = UiFont.HEAVY
	open.Text = "T\nE\nS\nT\n\n[T]"
	open.TextSize = 11
	open.TextColor3 = S.GOLD
	local oc = Instance.new("UICorner")
	oc.CornerRadius = UDim.new(0, 6)
	oc.Parent = open
	open.Parent = gui
	-- (off on a phone's screen, where it sat over the lobby's cards: T opens the panel)
	local function shown()
		open.Visible = not S.phone()
	end
	shown()
	workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(shown)

	local panel = S.panel(gui, "Panel")
	panel.AnchorPoint = Vector2.new(0, 0.5)
	panel.Position = UDim2.new(0, 32, 0.5, 0)
	panel.Size = UDim2.fromOffset(330, 0)
	panel.AutomaticSize = Enum.AutomaticSize.Y
	panel.BackgroundTransparency = 0.03
	panel.Visible = false
	local ps = Instance.new("UIStroke")
	ps.Color = S.GOLD
	ps.Thickness = 2
	ps.Parent = panel
	local pad = Instance.new("UIPadding")
	pad.PaddingLeft = UDim.new(0, 10)
	pad.PaddingRight = UDim.new(0, 10)
	pad.PaddingTop = UDim.new(0, 8)
	pad.PaddingBottom = UDim.new(0, 10)
	pad.Parent = panel
	local list = Instance.new("UIListLayout")
	list.Padding = UDim.new(0, 6)
	list.SortOrder = Enum.SortOrder.LayoutOrder
	list.Parent = panel

	local order = 0
	local function heading(text: string)
		order += 1
		local l = S.label(panel, "Heading", text, 13, UiFont.TITLE)
		l.LayoutOrder = order
		l.Size = UDim2.new(1, 0, 0, 18)
		l.TextXAlignment = Enum.TextXAlignment.Left
		l.TextColor3 = S.GOLD
	end
	local function row(items: { { string } })
		order += 1
		local r = Instance.new("Frame")
		r.Name = "Row"
		r.LayoutOrder = order
		r.BackgroundTransparency = 1
		r.Size = UDim2.new(1, 0, 0, 32)
		r.Parent = panel
		local g = Instance.new("UIGridLayout")
		g.CellPadding = UDim2.fromOffset(6, 0)
		g.CellSize = UDim2.new(1 / #items, -6 * (#items - 1) / #items, 1, 0)
		g.SortOrder = Enum.SortOrder.LayoutOrder
		g.Parent = r
		for k, it in items do
			local action, arg = it[2], it[3]
			button(r, it[1], k, function()
				Net.fire("NightAdmin", action, arg)
			end)
		end
	end

	local title = S.label(panel, "Title", "TEST PANEL  (Studio only)", 15, UiFont.TITLE)
	title.Size = UDim2.new(1, 0, 0, 20)
	title.LayoutOrder = 0
	local status = S.label(panel, "Status", "", 12)
	status.Size = UDim2.new(1, 0, 0, 30)
	status.TextWrapped = true
	status.LayoutOrder = 1
	order = 1

	heading("THIS TOUR")
	row({ { "END: MURDERER WINS", "endMurderer" }, { "END: GUESTS WIN", "endInnocents" } })
	row({ { "DIE NOW (BE A GHOST)", "dieNow" } })
	heading("NEXT TOUR")
	row({ { "BE THE MURDERER", "beMurderer" }, { "BE A GUEST", "beInnocent" } })
	row({ { "RED MURDERER, EVERY TOUR", "redMurderer" } })
	row({ { "START IT NOW", "startNow" } })

	heading("SEE IT AS")
	order += 1
	local console: TextButton
	console = button(panel, "CONSOLE BUTTONS: OFF", order, function()
		local on = player:GetAttribute("TestPad") ~= true
		player:SetAttribute("TestPad", if on then true else nil)
		console.Text = if on then "CONSOLE BUTTONS: ON" else "CONSOLE BUTTONS: OFF"
	end)
	console.Size = UDim2.new(1, 0, 0, 32)

	local function showStatus()
		local phase = workspace:GetAttribute("NightPhase") or "Idle"
		local round = workspace:GetAttribute("RoundState") or "?"
		status.Text = string.format(
			"You: %s · Next: %s · Tour: %s · Round: %s",
			S.role or "lobby",
			tostring(player:GetAttribute("DevRole") or "random"),
			tostring(phase),
			tostring(round)
		)
	end
	S.changed:Connect(function()
		showStatus()
	end)
	workspace:GetAttributeChangedSignal("NightPhase"):Connect(showStatus)
	workspace:GetAttributeChangedSignal("RoundState"):Connect(showStatus)

	local function toggle()
		panel.Visible = not panel.Visible
		Cursor.need("TestPanel", panel.Visible)
		showStatus()
	end
	open.Activated:Connect(toggle)
	UserInputService.InputBegan:Connect(function(input, processed)
		if not processed and input.KeyCode == Enum.KeyCode.T then
			toggle()
		end
	end)
end

return Admin
