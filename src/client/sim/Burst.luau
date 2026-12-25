--!strict
--!native
-- Turns shells into stars and flies them. The same pattern, seed and elapsed time give the same stars on every client.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Baked = require(ReplicatedStorage.Shared.patterns.Baked)
local Patterns = require(ReplicatedStorage.Shared.Patterns)
local StarBuffer = require(script.Parent.StarBuffer)
local StarMath = require(ReplicatedStorage.Shared.StarMath)

export type Shell = {
	pattern: Patterns.Pattern,
	-- Seconds since the burst.
	age: number,
	-- Whether its stars still have to split.
	willSplit: boolean,
	-- Still climbing: its stars have their slots, but don't fly or show yet.
	isWaiting: boolean,
}

-- One actor's share of the stars.
export type Sky = {
	stars: StarBuffer.StarBuffer,
	-- By the shell's number in the star buffer.
	shells: { [number]: Shell },
	-- Slots that got a new star. Whoever shows the stars takes them with `takeBorn`.
	born: { number },
	-- Slots of stars that wait for their burst. Whoever shows the stars can use the time to get their parts ready.
	waiting: { number },
	-- This share is number `slice` of `sliceCount`.
	slice: number,
	sliceCount: number,
}

local Burst = {}

-- StarMath builds shapes for a viewer who looks along -Z. The player looks along +X.
local FACE_PLAYER = CFrame.lookAlong(Vector3.zero, Vector3.xAxis)

local function shape(pattern: Patterns.Pattern, rng: Random): { Vector3 }
	if pattern.points then
		return StarMath.image(pattern.points, Baked.scale)
	elseif pattern.shape == "ring" then
		return StarMath.ring(pattern.count, rng)
	elseif pattern.shape == "saturn" then
		return StarMath.saturn(pattern.count, rng)
	end
	return StarMath.sphere(pattern.count, rng)
end

--- Moves the stars of one shell, or of all shells, by dt.
local function advance(sky: Sky, dt: number, only: number?)
	local stars, shells = sky.stars, sky.shells
	for slot = 0, stars.capacity - 1 do
		if not StarBuffer.isAlive(stars, slot) then
			continue
		end
		local number = StarBuffer.readFlags(stars, slot)
		if only and number ~= only then
			continue
		end
		local shell = shells[number]
		if shell.isWaiting then
			continue
		end
		local pattern = shell.pattern
		local position, velocity, life = StarBuffer.read(stars, slot)
		position, velocity = StarMath.step(position, velocity, shell.age, dt, pattern.drag, pattern.gravityStart)
		StarBuffer.move(stars, slot, position, velocity, life - dt)
	end
	for number, shell in shells do
		if not shell.isWaiting and (not only or number == only) then
			shell.age += dt
		end
	end
end

--- Turns every star of the shell into several that fly apart.
local function split(sky: Sky, number: number)
	local stars, shell = sky.stars, sky.shells[number]
	local rule = shell.pattern.split
	shell.willSplit = false
	if not rule then
		return
	end

	-- Listed first, so that the new stars don't split again.
	local parents = {}
	for slot = 0, stars.capacity - 1 do
		if StarBuffer.readFlags(stars, slot) == number and StarBuffer.isAlive(stars, slot) then
			table.insert(parents, slot)
		end
	end
	for _, parent in parents do
		local position, velocity, life, maxLife = StarBuffer.read(stars, parent)
		local color = StarBuffer.readColor(stars, parent)
		-- The slot depends on what else is in the sky, but the max life is the same on every client.
		local rng = Random.new(maxLife * 1e6)
		for index, direction in StarMath.split(velocity, rule.count, rng) do
			local newVelocity = velocity + direction * rule.speed
			if index == 1 then
				-- The first one takes over the old star and its trail.
				StarBuffer.move(stars, parent, position, newVelocity, life)
				continue
			end
			local slot = StarBuffer.add(stars, number, false, position, newVelocity, life, maxLife, color)
			if slot then
				table.insert(sky.born, slot)
			end
		end
	end
