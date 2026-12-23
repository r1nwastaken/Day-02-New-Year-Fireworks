--!strict
return {
	Name = "launch",
	Description = "Launches shells without the cooldown: peony, willow, ring, crossette, star, heart or 2027.",
	Group = "Show",
	Args = {
		{ Type = "string", Name = "pattern", Description = "The shell's id." },
		{ Type = "positiveInteger", Name = "count", Description = "How many shells, up to 12.", Default = 1 },
	},
}
