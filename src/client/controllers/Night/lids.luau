--!strict
-- Night/lids  (client)  Skullduggery
--
-- A SKELETON'S EYES SHUT in the dark, or their glow gives everyone away: a black ball over each eye.
-- NOT by hiding the eyes themselves: any change to a piece of a body makes Roblox build the whole
-- body's picture again, and the body was gone for half a second every time the lights went out (the
-- user, 2026-12-24: "you visually see like your body disappear and then go again"; filmed frame by
-- frame). The lids stay out of the body, as the weapons do (services/Night/hands).

local Lids = {}

local folder: Folder? = nil
local shut: { [Model]: { Instance | RBXScriptConnection } } = {}

local function open(model: Model)
	local all = shut[model]
	shut[model] = nil
	for _, o in all or {} do
		if typeof(o) == "RBXScriptConnection" then
			o:Disconnect()
		else
			(o :: Instance):Destroy()
		end
	end
end

function Lids.set(model: Model, closed: boolean)
	open(model)
	local eye = model:FindFirstChild("EyeGlow") :: BasePart?
	if not closed or eye == nil or not model:IsDescendantOf(workspace) then
		return
	end
	local into = folder
	if into == nil then
		into = Instance.new("Folder")
		into.Name = "EyeLids"
		into.Parent = workspace
		folder = into
	end
	local all: { Instance | RBXScriptConnection } = {}
	-- (both eyes are one piece, as wide as the two of them)
	local size = eye.Size.Y
	local out = (eye.Size.X - size) / 2
	for _, side in { -1, 1 } do
		local lid = Instance.new("Part")
		lid.Name = "Lid"
		lid.Shape = Enum.PartType.Ball
		lid.Size = Vector3.one * size * 1.35
		lid.Color = Color3.new(0, 0, 0)
		lid.Material = Enum.Material.Neon
		lid.CanCollide = false
		lid.CanQuery = false
		lid.CanTouch = false
		lid.CastShadow = false
		lid.Massless = true
		lid.CFrame = eye.CFrame * CFrame.new(side * out, 0, 0)
		local weld = Instance.new("Weld")
		weld.Part0 = eye
		weld.Part1 = lid
		weld.C0 = CFrame.new(side * out, 0, 0)
		weld.Parent = lid
		lid.Parent = into
		table.insert(all, lid)
	end
	-- (a body taken away takes its lids with it)
	table.insert(
		all,
		model.AncestryChanged:Connect(function()
			if not model:IsDescendantOf(workspace) then
				open(model)
			end
		end)
	)
	shut[model] = all
end

-- everyone's open
function Lids.clear()
	for model in table.clone(shut) do
		open(model)
	end
end

return Lids
