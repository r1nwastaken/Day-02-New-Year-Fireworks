--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterPlayer = game:GetService("StarterPlayer")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Flight = require(ReplicatedStorage.Shared.Flight)
local ShowController = require(StarterPlayer.StarterPlayerScripts.Client.ShowController)

local expect = JestGlobals.expect
local it = JestGlobals.it

local function launch(seed: number): Flight.Launch
	return { shellId = "peony", seed = seed, launchTime = 1000, mortar = Vector3.new(275, 9, 0) }
end

it("climbs from the mortar to the burst in 2 to 3 seconds", function()
	for seed = 0, 200 do
		local flight = Flight.new(launch(seed))
		expect(flight.climbTime).toBeGreaterThanOrEqual(2)
		expect(flight.climbTime).toBeLessThanOrEqual(3)
		expect((Flight.position(flight, 0) - flight.mortar).Magnitude).toBeLessThan(0.01)
		expect((Flight.position(flight, flight.climbTime) - flight.burst).Magnitude).toBeLessThan(0.01)
		-- About 150 studs up, and never on the way down.
		expect(math.abs(flight.burst.Y - 150)).toBeLessThanOrEqual(15)
		expect(Flight.position(flight, flight.climbTime - 0.1).Y).toBeLessThan(flight.burst.Y + 0.5)
	end
end)

it("gives the same flight for the same launch", function()
	expect(Flight.new(launch(7))).toEqual(Flight.new(launch(7)))
	expect(Flight.new(launch(7)).burst).never.toEqual(Flight.new(launch(8)).burst)
end)

it("bursts where it is aimed, at the same height and time as without aim", function()
	local aimed = launch(7)
	aimed.drift = -175
	local flight, unaimed = Flight.new(aimed), Flight.new(launch(7))
	expect(flight.burst).toEqual(Vector3.new(unaimed.burst.X, unaimed.burst.Y, -175))
	expect(flight.climbTime).toBe(unaimed.climbTime)
	expect((Flight.position(flight, flight.climbTime) - flight.burst).Magnitude).toBeLessThan(0.01)
end)

it("skips shells older than 4 seconds for a late joiner", function()
	local shell = launch(1)
	expect(ShowController.isMissed(shell, shell.launchTime, 0)).toBe(false)
	expect(ShowController.isMissed(shell, shell.launchTime + 4, 0)).toBe(false)
	expect(ShowController.isMissed(shell, shell.launchTime + 4.01, 0)).toBe(true)
end)

it("skips shells while the window is minimized", function()
	local shell = launch(1)
	expect(ShowController.isMissed(shell, shell.launchTime, 0.5)).toBe(false)
	expect(ShowController.isMissed(shell, shell.launchTime, 1.01)).toBe(true)
end)
