--!strict
--!native
-- Pure star math. Units are studs and seconds; the caller passes in RNG and time.

local StarMath = {}

-- Real gravity at Roblox's scale, where 1 stud is 0.28 m.
StarMath.GRAVITY = 9.81 / 0.28

-- A star fades in this many steps: changing how solid it is on every frame is slow.
StarMath.FADE_STEPS = 5

-- The share of a star's life after which it starts to fade.
local FADE_START = 0.7
local GOLDEN_ANGLE = math.pi * (3 - math.sqrt(5))
-- Moves the lattice off the poles, where a plain Fibonacci sphere bunches up.
local POLE_OFFSET = 0.36
-- How big Saturn's ball is next to its ring, and the share of the stars in the ring.
local BALL_SIZE = 0.5
local RING_SHARE = 0.4
-- Rings lean at most this far from facing the shore. Any further and they look like a line.
local MAX_RING_TILT = math.rad(60)

--- How far a star launched at 1 stud/s gets in the given time.
local function reach(drag: number, time: number): number
	if drag == 0 then
		return time
	end
	return (1 - math.exp(-drag * time)) / drag
end

--- Evenly spread unit directions, the whole sphere turned at random.
function StarMath.sphere(count: number, rng: Random): { Vector3 }
	local turn = CFrame.fromAxisAngle(rng:NextUnitVector(), rng:NextNumber(0, 2 * math.pi))
	local directions = table.create(count) :: { Vector3 }
	for index = 0, count - 1 do
		local y = 1 - 2 * (index + POLE_OFFSET) / (count - 1 + 2 * POLE_OFFSET)
		local radius = math.sqrt(1 - y * y)
		local angle = index * GOLDEN_ANGLE
		directions[index + 1] = turn * Vector3.new(radius * math.cos(angle), y, radius * math.sin(angle))
	end
	return directions
end

--- Evenly spread unit directions around a circle that faces the shore, tilted at random.
function StarMath.ring(count: number, rng: Random): { Vector3 }
	local axisAngle = rng:NextNumber(0, 2 * math.pi)
	local axis = Vector3.new(math.cos(axisAngle), math.sin(axisAngle), 0)
	local turn = CFrame.fromAxisAngle(axis, rng:NextNumber(0, MAX_RING_TILT))
	local directions = table.create(count) :: { Vector3 }
	for index = 0, count - 1 do
		local angle = 2 * math.pi * index / count
		directions[index + 1] = turn * Vector3.new(math.cos(angle), math.sin(angle), 0)
	end
	return directions
end

--- A ball with a ring around it. The ring's directions are unit vectors, the ball's are shorter.
function StarMath.saturn(count: number, rng: Random): { Vector3 }
	local directions = StarMath.ring(math.round(count * RING_SHARE), rng)
	for _, direction in StarMath.sphere(count - #directions, rng) do
		table.insert(directions, direction * BALL_SIZE)
	end
	return directions
end

--- Unit directions at right angles to the star's flight, for a star that splits.
function StarMath.split(velocity: Vector3, count: number, rng: Random): { Vector3 }
	local frame = CFrame.lookAlong(Vector3.zero, velocity) * CFrame.Angles(0, 0, rng:NextNumber(0, 2 * math.pi))
	local directions = table.create(count) :: { Vector3 }
	for index = 0, count - 1 do
		local angle = 2 * math.pi * index / count
		directions[index + 1] = frame * Vector3.new(math.cos(angle), math.sin(angle), 0)
	end
	return directions
end

--- Targets in [-1, 1] from baked int16 pairs, in the plane that faces the shore.
function StarMath.image(points: buffer, scale: number): { Vector3 }
	local count = buffer.len(points) / 4
	local targets = table.create(count) :: { Vector3 }
	for index = 0, count - 1 do
		local x = buffer.readi16(points, index * 4) / scale
		local y = buffer.readi16(points, index * 4 + 2) / scale
		targets[index + 1] = Vector3.new(x, y, 0)
	end
	return targets
end

--- The color of one baked point, from three bytes each. The first index is 1, as in the list of targets.
function StarMath.imageColor(colors: buffer, index: number): Color3
	local offset = (index - 1) * 3
	return Color3.fromRGB(
		buffer.readu8(colors, offset),
		buffer.readu8(colors, offset + 1),
		buffer.readu8(colors, offset + 2)
	)
end

--- The velocity that carries a star from the burst to its target at peakTime, against drag and without gravity.
function StarMath.launchVelocity(target: Vector3, drag: number, peakTime: number): Vector3
	return target / reach(drag, peakTime)
end

--- Moves a star by dt and returns its new position and velocity. Gravity starts at the age of gravityStart.
--- The formula is exact, so every frame rate gives the same flight.
function StarMath.step(
	position: Vector3,
	velocity: Vector3,
	age: number,
	dt: number,
	drag: number,
	gravityStart: number
): (Vector3, Vector3)
	local fallTime = math.clamp(age + dt - gravityStart, 0, dt)
	local fallReach = reach(drag, fallTime)
	local fallSpeed = StarMath.GRAVITY * fallReach
	local fall = if drag == 0
		then StarMath.GRAVITY * fallTime * fallTime / 2
		else StarMath.GRAVITY * (fallTime - fallReach) / drag

	local newPosition = position + velocity * reach(drag, dt) - Vector3.new(0, fall, 0)
	local newVelocity = velocity * math.exp(-drag * dt) - Vector3.new(0, fallSpeed, 0)
	return newPosition, newVelocity
end

--- How many of the FADE_STEPS a star has faded, from 0 to FADE_STEPS when it burns out.
function StarMath.fadeStep(life: number, maxLife: number): number
	local share = (1 - life / maxLife - FADE_START) / (1 - FADE_START)
	return math.clamp(share * StarMath.FADE_STEPS // 1, 0, StarMath.FADE_STEPS)
end

return StarMath
