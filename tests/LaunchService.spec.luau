--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Flight = require(ReplicatedStorage.Shared.Flight)
local LaunchRules = require(ReplicatedStorage.Shared.LaunchRules)
local LaunchService = require(ServerScriptService.Server.LaunchService)
local ShowClock = require(ReplicatedStorage.Shared.ShowClock)

local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it

local MORTARS = { Vector3.new(275, 9, -15), Vector3.new(275, 9, 0), Vector3.new(275, 9, 15) }
local NOW = 1_798_675_200
local NEAR = 5
local PLAYER = 1

describe("launch service", function()
	local service: LaunchService.LaunchService
	local rng: Random

	beforeEach(function()
		service = LaunchService.new(MORTARS)
		rng = Random.new(1)
	end)

	it("picks the seed, the time and the mortar", function()
		local launch = LaunchService.launch(service, PLAYER, "heart", NEAR, NOW, NOW, rng)
		assert(launch, "refused")
		expect(launch.shellId).toBe("heart")
		expect(launch.launchTime).toBe(NOW)
		expect(launch.seed % 1).toBe(0)
		expect(launch.seed).toBeGreaterThanOrEqual(0)
		expect(launch.seed).toBeLessThanOrEqual(Flight.MAX_SEED)
		expect(table.find(MORTARS, launch.mortar)).never.toBeNil()
	end)

	it("rejects an unknown id and a player too far away, and starts no cooldown for them", function()
		expect({ LaunchService.launch(service, PLAYER, "rocket", NEAR, NOW, NOW, rng) }).toEqual({
			nil,
			"unknown shell",
		})
		local far = LaunchRules.MAX_DISTANCE + 1
		expect({ LaunchService.launch(service, PLAYER, "peony", far, NOW, NOW, rng) }).toEqual({ nil, "too far" })
		expect((LaunchService.launch(service, PLAYER, "peony", NEAR, NOW, NOW, rng))).never.toBeNil()
	end)

	it("rejects a second launch that is too early, but only for the same player", function()
		LaunchService.launch(service, PLAYER, "peony", NEAR, NOW, NOW, rng)
		expect({ LaunchService.launch(service, PLAYER, "peony", NEAR, NOW + 1, NOW + 1, rng) }).toEqual({
			nil,
			"too soon",
		})
		expect((LaunchService.launch(service, PLAYER + 1, "peony", NEAR, NOW + 1, NOW + 1, rng))).never.toBeNil()
		local later = NOW + LaunchRules.COOLDOWN
		expect((LaunchService.launch(service, PLAYER, "peony", NEAR, later, later, rng))).never.toBeNil()
	end)

	it("counts the cooldown in real seconds when the show is slowed down", function()
		LaunchService.launch(service, PLAYER, "peony", NEAR, NOW, NOW, rng)
		local realLater = NOW + LaunchRules.COOLDOWN
		local showLater = NOW + LaunchRules.COOLDOWN * ShowClock.MIN_SCALE
		local launch = LaunchService.launch(service, PLAYER, "peony", NEAR, showLater, realLater, rng)
		assert(launch, "refused")
		expect(launch.launchTime).toBe(showLater)
	end)

	it("rejects a 13th shell until one of the others has burned out", function()
		local firstEnd = math.huge
		for userId = 1, 12 do
			local launch = LaunchService.launch(service, userId, "willow", NEAR, NOW, NOW, rng)
			assert(launch, "refused")
			firstEnd = math.min(firstEnd, Flight.endTime(launch))
		end
		expect({ LaunchService.launch(service, 13, "peony", NEAR, NOW, NOW, rng) }).toEqual({ nil, "sky full" })
		local early = firstEnd - 0.01
		expect({ LaunchService.launch(service, 13, "peony", NEAR, early, early, rng) }).toEqual({ nil, "sky full" })
		expect((LaunchService.launch(service, 13, "peony", NEAR, firstEnd, firstEnd, rng))).never.toBeNil()
	end)

	it("lets an admin launch without the cooldown and the limit, but counts the shells", function()
		for _ = 1, LaunchRules.MAX_IN_AIR + 3 do
			expect(LaunchService.launchFree(service, "willow", NOW, rng).shellId).toBe("willow")
		end
		expect({ LaunchService.launch(service, PLAYER, "peony", NEAR, NOW, NOW, rng) }).toEqual({ nil, "sky full" })
	end)

	it("aims an admin's shell", function()
		for _, position in { -175, 0, 20, 175 } do
			local launch = LaunchService.launchFree(service, "2027", NOW, rng, position)
			expect(table.find(MORTARS, launch.mortar)).never.toBeNil()
			expect(Flight.new(launch).burst.Z).toBeCloseTo(position)
		end
	end)

	it("forgets a player who left", function()
		LaunchService.launch(service, PLAYER, "peony", NEAR, NOW, NOW, rng)
		LaunchService.forget(service, PLAYER)
		expect(service.lastLaunch[PLAYER]).toBeNil()
	end)
end)
