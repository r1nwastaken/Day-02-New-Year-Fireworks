--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local AlbumService = require(script.AlbumService)
local CharmSync = require(ReplicatedStorage.Packages.CharmSync)
local LaunchService = require(script.LaunchService)
local Network = require(script.Network)
local Observers = require(ReplicatedStorage.Packages.Observers)

-- The map is made in Studio, so its types are unknown here.
local map = (Workspace :: any).Map
local console: PVInstance = map.LaunchConsole.Pedestal

local mortars: { Vector3 } = {}
for _, mortar in map.Barge.Mortars:GetChildren() do
	if mortar:IsA("Attachment") then
		table.insert(mortars, mortar.WorldPosition)
	end
end

local launches = LaunchService.new(mortars)
local albums = AlbumService.new(AlbumService.loadStore())
local rng = Random.new()

local function distanceToConsole(player: Player): number
	local character = player.Character
	local root = character and character.PrimaryPart
	return if root then (root.Position - console:GetPivot().Position).Magnitude else math.huge
end

Network.Launch.On(function(player, shellId)
	local now = Workspace:GetServerTimeNow()
	local launch = LaunchService.launch(launches, player.UserId, shellId, distanceToConsole(player), now, rng)
	if launch then
		Network.ShellLaunched.FireAll(launch)
		AlbumService.collect(albums, player, launch.shellId)
	end
end)

CharmSync.server.connect(Network.AlbumChanged.Fire)

Observers.observePlayer(function(player)
	AlbumService.open(albums, player)
	return function()
		AlbumService.close(albums, player)
		LaunchService.forget(launches, player.UserId)
	end
end)
