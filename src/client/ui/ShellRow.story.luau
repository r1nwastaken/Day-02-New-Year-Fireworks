--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local React = require(ReplicatedStorage.Packages.React)
local ReactRoblox = require(ReplicatedStorage.Packages.ReactRoblox)
local ShellRow = require(script.Parent.ShellRow)
local Shells = require(script.Parent.Shells)
local UILabs = require(ReplicatedStorage.Packages.UILabs)

local controls = {
	shell = UILabs.Slider(1, 1, #Shells, 1),
	isCollected = UILabs.Boolean(true),
	isWaiting = UILabs.Boolean(false),
}

return UILabs.CreateReactStory({ react = React, reactRoblox = ReactRoblox, controls = controls }, function(props)
	return React.createElement(ShellRow, {
		shell = Shells[props.controls.shell],
		isCollected = props.controls.isCollected,
		isWaiting = props.controls.isWaiting,
		size = UDim2.fromOffset(280, 56),
		layoutOrder = 1,
		onPick = print,
	})
end)
