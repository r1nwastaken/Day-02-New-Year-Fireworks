--!strict
-- The parts that show one actor's stars: one per slot, cloned once and then reused.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local kit = ReplicatedStorage.FireworkKit

export type Prefab = "Star" | "WillowStar"
type StarPart = Part & { Trail: Trail, TrailTop: Attachment, TrailBottom: Attachment }

export type StarParts = {
	-- By slot. Lists start at 1, so slot 0 is at 1.
	parts: { StarPart },
	-- The prefab each part looks like now.
	looks: { Prefab },
	visible: { boolean },
}

local StarParts = {}

local prefabs: { [Prefab]: StarPart } = { Star = kit.Star :: any, WillowStar = kit.WillowStar :: any }

function StarParts.new(count: number, parent: Instance): StarParts
	local parts = table.create(count) :: { StarPart }
	for index = 1, count do
		local part = prefabs.Star:Clone()
		part.Transparency = 1
		part.Trail.Enabled = false
		part.Parent = parent
		parts[index] = part
	end
	return {
		parts = parts,
		looks = table.create(count, "Star" :: Prefab),
		visible = table.create(count, false),
	}
end

local function applyLook(part: StarPart, prefab: StarPart)
	part.Size = prefab.Size
	part.TrailTop.Position = prefab.TrailTop.Position
	part.TrailBottom.Position = prefab.TrailBottom.Position
	part.Trail.Lifetime = prefab.Trail.Lifetime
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
	part.Trail:Clear()
	part.Trail.Enabled = true
	starParts.visible[index] = true
end

--- Hides a star. The rest of its trail fades out by itself.
function StarParts.hide(starParts: StarParts, slot: number)
	local index = slot + 1
	local part = starParts.parts[index]
	part.Transparency = 1
	part.Trail.Enabled = false
	starParts.visible[index] = false
end

return StarParts
