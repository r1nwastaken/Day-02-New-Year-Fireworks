--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local FlashRules = require(ReplicatedStorage.Shared.FlashRules)

local expect = JestGlobals.expect
local it = JestGlobals.it

local RED = Color3.fromRGB(255, 62, 48)
local NIGHT = Color3.fromRGB(10, 13, 22)

local function flash(startTime: number): FlashRules.Flash
	return { color = RED, startTime = startTime }
end

it("fades from 1 to 0 in half a second", function()
	expect(FlashRules.strength(flash(100), 100)).toBe(1)
	expect(FlashRules.strength(flash(100), 100.25)).toBeCloseTo(0.5)
	expect(FlashRules.strength(flash(100), 100.5)).toBe(0)
	expect(FlashRules.strength(flash(100), 200)).toBe(0)
end)

it("picks the dimmest flash", function()
	expect(FlashRules.dimmest({ flash(100.2), flash(100), flash(100.1), flash(100.3) }, 100.3)).toBe(2)
end)

it("tints the ambient light toward the flash and back", function()
	local fresh = FlashRules.ambient(NIGHT, { flash(100) }, 100)
	local older = FlashRules.ambient(NIGHT, { flash(100) }, 100.3)
	expect(fresh.R).toBeGreaterThan(older.R)
	expect(older.R).toBeGreaterThan(NIGHT.R)
	expect(FlashRules.ambient(NIGHT, { flash(100) }, 100.5)).toEqual(NIGHT)
	expect(FlashRules.ambient(NIGHT, {}, 100)).toEqual(NIGHT)
end)
