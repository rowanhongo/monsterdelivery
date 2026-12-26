--!strict
-- Night/darkview  (client)  Skullduggery
--
-- WHAT YOU CAN STILL SEE IN THE DARK (the user, 2026-12-26: "when your lights are out, your revolver is
-- equipped. I don't know if there's a way they only see the revolver"): the dark is a tint over the whole
-- picture, so the few things that show are drawn again over it: your revolver, held up in your hand
-- (Night/fight), and a thrown knife going by where it is. One ViewportFrame, looking through the same camera, with
-- nothing else in it.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local DarkView = {}

local player = Players.LocalPlayer

type Item = { copy: Model, from: () -> CFrame? }
local items: { [any]: Item } = {}
local view: ViewportFrame? = nil

-- show a copy of `source` where `from` says it is, till DarkView.drop(key)
function DarkView.add(key: any, source: Model, from: () -> CFrame?): Model?
	DarkView.drop(key)
	local v = view
	if v == nil then
		return nil
	end
	local copy = source:Clone()
	for _, d in copy:GetDescendants() do
		if d:IsA("BasePart") then
			d.Anchored = true
		elseif d:IsA("LuaSourceContainer") or d:IsA("ParticleEmitter") or d:IsA("Trail") then
			d:Destroy()
		end
	end
	copy.Parent = v
	items[key] = { copy = copy, from = from }
	return copy
end

-- the shot's star, over the gun (`draw`: Paper.flash)
function DarkView.flash(draw: (Instance, number, number) -> Frame): Frame?
	local gui = view and view.Parent
	return if gui then draw(gui, workspace.CurrentCamera.ViewportSize.Y / 1300, 2) else nil
end

function DarkView.drop(key: any)
	local i = items[key]
	if i then
		items[key] = nil
		i.copy:Destroy()
	end
end

function DarkView.start()
	local gui = Instance.new("ScreenGui")
	gui.Name = "DarkView"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.ScreenInsets = Enum.ScreenInsets.None
	gui.DisplayOrder = 1
	gui.Enabled = false
	local v = Instance.new("ViewportFrame")
	v.Size = UDim2.fromScale(1, 1)
	v.BackgroundTransparency = 1
	v.Ambient = Color3.fromRGB(190, 190, 205)
	v.LightColor = Color3.fromRGB(255, 240, 215)
	v.Parent = gui
	local cam = Instance.new("Camera")
	cam.Parent = v
	v.CurrentCamera = cam
	view = v
	gui.Parent = player:WaitForChild("PlayerGui")
	RunService:BindToRenderStep("DarkView", Enum.RenderPriority.Last.Value, function()
		local any = next(items) ~= nil
		if gui.Enabled ~= any then
			gui.Enabled = any
		end
		if not any then
			return
		end
		local real = workspace.CurrentCamera
		cam.CFrame = real.CFrame
		cam.FieldOfView = real.FieldOfView
		-- (lit from your own eyes, or a dark gun seen from behind is a smudge)
		v.LightDirection = real.CFrame:VectorToWorldSpace(Vector3.new(0.5, -0.8, -0.8))
		for _, i in table.clone(items) do
			local at = i.from()
			if at == nil then
				i.copy.Parent = nil
			else
				if i.copy.Parent == nil then
					i.copy.Parent = v
				end
				i.copy:PivotTo(at)
			end
		end
	end)
end

return DarkView
