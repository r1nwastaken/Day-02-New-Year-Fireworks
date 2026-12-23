--!strict
local LaunchPrompt = require(script.LaunchPrompt)
local Network = require(script.Network)
local ShowController = require(script.ShowController)

ShowController.start()
Network.ShellLaunched.On(ShowController.show)
LaunchPrompt.start()
