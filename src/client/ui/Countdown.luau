--!strict
-- Large thin numbers that count the last seconds down. Every player sees the same number at the same time.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local React = require(ReplicatedStorage.Packages.React)
local Ripple = require(ReplicatedStorage.Packages.Ripple)
local Theme = require(script.Parent.Theme)

export type Props = {
	-- Server time when the count reaches zero. Then nothing is shown.
	endTime: number,
}

local function CountdownNumber(props: { number: number }): any
	local opacity, setOpacity = React.useBinding(0)

	React.useEffect(function()
		local tween = Ripple.createTween(0, {
			easing = "sineInOut",
			duration = Theme.countdown.fadeTime,
			-- In, then out again.
			repeats = 2,
			reverses = true,
			start = true,
		})
		tween:onChange(function(value)
			setOpacity(value)
		end)
		tween:setGoal(1)
		return function()
			tween:destroy()
		end
	end, {})

	return React.createElement("TextLabel", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		BackgroundTransparency = 1,
		FontFace = Theme.font.thin,
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(1, Theme.countdown.height),
		Text = tostring(props.number),
		TextColor3 = Theme.color.text,
		TextScaled = true,
		TextTransparency = opacity:map(function(value: number): number
			return 1 - value
		end),
	})
end

local function Countdown(props: Props): any
	local number, setNumber = React.useState(0)
	local endTime = props.endTime

	React.useEffect(function()
		local counting = task.spawn(function()
			for left = math.ceil(endTime - Workspace:GetServerTimeNow()), 1, -1 do
				setNumber(left)
				task.wait(endTime - (left - 1) - Workspace:GetServerTimeNow())
			end
			setNumber(0)
		end)
		return function()
			task.cancel(counting)
		end
	end, { endTime })

	if number == 0 then
		return nil
	end
	-- With its own key every number starts a new fade.
	return React.createElement(CountdownNumber, { key = number, number = number })
end

return Countdown
