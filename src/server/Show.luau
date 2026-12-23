--!strict
-- Launches the admin's shells: a few of one kind, or the whole finale.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Finale = require(script.Parent.Finale)
local LaunchService = require(script.Parent.LaunchService)
local Network = require(script.Parent.Network)
local ShowClock = require(ReplicatedStorage.Shared.ShowClock)

local Show = {}

local rng = Random.new()
local isFinaleRunning = false

--- Launches every shell at its time from now on. Yields until the last launch.
function Show.play(launches: LaunchService.LaunchService, shells: { Finale.Shell })
	local startTime = ShowClock.now()
	for _, shell in shells do
		local launchTime = startTime + shell.time
		while ShowClock.now() < launchTime do
			RunService.Heartbeat:Wait()
		end
		Network.ShellLaunched.FireAll(
			LaunchService.launchFree(launches, shell.shellId, launchTime, rng, shell.position)
		)
	end
end

--- Counts down on every screen, then plays the finale. Returns false if one is already running.
function Show.startFinale(launches: LaunchService.LaunchService): boolean
	if isFinaleRunning then
		return false
	end
	isFinaleRunning = true
	Network.CountdownStarted.FireAll(Workspace:GetServerTimeNow() + Finale.COUNTDOWN)
	task.delay(Finale.COUNTDOWN, function()
		Show.play(launches, Finale.SHELLS)
		isFinaleRunning = false
	end)
	return true
end

return Show
