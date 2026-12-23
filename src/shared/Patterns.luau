--!strict
-- Every shell as data. Units are studs and seconds.
local Baked = require(script.Parent.patterns.Baked)

export type Shape = "sphere" | "ring" | "saturn" | "image"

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
	-- Drawings in several colors only: a color per point, see StarMath.imageColor. Replaces `colors` for the stars.
	pointColors: buffer?,
	-- Only admins can launch it. It is not in the launch panel or the collection.
	isShowOnly: boolean?,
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

--- A number of the show's countdown. It burns out before the next one bursts.
local function countdownNumber(name: string): Pattern
	local pattern = image(name, MAGNESIUM_WHITE, 60)
	pattern.peakTime = 0.7
	pattern.gravityStart = 0.7
	pattern.lifetime = NumberRange.new(1.5, 1.8)
	pattern.isShowOnly = true
	return pattern
end

--- The avatar of the game's author. Its stars droop and burn out one by one, so that it falls apart slowly.
local function avatar(name: string): Pattern
	local pattern = image(name, COPPER_BLUE, 90)
	pattern.pointColors = Baked.colors[name]
	pattern.gravityStart = 1.4
	pattern.lifetime = NumberRange.new(2.4, 4)
	pattern.isShowOnly = true
	return pattern
end

--- Only the head and the halo. It opens twice as fast and is gone a second after the burst.
local function avatarHead(name: string): Pattern
	local pattern = avatar(name)
	pattern.peakTime = 0.45
	pattern.gravityStart = 0.45
	-- Stops the stars at the picture, or they would fly on and stretch it.
	pattern.drag = 6
	pattern.lifetime = NumberRange.new(0.8, 1)
	return pattern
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
	palm = {
		shape = "sphere",
		count = 24,
		colors = { BARIUM_GREEN, SODIUM_GOLD },
		radius = 80,
		peakTime = 1.2,
		gravityStart = 0,
		drag = 1.4,
		lifetime = NumberRange.new(2.6, 3.2),
		trail = "WillowStar",
	},
	saturn = {
		shape = "saturn",
		count = 200,
		colors = { COPPER_BLUE },
		radius = 75,
		peakTime = 1.2,
		gravityStart = 0,
		drag = 1.6,
		lifetime = NumberRange.new(2.2, 2.8),
		trail = "Star",
	},
	rainbow = {
		shape = "sphere",
		count = 240,
		colors = { STRONTIUM_RED, SODIUM_GOLD, BARIUM_GREEN, COPPER_BLUE, MAGNESIUM_WHITE },
		radius = 70,
		peakTime = 1.2,
		gravityStart = 0,
		drag = 1.6,
		lifetime = NumberRange.new(2.2, 3),
		trail = "Star",
	},
	["3"] = countdownNumber("3"),
	["2"] = countdownNumber("2"),
	["1"] = countdownNumber("1"),
	r1nwastaken = avatar("r1nwastaken"),
	r1nwastaken_2 = avatarHead("r1nwastaken_2"),
}

return Patterns
