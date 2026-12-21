--!strict
-- ui/Shot  (client)  Skullduggery
--
-- A REAL PICTURE OF YOUR VIEW, the game's own render with its lights and shadows, the screen's UI
-- left out: CaptureService:TakeScreenshotCaptureAsync with UICaptureMode None, shown with
-- Content.fromObject (the user, 2026-11-29: "look online for a solution... a more creative way to
-- do it that's not gonna just crash the game"; DevForum and the Creator Docs, and measured in
-- Play: a capture every second cost nothing measurable, where a ViewportFrame copy of the room
-- halved the frame rate while turning). Used for a photo's polaroid (controllers/Night/photos),
-- a captured haunt's card (controllers/Night/haunts) and the camera's back screen
-- (controllers/CameraScreen). A capture is only on this screen: nobody else can show it.

local CaptureService = game:GetService("CaptureService")

local Shot = {}

-- a picture of the view as it is now; `done` gets its Content, or nil if it failed (in time)
function Shot.take(done: (Content?) -> ())
	local answered = false
	local function finish(c: Content?)
		if not answered then
			answered = true
			done(c)
		end
	end
	local ok = pcall(function()
		CaptureService:TakeScreenshotCaptureAsync(function(result, capture)
			if result == Enum.ScreenshotCaptureResult.Success and capture then
				finish(Content.fromObject(capture))
			else
				finish(nil)
			end
		end, { UICaptureMode = Enum.UICaptureMode.None })
	end)
	if not ok then
		finish(nil)
	end
	task.delay(2, finish, nil)
end

-- `content` shown in `frame`, cropped to the part of the screen given by `centre` and `share`
-- (shares of the screen, so it fits any resolution: the image is drawn bigger than the frame and
-- the frame clips it). With no `share`, the whole picture fills the frame, cropped at its sides
-- (ScaleType Crop): use that in anything turned (a tilted polaroid), where Roblox doesn't clip
-- and the bigger image spilled over the card (seen in Play, 2026-11-29).
function Shot.show(frame: GuiObject, content: Content, centre: Vector2, share: Vector2?): ImageLabel
	frame.ClipsDescendants = true
	local img = frame:FindFirstChild("Shot") :: ImageLabel?
	if img == nil then
		local made = Instance.new("ImageLabel")
		made.Name = "Shot"
		made.BackgroundTransparency = 1
		made.BorderSizePixel = 0
		made.ScaleType = Enum.ScaleType.Stretch
		made.Parent = frame
		img = made
	end
	local i = img :: ImageLabel
	i.ImageContent = content
	if share == nil then
		i.ScaleType = Enum.ScaleType.Crop
		i.Size = UDim2.fromScale(1, 1)
		i.Position = UDim2.fromScale(0, 0)
		return i
	end
	i.ScaleType = Enum.ScaleType.Stretch
	i.Size = UDim2.fromScale(1 / share.X, 1 / share.Y)
	i.Position =
		UDim2.fromScale(-(centre.X - share.X / 2) / share.X, -(centre.Y - share.Y / 2) / share.Y)
	return i
end

-- the share of the screen a frame `aspect` wide (width / height) shows undistorted, `zoom` of the
-- screen's width across (less if the screen isn't tall enough)
function Shot.crop(aspect: number, zoom: number): Vector2
	local vs = workspace.CurrentCamera.ViewportSize
	local screen = if vs.Y > 0 then vs.X / vs.Y else 16 / 9
	local x = zoom
	local y = x * screen / aspect
	if y > 1 then
		y = 1
		x = aspect / screen
	end
	return Vector2.new(x, y)
end

return Shot
