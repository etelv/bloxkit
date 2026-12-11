-- Eases the sky, haze and music to the zone the player is climbing through. Each zone's track (Config
-- zone.music, Roblox's licensed APM library) loops quietly and crossfades into the next.
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local Ui = require(ReplicatedStorage.KitClient.Ui)
local Fx = require(ReplicatedStorage.KitClient.Fx)

local Ambience = {}

local VOLUME = 0.3
local tracks: { [string]: Sound } = {}
local current: Sound? = nil
local muted = Fx.muted() -- silent during the tools' playtests

local function track(id: string): Sound
	if not tracks[id] then
		local sound = Instance.new("Sound")
		sound.Name = "Music"
		sound.SoundId = id
		sound.Looped = true
		sound.Volume = 0
		sound.Parent = SoundService
		tracks[id] = sound
	end
	return tracks[id]
end

function Ambience.set(zone, seconds: number?)
	local a = zone.ambience
	local t = seconds or 3
	Ui.tween(Lighting, t, { ClockTime = a.clock })
	local atmosphere = Lighting:FindFirstChildOfClass("Atmosphere")
	if atmosphere then
		Ui.tween(atmosphere, t, { Haze = a.haze, Density = a.density, Color = a.color })
	end
	if zone.music then
		local nextTrack = track(zone.music)
		if nextTrack ~= current then
			if current then
				Ui.tween(current, 2, { Volume = 0 })
			end
			current = nextTrack
			if not nextTrack.IsPlaying then
				nextTrack:Play()
			end
			Ui.tween(nextTrack, 2, { Volume = if muted then 0 else VOLUME })
		end
	end
end

-- Mutes or unmutes the music; returns whether it's now muted.
function Ambience.toggleMusic(): boolean
	muted = not muted
	if current then
		Ui.tween(current, 0.4, { Volume = if muted then 0 else VOLUME })
	end
	return muted
end

return Ambience
