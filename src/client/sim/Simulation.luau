--!strict
-- The only way to the star actors for the rest of the client.
local SimActor = script.Parent.SimActor

local Simulation = {}

local ACTOR_COUNT = 4

local actors: { Actor } = {}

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

--- Shows a shell that burst at `origin`, `elapsed` seconds ago. Every actor works out its own share from the seed.
function Simulation.burst(shellId: string, origin: Vector3, seed: number, elapsed: number)
	for _, actor in actors do
		actor:SendMessage("Burst", shellId, origin, seed, elapsed)
	end
end

return Simulation
