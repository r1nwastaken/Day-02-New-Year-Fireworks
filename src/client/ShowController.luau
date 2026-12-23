--!strict
-- Shows the shells that the server launched: the climb, then the burst.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Flight = require(ReplicatedStorage.Shared.Flight)
local Janitor = require(ReplicatedStorage.Packages.Janitor)
local ShellParts = require(script.Parent.ShellParts)
local Simulation = require(script.Parent.sim.Simulation)

type Shell = {
	launch: Flight.Launch,
	flight: Flight.Flight,
	part: ShellParts.ShellPart,
	janitor: Janitor.Janitor,
}

local ShowController = {}

-- Launches wait for a player who is still loading. Shells older than this are skipped, in seconds.
local MAX_AGE = 4

local climbing: { [Shell]: true } = {}

--- Whether the shell was launched too long ago to show it.
function ShowController.isMissed(launch: Flight.Launch, now: number): boolean
	return now - launch.launchTime > MAX_AGE
end

--- Shows a shell from the server.
function ShowController.show(launch: Flight.Launch)
	local now = Workspace:GetServerTimeNow()
	if ShowController.isMissed(launch, now) then
		return
	end

	local flight = Flight.new(launch)
	local age = math.clamp(now - launch.launchTime, 0, flight.climbTime)
	local janitor = Janitor.new()
	local part = ShellParts.take(Flight.position(flight, age))
	janitor:Add(function()
		ShellParts.giveBack(part)
	end, true)
	climbing[{ launch = launch, flight = flight, part = part, janitor = janitor }] = true
end

local function update()
	local now = Workspace:GetServerTimeNow()
	for shell in climbing do
		local launch, flight = shell.launch, shell.flight
		-- The client's guess of the server time can be a little behind.
		local age = math.max(now - launch.launchTime, 0)
		if age < flight.climbTime then
			shell.part.CFrame = CFrame.new(Flight.position(flight, age))
		else
			climbing[shell] = nil
			shell.janitor:Destroy()
			Simulation.burst(launch.shellId, flight.burst, launch.seed, age - flight.climbTime)
		end
	end
end

--- Call it once, before the first shell.
function ShowController.start()
	Simulation.start()
	RunService.PreRender:Connect(update)
end

return ShowController
