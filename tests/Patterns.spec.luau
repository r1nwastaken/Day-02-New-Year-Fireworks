--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterPlayer = game:GetService("StarterPlayer")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local LaunchRules = require(ReplicatedStorage.Shared.LaunchRules)
local Patterns = require(ReplicatedStorage.Shared.Patterns)
local StarBuffer = require(StarterPlayer.StarterPlayerScripts.Client.sim.StarBuffer)
local StarMath = require(ReplicatedStorage.Shared.StarMath)
local Baked = require(ReplicatedStorage.Shared.patterns.Baked)

local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it

local MAX_POINTS = 600

describe("baked points", function()
	for name, points in Baked.points do
		it(`keeps {name} small and inside [-1, 1]`, function()
			local targets = StarMath.image(points, Baked.scale)
			expect(#targets).toBeGreaterThan(0)
			expect(#targets).toBeLessThanOrEqual(MAX_POINTS)
			for _, target in targets do
				expect(math.abs(target.X)).toBeLessThanOrEqual(1)
				expect(math.abs(target.Y)).toBeLessThanOrEqual(1)
			end
		end)
	end

	it("preserves the aspect of 2027", function()
		local width, height = 0, 0
		for _, target in StarMath.image(Baked.points["2027"], Baked.scale) do
			width = math.max(width, math.abs(target.X))
			height = math.max(height, math.abs(target.Y))
		end
		-- The digits in 2027.pgm span 81 x 37 pixels. Thinning can drop an edge pixel.
		expect(math.abs(width / height - 81 / 37)).toBeLessThan(0.15)
	end)
end)

describe("patterns", function()
	it("has the seven shells", function()
		local ids = {}
		for id in Patterns do
			table.insert(ids, id)
		end
		table.sort(ids)
		expect(ids).toEqual({ "2027", "crossette", "heart", "peony", "ring", "star", "willow" })
	end)

	it("fits twelve average shells and their reflections in the star pool", function()
		local total, shells = 0, 0
		for _, pattern in Patterns do
			total += pattern.count * (if pattern.split then pattern.split.count else 1)
			shells += 1
		end
		-- Every second star has a reflection.
		expect(total / shells * 1.5 * LaunchRules.MAX_IN_AIR).toBeLessThanOrEqual(StarBuffer.POOL_SIZE)
	end)
end)
