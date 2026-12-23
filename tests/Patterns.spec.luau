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
-- For drawings in several colors.
local MAX_COLOR_POINTS = 1200
-- The longest shell ids that ShellLaunched and Launch in network.blink let through.
local MAX_ID_LENGTH = 16
local MAX_PLAYER_ID_LENGTH = 9

describe("baked points", function()
	for name, points in Baked.points do
		it(`keeps {name} small and inside [-1, 1]`, function()
			local targets = StarMath.image(points, Baked.scale)
			expect(#targets).toBeGreaterThan(0)
			expect(#targets).toBeLessThanOrEqual(if Baked.colors[name] then MAX_COLOR_POINTS else MAX_POINTS)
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
	it("has every shell", function()
		local ids = {}
		for id in Patterns do
			table.insert(ids, id)
		end
		table.sort(ids)
		expect(ids).toEqual({
			"1",
			"2",
			"2027",
			"3",
			"crossette",
			"heart",
			"palm",
			"peony",
			"r1nwastaken",
			"r1nwastaken_2",
			"rainbow",
			"ring",
			"saturn",
			"star",
			"willow",
		})
	end)

	it("has ids that fit through the network", function()
		for id, pattern in Patterns do
			expect(#id).toBeLessThanOrEqual(if pattern.isShowOnly then MAX_ID_LENGTH else MAX_PLAYER_ID_LENGTH)
		end
	end)

	it("has a color for every point of the drawings in several colors", function()
		for name, colors in Baked.colors do
			expect(Patterns[name].pointColors).toBe(colors)
			expect(buffer.len(colors) / 3).toBe(Patterns[name].count)
		end
	end)

	it("fits twelve average shells and their reflections in the star pool", function()
		local total, shells = 0, 0
		for _, pattern in Patterns do
			if pattern.isShowOnly then
				continue
			end
			total += pattern.count * (if pattern.split then pattern.split.count else 1)
			shells += 1
		end
		-- Every second star has a reflection.
		expect(total / shells * 1.5 * LaunchRules.MAX_IN_AIR).toBeLessThanOrEqual(StarBuffer.POOL_SIZE)
	end)
end)
