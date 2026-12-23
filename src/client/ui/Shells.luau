--!strict
-- The shells as the launch panel lists them, from top to bottom.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local images = require(ReplicatedStorage.Shared.assets.images)

export type Shell = {
	-- The key in Patterns.
	id: string,
	name: string,
	icon: string,
}

local Shells: { Shell } = {
	{ id = "peony", name = "Peony", icon = images.icon_peony },
	{ id = "willow", name = "Willow", icon = images.icon_willow },
	{ id = "ring", name = "Ring", icon = images.icon_ring },
	{ id = "crossette", name = "Crossette", icon = images.icon_crossette },
	{ id = "star", name = "Star", icon = images.icon_star },
	{ id = "heart", name = "Heart", icon = images.icon_heart },
	{ id = "2027", name = "2027", icon = images.icon_2027 },
	{ id = "palm", name = "Palm", icon = images.icon_palm },
	{ id = "saturn", name = "Saturn", icon = images.icon_saturn },
	{ id = "rainbow", name = "Rainbow", icon = images.icon_rainbow },
}

return Shells
