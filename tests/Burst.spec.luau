--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterPlayer = game:GetService("StarterPlayer")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Patterns = require(ReplicatedStorage.Shared.Patterns)

local sim = StarterPlayer.StarterPlayerScripts.Client.sim
local Burst = require(sim.Burst)
local StarBuffer = require(sim.StarBuffer)

local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it

local ORIGIN = Vector3.new(275, 150, 0)

local function burst(pattern: Patterns.Pattern, seed: number, elapsed: number): StarBuffer.StarBuffer
	local stars = StarBuffer.new(StarBuffer.POOL_SIZE)
	Burst.add(stars, pattern, ORIGIN, seed, elapsed)
	return stars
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
		local alive = StarBuffer.POOL_SIZE - burst(peony, 1, halfway).freeCount
		expect(alive).toBeGreaterThan(0)
		expect(alive).toBeLessThan(peony.count)
		expect(burst(peony, 1, peony.lifetime.Max).freeCount).toBe(StarBuffer.POOL_SIZE)
	end)
end)
