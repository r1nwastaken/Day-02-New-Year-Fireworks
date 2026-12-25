--!strict
-- How a shell flies from its mortar to its burst. The same launch gives the same flight on the server and every client.
local Patterns = require(script.Parent.Patterns)
local StarMath = require(script.Parent.StarMath)

export type Launch = {
	shellId: string,
	-- From 0 to MAX_SEED.
	seed: number,
	-- Server time.
	launchTime: number,
	mortar: Vector3,
	-- Studs along the shore from the mortar to the burst. The seed decides if missing.
	drift: number?,
}

export type Flight = {
	mortar: Vector3,
	velocity: Vector3,
	burst: Vector3,
	-- Seconds from the launch to the burst.
	climbTime: number,
}

local Flight = {}

-- The seed crosses the network as a u16.
Flight.MAX_SEED = 65535

-- With this height and drag a shell is almost still when it bursts, like a real one.
local CLIMB_TIME = NumberRange.new(2, 2.6)
local CLIMB_HEIGHT = NumberRange.new(130, 150)
-- How far along the shore a shell may drift from its mortar when it is not aimed.
local MAX_DRIFT = 30
local DRAG = 0.2

function Flight.new(launch: Launch): Flight
	local rng = Random.new(launch.seed)
	local climbTime = rng:NextNumber(CLIMB_TIME.Min, CLIMB_TIME.Max)
	local height = rng:NextNumber(CLIMB_HEIGHT.Min, CLIMB_HEIGHT.Max)
	local climb = Vector3.new(0, height, launch.drift or rng:NextNumber(-MAX_DRIFT, MAX_DRIFT))
	-- Aimed higher by as much as gravity pulls the shell down on the way.
	local fall = StarMath.step(Vector3.zero, Vector3.zero, 0, climbTime, DRAG, 0)
	return {
		mortar = launch.mortar,
		velocity = StarMath.launchVelocity(climb - fall, DRAG, climbTime),
		burst = launch.mortar + climb,
		climbTime = climbTime,
	}
end

--- Where the shell is, `age` seconds after the launch.
function Flight.position(flight: Flight, age: number): Vector3
	return (StarMath.step(flight.mortar, flight.velocity, 0, age, DRAG, 0))
end

--- When the shell's last star has burned out.
function Flight.endTime(launch: Launch): number
	return launch.launchTime + Flight.new(launch).climbTime + Patterns[launch.shellId].lifetime.Max
end

return Flight
