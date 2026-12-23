--!strict
-- The sounds of the show. Each one starts when it has travelled from its place to the camera.
local ContentProvider = game:GetService("ContentProvider")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local Workspace = game:GetService("Workspace")

local EffectAnchor = require(script.Parent.EffectAnchor)
local Janitor = require(ReplicatedStorage.Packages.Janitor)
local Pool = require(script.Parent.Pool)
local ShowClock = require(ReplicatedStorage.Shared.ShowClock)
local SoundRules = require(ReplicatedStorage.Shared.SoundRules)
local assets = require(ReplicatedStorage.Shared.assets.sounds)

type SoundName = "launch" | "whistle" | "boom_1" | "boom_2" | "boom_3" | "crackle" | "hiss"

export type Voice = { holder: Attachment, sound: Sound, equalizer: EqualizerSoundEffect }

local ShellSounds = {}

-- Voices are how many of a sound are made at the start.
local SOUNDS: { [SoundName]: { id: string, volume: number, voices: number } } = {
	launch = { id = assets.launch, volume = 0.8, voices = 24 },
	whistle = { id = assets.whistle, volume = 0.3, voices = 24 },
	boom_1 = { id = assets.boom_1, volume = 1.5, voices = 12 },
	boom_2 = { id = assets.boom_2, volume = 1.5, voices = 12 },
	boom_3 = { id = assets.boom_3, volume = 1.5, voices = 12 },
	crackle = { id = assets.crackle, volume = 0.5, voices = 24 },
	hiss = { id = assets.hiss, volume = 0.6, voices = 12 },
}
local BOOMS: { SoundName } = { "boom_1", "boom_2", "boom_3" }

-- Sounds are at full volume up to the first distance, in studs. The second one is beyond the map.
local FULL_VOLUME_DISTANCE = 150
local MAX_DISTANCE = 5000

local group = Instance.new("SoundGroup")
group.Name = "Fireworks"
-- The echo off the houses.
local echo = Instance.new("ReverbSoundEffect")
echo.DecayTime = 3
echo.Density = 0.6
echo.Diffusion = 0.7
echo.DryLevel = 0
echo.WetLevel = -10
echo.Parent = group
group.Parent = SoundService

local function createVoice(name: SoundName): Voice
	local holder = Instance.new("Attachment")
	holder.Name = name
	local sound = Instance.new("Sound")
	sound.SoundId = SOUNDS[name].id
	sound.Volume = SOUNDS[name].volume
	sound.RollOffMode = Enum.RollOffMode.Inverse
	sound.RollOffMinDistance = FULL_VOLUME_DISTANCE
	sound.RollOffMaxDistance = MAX_DISTANCE
	sound.SoundGroup = group
	local equalizer = Instance.new("EqualizerSoundEffect")
	equalizer.LowGain = 0
	equalizer.MidGain = 0
	equalizer.Parent = sound
	sound.Parent = holder
	holder.Parent = EffectAnchor
	return { holder = holder, sound = sound, equalizer = equalizer }
end

local pools: { [SoundName]: Pool.Pool<Voice> } = {}
for name, settings in SOUNDS do
	pools[name] = Pool.new(settings.voices, function()
		return createVoice(name)
	end)
end

--- Loads every sound, so that none starts late the first time it plays. Yields until they are loaded.
function ShellSounds.preload()
	local sounds: { Sound } = {}
	for _, pool in pools do
		-- All voices, not one of each: every Sound loads for itself.
		for _, voice in pool.free do
			table.insert(sounds, voice.sound)
		end
	end
	ContentProvider:PreloadAsync(sounds)
end

local function distanceTo(position: Vector3): number
	return (Workspace.CurrentCamera.CFrame.Position - position).Magnitude
end

--- Plays a sound that was made at `position`, `elapsed` show seconds ago. The janitor stops it.
local function play(janitor: Janitor.Janitor, name: SoundName, position: Vector3, elapsed: number): Voice
	local pool = pools[name]
	local voice = Pool.take(pool)
	local sound = voice.sound
	janitor:Add(function()
		sound:Stop()
		Pool.giveBack(pool, voice)
	end, true)

	local distance = distanceTo(position)
	voice.holder.WorldPosition = position
	voice.equalizer.HighGain = SoundRules.highGain(distance)
	local wait = SoundRules.delay(distance) - elapsed
	sound.PlaybackSpeed = ShowClock.scale()
	if wait > 0 then
		janitor:Add(
			task.delay(ShowClock.toReal(wait), function()
				sound.TimePosition = 0
				sound:Play()
			end),
			true
		)
	elseif -wait < sound.TimeLength then
		-- The shell was late, so its sound has already begun.
		sound.TimePosition = -wait
		sound:Play()
	end
	return voice
end

--- The mortar's thump and the whistle. Move the whistle's holder along with the shell.
function ShellSounds.launch(janitor: Janitor.Janitor, position: Vector3, elapsed: number): Voice
	play(janitor, "launch", position, elapsed)
	return play(janitor, "whistle", position, elapsed)
end

--- The sounds of a burst. The whistle ends when they arrive.
function ShellSounds.burst(
	janitor: Janitor.Janitor,
	isWillow: boolean,
	position: Vector3,
	elapsed: number,
	rng: Random,
	whistle: Voice
)
	local wait = math.max(SoundRules.delay(distanceTo(position)) - elapsed, 0)
	janitor:Add(
		task.delay(ShowClock.toReal(wait), function()
			whistle.sound:Stop()
		end),
		true
	)
	play(janitor, BOOMS[rng:NextInteger(1, #BOOMS)], position, elapsed)
	play(janitor, "crackle", position, elapsed)
	if isWillow then
		play(janitor, "hiss", position, elapsed)
	end
end

return ShellSounds
