--!strict
return {
	Name = "launch",
	Description = "Launches shells without the cooldown: peony, willow, ring, crossette, star, heart, 2027, palm, saturn, "
		.. "rainbow, 3, 2, 1, r1nwastaken or r1nwastaken_2.",
	Group = "Show",
	Args = {
		{ Type = "string", Name = "pattern", Description = "The shell's id." },
		{ Type = "positiveInteger", Name = "count", Description = "How many shells, up to 12.", Default = 1 },
	},
}
