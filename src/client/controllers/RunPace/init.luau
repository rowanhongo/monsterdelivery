--!strict
-- RunPace  (client controller)  Skullduggery
--
-- OWNS: how fast YOUR skeleton's run clip plays (2026-12-08, the user: "someone complained that
--   the running animations are not smooth. They don't feel smooth, and I think it's just how
--   jittery it is on the skeleton"). Measured in Play: Roblox's own Animate plays the R15 run at
--   1.41x at our WalkSpeed (25.6 x 1.25 / 16, over a height scale of the skeleton's hip 2.79 / 2):
--   a 0.44 s stride, the thin bone legs flicking from pose to pose. Its knob for tall rigs
--   (a ScaleDampeningPercent value) did nothing here (tried, measured: still 1.43). So every frame
--   the run track, once it's the one playing, is set to the pace of a longer stride: `STRIDE`
--   times the height scale Animate uses, 1.12x at full speed (a 0.55 s stride), a little glide in
--   the feet that on a skeleton reads as a lope. The walk below it is left to Animate. Your own
--   character's tracks replicate to everyone, so they all see the same run.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local RunPace = {}

local STRIDE = 1.28 -- how much longer than Animate's stride (1.41x -> 1.12x at WalkSpeed 25.6)
local HIP = 2 -- Animate's HumanoidHipHeight, its height scale's 1

function RunPace.init() end

function RunPace.start()
	local player = Players.LocalPlayer
	local runId: string? = nil
	local track: AnimationTrack? = nil
	local hum: Humanoid? = nil

	local function watch(character: Model)
		track = nil
		local h = character:WaitForChild("Humanoid", 10) :: Humanoid?
		local animate = character:WaitForChild("Animate", 10)
		if h == nil or animate == nil then
			return
		end
		hum = h
		local run = animate:WaitForChild("run", 5)
		local anim = run and run:FindFirstChildOfClass("Animation")
		runId = anim and anim.AnimationId
		local animator = h:WaitForChild("Animator", 5) :: Animator?
		if animator then
			animator.AnimationPlayed:Connect(function(t: AnimationTrack)
				if runId and t.Animation and t.Animation.AnimationId == runId then
					track = t
				end
			end)
		end
	end
	player.CharacterAdded:Connect(watch)
	if player.Character then
		task.spawn(watch, player.Character)
	end

	RunService.RenderStepped:Connect(function()
		local t, h = track, hum
		if t == nil or h == nil or not t.IsPlaying or t.WeightCurrent < 0.5 then
			return
		end
		local root = h.RootPart
		if root == nil then
			return
		end
		local v = root.AssemblyLinearVelocity
		local speed = Vector3.new(v.X, 0, v.Z).Magnitude
		-- (Animate's own: speed / 16 x 1.25 over the height scale; ours over a longer stride)
		local scale = h.HipHeight / HIP * STRIDE
		local want = math.max(speed / 16 * 1.25 / scale, 1)
		if math.abs(t.Speed - want) > 0.02 then
			t:AdjustSpeed(want)
		end
	end)
end

return RunPace
