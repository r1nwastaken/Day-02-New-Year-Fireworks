--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local StarterPlayer = game:GetService("StarterPlayer")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Finale = require(ServerScriptService.Server.Finale)
local Flight = require(ReplicatedStorage.Shared.Flight)
local LaunchService = require(ServerScriptService.Server.LaunchService)
local Patterns = require(ReplicatedStorage.Shared.Patterns)
local StarBuffer = require(StarterPlayer.StarterPlayerScripts.Client.sim.StarBuffer)

local expect = JestGlobals.expect
local it = JestGlobals.it

local SHELLS = Finale.SHELLS
local MORTARS = { Vector3.new(275, 9, -15), Vector3.new(275, 9, 0), Vector3.new(275, 9, 15) }
-- The last part: this many shells in this many seconds.
local LAST_COUNT, LAST_TIME = 12, 10

--- The finale as the server would launch it.
local function launchAll(seed: number): { Flight.Launch }
	local service = LaunchService.new(MORTARS)
	local rng = Random.new(seed)
	local launches = {}
	for index, shell in SHELLS do
		launches[index] = LaunchService.launchFree(service, shell.shellId, shell.time, rng, shell.position)
	end
	return launches
end

it("is in order and has only known shells, each at least once", function()
	local used = {}
	for index, shell in SHELLS do
		expect(Patterns[shell.shellId]).toBeDefined()
		used[shell.shellId] = true
		if index > 1 then
			expect(shell.time).toBeGreaterThan(SHELLS[index - 1].time)
		end
	end
	for id in Patterns do
		expect(used[id]).toBe(true)
	end
end)

it("pauses, then launches 12 shells in 10 seconds up to 2027", function()
	local first = #SHELLS - LAST_COUNT + 1
	expect(SHELLS[#SHELLS].time - SHELLS[first].time).toBeCloseTo(LAST_TIME)
	expect(SHELLS[#SHELLS].shellId).toBe("2027")
	local pause = SHELLS[first].time - SHELLS[first - 1].time
	for index = 2, first - 1 do
		expect(pause).toBeGreaterThan(SHELLS[index].time - SHELLS[index - 1].time)
	end
end)

it("lasts 25 seconds, and 2027 bursts last", function()
	for seed = 1, 20 do
		local launches = launchAll(seed)
		local lastEnd = 0
		local final = launches[#launches]
		local finalBurst = final.launchTime + Flight.new(final).climbTime
		for index, launch in launches do
			lastEnd = math.max(lastEnd, Flight.endTime(launch))
			if index < #launches then
				expect(launch.launchTime + Flight.new(launch).climbTime).toBeLessThan(finalBurst)
			end
		end
		expect(lastEnd).toBeGreaterThan(24)
		expect(lastEnd).toBeLessThanOrEqual(25)
	end
end)

it("fits in the star pool", function()
	for seed = 1, 20 do
		local launches = launchAll(seed)
		for _, moment in launches do
			-- The number of stars only grows when a shell bursts.
			local now = moment.launchTime + Flight.new(moment).climbTime
			local stars = 0
			for _, launch in launches do
				local pattern = Patterns[launch.shellId]
				if launch.launchTime + Flight.new(launch).climbTime <= now and now < Flight.endTime(launch) then
					stars += pattern.count * (if pattern.split then pattern.split.count else 1)
				end
			end
			expect(stars).toBeLessThanOrEqual(StarBuffer.POOL_SIZE)
		end
	end
end)
