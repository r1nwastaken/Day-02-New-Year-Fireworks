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
	visible: { boolean },
	-- Only every eighth part has one.
	glitter: { [number]: ParticleEmitter },
}

local StarParts = {}

local prefabs: { [Prefab]: StarPart } = { Star = kit.Star :: any, WillowStar = kit.WillowStar :: any }

local GLITTER_STEP = 8

function StarParts.new(count: number, parent: Instance): StarParts
	local parts = table.create(count) :: { StarPart }
	local glitter: { [number]: ParticleEmitter } = {}
	for index = 1, count do
		local part = prefabs.Star:Clone()
		part.Transparency = 1
		part.Trail.Enabled = false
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
		visible = table.create(count, false),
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

--- Shows a new star. No trail is drawn from where the part was before.
function StarParts.show(starParts: StarParts, slot: number, look: Prefab, color: Color3, position: Vector3)
	local index = slot + 1
	local part = starParts.parts[index]
	if starParts.looks[index] ~= look then
		applyLook(part, prefabs[look])
		starParts.looks[index] = look
	end
	part.CFrame = CFrame.new(position)
	part.Color = color
	part.Transparency = 0
	part.Trail.Color = ColorSequence.new(color)
	part.Trail.Lifetime = ShowClock.toReal(prefabs[look].Trail.Lifetime)
	part.Trail:Clear()
	part.Trail.Enabled = true
	setGlitter(starParts, index, true)
	starParts.visible[index] = true
end

--- Hides a star. The rest of its trail and glitter fades out by itself.
function StarParts.hide(starParts: StarParts, slot: number)
	local index = slot + 1
	local part = starParts.parts[index]
	part.Transparency = 1
	part.Trail.Enabled = false
	setGlitter(starParts, index, false)
	starParts.visible[index] = false
end

return StarParts
