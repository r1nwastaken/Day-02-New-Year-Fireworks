--!strict
-- How burst flashes fade, light the houses and share the few lights. Pure: the time is passed in.

export type Flash = { color: Color3, startTime: number }

local FlashRules = {}

-- More lights than this cost too many frames.
FlashRules.MAX_LIGHTS = 4

-- Seconds until a flash is gone.
local DURATION = 0.5
-- How far a fresh flash pulls the ambient light toward its color, from 0 to 1.
local AMBIENT_TINT = 0.35

--- From 1 at the burst to 0 when the flash is over.
function FlashRules.strength(flash: Flash, now: number): number
	return math.clamp(1 - (now - flash.startTime) / DURATION, 0, 1)
end

--- The index of the flash that will be missed least. There must be at least one.
function FlashRules.dimmest(flashes: { Flash }, now: number): number
	local dimmest, lowest = 1, math.huge
	for index, flash in flashes do
		local strength = FlashRules.strength(flash, now)
		if strength < lowest then
			dimmest, lowest = index, strength
		end
	end
	return dimmest
end

--- The ambient light while the flashes burn. `base` is the light without them.
function FlashRules.ambient(base: Color3, flashes: { Flash }, now: number): Color3
	local ambient = base
	for _, flash in flashes do
		ambient = ambient:Lerp(flash.color, FlashRules.strength(flash, now) * AMBIENT_TINT)
	end
	return ambient
end

return FlashRules
