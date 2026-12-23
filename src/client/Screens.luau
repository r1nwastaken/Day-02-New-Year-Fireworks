--!strict
-- Puts the screens into the player's PlayerGui.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local CountdownScreen = require(script.Parent.ui.CountdownScreen)
local LaunchScreen = require(script.Parent.ui.LaunchScreen)
local React = require(ReplicatedStorage.Packages.React)
local ReactRoblox = require(ReplicatedStorage.Packages.ReactRoblox)

local Screens = {}

function Screens.start()
	-- A root empties its container, so PlayerGui gets the screens through a portal.
	local root = ReactRoblox.createRoot(Instance.new("Folder"))
	root:render(ReactRoblox.createPortal({
		CountdownScreen = React.createElement(CountdownScreen),
		LaunchScreen = React.createElement(LaunchScreen),
	}, Players.LocalPlayer:WaitForChild("PlayerGui")))
end

return Screens
