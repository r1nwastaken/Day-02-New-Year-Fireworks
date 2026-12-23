--!strict
-- The player's own collection, kept up to date by the server.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Album = require(ReplicatedStorage.Shared.Album)
local Charm = require(ReplicatedStorage.Packages.Charm)
local CharmSync = require(ReplicatedStorage.Packages.CharmSync)
local Network = require(script.Parent.Network)

local AlbumStore = {}

AlbumStore.collected = Charm.atom({} :: Album.Collection)

function AlbumStore.start()
	CharmSync.client.addSignals({ [Album.syncKey(Players.LocalPlayer.UserId)] = AlbumStore.collected })
	Network.AlbumChanged.On(function(payloads)
		-- The same shape as CharmSync.SyncPayload, but Blink writes the type of `type` differently.
		CharmSync.client.patch(payloads :: any)
	end)
end

return AlbumStore
