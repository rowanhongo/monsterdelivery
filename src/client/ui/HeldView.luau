--!strict
-- ui/HeldView  (client)  Skullduggery
--
-- WHERE YOUR HELD CAMERA REALLY SHOWS. On your own screen the arms and the camera are drawn as a
-- copy locked to the view (controllers/FirstPerson's held view), while the real ones, a frame or
-- two behind the view when you turn, are hidden. FirstPerson writes here each real part's place
-- RELATIVE TO THE VIEW; read with `place`, it is worked out from the view as it is at that
-- moment, so whoever reads it in a frame (controllers/TorchShaft's light and beam) gets this
-- frame's place, never the last one's (read the frame before, the light trailed a swing).

local HeldView = {}

HeldView.rel = {} :: { [BasePart]: CFrame } -- a real part -> its place in the view

-- where `part` shows on this screen right now
function HeldView.place(part: BasePart): CFrame
	local rel = HeldView.rel[part]
	return if rel then workspace.CurrentCamera.CFrame * rel else part.CFrame
end

-- is `part` drawn by the held view
function HeldView.holds(part: BasePart): boolean
	return HeldView.rel[part] ~= nil
end

return HeldView
