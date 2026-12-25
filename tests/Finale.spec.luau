--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local StarterPlayer = game:GetService("StarterPlayer")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Finale = require(ServerScriptService.Server.Finale)
local Flight = require(ReplicatedStorage.Shared.Flight)
local LaunchService = require(ServerScriptService.Server.LaunchService)
local Patterns = require(ReplicatedStorage.Shared.Patterns)
local sim = StarterPlayer.StarterPlayerScripts.Client.sim
local Burst = require(sim.Burst)
local StarBuffer = require(sim.StarBuffer)

local expect = JestGlobals.expect
local it = JestGlobals.it

local SHELLS = Finale.SHELLS
local MORTARS = { Vector3.new(275, 9, -15), Vector3.new(275, 9, 0), Vector3.new(275, 9, 15) }
-- 3, 2, 1 and the head of the author's avatar.
local OPENING = { "3", "2", "1", "r1nwastaken_2" }
-- The big part: this many shells in at most this many seconds.
local BIG_COUNT, BIG_TIME = 11, 7
-- After the big part. The two stars fly together with 2027.
local ENDING = { "r1nwastaken", "heart", "2027", "star", "star" }
local ALONE_COUNT = 3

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

local function burstTime(launch: Flight.Launch): number
	return launch.launchTime + Flight.new(launch).climbTime
end

it("is in order and has only known shells", function()
	for index, shell in SHELLS do
		expect(Patterns[shell.shellId]).toBeDefined()
		if index > 1 then
			expect(shell.time).toBeGreaterThanOrEqual(SHELLS[index - 1].time)
		end
	end
end)

it("opens with 3, 2, 1 and the avatar, one at a time", function()
	for seed = 1, 20 do
		local launches = launchAll(seed)
		for index, shellId in OPENING do
			expect(launches[index].shellId).toBe(shellId)
			expect(Flight.endTime(launches[index])).toBeLessThanOrEqual(burstTime(launches[index + 1]))
		end
	end
end)

it("ends with the whole avatar, the heart and 2027, one at a time, and two stars beside 2027", function()
	local before = #SHELLS - #ENDING
	for seed = 1, 20 do
		local launches = launchAll(seed)
		for index, shellId in ENDING do
			local launch = launches[before + index]
			expect(launch.shellId).toBe(shellId)
			if index <= ALONE_COUNT then
				for earlier = 1, before + index - 1 do
					expect(Flight.endTime(launches[earlier])).toBeLessThanOrEqual(burstTime(launch))
				end
			else
				expect(launch.launchTime).toBe(launches[before + ALONE_COUNT].launchTime)
			end
		end
	end
end)

it("never lets the two stars cover 2027", function()
	--- How far the shell's stars reach along the shore, `age` seconds after the burst.
	local function span(shell: Finale.Shell, age: number): (number, number)
		local sky = Burst.newSky(1, 1)
		Burst.add(sky, Patterns[shell.shellId], Vector3.new(275, 150, shell.position :: number), 1, age)
		local left: number, right: number = math.huge, -math.huge
		for slot = 0, sky.stars.capacity - 1 do
			if StarBuffer.isAlive(sky.stars, slot) then
				local z = StarBuffer.read(sky.stars, slot).Z
				left = math.min(left, z)
				right = math.max(right, z)
			end
		end
		return left, right
	end

	local number, leftStar, rightStar = SHELLS[#SHELLS - 2], SHELLS[#SHELLS - 1], SHELLS[#SHELLS]
	-- Until the first stars burn out. The widest moment is the end: they never fly back.
	local age = Patterns["2027"].lifetime.Min - 0.01
	local left, right = span(number, age)
	expect(select(2, span(leftStar, age))).toBeLessThan(left - 5)
	expect((span(rightStar, age))).toBeGreaterThan(right + 5)
end)

it("pauses, then launches 11 shells in 7 seconds", function()
	local last = #SHELLS - #ENDING
	local first = last - BIG_COUNT + 1
	expect(SHELLS[last].time - SHELLS[first].time).toBeLessThanOrEqual(BIG_TIME)
	local pause = SHELLS[first].time - SHELLS[first - 1].time
	for index = #OPENING + 2, first - 1 do
		expect(pause).toBeGreaterThan(SHELLS[index].time - SHELLS[index - 1].time)
	end
end)

it("lasts 41 seconds", function()
	for seed = 1, 20 do
		local launches = launchAll(seed)
		local lastEnd = 0
		for _, launch in launches do
			lastEnd = math.max(lastEnd, Flight.endTime(launch))
		end
		expect(lastEnd).toBeGreaterThan(40)
		expect(lastEnd).toBeLessThanOrEqual(41.01)
	end
end)

it("fits in the star pool", function()
	for seed = 1, 20 do
		local launches = launchAll(seed)
		for _, moment in launches do
			-- A shell takes its slots when it launches, so the number of stars only grows then. Splits count from the start.
			local now = moment.launchTime
			local stars = 0
			for _, launch in launches do
				local pattern = Patterns[launch.shellId]
				if launch.launchTime <= now and now < Flight.endTime(launch) then
					stars += pattern.count * (if pattern.split then pattern.split.count else 1)
				end
			end
			expect(stars).toBeLessThanOrEqual(StarBuffer.POOL_SIZE)
		end
	end
end)
