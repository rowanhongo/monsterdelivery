--!strict
-- ui/Menu: one menu at a time owns the screen (2026-11-22, the user: "menus should not open
--   up on other UI"). A menu tags its root "Menu" while it's showing; while any is, the HUD
--   screens step out of the PlayerGui (taken out, not disabled, so their owners can still
--   show and hide them) and come back when the last menu closes. Menu.changed fires both ways.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Menu = {}

-- the always-on screens a menu would sit on
local HUD = {
	"Hud",
	"TopBar",
	"InventoryBar",
	"InventoryArrow",
	"TouchControls",
	"Prompts",
	"GuideHome",
	"RunHud",
}

local changed = Instance.new("BindableEvent")
Menu.changed = changed.Event

local function showing(i: Instance): boolean
	if i.Parent == nil then
		return false
	end
	if i:IsA("ScreenGui") then
		return i.Enabled
	end
	if i:IsA("GuiObject") and not i.Visible then
		return false
	end
	local sg = i:FindFirstAncestorOfClass("ScreenGui")
	return sg ~= nil and sg.Enabled
end

function Menu.anyOpen(): boolean
	for _, i in CollectionService:GetTagged("Menu") do
		if showing(i) then
			return true
		end
	end
	return false
end

-- tag a menu's root while it's up (destroying it untags it)
function Menu.mark(root: Instance)
	CollectionService:AddTag(root, "Menu")
end

local away: { ScreenGui } = {}
local wasOpen = false
local pg: Instance? = nil

local function step()
	local open = Menu.anyOpen()
	pg = pg or Players.LocalPlayer:FindFirstChild("PlayerGui")
	if pg == nil then
		return
	end
	if open then
		for _, n in HUD do
			local g = pg:FindFirstChild(n)
			if g and g:IsA("ScreenGui") then
				g.Parent = nil
				table.insert(away, g)
			end
		end
	elseif #away > 0 then
		for _, g in away do
			pcall(function()
				g.Parent = pg
			end)
		end
		table.clear(away)
	end
	if open ~= wasOpen then
		wasOpen = open
		changed:Fire(open)
	end
end

RunService.Heartbeat:Connect(step)

return Menu
