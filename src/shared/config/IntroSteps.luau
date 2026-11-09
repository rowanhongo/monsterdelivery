--!strict
-- config/IntroSteps  (D28)
--
-- The first-time player's guided loop, in order. The server moves a player along it
-- (player attribute "IntroStep" = the step's index) and points the guide at a target
-- (ObjectValue "GuideTarget" under the player). The client only draws the banner and line.

export type Step = { Id: string, Text: string }

local IntroSteps: { Step } = {
	{
		Id = "GetCocoon",
		Text = "Grab your free cocoon at the Cocoon Counter!",
	},
	{
		Id = "PlaceCocoon",
		Text = "Take it home to your pod (your face floats above it) and put it in the incubator.",
	},
	{ Id = "Warming", Text = "Your cocoon is warming up..." },
	{ Id = "Hatch", Text = "It's wiggling! Press E to hatch it." },
	{ Id = "PickUp", Text = "A baby! Pick it up from your crib." },
	{
		Id = "RouteBoard",
		Text = "Ride the updraft to Floor 1 and pick a house on the Route Board.",
	},
	{ Id = "Drop", Text = "Stand on the Drop hatch and shout where you're going!" },
	{ Id = "Run", Text = "Get to the house! Dodge the cars and don't fall in the water." },
	{ Id = "Deliver", Text = "Hand the baby to its family at the door!" },
	{ Id = "Again", Text = "Delivered! Buy another cocoon at the counter and go again." },
}

return IntroSteps
