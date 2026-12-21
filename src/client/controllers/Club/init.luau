--!strict
-- Club  (client controller)  Skullduggery
--
-- OWNS the SKULL CLUB's touches that aren't the shop's (config/Club; services/Club):
--   * THE TAG IN CHAT: a member's messages start with [SKULL CLUB] in gold, on every screen (the
--     club's "badge by your name"; TextChatService.OnIncomingMessage, so it runs on each client
--     for everyone's messages).
--   * THE MONTH'S DOUBLOONS: a gift window (Rewards/welcome's, the Welcome Back's look), SKULL CLUB
--     in ransom letters, the month's heap and CLAIM, while "ClubGift" waits on you; after any
--     Welcome Back gift.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TextChatService = game:GetService("TextChatService")

local Config = require(ReplicatedStorage.Shared.config.Club)
local Net = require(ReplicatedStorage.Shared.net)
local gift = require(script.Parent.Rewards.welcome)

local Club = {}

function Club.init() end

function Club.start()
	local player = Players.LocalPlayer
	TextChatService.OnIncomingMessage = function(message: TextChatMessage)
		local props = Instance.new("TextChatMessageProperties")
		local source = message.TextSource
		local who = if source then Players:GetPlayerByUserId(source.UserId) else nil
		if who and who:GetAttribute("Club") == true then
			props.PrefixText = string.format(
				'<font color="%s">[%s]</font> %s',
				Config.tagColour,
				Config.tag,
				message.PrefixText
			)
		end
		return props
	end
	gift({
		name = "ClubGift",
		banner = "SKULL CLUB",
		hello = function()
			return string.format("Thanks for being a member, %s!", player.DisplayName)
		end,
		-- (several months at once if you were away when they were paid)
		line = "Here are your Skull Club doubloons. More every month you're a member.",
		pile = "Hoard",
		attr = "ClubGift",
		waitFor = { "WelcomeBack" },
		claim = function()
			Net.fire("Club", "claim")
		end,
		said = "ClubSaid",
		saidWhat = "claimed",
	})
end

return Club
