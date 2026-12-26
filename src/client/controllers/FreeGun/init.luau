--!strict
-- FreeGun  (client controller)  Skullduggery
--
-- OWNS: THE FREE GUN (config/Rewards.Free; the user, 2026-12-25: "someone likes and favorites the game,
--   they get... the glacier gun"), till you have it:
--   * ITS STAND in the lobby (config/LobbyLayout.FreeGunPad): the GLACIER itself floating and turning
--     over a glowing round pad, FREE GUN over it in the pads' big letters, right in front of where you
--     arrive. Step on the pad and its page opens. (A tab in the rewards window for an hour, the
--     user: "it won't be easy to see". Where other games put theirs: a chest or a stand by the spawn.)
--   * ITS PAGE (FreeGun/page), also from the shop's GLACIER.
--   * IT ASKS BY ITSELF, AFTER A ROUND (the user: "we ask them after they've done one round. Not just
--     when they enter, because that's usually annoying"): back in the lobby, once nothing else is
--     open; once a day at most and config/Rewards.Free.asks times ever (services/Rewards counts, the
--     "RewardAsk" attribute). The daily rewards leave it that trip (controllers/Rewards).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.config.Rewards)
local Cosmetics = require(ReplicatedStorage.Shared.config.Cosmetics)
local Layout = require(ReplicatedStorage.Shared.config.LobbyLayout)
local Net = require(ReplicatedStorage.Shared.net)
local Weapons = require(ReplicatedStorage.Shared.util.Weapons)
local Pad = require(script.Parent.Wardrobe.pad)
local Windows = require(script.Parent.Parent.ui.Windows)
local Page = require(script.page)

local FreeGun = {}

local player = Players.LocalPlayer
local PAD = Layout.FreeGunPad
local SIZE = 3.2 -- the gun, times the one in a hand
local BOB, TURN = 0.22, 0.9 -- studs; radians a second
local ASK_AFTER = 3 -- seconds back in the lobby

-- `from`: how it came up ("stand", "shop", "round"), for the analytics
function FreeGun.open(from: string)
	Page.open(from)
end

function FreeGun.init() end

function FreeGun.start()
	Page.start()

	-- THE STAND, gone once it's yours
	local stand: Folder? = nil
	local gun: Model? = nil
	local base = CFrame.identity
	local centre = Pad.world(PAD.at[1], PAD.at[2], 0)
	local function build()
		local folder =
			Pad.build("FreeGunPad", PAD.at, PAD.radius, { 0, -1 }, Pad.look(PAD.look), true)
		-- (its words to the ones arriving, and to the ones by the tree)
		Pad.sign(folder, centre, PAD.sign)
		local back = table.clone(PAD.sign)
		back.facing = { -PAD.sign.facing[1], -PAD.sign.facing[2] }
		Pad.sign(folder, centre, back)
		local item = Cosmetics.find(Config.Free.kind, Config.Free.id)
		local m = Weapons.revolver(SIZE, item and item.model)
		if m.PrimaryPart then
			m.PrimaryPart.Anchored = true
		end
		base = Weapons.sideOn(m, "revolver")
		m.Parent = folder
		stand, gun = folder, m
	end
	local loaded = false -- (what you own has come in)
	local function check()
		loaded = loaded or player:GetAttribute("Owned") ~= nil
		if not loaded then
			return
		end
		if Page.owned() then
			if stand then
				stand:Destroy()
				stand, gun = nil, nil
			end
		elseif stand == nil then
			build()
		end
	end
	player:GetAttributeChangedSignal("Owned"):Connect(check)
	check()

	local on = false
	RunService.Heartbeat:Connect(function()
		local m = gun
		if m == nil or player:GetAttribute("InRound") == true then
			on = false
			return
		end
		local t = os.clock()
		m:PivotTo(
			CFrame.new(centre + Vector3.new(0, PAD.gun + math.sin(t * 1.6) * BOB, 0))
				* CFrame.Angles(0, t * TURN, 0)
				* base
		)
		local char = player.Character
		local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
		local d = if root then root.Position - centre else nil
		local near = d ~= nil
			and Vector3.new(d.X, 0, d.Z).Magnitude <= PAD.radius
			and math.abs(d.Y) < 6
		if near ~= on then
			on = near
			if near then
				Page.open("stand")
			else
				Page.shut()
			end
		end
	end)

	-- AFTER A ROUND
	local toured = false
	player:GetAttributeChangedSignal("InRound"):Connect(function()
		if player:GetAttribute("InRound") == true then
			toured = true
			return
		end
		if not toured or player:GetAttribute("RewardAsk") ~= true then
			return
		end
		task.wait(ASK_AFTER)
		Windows.whenFree(function()
			if
				player:GetAttribute("RewardAsk") == true
				and player:GetAttribute("InRound") ~= true
				and player:GetAttribute("Arriving") ~= true
				and not Page.owned()
			then
				Net.fire("Rewards", "asked")
				Page.open("round")
			end
		end)
	end)
end

return FreeGun
