--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Patterns = require(ReplicatedStorage.Shared.Patterns)
local StarMath = require(ReplicatedStorage.Shared.StarMath)
local Baked = require(ReplicatedStorage.Shared.patterns.Baked)

local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it

local FRAME = 1 / 60

--- Flies a star for `frames` frames.
local function fly(position: Vector3, velocity: Vector3, frames: number, drag: number, gravityStart: number)
	for frame = 0, frames - 1 do
		position, velocity = StarMath.step(position, velocity, frame * FRAME, FRAME, drag, gravityStart)
	end
	return position, velocity
end

describe("sphere", function()
	for name, pattern in Patterns do
		if pattern.shape ~= "sphere" then
			continue
		end

		it(`spreads the {name} stars evenly in unit directions`, function()
			local directions = StarMath.sphere(pattern.count, Random.new(1))
			expect(#directions).toBe(pattern.count)

			local smallest = math.huge
			for index, direction in directions do
				expect(direction.Magnitude).toBeCloseTo(1, 4)
				for other = index + 1, #directions do
					smallest = math.min(smallest, direction:Angle(directions[other]))
				end
			end
			-- The angle between neighbours if the stars formed a perfect triangle grid.
			local ideal = math.sqrt(8 * math.pi / (math.sqrt(3) * pattern.count))
			expect(smallest).toBeGreaterThan(0.8 * ideal)
		end)
	end
end)

describe("ring", function()
	it("keeps every unit direction in one plane", function()
		for seed = 1, 20 do
			local directions = StarMath.ring(Patterns.ring.count, Random.new(seed))
			local normal = directions[1]:Cross(directions[2]).Unit
			for _, direction in directions do
				expect(direction.Magnitude).toBeCloseTo(1, 4)
				expect(direction:Dot(normal)).toBeCloseTo(0, 4)
			end
			-- Never seen edge-on from the shore.
			expect(math.abs(normal.Z)).toBeGreaterThan(0.49)
		end
	end)
end)

describe("saturn", function()
	it("puts a smaller ball inside a ring", function()
		local count = Patterns.saturn.count
		local directions = StarMath.saturn(count, Random.new(1))
		expect(#directions).toBe(count)
		local ring, ball = 0, 0
		for _, direction in directions do
			if math.abs(direction.Magnitude - 1) < 1e-4 then
				ring += 1
			elseif math.abs(direction.Magnitude - 0.5) < 1e-4 then
				ball += 1
			end
		end
		expect(ring).toBeGreaterThan(0)
		expect(ball).toBeGreaterThan(ring)
		expect(ring + ball).toBe(count)
	end)
end)

it("reads the color of a baked point", function()
	local colors = buffer.fromstring("\1\2\3\255\182\77")
	expect(StarMath.imageColor(colors, 1)).toEqual(Color3.fromRGB(1, 2, 3))
	expect(StarMath.imageColor(colors, 2)).toEqual(Color3.fromRGB(255, 182, 77))
end)

it("fades a star in five steps at the end of its life", function()
	expect(StarMath.fadeStep(2, 2)).toBe(0)
	expect(StarMath.fadeStep(0.7, 2)).toBe(0)
	expect(StarMath.fadeStep(0.3, 2)).toBe(2)
	expect(StarMath.fadeStep(0, 2)).toBe(5)
	expect(StarMath.fadeStep(-1, 2)).toBe(5)
end)

describe("split", function()
	it("sends the new stars out in a cross, at right angles to the flight", function()
		for _, velocity in { Vector3.new(30, -20, 10), Vector3.new(0, 40, 0) } do
			local directions = StarMath.split(velocity, 4, Random.new(1))
			expect(#directions).toBe(4)
			for index, direction in directions do
				expect(direction.Magnitude).toBeCloseTo(1, 4)
				expect(direction:Dot(velocity.Unit)).toBeCloseTo(0, 4)
				expect(direction:Dot(directions[index % 4 + 1])).toBeCloseTo(0, 4)
			end
		end
	end)
end)

describe("launchVelocity", function()
	for name, pattern in Patterns do
		local points = pattern.points
		if not points then
			continue
		end

		it(`brings every {name} star to its target at the peak`, function()
			local frames = math.round(pattern.peakTime / FRAME)
			for _, point in StarMath.image(points, Baked.scale) do
				local target = point * pattern.radius
				local velocity = StarMath.launchVelocity(target, pattern.drag, pattern.peakTime)
				local position = fly(Vector3.zero, velocity, frames, pattern.drag, pattern.gravityStart)
				expect((position - target).Magnitude).toBeLessThan(0.5)
			end
		end)
	end
end)

describe("step", function()
	it("matches the ballistic formula without drag", function()
		local start, velocity = Vector3.new(0, 150, -300), Vector3.new(40, 60, -20)
		local position = fly(start, velocity, 60, 0, 0)
		local expected = start + velocity - Vector3.new(0, StarMath.GRAVITY / 2, 0)
		expect((position - expected).Magnitude).toBeLessThan(0.01)
	end)

	it("gives the same flight at any frame rate, also when gravity starts mid-frame", function()
		local velocity = Vector3.new(80, 50, 0)
		local slowPosition, slowVelocity = StarMath.step(Vector3.zero, velocity, 0, 2, 1.6, 0.99)
		local position, newVelocity = fly(Vector3.zero, velocity, 120, 1.6, 0.99)
		expect((position - slowPosition).Magnitude).toBeLessThan(0.01)
		expect((newVelocity - slowVelocity).Magnitude).toBeLessThan(0.01)
	end)

	it("only lets a star fall after gravity starts", function()
		local before = StarMath.step(Vector3.zero, Vector3.zero, 0, 1, 2.5, 1)
		local after = StarMath.step(Vector3.zero, Vector3.zero, 1, 1, 2.5, 1)
		expect(before.Y).toBe(0)
		expect(after.Y).toBeLessThan(-5)
	end)
end)
