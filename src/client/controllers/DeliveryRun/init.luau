--!strict
-- DeliveryRun  (client controller)
--
-- OWNS: Starting the runner (client/runner, ported from Jungle Juice) for deliveries. While
-- the server sets the player's State attribute to "Running", the runner drives the character
-- down the course: lanes, steer, jump, slide, T-junction choice, bends, stumbles, the phone
-- arrows/Jump/Slide buttons and swipes, and the run camera.

local Runner = require(script.Parent.Parent.runner.Runner) :: any

local DeliveryRun = {}

function DeliveryRun.init()
	Runner.init()
end

return DeliveryRun
