--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)

local expect = JestGlobals.expect
local it = JestGlobals.it

it("runs tests in Roblox", function()
	expect(game.PlaceId).never.toBe(0)
end)
