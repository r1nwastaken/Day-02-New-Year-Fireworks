--!strict
-- The command window, only for players who may use it. F2 opens it.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Admins = require(ReplicatedStorage.Shared.Admins)
local ClipCamera = require(script.Parent.ClipCamera)
local Flashes = require(script.Parent.Flashes)
local Simulation = require(script.Parent.sim.Simulation)

local AdminConsole = {}

local function readStats(): string
	local lines = {}
	local total = 0
	for index, actor in Simulation.stats() do
		total += actor.stars
		table.insert(lines, string.format("Actor %d: %d stars, %.2f ms per frame", index, actor.stars, actor.frameTime))
	end
	table.insert(lines, 1, `{total} stars, {Flashes.count()} flash lights`)
	return table.concat(lines, "\n")
end

--- Yields until the server has set up the commands.
function AdminConsole.start()
	if not Admins.isAllowed(Players.LocalPlayer.UserId, RunService:IsStudio()) then
		return
	end
	-- The server puts it there, so its type is unknown here.
	local cmdr = (require :: any)(ReplicatedStorage:WaitForChild("CmdrClient"))
	cmdr.Registry:GetStore("Show").readStats = readStats
	cmdr:HandleEvent("ToggleClipCamera", function()
		-- Out of the picture.
		cmdr:Hide()
		ClipCamera.toggle()
	end)
end

return AdminConsole
