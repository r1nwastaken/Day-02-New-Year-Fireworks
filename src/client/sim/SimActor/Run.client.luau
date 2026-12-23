--!strict
--!native
-- Flies one share of the stars on a worker thread. Simulation clones the actor and enables this script in the clones.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Patterns = require(ReplicatedStorage.Shared.Patterns)
local ShowClock = require(ReplicatedStorage.Shared.ShowClock)

local actor = script.Parent
local Burst = require(actor.Parent.Burst)
local StarBuffer = require(actor.Parent.StarBuffer)
local StarParts = require(actor.Parent.StarParts)

-- The share of a star's life after which it starts to fade.
local FADE_START = 0.7
-- A star fades in this many steps: writing a part's transparency on every frame is slow.
local FADE_STEPS = 5

local sky = Burst.newSky(actor:GetAttribute("Slice") :: number, actor:GetAttribute("SliceCount") :: number)
local stars = sky.stars

local folder = Instance.new("Folder")
folder.Name = "Stars"
local starParts = StarParts.new(stars.capacity, folder)
folder.Parent = Workspace

-- How many steps each part has faded, by slot + 1.
local faded = table.create(stars.capacity, 0)

-- Reused every frame. The first two describe the same star at the same index.
local parts: { BasePart } = {}
local cframes: { CFrame } = {}
local fading: { number } = {}
local burnedOut: { number } = {}

--- Fills the lists from the buffer. Touches no instance, so it can run in parallel.
local function collect()
	local count = 0
	for slot = 0, stars.capacity - 1 do
		if StarBuffer.isAlive(stars, slot) then
			local position, _, life, maxLife = StarBuffer.read(stars, slot)
			count += 1
			parts[count] = starParts.parts[slot + 1]
			cframes[count] = CFrame.new(position)
			local step = (1 - life / maxLife - FADE_START) / (1 - FADE_START) * FADE_STEPS // 1
			if step > faded[slot + 1] then
				faded[slot + 1] = step
				table.insert(fading, slot)
			end
		elseif starParts.visible[slot + 1] then
			table.insert(burnedOut, slot)
		end
	end
	for index = #parts, count + 1, -1 do
		parts[index] = nil
		cframes[index] = nil
	end
end

--- Writes the lists to the parts. Serial only.
local function show()
	Workspace:BulkMoveTo(parts, cframes, Enum.BulkMoveMode.FireCFrameChanged)
	for _, slot in fading do
		starParts.parts[slot + 1].Transparency = faded[slot + 1] / FADE_STEPS
	end
	table.clear(fading)
	for _, slot in burnedOut do
		StarParts.hide(starParts, slot)
	end
	table.clear(burnedOut)
	for _, slot in sky.born do
		-- A newer shell may already have pushed it out.
		if StarBuffer.isAlive(stars, slot) then
			local shell = sky.shells[StarBuffer.readFlags(stars, slot)]
			local position = StarBuffer.read(stars, slot)
			faded[slot + 1] = 0
			StarParts.show(starParts, slot, shell.pattern.trail, StarBuffer.readColor(stars, slot), position)
		end
	end
	table.clear(sky.born)
end

-- For the `stats` command: seconds and frames since the last report, and how many of the seconds were work.
local REPORT_EVERY = 1
local period, frames, work = 0, 0, 0

local function report(dt: number)
	period += dt
	frames += 1
	if period >= REPORT_EVERY then
		actor:SetAttribute("Stars", stars.capacity - stars.freeCount)
		actor:SetAttribute("FrameTime", work / frames * 1000)
		period, frames, work = 0, 0, 0
	end
end

-- The actors run until the player leaves, so nothing here is ever cleaned up. Destroying an actor would leave its stars
-- hanging in the sky.
actor:BindToMessageParallel("Burst", function(shellId: string, origin: Vector3, seed: number, elapsed: number)
	Burst.add(sky, Patterns[shellId], origin, seed, elapsed)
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
