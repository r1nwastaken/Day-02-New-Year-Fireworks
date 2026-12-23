--!strict
return {
	Name = "stats",
	Description = "Shows the stars, the flash lights and the time per actor on your own screen.",
	Group = "Show",
	Args = {},
	-- Runs on the client, the only place that knows the numbers. Cmdr sends the text to the server module.
	Data = function(context: any): string
		return context:GetStore("Show").readStats()
	end,
}
