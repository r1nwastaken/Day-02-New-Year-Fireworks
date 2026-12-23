--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Console = require(ReplicatedStorage.Shared.Console)
local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)

local expect = JestGlobals.expect
local it = JestGlobals.it

local console = Instance.new("Part")
console.Position = Vector3.new(15, 0, 0)

it("measures from the character to the console", function()
	local character = Instance.new("Model")
	local root = Instance.new("Part")
	root.Position = Vector3.new(3, 0, 0)
	root.Parent = character
	character.PrimaryPart = root
	expect(Console.distanceTo(console, { Character = character } :: any)).toBeCloseTo(12)
end)

it("is infinitely far without a character", function()
	expect(Console.distanceTo(console, {} :: any)).toBe(math.huge)
	expect(Console.distanceTo(console, { Character = Instance.new("Model") } :: any)).toBe(math.huge)
end)
