--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ShowClock = require(ReplicatedStorage.Shared.ShowClock)

return function(_: any, scale: number): string
	-- Written so that NaN is refused too.
	if not (scale >= ShowClock.MIN_SCALE and scale <= 1) then
		return `The scale goes from {ShowClock.MIN_SCALE} to 1.`
	end
	ShowClock.setScale(scale)
	return `The fireworks run at {scale} of their normal speed.`
end
