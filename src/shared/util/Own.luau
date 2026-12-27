--!strict
-- util/Own  (Skullduggery)
--
-- WHAT ONLY YOU MAY KNOW (2026-12-25, the user asking what hackers could do): an attribute on a
-- Player is copied to EVERY screen, so a cheat could read who had bought the murderer's turn, whose
-- chance was 100%, or how near the murderer each guest was. These live on an empty gui in the
-- player's own PlayerGui instead, which Roblox sends to them alone.
--   Server: Own.set(player, name, value), Own.get(player, name), Own.changed(player, name, fn).
--   Client: the same, with Players.LocalPlayer.
-- Names: MurdererChance, MurdererChanceBoosted, MurdererQueue, MurdererBoost, MurdererTurn, MurdererTimes,
-- Watched.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Own = {}

local NAME = "Own"
local boxes: { [Player]: ScreenGui } = {}

local function box(player: Player): Instance?
	local b = boxes[player]
	if b then
		return b
	end
	if not RunService:IsServer() then
		local gui = player:FindFirstChildOfClass("PlayerGui")
		local found = gui and gui:FindFirstChild(NAME)
		if found then
			boxes[player] = found :: ScreenGui
		end
		return found
	end
	if player.Parent ~= Players then
		return nil
	end
	local made = Instance.new("ScreenGui")
	made.Name = NAME
	made.ResetOnSpawn = false
	made.Enabled = false
	boxes[player] = made
	task.spawn(function()
		local gui = player:WaitForChild("PlayerGui", 60)
		if gui then
			made.Parent = gui
		end
	end)
	return made
end

function Own.set(player: Player, name: string, value: any)
	local b = box(player)
	if b then
		b:SetAttribute(name, value)
	end
end

function Own.get(player: Player, name: string): any
	local b = box(player)
	return if b then b:GetAttribute(name) else nil
end

-- `fn` whenever it changes (on a screen, once the box has arrived)
function Own.changed(player: Player, name: string, fn: () -> ())
	task.spawn(function()
		local b = box(player)
		while b == nil and player.Parent do
			task.wait(0.5)
			b = box(player)
		end
		if b then
			b:GetAttributeChangedSignal(name):Connect(fn)
		end
	end)
end

if RunService:IsServer() then
	Players.PlayerRemoving:Connect(function(player)
		boxes[player] = nil
	end)
end

return Own
