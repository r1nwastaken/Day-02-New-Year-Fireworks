--!strict
-- The seven shells as data. Units are studs and seconds.
local Baked = require(script.Parent.patterns.Baked)

export type Shape = "sphere" | "ring" | "image"

export type Pattern = {
	shape: Shape,
	-- Stars at the burst.
	count: number,
	-- Each star takes one of these. The first one is the shell's main color.
	colors: { Color3 },
	-- Without gravity, a star is this far from the burst at peakTime. For images, half the longer side.
	radius: number,
	peakTime: number,
	-- The star's age when gravity starts.
	gravityStart: number,
	-- Share of its speed a star loses, per second.
	drag: number,
	lifetime: NumberRange,
	-- The star prefab in FireworkKit, which holds the trail.
	trail: "Star" | "WillowStar",
	-- At this age every star is replaced by `count` new ones that fly apart at `speed`.
	split: { time: number, count: number, speed: number }?,
	-- Image shells only: baked points, see StarMath.image.
	points: buffer?,
}

-- The metals that color real fireworks.
local STRONTIUM_RED = Color3.fromRGB(255, 62, 48)
local BARIUM_GREEN = Color3.fromRGB(112, 224, 120)
local SODIUM_GOLD = Color3.fromRGB(255, 182, 77)
local MAGNESIUM_WHITE = Color3.fromRGB(255, 246, 230)
local COPPER_BLUE = Color3.fromRGB(122, 158, 240)

local function image(name: string, color: Color3, radius: number): Pattern
	local points = Baked.points[name]
	return {
		shape = "image",
		count = buffer.len(points) / 4,
		colors = { color },
		radius = radius,
		peakTime = 1,
		gravityStart = 1,
		drag = 2.5,
		lifetime = NumberRange.new(2.6, 3.2),
		trail = "Star",
		points = points,
	}
end

local Patterns: { [string]: Pattern } = {
	peony = {
		shape = "sphere",
		count = 240,
		colors = { STRONTIUM_RED, MAGNESIUM_WHITE },
		radius = 70,
		peakTime = 1.2,
		gravityStart = 0,
		drag = 1.6,
		lifetime = NumberRange.new(2, 2.8),
		trail = "Star",
	},
	willow = {
		shape = "sphere",
		count = 200,
		colors = { SODIUM_GOLD },
		radius = 55,
		peakTime = 1,
		gravityStart = 0,
		drag = 1.8,
		lifetime = NumberRange.new(3.2, 4),
		trail = "WillowStar",
	},
	ring = {
		shape = "ring",
		count = 120,
		colors = { BARIUM_GREEN },
		radius = 65,
		peakTime = 1.2,
		gravityStart = 0,
		drag = 1.6,
		lifetime = NumberRange.new(2, 2.6),
		trail = "Star",
	},
	crossette = {
		shape = "sphere",
		count = 50,
		colors = { COPPER_BLUE, MAGNESIUM_WHITE },
		radius = 60,
		peakTime = 1,
		gravityStart = 0,
		drag = 1.2,
		lifetime = NumberRange.new(2.2, 2.8),
		trail = "Star",
		split = { time = 0.9, count = 4, speed = 45 },
	},
	star = image("star", MAGNESIUM_WHITE, 60),
	heart = image("heart", STRONTIUM_RED, 60),
	["2027"] = image("2027", SODIUM_GOLD, 90),
}

return Patterns
