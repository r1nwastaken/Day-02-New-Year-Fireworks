--!strict
-- The only way to the star actors for the rest of the client.
local SimActor = script.Parent.SimActor

local Simulation = {}

local ACTOR_COUNT = 4

local actors: { Actor } = {}

-- The actors measure these over the last second.
export type ActorStats = {
	stars: number,
	-- Milliseconds of work per frame.
	frameTime: number,
}

--- Starts the actors. Call it once, before the first burst.
function Simulation.start()
	for index = 1, ACTOR_COUNT do
		local actor = SimActor:Clone()
		actor.Name = `SimActor{index}`
		actor:SetAttribute("Slice", index)
		actor:SetAttribute("SliceCount", ACTOR_COUNT)
		actor.Parent = script.Parent
		actor.Run.Enabled = true
		actors[index] = actor
	end
end

--- Gets the stars of a climbing shell ready, so that its burst is cheap. Call `burst` with the same values later.
function Simulation.prepare(shellId: string, origin: Vector3, seed: number)
	for _, actor in actors do
		actor:SendMessage("Prepare", shellId, origin, seed)
	end
end

--- Shows a shell that burst at `origin`, `elapsed` seconds ago. Every actor works out its own share from the seed.
function Simulation.burst(shellId: string, origin: Vector3, seed: number, elapsed: number)
	for _, actor in actors do
		actor:SendMessage("Burst", shellId, origin, seed, elapsed)
	end
end

--- What each actor is busy with.
function Simulation.stats(): { ActorStats }
	local stats = {}
	for index, actor in actors do
		stats[index] = {
			stars = (actor:GetAttribute("Stars") :: number?) or 0,
			frameTime = (actor:GetAttribute("FrameTime") :: number?) or 0,
		}
	end
	return stats
end

return Simulation
