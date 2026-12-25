--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterPlayer = game:GetService("StarterPlayer")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Baked = require(ReplicatedStorage.Shared.patterns.Baked)
local Patterns = require(ReplicatedStorage.Shared.Patterns)
local StarMath = require(ReplicatedStorage.Shared.StarMath)

local sim = StarterPlayer.StarterPlayerScripts.Client.sim
local Burst = require(sim.Burst)
local StarBuffer = require(sim.StarBuffer)

local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it

local ORIGIN = Vector3.new(275, 150, 0)
local ACTOR_COUNT = 4

local function burst(pattern: Patterns.Pattern, seed: number, elapsed: number): StarBuffer.StarBuffer
	local sky = Burst.newSky(1, 1)
	Burst.add(sky, pattern, ORIGIN, seed, elapsed)
	return sky.stars
end

--- The bytes of every living star, sorted.
local function records(stars: StarBuffer.StarBuffer): { string }
	local list = {}
	for slot = 0, stars.capacity - 1 do
		if StarBuffer.isAlive(stars, slot) then
			table.insert(list, buffer.readstring(stars.data, slot * StarBuffer.STRIDE, StarBuffer.STRIDE))
		end
	end
	table.sort(list)
	return list
end

--- Where every living star is, in the order they were added.
local function positions(stars: StarBuffer.StarBuffer): { Vector3 }
	local list = {}
	for slot = 0, stars.capacity - 1 do
		if StarBuffer.isAlive(stars, slot) then
			table.insert(list, (StarBuffer.read(stars, slot)))
		end
	end
	return list
end

local function alive(sky: Burst.Sky): number
	return sky.stars.capacity - sky.stars.freeCount
end

local function bytes(stars: StarBuffer.StarBuffer): string
	return buffer.tostring(stars.data)
end

describe("burst", function()
	for name, pattern in Patterns do
		it(`gives byte-identical {name} stars for the same seed and time`, function()
			local expected = bytes(burst(pattern, 7, 0.5))
			-- Compared with ==, because a failed toBe would print 147 KB.
			expect(bytes(burst(pattern, 7, 0.5)) == expected).toBe(true)
			expect(bytes(burst(pattern, 7, 0.6)) == expected).toBe(false)
			expect(bytes(burst(pattern, 8, 0.5)) == expected).toBe(false)
		end)
	end

	it("starts every star at the burst", function()
		local stars = burst(Patterns.peony, 1, 0)
		expect(stars.capacity - stars.freeCount).toBe(Patterns.peony.count)
		for slot = 0, Patterns.peony.count - 1 do
			local position, _, life, maxLife = StarBuffer.read(stars, slot)
			expect(position).toEqual(ORIGIN)
			expect(life).toBe(maxLife)
		end
	end)

	it("leaves out stars that have already burned out", function()
		local peony = Patterns.peony
		local halfway = (peony.lifetime.Min + peony.lifetime.Max) / 2
		local left = StarBuffer.POOL_SIZE - burst(peony, 1, halfway).freeCount
		expect(left).toBeGreaterThan(0)
		expect(left).toBeLessThan(peony.count)
		expect(burst(peony, 1, peony.lifetime.Max).freeCount).toBe(StarBuffer.POOL_SIZE)
	end)
end)

