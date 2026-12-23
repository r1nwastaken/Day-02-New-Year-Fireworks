--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Finale = require(script.Parent.Parent.Finale)
local LaunchRules = require(ReplicatedStorage.Shared.LaunchRules)
local Patterns = require(ReplicatedStorage.Shared.Patterns)
local Show = require(script.Parent.Parent.Show)

-- Show seconds between two shells.
local INTERVAL = 0.4

return function(context: any, shellId: string, count: number): string
	if not Patterns[shellId] then
		return `There is no shell "{shellId}".`
	end
	if count > LaunchRules.MAX_IN_AIR then
		return `At most {LaunchRules.MAX_IN_AIR} shells at once.`
	end
	local shells: { Finale.Shell } = {}
	for index = 1, count do
		shells[index] = { time = (index - 1) * INTERVAL, shellId = shellId }
	end
	task.spawn(Show.play, context:GetStore("Show").launches, shells)
	return `Launching {count} x {shellId}.`
end
