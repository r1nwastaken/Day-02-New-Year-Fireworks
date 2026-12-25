--!strict
-- The parts that show one actor's stars: one per slot, cloned once and then reused.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ShowClock = require(ReplicatedStorage.Shared.ShowClock)

local kit = ReplicatedStorage.FireworkKit

export type Prefab = "Star" | "WillowStar"
type StarPart = Part & { Trail: Trail, TrailTop: Attachment, TrailBottom: Attachment }

export type StarParts = {
	-- By slot. Lists start at 1, so slot 0 is at 1.
	parts: { StarPart },
	-- The prefab each part looks like now.
	looks: { Prefab },
	-- What the parts and their trails are set to now, so that nothing is written twice.
	colors: { Color3 },
	trailLifetimes: { number },
	-- When the last of the old trail is gone, on os.clock.
	trailEnds: { number },
	visible: { boolean },
	-- Slots of new stars whose trails start in the next frame.
	trailless: { number },
	-- Only every eighth part has one.
	glitter: { [number]: ParticleEmitter },
}

local StarParts = {}

local prefabs: { [Prefab]: StarPart } = { Star = kit.Star :: any, WillowStar = kit.WillowStar :: any }

local GLITTER_STEP = 8
-- A trail gets a new piece only after its star has moved this many studs. Fast stars move further than this in a frame,
-- so only the trails of slow stars get fewer pieces.
local TRAIL_PIECE = 1

function StarParts.new(count: number, parent: Instance): StarParts
	local parts = table.create(count) :: { StarPart }
	local glitter: { [number]: ParticleEmitter } = {}
	for index = 1, count do
		local part = prefabs.Star:Clone()
		part.Transparency = 1
		part.Trail.Enabled = false
		part.Trail.MinLength = TRAIL_PIECE
		if index % GLITTER_STEP == 0 then
			local holder = kit.Glitter:Clone()
			holder.Parent = part
			glitter[index] = holder.ParticleEmitter
		end
		part.Parent = parent
		parts[index] = part
	end
	return {
		parts = parts,
		looks = table.create(count, "Star" :: Prefab),
		colors = table.create(count, prefabs.Star.Color),
		trailLifetimes = table.create(count, prefabs.Star.Trail.Lifetime),
		trailEnds = table.create(count, 0),
		visible = table.create(count, false),
		trailless = {},
		glitter = glitter,
	}
end

local function setGlitter(starParts: StarParts, index: number, enabled: boolean)
	local emitter = starParts.glitter[index]
	if emitter then
		emitter.TimeScale = ShowClock.scale()
		emitter.Enabled = enabled
	end
end

local function applyLook(part: StarPart, prefab: StarPart)
	part.Size = prefab.Size
	part.TrailTop.Position = prefab.TrailTop.Position
	part.TrailBottom.Position = prefab.TrailBottom.Position
	part.Trail.Transparency = prefab.Trail.Transparency
	part.Trail.WidthScale = prefab.Trail.WidthScale
	part.Trail.Brightness = prefab.Trail.Brightness
end

--- Whether the trail of the slot's last star is still fading out. Dressing the part now would recolor it.
function StarParts.hasOldTrail(starParts: StarParts, slot: number): boolean
	return os.clock() < starParts.trailEnds[slot + 1]
end

--- Gives a hidden part the look of its next star.
function StarParts.dress(starParts: StarParts, slot: number, look: Prefab, color: Color3)
	local index = slot + 1
	local part = starParts.parts[index]
	if starParts.looks[index] ~= look then
		applyLook(part, prefabs[look])
		starParts.looks[index] = look
	end
	if starParts.colors[index] ~= color then
		part.Color = color
		part.Trail.Color = ColorSequence.new(color)
		starParts.colors[index] = color
	end
	local trailLifetime = ShowClock.toReal(prefabs[look].Trail.Lifetime)
	if starParts.trailLifetimes[index] ~= trailLifetime then
		part.Trail.Lifetime = trailLifetime
		starParts.trailLifetimes[index] = trailLifetime
	end
end

--- Shows a new star where its part is now, without a trail until `startTrails`. Costs little if the part was dressed
--- before.
function StarParts.show(starParts: StarParts, slot: number, look: Prefab, color: Color3)
	local index = slot + 1
	local part = starParts.parts[index]
	StarParts.dress(starParts, slot, look, color)
	part.Transparency = 0
	-- The part was moved here in this frame. A trail that starts now would be drawn from where the part was before, right
	-- across the sky. A star that takes over a visible part still has the old star's trail on.
	part.Trail.Enabled = false
	table.insert(starParts.trailless, slot)
	setGlitter(starParts, index, true)
	starParts.visible[index] = true
end

--- Starts the trails of the stars that were shown in the last frame. Call it every frame, before `show`.
function StarParts.startTrails(starParts: StarParts)
	for _, slot in starParts.trailless do
		local index = slot + 1
		-- The star may have burned out in the meantime.
		if starParts.visible[index] then
			local trail = starParts.parts[index].Trail
			trail:Clear()
			trail.Enabled = true
		end
	end
	table.clear(starParts.trailless)
end

--- Hides a star. The rest of its trail and glitter fades out by itself.
function StarParts.hide(starParts: StarParts, slot: number)
	local index = slot + 1
	local part = starParts.parts[index]
	part.Transparency = 1
	part.Trail.Enabled = false
	starParts.trailEnds[index] = os.clock() + starParts.trailLifetimes[index]
	setGlitter(starParts, index, false)
	starParts.visible[index] = false
end

return StarParts
