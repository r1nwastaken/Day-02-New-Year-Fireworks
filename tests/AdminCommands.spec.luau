--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local AdminCommands = require(ServerScriptService.Server.AdminCommands)
local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local LaunchService = require(ServerScriptService.Server.LaunchService)
local ShowClock = require(ReplicatedStorage.Shared.ShowClock)

local afterAll = JestGlobals.afterAll
local expect = JestGlobals.expect
local it = JestGlobals.it

local ADMIN = 11301463363

local launches = LaunchService.new({ Vector3.new(275, 9, 0) })
AdminCommands.start(launches)
local Cmdr = require(ServerScriptService.ServerPackages.Cmdr) :: any

-- The tests run on a Roblox server, not in Studio, so the rules of a live game apply.
local function run(userId: number, text: string): string
	-- A stand-in, because Player instances can't be created.
	return Cmdr.Dispatcher:EvaluateAndRun(text, { UserId = userId } :: any)
end

afterAll(function()
	ShowClock.setScale(1)
end)

it("refuses every command from other players", function()
	for _, text in { "launch peony", "show", "timescale 0.5", "stats", "clip" } do
		expect(run(1, text)).toBe("Only admins can run commands.")
	end
	expect(#launches.endTimes).toBe(0)
	expect(ShowClock.scale()).toBe(1)
end)

it("launches shells for an admin", function()
	expect(run(ADMIN, "launch rocket")).toBe('There is no shell "rocket".')
	expect(run(ADMIN, "launch peony 13")).toBe("At most 12 shells at once.")
	expect(#launches.endTimes).toBe(0)
	expect(run(ADMIN, "launch peony 2")).toBe("Launching 2 x peony.")
	task.wait(0.6)
	expect(#launches.endTimes).toBe(2)
end)

it("slows the show down for an admin, within the limits", function()
	for _, scale in { "0", "0.09", "1.1", "-1", "nan" } do
		run(ADMIN, `timescale {scale}`)
		expect(ShowClock.scale()).toBe(1)
	end
	run(ADMIN, "timescale 0.5")
	expect(ShowClock.scale()).toBe(0.5)
end)

it("runs one finale at a time", function()
	expect(run(ADMIN, "show")).toBe("The finale starts after the countdown.")
	expect(run(ADMIN, "show")).toBe("The finale is already running.")
end)
