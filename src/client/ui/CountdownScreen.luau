--!strict
-- Shows the countdown when the server starts one.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Countdown = require(script.Parent.Countdown)
local Network = require(script.Parent.Parent.Network)
local React = require(ReplicatedStorage.Packages.React)

local function CountdownScreen(): any
	-- A time that is over shows nothing.
	local endTime, setEndTime = React.useState(0)

	React.useEffect(function()
		return Network.CountdownStarted.On(function(newEndTime)
			setEndTime(newEndTime)
		end)
	end, {})

	return React.createElement("ScreenGui", {
		ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets,
		ResetOnSpawn = false,
	}, {
		Countdown = React.createElement(Countdown, { endTime = endTime }),
	})
end

return CountdownScreen
