--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterPlayer = game:GetService("StarterPlayer")

local ClipCamera = require(StarterPlayer.StarterPlayerScripts.Client.ClipCamera)
local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)

local expect = JestGlobals.expect
local it = JestGlobals.it

local BARGE = Vector3.new(275, 0, 0)

it("moves one way along the shore and always looks toward the barge", function()
	local lastZ = -math.huge
	for elapsed = 0, ClipCamera.DURATION do
		local view = ClipCamera.at(elapsed)
		expect(view.Z).toBeGreaterThan(lastZ)
		lastZ = view.Z
		expect(math.abs(view.X)).toBeLessThan(1)
		local toBarge = (BARGE - view.Position) * Vector3.new(1, 0, 1)
		local look = view.LookVector * Vector3.new(1, 0, 1)
		expect(look.Unit:Dot(toBarge.Unit)).toBeGreaterThan(0.999)
	end
end)

it("starts and ends gently and doesn't stop in the middle", function()
	local function speed(elapsed: number): number
		return (ClipCamera.at(elapsed + 0.1).Position - ClipCamera.at(elapsed).Position).Magnitude
	end
	local middle = speed(ClipCamera.DURATION / 2)
	expect(speed(0)).toBeLessThan(middle / 10)
	expect(speed(ClipCamera.DURATION - 0.1)).toBeLessThan(middle / 10)
	expect(speed(ClipCamera.DURATION / 4)).toBeLessThan(middle)
end)

it("stays at the end", function()
	local last = ClipCamera.at(ClipCamera.DURATION)
	expect(ClipCamera.at(ClipCamera.DURATION + 30)).toEqual(last)
end)
