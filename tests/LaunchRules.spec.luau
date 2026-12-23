--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local LaunchRules = require(ReplicatedStorage.Shared.LaunchRules)
local Patterns = require(ReplicatedStorage.Shared.Patterns)

local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it

--- A request that is allowed. Each test spoils one thing.
local function request(): LaunchRules.Request
	return {
		shellId = "peony",
		distance = 5,
		now = 100,
		lastLaunch = nil,
		shellsInAir = 0,
		isFinale = false,
	}
end

describe("launch rules", function()
	it("allows every known shell, but the show-only ones just in the finale", function()
		for id, pattern in Patterns do
			local launch = request()
			launch.shellId = id
			expect(LaunchRules.refusal(launch)).toBe(if pattern.isShowOnly then "unknown shell" else nil)
			launch.isFinale = true
			expect(LaunchRules.refusal(launch)).toBeNil()
		end
	end)

	it("refuses anything that is not a shell id", function()
		for _, id in { "rocket", "", "Peony", 2027, true, {} } :: { unknown } do
			local launch = request()
			launch.shellId = id
			expect(LaunchRules.refusal(launch)).toBe("unknown shell")
		end
		local launch = request()
		launch.shellId = nil
		expect(LaunchRules.refusal(launch)).toBe("unknown shell")
	end)

	it("allows one shell per 1.5 s", function()
		local launch = request()
		launch.lastLaunch = launch.now - 1.49
		expect(LaunchRules.refusal(launch)).toBe("too soon")
		launch.lastLaunch = launch.now - 1.5
		expect(LaunchRules.refusal(launch)).toBeNil()
	end)

	it("allows 12 shells in the air", function()
		local launch = request()
		launch.shellsInAir = 11
		expect(LaunchRules.refusal(launch)).toBeNil()
		launch.shellsInAir = 12
		expect(LaunchRules.refusal(launch)).toBe("sky full")
	end)

	it("refuses a player who is too far from the console", function()
		local launch = request()
		launch.distance = LaunchRules.MAX_DISTANCE
		expect(LaunchRules.refusal(launch)).toBeNil()
		for _, distance in { LaunchRules.MAX_DISTANCE + 0.1, math.huge, 0 / 0 } do
			launch.distance = distance
			expect(LaunchRules.refusal(launch)).toBe("too far")
		end
	end)

	it("lets the finale skip the cooldown and the limit, and nothing else", function()
		local launch = request()
		launch.isFinale = true
		launch.lastLaunch = launch.now
		launch.shellsInAir = 50
		expect(LaunchRules.refusal(launch)).toBeNil()
		launch.distance = LaunchRules.MAX_DISTANCE + 1
		expect(LaunchRules.refusal(launch)).toBe("too far")
		launch.distance = 5
		launch.shellId = "rocket"
		expect(LaunchRules.refusal(launch)).toBe("unknown shell")
	end)
end)
