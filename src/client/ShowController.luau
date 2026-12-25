--!strict
-- Shows the shells that the server launched: the climb, then the burst with its light, smoke and sounds.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local BurstSmoke = require(script.Parent.BurstSmoke)
local Flashes = require(script.Parent.Flashes)
local Flight = require(ReplicatedStorage.Shared.Flight)
local Janitor = require(ReplicatedStorage.Packages.Janitor)
local Patterns = require(ReplicatedStorage.Shared.Patterns)
local ShellParts = require(script.Parent.ShellParts)
local ShellSounds = require(script.Parent.ShellSounds)
local ShowClock = require(ReplicatedStorage.Shared.ShowClock)
local Simulation = require(script.Parent.sim.Simulation)

type Shell = {
	launch: Flight.Launch,
	flight: Flight.Flight,
	part: ShellParts.ShellPart,
	whistle: ShellSounds.Voice,
	-- Returns everything the shell uses to the pools. The flash returns its light by itself.
	janitor: Janitor.Janitor,
}

local ShowController = {}

-- Launches wait for a player who is still loading. Shells older than this are skipped, in show seconds.
local MAX_AGE = 4
-- Nothing is drawn while the window is minimized. After this many real seconds without a frame no shell is added, or they
-- would pile up and all burst at once later.
local MAX_FRAME_GAP = 1
-- Show seconds after the burst until its smoke is gone. Its sounds end sooner.
local EFFECTS_TIME = BurstSmoke.DURATION
-- The smoke of a drawing in several colors is this far behind it, seen from the shore, so that it hides nothing.
local DRAWING_SMOKE_OFFSET = Vector3.new(50, 0, 0)

local climbing: { [Shell]: true } = {}
-- When the last frame was drawn, on os.clock.
local lastFrame = 0

--- Whether the shell was launched too long ago to show it, or nothing has been drawn for `sinceFrame` seconds.
function ShowController.isMissed(launch: Flight.Launch, now: number, sinceFrame: number): boolean
	return now - launch.launchTime > MAX_AGE or sinceFrame > MAX_FRAME_GAP
end

--- Shows a shell from the server.
function ShowController.show(launch: Flight.Launch)
	local now = ShowClock.now()
	if ShowController.isMissed(launch, now, os.clock() - lastFrame) then
		return
	end

	local flight = Flight.new(launch)
	local age = math.clamp(now - launch.launchTime, 0, flight.climbTime)
	local janitor = Janitor.new()
	local part = ShellParts.take(Flight.position(flight, age))
	janitor:Add(function()
		ShellParts.giveBack(part)
	end, true, "Part")
	local whistle = ShellSounds.launch(janitor, launch.mortar, age)
	Simulation.prepare(launch.shellId, flight.burst, launch.seed)
	climbing[{ launch = launch, flight = flight, part = part, whistle = whistle, janitor = janitor }] = true
end

local function burst(shell: Shell, elapsed: number, now: number)
	local launch, position, janitor = shell.launch, shell.flight.burst, shell.janitor
	local pattern = Patterns[launch.shellId]
	local rng = Random.new(launch.seed)

	janitor:Remove("Part")
	-- Always, because it also frees the stars that were prepared.
	Simulation.burst(launch.shellId, position, launch.seed, elapsed)
	if elapsed >= EFFECTS_TIME then
		-- It burst while the window was minimized.
		janitor:Destroy()
		return
	end
	Flashes.add(pattern.colors[1], position, now - elapsed, now)
	local smokePosition = if pattern.pointColors then position + DRAWING_SMOKE_OFFSET else position
	BurstSmoke.show(janitor, smokePosition, elapsed, rng)
	ShellSounds.burst(janitor, pattern.trail == "WillowStar", position, elapsed, rng, shell.whistle)
	task.delay(ShowClock.toReal(EFFECTS_TIME), function()
		janitor:Destroy()
	end)
end

local function update()
	lastFrame = os.clock()
	local now = ShowClock.now()
	for shell in climbing do
		local launch, flight = shell.launch, shell.flight
		-- The client's guess of the server time can be a little behind.
		local age = math.max(now - launch.launchTime, 0)
		if age < flight.climbTime then
			local position = Flight.position(flight, age)
			shell.part.CFrame = CFrame.new(position)
			shell.whistle.holder.WorldPosition = position
		else
			climbing[shell] = nil
			burst(shell, age - flight.climbTime, now)
		end
	end
	Flashes.update(now)
end

--- Call it once, before the first shell.
function ShowController.start()
	lastFrame = os.clock()
	Simulation.start()
	-- On its own thread, so that shells show even while the sounds load.
	task.spawn(ShellSounds.preload)
	RunService.PreRender:Connect(update)
end

return ShowController
