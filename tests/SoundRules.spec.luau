--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local SoundRules = require(ReplicatedStorage.Shared.SoundRules)

local expect = JestGlobals.expect
local it = JestGlobals.it

it("delays a sound by its distance", function()
	expect(SoundRules.delay(1225)).toBe(1)
	expect(SoundRules.delay(0)).toBe(0)
end)

it("makes far sounds duller, but never silent", function()
	expect(SoundRules.highGain(0)).toBeCloseTo(0)
	expect(SoundRules.highGain(300)).toBeLessThan(0)
	expect(SoundRules.highGain(600)).toBeLessThan(SoundRules.highGain(300))
	-- An EqualizerSoundEffect goes no lower than -80.
	expect(SoundRules.highGain(1e6)).toBeGreaterThan(-80)
end)
