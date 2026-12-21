--!strict
-- util/ClassicJoints  Skullduggery
--
-- A body dressed from a HumanoidDescription (ApplyDescription, CreateHumanoidModelFromDescription)
-- now comes with AnimationConstraint joints, not Motor6Ds (found in Play, 2026-11-29: the camera
-- in both hands never took its pose on an avatar). Everything that poses a body here (the held
-- camera, the arm swing: controllers/FirstPerson) works on Motor6Ds, so each joint is put back as
-- the Motor6D it stands for: Part0/Part1 the attachments' parts, C0/C1 their places on them, the
-- same name, in the same part. Animations play on Motor6Ds as before.

local ClassicJoints = {}

function ClassicJoints.apply(model: Model): number
	local n = 0
	for _, d in model:GetDescendants() do
		if d:IsA("AnimationConstraint") then
			local a0, a1 = d.Attachment0, d.Attachment1
			local p0 = a0 and a0.Parent
			local p1 = a1 and a1.Parent
			if a0 and a1 and p0 and p1 and p0:IsA("BasePart") and p1:IsA("BasePart") then
				local m = Instance.new("Motor6D")
				m.Name = d.Name
				m.Part0 = p0
				m.Part1 = p1
				m.C0 = a0.CFrame
				m.C1 = a1.CFrame
				m.Parent = d.Parent
				d:Destroy()
				n += 1
			end
		end
	end
	return n
end

return ClassicJoints
