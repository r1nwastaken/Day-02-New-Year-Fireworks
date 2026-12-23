--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Admins = require(ReplicatedStorage.Shared.Admins)
local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)

local expect = JestGlobals.expect
local it = JestGlobals.it

local ADMIN = 11301463363

it("allows everyone in Studio", function()
	expect(Admins.isAllowed(ADMIN, true)).toBe(true)
	expect(Admins.isAllowed(1, true)).toBe(true)
end)

it("allows only the admins in a live game", function()
	expect(Admins.isAllowed(ADMIN, false)).toBe(true)
	for _, userId in { 1, 0, -1, ADMIN + 1 } do
		expect(Admins.isAllowed(userId, false)).toBe(false)
	end
end)
