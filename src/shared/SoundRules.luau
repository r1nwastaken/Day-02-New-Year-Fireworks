--!strict
-- What distance does to a sound.

local SoundRules = {}

-- Studs per second: 343 m/s, and a stud is 0.28 m.
local SPEED_OF_SOUND = 1225
-- Up to this many studs a sound keeps its high notes. Then it loses a decibel every STUDS_PER_DECIBEL.
local CLEAR_DISTANCE = 150
local STUDS_PER_DECIBEL = 40
local MAX_LOSS = 24

--- Seconds until the sound arrives.
function SoundRules.delay(distance: number): number
	return distance / SPEED_OF_SOUND
end

--- HighGain for an EqualizerSoundEffect, in decibels.
function SoundRules.highGain(distance: number): number
	return -math.clamp((distance - CLEAR_DISTANCE) / STUDS_PER_DECIBEL, 0, MAX_LOSS)
end

return SoundRules
