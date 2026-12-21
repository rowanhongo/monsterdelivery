--!strict
-- Boards  (client controller)  Skullduggery
--
-- OWNS: scrolling the lobby's leaderboards (services/Records draws them: the top 50, ten in view;
--   the user, 2026-12-10, "let them scroll down and they show the top. 50 plus"). A board's list
--   is a SurfaceGui on its sheet, but a GUI out in the world takes no input, so it can't be
--   scrolled: here each list is copied into your own PlayerGui, pointed at the same sheet (one that
--   can be scrolled with the wheel or a finger), the world's own hidden on this screen, and every
--   name and number the server writes on the world's copy is written on yours.

local Players = game:GetService("Players")

local Boards = {}

local player = Players.LocalPlayer
local mirrored: { [Instance]: boolean } = {}

local function mirror(lines: SurfaceGui)
	if mirrored[lines] then
		return
	end
	mirrored[lines] = true
	local sheet = lines.Parent
	local copy = lines:Clone()
	copy.Name = "Board_" .. (if sheet and sheet.Parent then sheet.Parent.Name else "?")
	copy.Adornee = sheet :: BasePart
	copy.ResetOnSpawn = false
	copy.Parent = player:WaitForChild("PlayerGui")
	lines.Enabled = false
	-- every line the server writes, written here too
	for _, d in lines:GetDescendants() do
		if d:IsA("TextLabel") and d.Name ~= "TextLabel" then
			local mine = copy:FindFirstChild(d.Name, true) :: TextLabel?
			if mine then
				d:GetPropertyChangedSignal("Text"):Connect(function()
					mine.Text = d.Text
				end)
			end
		end
	end
	lines.AncestryChanged:Connect(function()
		if not lines:IsDescendantOf(workspace) then
			copy:Destroy()
			mirrored[lines] = nil
		end
	end)
end

local function look(board: Instance)
	task.spawn(function()
		local sheet = board:WaitForChild("Sheet", 30)
		local lines = sheet and sheet:WaitForChild("Lines", 30)
		if lines and lines:IsA("SurfaceGui") then
			mirror(lines)
		end
	end)
end

function Boards.init() end

function Boards.start()
	task.spawn(function()
		local folder = workspace:WaitForChild("Leaderboards", 120)
		if folder == nil then
			return
		end
		folder.ChildAdded:Connect(look)
		for _, b in folder:GetChildren() do
			look(b)
		end
		-- (a board streamed out and back in is a new instance: copied again)
		folder.DescendantAdded:Connect(function(d)
			if d.Name == "Lines" and d:IsA("SurfaceGui") then
				mirror(d)
			end
		end)
	end)
end

return Boards
