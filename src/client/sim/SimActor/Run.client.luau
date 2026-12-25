--!strict
--!native
-- Flies one share of the stars on a worker thread. Simulation clones the actor and enables this script in the clones.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Patterns = require(ReplicatedStorage.Shared.Patterns)
local ShowClock = require(ReplicatedStorage.Shared.ShowClock)
local StarMath = require(ReplicatedStorage.Shared.StarMath)

local actor = script.Parent
local Burst = require(actor.Parent.Burst)
local StarBuffer = require(actor.Parent.StarBuffer)
local StarParts = require(actor.Parent.StarParts)

-- The most parts that one actor gets ready per frame for the shells that are climbing. Enough to finish the biggest
-- shell well before it bursts.
local DRESSED_PER_FRAME = 4
-- The most stars that one actor fades per frame. The others wait for the next frame and catch up.
local FADED_PER_FRAME = 16

local sky = Burst.newSky(actor:GetAttribute("Slice") :: number, actor:GetAttribute("SliceCount") :: number)
local stars = sky.stars

local folder = Instance.new("Folder")
folder.Name = "Stars"
local starParts = StarParts.new(stars.capacity, folder)
folder.Parent = Workspace

-- How many steps each part has faded, by slot + 1.
local faded = table.create(stars.capacity, 0)
-- Where the next frame starts to look for stars to fade, so that no slot always waits.
local firstSlot = 0
-- The numbers of the shells that are climbing, see keyOf.
local prepared: { [string]: number } = {}

-- Reused every frame. The first two describe the same star at the same index.
local parts: { BasePart } = {}
local cframes: { CFrame } = {}
local fading: { number } = {}
local burnedOut: { number } = {}
-- New stars whose positions are in the lists above.
local arrived: { number } = {}

--- Fills the lists from the buffer. Touches no instance, so it can run in parallel.
local function collect()
	Burst.takeBorn(sky, arrived)
	local count = 0
	for offset = 0, stars.capacity - 1 do
		local slot = (firstSlot + offset) % stars.capacity
		if StarBuffer.isAlive(stars, slot) and not Burst.isWaiting(sky, slot) then
			local position, _, life, maxLife = StarBuffer.read(stars, slot)
			count += 1
			parts[count] = starParts.parts[slot + 1]
			cframes[count] = CFrame.new(position)
			local step = StarMath.fadeStep(life, maxLife)
			if step > faded[slot + 1] and #fading < FADED_PER_FRAME then
				faded[slot + 1] = step
				table.insert(fading, slot)
			end
		elseif starParts.visible[slot + 1] then
			table.insert(burnedOut, slot)
		end
	end
	if #fading == FADED_PER_FRAME then
		firstSlot = (fading[FADED_PER_FRAME] + 1) % stars.capacity
	end
	for index = #parts, count + 1, -1 do
		parts[index] = nil
		cframes[index] = nil
	end
end

--- Gets a few of the waiting stars' parts ready. Serial only.
local function dressWaiting()
	local waiting = sky.waiting
	local left = DRESSED_PER_FRAME
	for index = #waiting, 1, -1 do
		if left == 0 then
			break
		end
		local slot = waiting[index]
		if StarParts.hasOldTrail(starParts, slot) then
			continue
		end
		-- The shell may have burst or been pushed out in the meantime.
		if StarBuffer.isAlive(stars, slot) and Burst.isWaiting(sky, slot) then
			local shell = sky.shells[StarBuffer.readFlags(stars, slot)]
			StarParts.dress(starParts, slot, shell.pattern.trail, StarBuffer.readColor(stars, slot))
			left -= 1
		end
		waiting[index] = waiting[#waiting]
		waiting[#waiting] = nil
	end
end

--- Writes the lists to the parts. Serial only.
local function show()
	Workspace:BulkMoveTo(parts, cframes, Enum.BulkMoveMode.FireCFrameChanged)
	for _, slot in fading do
		starParts.parts[slot + 1].Transparency = faded[slot + 1] / StarMath.FADE_STEPS
	end
	table.clear(fading)
	for _, slot in burnedOut do
		StarParts.hide(starParts, slot)
	end
	table.clear(burnedOut)
	StarParts.startTrails(starParts)
	for _, slot in arrived do
		-- A newer shell may already have pushed it out and taken its slot.
		if StarBuffer.isAlive(stars, slot) and not Burst.isWaiting(sky, slot) then
			local shell = sky.shells[StarBuffer.readFlags(stars, slot)]
			faded[slot + 1] = 0
			StarParts.show(starParts, slot, shell.pattern.trail, StarBuffer.readColor(stars, slot))
		end
	end
	table.clear(arrived)
	dressWaiting()
end

-- For the `stats` command: seconds and frames since the last report, and how many of the seconds were work.
local REPORT_EVERY = 1
local period, frames, work = 0, 0, 0

local function report(dt: number)
	period += dt
	frames += 1
	if period >= REPORT_EVERY then
		actor:SetAttribute("Stars", #parts)
		actor:SetAttribute("FrameTime", work / frames * 1000)
		period, frames, work = 0, 0, 0
	end
end

--- What a shell is called between its launch and its burst.
local function keyOf(shellId: string, origin: Vector3, seed: number): string
	return `{shellId} {seed} {origin}`
end

-- The actors run until the player leaves, so nothing here is ever cleaned up. Destroying an actor would leave its stars
-- hanging in the sky.
actor:BindToMessageParallel("Prepare", function(shellId: string, origin: Vector3, seed: number)
	local key = keyOf(shellId, origin, seed)
	if not prepared[key] then
		prepared[key] = Burst.prepare(sky, Patterns[shellId], origin, seed)
	end
end)

actor:BindToMessageParallel("Burst", function(shellId: string, origin: Vector3, seed: number, elapsed: number)
	local key = keyOf(shellId, origin, seed)
	local number = prepared[key]
	if number then
		prepared[key] = nil
		Burst.ignite(sky, number, elapsed)
	else
		Burst.add(sky, Patterns[shellId], origin, seed, elapsed)
	end
end)

RunService.PreRender:ConnectParallel(function(dt: number)
	debug.profilebegin("StarSim")
	local startTime = os.clock()
	Burst.update(sky, dt * ShowClock.scale())
	collect()
	work += os.clock() - startTime
	debug.profileend()

	task.synchronize()
	debug.profilebegin("StarShow")
	startTime = os.clock()
	show()
	work += os.clock() - startTime
	report(dt)
	debug.profileend()
end)
