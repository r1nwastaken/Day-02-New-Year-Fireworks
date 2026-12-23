--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local React = require(ReplicatedStorage.Packages.React)
local Ripple = require(ReplicatedStorage.Packages.Ripple)

--- The share of the cooldown that is left, from 1 to 0, whether it is running, and a function that starts it.
local function useCooldown(duration: number): (React.Binding<number>, boolean, () -> ())
	local left, setLeft = React.useBinding(0)
	local isRunning, setIsRunning = React.useState(false)
	local tween = React.useMemo(function()
		return Ripple.createTween(0, { easing = "linear", duration = duration, start = true })
	end, { duration } :: { any })

	React.useEffect(function()
		tween:onChange(function(value)
			setLeft(value)
		end)
		tween:onComplete(function()
			setIsRunning(false)
		end)
		return function()
			tween:destroy()
		end
	end, { tween })

	local start = React.useCallback(function()
		-- The goal is always 0, so the tween runs down from here.
		tween:setPosition(1)
		setIsRunning(true)
	end, { tween })

	return left, isRunning, start
end

return useCooldown
