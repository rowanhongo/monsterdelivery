--!strict
-- ui/Cursor  (client)  Skullduggery
--
-- THE MOUSE FOR ANY PANEL (the user, 2026-11-26: "with the mouse, I was really struggling on PC
-- because the mouse wasn't appearing... make the UI reasonably interactive... think of the
-- console players"). Anything on screen you click (the full map's room pick, the meeting's
-- vote, the test panel) asks for the cursor while it's open:
--   Cursor.need(who, true)  the mouse is free (not held in the middle by shift lock) and shown
--   Cursor.need(who, false) done; the last one done gives the mouse back to the camera
-- The freeing is Roblox's own way: a GuiButton with Modal on, on screen, frees the mouse
-- (Creator Docs, GuiButton.Modal).
--   Cursor.select(button)   on a controller, puts Roblox's selection on `button`, so the
--                           D-pad / stick moves between buttons and A presses one. Nothing on
--                           a mouse or a phone.

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")

local Cursor = {}

local wants: { [string]: boolean } = {}
local modal: TextButton? = nil

local function button(): TextButton
	if modal and modal.Parent then
		return modal
	end
	local sg = Instance.new("ScreenGui")
	sg.Name = "CursorFree"
	sg.ResetOnSpawn = false
	sg.DisplayOrder = -1
	local b = Instance.new("TextButton")
	b.Name = "Free"
	b.Size = UDim2.fromOffset(0, 0)
	b.BackgroundTransparency = 1
	b.Text = ""
	b.Selectable = false
	b.Modal = true
	b.Visible = false
	b.Parent = sg
	sg.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	modal = b
	return b
end

function Cursor.need(who: string, on: boolean)
	wants[who] = if on then true else nil
	local any = next(wants) ~= nil
	button().Visible = any
	if any then
		UserInputService.MouseIconEnabled = true
	end
end

function Cursor.needed(): boolean
	return next(wants) ~= nil
end

-- the last input was a controller
function Cursor.gamepad(): boolean
	local last = UserInputService:GetLastInputType()
	return last.Name:sub(1, 7) == "Gamepad"
end

function Cursor.select(b: GuiObject?)
	if Cursor.gamepad() then
		GuiService.SelectedObject = b
	end
end

return Cursor
