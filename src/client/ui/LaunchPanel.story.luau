--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Album = require(ReplicatedStorage.Shared.Album)
local LaunchPanel = require(script.Parent.LaunchPanel)
local LaunchRules = require(ReplicatedStorage.Shared.LaunchRules)
local React = require(ReplicatedStorage.Packages.React)
local ReactRoblox = require(ReplicatedStorage.Packages.ReactRoblox)
local Shells = require(script.Parent.Shells)
local UILabs = require(ReplicatedStorage.Packages.UILabs)
local useCooldown = require(script.Parent.useCooldown)

local controls = {
	collected = UILabs.Slider(5, 0, #Shells, 1),
}

return UILabs.CreateReactStory({ react = React, reactRoblox = ReactRoblox, controls = controls }, function(props)
	local cooldown, isWaiting, startCooldown = useCooldown(LaunchRules.PANEL_COOLDOWN)
	local collected: Album.Collection = {}
	for index = 1, props.controls.collected do
		collected[Shells[index].id] = true
	end
	return React.createElement(LaunchPanel, {
		collected = collected,
		cooldown = cooldown,
		isWaiting = isWaiting,
		onPick = function()
			if not isWaiting then
				startCooldown()
			end
		end,
		onClose = function()
			print("closed")
		end,
	})
end)
