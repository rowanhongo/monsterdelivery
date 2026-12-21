--!strict
-- ui/Track  (client)  Skullduggery
--
-- WHAT THIS SCREEN SAW, for the game's analytics (services/Analytics/track checks and logs it:
-- only the server may send Roblox analytics). One remote, "Track":
--   Track.send(what, a?, b?)        say it now
--   Track.once(key, what, a?, b?)   say it once till Track.forget(key) (an offer on a page that
--                                   redraws often counts once a window opening)
--   Track.forget(prefix)            forget every `once` key starting with `prefix`
--   Track.device()                  "phone", "tablet", "computer" or "console"

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Net = require(ReplicatedStorage.Shared.net)

local Track = {}

local said: { [string]: boolean } = {}

function Track.send(what: string, a: any?, b: any?)
	pcall(Net.fire, "Track", what, a, b)
end

function Track.once(key: string, what: string, a: any?, b: any?)
	if said[key] then
		return
	end
	said[key] = true
	Track.send(what, a, b)
end

function Track.forget(prefix: string)
	for key in said do
		if string.sub(key, 1, #prefix) == prefix then
			said[key] = nil
		end
	end
end

function Track.device(): string
	if UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled then
		local camera = workspace.CurrentCamera
		local size = if camera then camera.ViewportSize else Vector2.new(800, 400)
		return if math.min(size.X, size.Y) < 500 then "phone" else "tablet"
	end
	if UserInputService.GamepadEnabled and not UserInputService.KeyboardEnabled then
		return "console"
	end
	return "computer"
end

return Track
