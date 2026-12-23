--!strict
return function(context: any): string
	context:SendEvent(context.Executor, "ToggleClipCamera")
	return "Run clip again to get your own camera back."
end