end

--- An empty share of the sky. Together the shares hold StarBuffer.POOL_SIZE stars.
function Burst.newSky(slice: number, sliceCount: number): Sky
	return {
		stars = StarBuffer.new(StarBuffer.POOL_SIZE // sliceCount),
		shells = {},
		born = {},
		waiting = {},
		slice = slice,
		sliceCount = sliceCount,
	}
end

--- Whether the star in this slot belongs to a shell that has not burst yet.
function Burst.isWaiting(sky: Sky, slot: number): boolean
	return sky.shells[StarBuffer.readFlags(sky.stars, slot)].isWaiting
end

--- Adds this share's stars of a shell that is still climbing. They wait until `ignite` gets the returned number.
function Burst.prepare(sky: Sky, pattern: Patterns.Pattern, origin: Vector3, seed: number): number
	local stars = sky.stars
	local rng = Random.new(seed)
	local number = StarBuffer.newShell(stars)
	sky.shells[number] = { pattern = pattern, age = 0, willSplit = pattern.split ~= nil, isWaiting = true }

	for index, direction in shape(pattern, rng) do
		-- Rolled for every star, so that all shares see the same numbers.
		local color = if pattern.pointColors
			then StarMath.imageColor(pattern.pointColors, index)
			else pattern.colors[rng:NextInteger(1, #pattern.colors)]
		local maxLife = rng:NextNumber(pattern.lifetime.Min, pattern.lifetime.Max)
		if index % sky.sliceCount ~= sky.slice % sky.sliceCount then
			continue
		end
		local target = FACE_PLAYER * direction * pattern.radius
		local velocity = StarMath.launchVelocity(target, pattern.drag, pattern.peakTime)
		local slot = StarBuffer.add(stars, number, false, origin, velocity, maxLife, maxLife, color)
		if slot then
			table.insert(sky.waiting, slot)
		end
	end
	return number
end

--- Lets the stars of a prepared shell fly, `elapsed` seconds after its burst.
function Burst.ignite(sky: Sky, number: number, elapsed: number)
	local stars, shell = sky.stars, sky.shells[number]
	shell.isWaiting = false
	for slot = 0, stars.capacity - 1 do
		if StarBuffer.readFlags(stars, slot) == number and StarBuffer.isAlive(stars, slot) then
			table.insert(sky.born, slot)
		end
	end

	local rule = shell.pattern.split
	if rule and elapsed >= rule.time then
		advance(sky, rule.time, number)
		split(sky, number)
		advance(sky, elapsed - rule.time, number)
	else
		advance(sky, elapsed, number)
	end
end

--- Adds this share's stars of a shell that burst `elapsed` seconds ago.
function Burst.add(sky: Sky, pattern: Patterns.Pattern, origin: Vector3, seed: number, elapsed: number)
	Burst.ignite(sky, Burst.prepare(sky, pattern, origin, seed), elapsed)
end

--- Moves the new stars' slots to the end of `list`. Take them together with the stars' positions: a shell can burst
--- between that and the moment the parts are written, and its parts are still where their last stars burned out.
function Burst.takeBorn(sky: Sky, list: { number })
	table.move(sky.born, 1, #sky.born, #list + 1, list)
	table.clear(sky.born)
end

--- Moves every star by dt. A shell whose time to split falls inside dt splits at exactly that time.
function Burst.update(sky: Sky, dt: number)
	local left = dt
	while true do
		local nextShell: number? = nil
		local wait: number = left
		for number, shell in sky.shells do
			local rule = shell.pattern.split
			if shell.willSplit and not shell.isWaiting and rule and rule.time - shell.age <= wait then
				nextShell = number
				wait = math.max(rule.time - shell.age, 0)
			end
		end
		if not nextShell then
			break
		end
		advance(sky, wait)
		split(sky, nextShell)
		left -= wait
	end
	advance(sky, left)
end

return Burst
