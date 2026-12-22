--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterPlayer = game:GetService("StarterPlayer")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local StarBuffer = require(StarterPlayer.StarterPlayerScripts.Client.sim.StarBuffer)

local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it

local WHITE = Color3.new(1, 1, 1)

--- Adds stars or reflections to a shell and returns how many found room.
local function fill(stars: StarBuffer.StarBuffer, shell: number, count: number, isReflection: boolean): number
	local added = 0
	for _ = 1, count do
		if StarBuffer.add(stars, shell, isReflection, Vector3.zero, Vector3.zero, 1, 1, WHITE) then
			added += 1
		end
	end
	return added
end

--- Living stars and reflections of one shell.
local function countShell(stars: StarBuffer.StarBuffer, shell: number): (number, number)
	local real, mirrored = 0, 0
	for slot = 0, stars.capacity - 1 do
		local owner, isReflection = StarBuffer.readFlags(stars, slot)
		if owner ~= shell or not StarBuffer.isAlive(stars, slot) then
			continue
		elseif isReflection then
			mirrored += 1
		else
			real += 1
		end
	end
	return real, mirrored
end

describe("star", function()
	it("takes 36 bytes", function()
		expect(StarBuffer.STRIDE).toBe(36)
		expect(buffer.len(StarBuffer.new(10).data)).toBe(360)
	end)

	it("reads back unchanged, next to other stars", function()
		local stars = StarBuffer.new(3)
		local shell = StarBuffer.newShell(stars)
		local position, velocity = Vector3.new(275.1, 150.2, -3.3), Vector3.new(-40.4, 60.5, 0.6)
		local color = Color3.fromRGB(255, 62, 48)
		fill(stars, shell, 1, false)
		local slot = StarBuffer.add(stars, shell, true, position, velocity, 1.25, 2.5, color) :: number
		fill(stars, shell, 1, false)

		expect({ StarBuffer.read(stars, slot) }).toEqual({ position, velocity, 1.25, 2.5 } :: { any })
		expect(StarBuffer.readColor(stars, slot)).toEqual(color)
		expect({ StarBuffer.readFlags(stars, slot) }).toEqual({ shell, true } :: { any })
	end)

	it("moves without changing its color, max life or shell", function()
		local stars = StarBuffer.new(2)
		local shell = StarBuffer.newShell(stars)
		local slot = StarBuffer.add(stars, shell, false, Vector3.zero, Vector3.zero, 2, 2, WHITE) :: number
		StarBuffer.move(stars, slot, Vector3.one, Vector3.yAxis, 1.5)

		expect({ StarBuffer.read(stars, slot) }).toEqual({ Vector3.one, Vector3.yAxis, 1.5, 2 } :: { any })
		expect(StarBuffer.readColor(stars, slot)).toEqual(WHITE)
		expect({ StarBuffer.readFlags(stars, slot) }).toEqual({ shell, false } :: { any })
	end)

	it("frees its slot once when its life runs out", function()
		local stars = StarBuffer.new(2)
		local shell = StarBuffer.newShell(stars)
		fill(stars, shell, 2, false)
		StarBuffer.move(stars, 0, Vector3.zero, Vector3.zero, -0.01)
		StarBuffer.remove(stars, 0)

		expect(StarBuffer.isAlive(stars, 0)).toBe(false)
		expect(StarBuffer.isAlive(stars, 1)).toBe(true)
		expect(stars.freeCount).toBe(1)
		expect(StarBuffer.add(stars, shell, false, Vector3.zero, Vector3.zero, 1, 1, WHITE)).toBe(0)
	end)
end)

describe("pool", function()
	it("never holds more than 4,096 stars and drops the oldest shell first", function()
		local stars = StarBuffer.new(StarBuffer.POOL_SIZE)
		expect(StarBuffer.POOL_SIZE).toBe(4096)
		local shells = {}
		for index = 1, 5 do
			shells[index] = StarBuffer.newShell(stars)
			expect(fill(stars, shells[index], 1000, false)).toBe(1000)
		end

		-- The fifth shell only needed the first one gone.
		expect((countShell(stars, shells[1]))).toBe(0)
		for index = 2, 5 do
			expect((countShell(stars, shells[index]))).toBe(1000)
		end
		expect(stars.freeCount).toBe(96)
	end)

	it("drops reflections before any star, the oldest shell's first", function()
		local stars = StarBuffer.new(100)
		local first, second = StarBuffer.newShell(stars), StarBuffer.newShell(stars)
		fill(stars, first, 30, false)
		fill(stars, first, 20, true)
		fill(stars, second, 30, false)
		fill(stars, second, 20, true)

		local third = StarBuffer.newShell(stars)
		fill(stars, third, 20, false)
		expect({ countShell(stars, first) }).toEqual({ 30, 0 })
		expect({ countShell(stars, second) }).toEqual({ 30, 20 })

		fill(stars, third, 20, false)
		expect({ countShell(stars, first) }).toEqual({ 30, 0 })
		expect({ countShell(stars, second) }).toEqual({ 30, 0 })

		fill(stars, third, 1, false)
		expect({ countShell(stars, first) }).toEqual({ 0, 0 })
		expect({ countShell(stars, second) }).toEqual({ 30, 0 })
		expect({ countShell(stars, third) }).toEqual({ 41, 0 })
	end)

	it("skips reflections that don't fit", function()
		local stars = StarBuffer.new(10)
		local first = StarBuffer.newShell(stars)
		fill(stars, first, 8, false)
		local second = StarBuffer.newShell(stars)
		expect(fill(stars, second, 5, true)).toBe(2)
		expect({ countShell(stars, first) }).toEqual({ 8, 0 })
	end)

	it("never lets a shell push out itself or a newer one", function()
		local stars = StarBuffer.new(10)
		local first = StarBuffer.newShell(stars)
		expect(fill(stars, first, 15, false)).toBe(10)

		local second = StarBuffer.newShell(stars)
		expect(fill(stars, second, 10, false)).toBe(10)
		expect(fill(stars, first, 1, false)).toBe(0)
		expect((countShell(stars, second))).toBe(10)
	end)

	it("keeps the order after shell numbers start over", function()
		local stars = StarBuffer.new(4)
		local oldest = 0
		for _ = 1, 127 do
			oldest = StarBuffer.newShell(stars)
		end
		fill(stars, oldest, 2, false)
		StarBuffer.newShell(stars)
		local newer = StarBuffer.newShell(stars)
		expect(newer).toBeLessThan(oldest)
		fill(stars, newer, 2, false)

		local newest = StarBuffer.newShell(stars)
		fill(stars, newest, 1, false)
		expect((countShell(stars, oldest))).toBe(0)
		expect((countShell(stars, newer))).toBe(2)
	end)
end)