describe("prepare", function()
	for name, pattern in Patterns do
		it(`holds the {name} stars still until the burst`, function()
			local sky = Burst.newSky(1, 1)
			local number = Burst.prepare(sky, pattern, ORIGIN, 7)
			Burst.update(sky, 2.5)
			expect(alive(sky)).toBe(pattern.count)
			expect(#sky.waiting).toBe(pattern.count)
			expect(#sky.born).toBe(0)
			expect(Burst.isWaiting(sky, 0)).toBe(true)

			Burst.ignite(sky, number, 0.5)
			expect(Burst.isWaiting(sky, 0)).toBe(false)
			expect(#sky.born).toBe(pattern.count)
			expect(bytes(sky.stars) == bytes(burst(pattern, 7, 0.5))).toBe(true)
		end)
	end

	it("leaves a shell that bursts after the positions were read for the next frame", function()
		local sky = Burst.newSky(1, 1)
		local number = Burst.prepare(sky, Patterns.peony, ORIGIN, 7)
		local thisFrame: { number }, nextFrame: { number } = {}, {}
		Burst.update(sky, 1 / 60)
		Burst.takeBorn(sky, thisFrame)
		Burst.ignite(sky, number, 0)
		expect(#thisFrame).toBe(0)

		Burst.update(sky, 1 / 60)
		Burst.takeBorn(sky, nextFrame)
		expect(#nextFrame).toBe(Patterns.peony.count)
		expect(#sky.born).toBe(0)
	end)

	it("does not hold back the shells that already burst", function()
		local sky = Burst.newSky(1, 1)
		Burst.add(sky, Patterns.peony, ORIGIN, 7, 0)
		Burst.prepare(sky, Patterns.crossette, ORIGIN, 8)
		Burst.update(sky, Patterns.peony.lifetime.Max)
		expect(alive(sky)).toBe(Patterns.crossette.count)
	end)
end)

describe("actor split", function()
	for name, pattern in Patterns do
		it(`shares {name} stars out evenly, each to one actor`, function()
			local together = {}
			local smallest: number, largest: number = math.huge, 0
			for slice = 1, ACTOR_COUNT do
				local sky = Burst.newSky(slice, ACTOR_COUNT)
				expect(sky.stars.capacity).toBe(1024)
				Burst.add(sky, pattern, ORIGIN, 7, 0)
				smallest = math.min(smallest, alive(sky))
				largest = math.max(largest, alive(sky))
				table.move(records(sky.stars), 1, alive(sky), #together + 1, together)
			end
			table.sort(together)

			expect(largest - smallest).toBeLessThanOrEqual(1)
			expect(#together).toBe(pattern.count)
			-- The same stars as in an undivided sky, so none is missing or there twice.
			expect(table.concat(together) == table.concat(records(burst(pattern, 7, 0)))).toBe(true)
		end)
	end
end)

describe("direction", function()
	it("shows 2027 upright and unmirrored to a player who looks along +X", function()
		local pattern = Patterns["2027"]
		local stars = burst(pattern, 1, pattern.peakTime)
		local targets = StarMath.image(pattern.points :: buffer, Baked.scale)
		for index, target in targets do
			local offset = StarBuffer.read(stars, index - 1) - ORIGIN
			-- The player's right is +Z.
			local expected = Vector3.new(0, target.Y, target.X) * pattern.radius
			expect((offset - expected).Magnitude).toBeLessThan(0.01)
		end
	end)
end)

describe("update", function()
	it("flies the same way at any frame rate", function()
		for name, pattern in Patterns do
			local sky = Burst.newSky(1, 1)
			Burst.add(sky, pattern, ORIGIN, 3, 0)
			for _ = 1, 90 do
				Burst.update(sky, 1 / 60)
			end
			local late = burst(pattern, 3, 1.5)
			expect(alive(sky)).toBe(late.capacity - late.freeCount)
			local expected = positions(late)
			for index, position in positions(sky.stars) do
				local distance = (position - expected[index]).Magnitude
				if distance > 0.05 then
					error(`{name} star {index} is {distance} studs off`)
				end
			end
		end
	end)

	it("splits every crossette star into four once", function()
		local crossette = Patterns.crossette
		local sky = Burst.newSky(1, 1)
		Burst.add(sky, crossette, ORIGIN, 1, 0)
		Burst.update(sky, 0.89)
		expect(alive(sky)).toBe(crossette.count)
		Burst.update(sky, 0.02)
		expect(alive(sky)).toBe(crossette.count * 4)
		expect(#sky.born).toBe(crossette.count * 4)
		Burst.update(sky, 0.5)
		expect(alive(sky)).toBe(crossette.count * 4)
	end)

	it("frees every slot when the stars burn out", function()
		local sky = Burst.newSky(1, 1)
		for _, pattern in Patterns do
			Burst.add(sky, pattern, ORIGIN, 1, 0)
		end
		for _ = 1, 42 do
			Burst.update(sky, 0.1)
		end
		expect(alive(sky)).toBe(0)
	end)
end)
