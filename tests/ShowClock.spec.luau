--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local ShowClock = require(ReplicatedStorage.Shared.ShowClock)

local expect = JestGlobals.expect
local it = JestGlobals.it

local NOW = 1_798_675_200
local NORMAL: ShowClock.State = { scale = 1, serverTime = 0, showTime = 0 }

it("follows the server time at normal speed", function()
	expect(ShowClock.at(NORMAL, NOW)).toBe(NOW)
end)

it("changes its speed without a jump", function()
	local slow = ShowClock.rescale(NORMAL, 0.25, NOW)
	expect(ShowClock.at(slow, NOW)).toBe(NOW)
	expect(ShowClock.at(slow, NOW + 8)).toBe(NOW + 2)
	local normal = ShowClock.rescale(slow, 1, NOW + 8)
	expect(ShowClock.at(normal, NOW + 8)).toBe(NOW + 2)
	expect(ShowClock.at(normal, NOW + 9)).toBe(NOW + 3)
end)
