--!strict
--!native
-- Flies one share of the stars on a worker thread. Simulation clones the actor and enables this script in the clones.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Janitor = require(ReplicatedStorage.Packages.Janitor)
local Patterns = require(ReplicatedStorage.Shared.Patterns)

local actor = script.Parent
local Burst = require(actor.Parent.Burst)
local StarBuffer = require(actor.Parent.StarBuffer)
local StarParts = require(actor.Parent.StarParts)

-- The share of a star's life after which it starts to fade.
local FADE_START = 0.7

local sky = Burst.newSky(actor:GetAttribute("Slice") :: number, actor:GetAttribute("SliceCount") :: number)
local stars = sky.stars

local folder = Instance.new("Folder")
folder.Name = "Stars"
local starParts = StarParts.new(stars.capacity, folder)
folder.Parent = Workspace

-- Reused every frame. The first three describe the same star at the same index.
local parts: { BasePart } = {}
local cframes: { CFrame } = {}
local transparencies: { number } = {}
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
			transparencies[count] = (1 - life / maxLife - FADE_START) / (1 - FADE_START)
		elseif starParts.visible[slot + 1] then
			table.insert(burnedOut, slot)
		end
	end
	for index = #parts, count + 1, -1 do
		parts[index] = nil
		cframes[index] = nil
		transparencies[index] = nil
	end
end

--- Writes the lists to the parts. Serial only.
local function show()
	Workspace:BulkMoveTo(parts, cframes, Enum.BulkMoveMode.FireCFrameChanged)
	for _, slot in burnedOut do
		StarParts.hide(starParts, slot)
	end
	table.clear(burnedOut)
	for _, slot in sky.born do
		-- A newer shell may already have pushed it out.
		if StarBuffer.isAlive(stars, slot) then
			local shell = sky.shells[StarBuffer.readFlags(stars, slot)]
			local position = StarBuffer.read(stars, slot)
			StarParts.show(starParts, slot, shell.pattern.trail, StarBuffer.readColor(stars, slot), position)
		end
	end
	table.clear(sky.born)
	for index, transparency in transparencies do
		if transparency > 0 then
			parts[index].Transparency = transparency
		end
	end
end

local janitor = Janitor.new()
janitor:Add(folder, "Destroy")
janitor:Add(
	actor:BindToMessageParallel("Burst", function(shellId: string, origin: Vector3, seed: number, elapsed: number)
		Burst.add(sky, Patterns[shellId], origin, seed, elapsed)
	end),
	"Disconnect"
)
janitor:Add(
	RunService.PreRender:ConnectParallel(function(dt: number)
		debug.profilebegin("StarSim")
		Burst.update(sky, dt)
		collect()
		debug.profileend()

		task.synchronize()
		debug.profilebegin("StarShow")
		show()
		debug.profileend()
	end),
	"Disconnect"
)
janitor:LinkToInstance(actor)
