--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Countdown = require(script.Parent.Countdown)
local React = require(ReplicatedStorage.Packages.React)
local ReactRoblox = require(ReplicatedStorage.Packages.ReactRoblox)
local UILabs = require(ReplicatedStorage.Packages.UILabs)

local controls = {
	-- Moving the slider starts the count again.
	seconds = UILabs.Slider(5, 1, 10, 1),
}

return UILabs.CreateReactStory({ react = React, reactRoblox = ReactRoblox, controls = controls }, function(props)
	local seconds = props.controls.seconds
	local endTime = React.useMemo(function()
		return Workspace:GetServerTimeNow() + seconds
	end, { seconds })
	return React.createElement(Countdown, { endTime = endTime })
end)
