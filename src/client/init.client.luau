--!strict
local AdminConsole = require(script.AdminConsole)
local AlbumStore = require(script.AlbumStore)
local Network = require(script.Network)
local Screens = require(script.Screens)
local ShowController = require(script.ShowController)

ShowController.start()
Network.ShellLaunched.On(ShowController.show)
Screens.start()
AlbumStore.start()
AdminConsole.start()
