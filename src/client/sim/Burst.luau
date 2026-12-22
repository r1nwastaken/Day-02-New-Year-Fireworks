--!strict
-- Turns a shell into stars. The same pattern, seed and elapsed time give the same stars on every client.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Baked = require(ReplicatedStorage.Shared.patterns.Baked)
local Patterns = require(ReplicatedStorage.Shared.Patterns)
local StarBuffer = require(script.Parent.StarBuffer)
local StarMath = require(ReplicatedStorage.Shared.StarMath)

local Burst = {}

local function shape(pattern: Patterns.Pattern, rng: Random): { Vector3 }
	if pattern.points then
		return StarMath.image(pattern.points, Baked.scale)
	elseif pattern.shape == "ring" then
		return StarMath.ring(pattern.count, rng)
	end
	return StarMath.sphere(pattern.count, rng)
end

--- Adds the stars of a shell that burst `elapsed` seconds ago and returns the shell's number.
function Burst.add(
	stars: StarBuffer.StarBuffer,
	pattern: Patterns.Pattern,
	origin: Vector3,
	seed: number,
	elapsed: number
): number
	local rng = Random.new(seed)
	local shell = StarBuffer.newShell(stars)
	for _, direction in shape(pattern, rng) do
		local color = pattern.colors[rng:NextInteger(1, #pattern.colors)]
		local maxLife = rng:NextNumber(pattern.lifetime.Min, pattern.lifetime.Max)
		if elapsed >= maxLife then
			continue
		end
		local launch = StarMath.launchVelocity(direction * pattern.radius, pattern.drag, pattern.peakTime)
		local position, velocity = StarMath.step(origin, launch, 0, elapsed, pattern.drag, pattern.gravityStart)
		StarBuffer.add(stars, shell, false, position, velocity, maxLife - elapsed, maxLife, color)
	end
	return shell
end

return Burst
