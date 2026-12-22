--!strict
--!native
-- Every flying star in one buffer, 36 bytes each:
--   0 position   3 f32
--  12 velocity   3 f32
--  24 life left  f32, 0 for a free slot
--  28 max life   f32
--  32 color      3 u8
--  35 flags      u8: the top bit marks a reflection, the rest is the shell's number
-- A star keeps its slot for life, so the part and trail shown for that slot never jump to another star.

export type StarBuffer = {
	data: buffer,
	capacity: number,
	-- A stack of free slots, u16 each.
	free: buffer,
	freeCount: number,
	-- The newest shell's number.
	shell: number,
}

local StarBuffer = {}

StarBuffer.STRIDE = 36
-- Stars in the whole sky, reflections included.
StarBuffer.POOL_SIZE = 4096

local VELOCITY = 12
local LIFE = 24
local MAX_LIFE = 28
local COLOR = 32
local FLAGS = 35

local REFLECTION = 128
-- Shell numbers run from 0 to 127 and then start over.
local SHELL_NUMBERS = 128

local function writeVector(data: buffer, offset: number, value: Vector3)
	buffer.writef32(data, offset, value.X)
	buffer.writef32(data, offset + 4, value.Y)
	buffer.writef32(data, offset + 8, value.Z)
end

local function readVector(data: buffer, offset: number): Vector3
	return Vector3.new(buffer.readf32(data, offset), buffer.readf32(data, offset + 4), buffer.readf32(data, offset + 8))
end

function StarBuffer.new(capacity: number): StarBuffer
	local free = buffer.create(capacity * 2)
	for index = 0, capacity - 1 do
		-- The lowest slot is on top.
		buffer.writeu16(free, index * 2, capacity - 1 - index)
	end
	return {
		data = buffer.create(capacity * StarBuffer.STRIDE),
		capacity = capacity,
		free = free,
		freeCount = capacity,
		shell = SHELL_NUMBERS - 1,
	}
end

function StarBuffer.isAlive(stars: StarBuffer, slot: number): boolean
	return buffer.readf32(stars.data, slot * StarBuffer.STRIDE + LIFE) > 0
end

--- Position, velocity, life left and max life.
function StarBuffer.read(stars: StarBuffer, slot: number): (Vector3, Vector3, number, number)
	local data, offset = stars.data, slot * StarBuffer.STRIDE
	return readVector(data, offset),
		readVector(data, offset + VELOCITY),
		buffer.readf32(data, offset + LIFE),
		buffer.readf32(data, offset + MAX_LIFE)
end

function StarBuffer.readColor(stars: StarBuffer, slot: number): Color3
	local data, offset = stars.data, slot * StarBuffer.STRIDE + COLOR
	return Color3.fromRGB(buffer.readu8(data, offset), buffer.readu8(data, offset + 1), buffer.readu8(data, offset + 2))
end

--- The number of the star's shell, and whether the star is a reflection.
function StarBuffer.readFlags(stars: StarBuffer, slot: number): (number, boolean)
	local flags = buffer.readu8(stars.data, slot * StarBuffer.STRIDE + FLAGS)
	return flags % REFLECTION, flags >= REFLECTION
end

--- Frees the star's slot. Does nothing if it is already free.
function StarBuffer.remove(stars: StarBuffer, slot: number)
	if not StarBuffer.isAlive(stars, slot) then
		return
	end
	buffer.writef32(stars.data, slot * StarBuffer.STRIDE + LIFE, 0)
	buffer.writeu16(stars.free, stars.freeCount * 2, slot)
	stars.freeCount += 1
end

--- Updates a living star. A star with no life left is removed.
function StarBuffer.move(stars: StarBuffer, slot: number, position: Vector3, velocity: Vector3, life: number)
	if life <= 0 then
		StarBuffer.remove(stars, slot)
		return
	end
	local data, offset = stars.data, slot * StarBuffer.STRIDE
	writeVector(data, offset, position)
	writeVector(data, offset + VELOCITY, velocity)
	buffer.writef32(data, offset + LIFE, life)
end

--- Removes a shell's reflections, or all of its stars.
local function removeShell(stars: StarBuffer, shell: number, onlyReflections: boolean)
	for slot = 0, stars.capacity - 1 do
		local owner, isReflection = StarBuffer.readFlags(stars, slot)
		if owner == shell and (isReflection or not onlyReflections) then
			StarBuffer.remove(stars, slot)
		end
	end
end

--- How many shells came after this one.
local function shellAge(stars: StarBuffer, shell: number): number
	return (stars.shell - shell) % SHELL_NUMBERS
end

--- The oldest shell that has living stars, or living reflections.
local function oldestShell(stars: StarBuffer, onlyReflections: boolean): number?
	local oldest: number?, oldestAge = nil, -1
	for slot = 0, stars.capacity - 1 do
		local shell, isReflection = StarBuffer.readFlags(stars, slot)
		local age = shellAge(stars, shell)
		if age > oldestAge and (isReflection or not onlyReflections) and StarBuffer.isAlive(stars, slot) then
			oldest, oldestAge = shell, age
		end
	end
	return oldest
end

--- Frees slots for a star of the given shell: first the oldest reflections, then the oldest shell.
local function makeRoom(stars: StarBuffer, shell: number)
	local mirrored = oldestShell(stars, true)
	if mirrored then
		removeShell(stars, mirrored, true)
		return
	end
	local oldest = oldestShell(stars, false)
	-- A shell never pushes itself or a newer one out.
	if oldest and shellAge(stars, oldest) > shellAge(stars, shell) then
		removeShell(stars, oldest, false)
	end
end

--- Starts a new shell and returns its number.
function StarBuffer.newShell(stars: StarBuffer): number
	stars.shell = (stars.shell + 1) % SHELL_NUMBERS
	-- Stars of the shell that had this number before would pass for new ones.
	removeShell(stars, stars.shell, false)
	return stars.shell
end

--- Adds a star and returns its slot, or nil if there is no room for it. A reflection never pushes anything out.
function StarBuffer.add(
	stars: StarBuffer,
	shell: number,
	isReflection: boolean,
	position: Vector3,
	velocity: Vector3,
	life: number,
	maxLife: number,
	color: Color3
): number?
	if stars.freeCount == 0 and not isReflection then
		makeRoom(stars, shell)
	end
	if stars.freeCount == 0 then
		return nil
	end
	stars.freeCount -= 1
	local slot = buffer.readu16(stars.free, stars.freeCount * 2)

	local data, offset = stars.data, slot * StarBuffer.STRIDE
	writeVector(data, offset, position)
	writeVector(data, offset + VELOCITY, velocity)
	buffer.writef32(data, offset + LIFE, life)
	buffer.writef32(data, offset + MAX_LIFE, maxLife)
	buffer.writeu8(data, offset + COLOR, math.round(color.R * 255))
	buffer.writeu8(data, offset + COLOR + 1, math.round(color.G * 255))
	buffer.writeu8(data, offset + COLOR + 2, math.round(color.B * 255))
	buffer.writeu8(data, offset + FLAGS, shell + (if isReflection then REFLECTION else 0))
	return slot
end

return StarBuffer
