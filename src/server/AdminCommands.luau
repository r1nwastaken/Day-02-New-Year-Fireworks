--!strict
-- Registers the admin commands in Cmdr and decides who may run them.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ServerScriptService = game:GetService("ServerScriptService")

local Admins = require(ReplicatedStorage.Shared.Admins)
local LaunchService = require(script.Parent.LaunchService)

local AdminCommands = {}

--- Call it once. The commands launch from the same mortars as the players.
function AdminCommands.start(launches: LaunchService.LaunchService)
	-- Its types are incomplete.
	local Cmdr = require(ServerScriptService.ServerPackages.Cmdr) :: any
	Cmdr.Registry:GetStore("Show").launches = launches
	-- Before the commands, so that none is ever open to everyone.
	Cmdr.Registry:RegisterHook("BeforeRun", function(context): string?
		if Admins.isAllowed(context.Executor.UserId, RunService:IsStudio()) then
			return nil
		end
		return "Only admins can run commands."
	end)
	Cmdr.Registry:RegisterCommandsIn(script.Parent.commands)
end

return AdminCommands
