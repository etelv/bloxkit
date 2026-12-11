-- Little moments of feedback: sparkle bursts in the world, screen confetti, one-shot sounds.
local Debris = game:GetService("Debris")
local SoundService = game:GetService("SoundService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Ui = require(ReplicatedStorage.KitClient.Ui)

local Fx = {}

local rng = Random.new()

-- Sounds that ship with every Roblox client, so they need no uploaded asset.
Fx.sounds = {
	ping = "rbxasset://sounds/electronicpingshort.wav",
}

-- True while the kit's tools are playtesting (they set Workspace's "TestRun" attribute), so test runs are silent.
-- Only ever in Studio: a published game can't be muted by a leftover flag.
function Fx.muted(): boolean
	return game:GetService("RunService"):IsStudio() and workspace:GetAttribute("TestRun") ~= nil
end

function Fx.sound(id: string, volume: number?, pitch: number?)
	if Fx.muted() then
		return
	end
	local sound = Instance.new("Sound")
	sound.SoundId = id
	sound.Volume = volume or 0.5
	sound.PlaybackSpeed = pitch or 1
	sound.Parent = SoundService
	sound:Play()
	Debris:AddItem(sound, 3)
end

-- A burst of sparkles at a point in the world (seen by this player only).
function Fx.burst(position: Vector3, color: Color3?, count: number?)
	local part = Instance.new("Part")
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.Transparency = 1
	part.Size = Vector3.one
	part.CFrame = CFrame.new(position)
	local emitter = Instance.new("ParticleEmitter")
	emitter.Color = ColorSequence.new(color or Color3.new(1, 1, 1))
	emitter.LightEmission = 1
	emitter.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.7), NumberSequenceKeypoint.new(1, 0) })
	emitter.Speed = NumberRange.new(8, 16)
	emitter.Lifetime = NumberRange.new(0.4, 0.8)
	emitter.SpreadAngle = Vector2.new(180, 180)
	emitter.Drag = 4
	emitter.Enabled = false
	emitter.Parent = part
	part.Parent = workspace
	emitter:Emit(count or 24)
	Debris:AddItem(part, 2)
end

-- Paper confetti falling over the whole screen.
function Fx.confetti(count: number?)
	local gui = Ui.screen("Confetti", 60)
	for _ = 1, count or 90 do
		local x = rng:NextNumber()
		local piece = Ui.new("Frame", {
			Size = UDim2.fromOffset(rng:NextInteger(8, 14), rng:NextInteger(12, 20)),
			Position = UDim2.fromScale(x, -0.05 - rng:NextNumber() * 0.2),
			BackgroundColor3 = Color3.fromHSV(rng:NextNumber(), 0.75, 1),
			BorderSizePixel = 0,
			Rotation = rng:NextInteger(0, 360),
			Parent = gui,
		})
		local seconds = rng:NextNumber(1.8, 3.2)
		Ui.tween(piece, seconds, {
			Position = UDim2.fromScale(x + rng:NextNumber(-0.15, 0.15), 1.1),
			Rotation = piece.Rotation + rng:NextInteger(-540, 540),
		}, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		Debris:AddItem(piece, seconds)
	end
end

return Fx
