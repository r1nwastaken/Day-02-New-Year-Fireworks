--!strict
-- The time that shells, stars, flashes and sounds live in. It follows the server time, but the `timescale` command can
-- slow it down for everyone. Seconds of this clock are called show seconds.
local Workspace = game:GetService("Workspace")

export type State = {
	scale: number,
	-- Both describe the moment when the scale last changed.
	serverTime: number,
	showTime: number,
}

local ShowClock = {}

ShowClock.MIN_SCALE = 0.1

--- The show time at a server time.
function ShowClock.at(state: State, serverTime: number): number
	return state.showTime + (serverTime - state.serverTime) * state.scale
end

--- Changes the scale without a jump in the show time.
function ShowClock.rescale(state: State, scale: number, serverTime: number): State
	return { scale = scale, serverTime = serverTime, showTime = ShowClock.at(state, serverTime) }
end

--- 1 is normal speed. Can be called in parallel.
function ShowClock.scale(): number
	return (Workspace:GetAttribute("TimeScale") :: number?) or 1
end

local function read(): State
	return {
		scale = ShowClock.scale(),
		serverTime = (Workspace:GetAttribute("ScaledAtServerTime") :: number?) or 0,
		showTime = (Workspace:GetAttribute("ScaledAtShowTime") :: number?) or 0,
	}
end

function ShowClock.now(): number
	return ShowClock.at(read(), Workspace:GetServerTimeNow())
end

--- How long show seconds take in real time at the current scale.
function ShowClock.toReal(showSeconds: number): number
	return showSeconds / ShowClock.scale()
end

--- Server only. Attributes, so that players who join later get the scale too.
function ShowClock.setScale(scale: number)
	local state = ShowClock.rescale(read(), scale, Workspace:GetServerTimeNow())
	Workspace:SetAttribute("TimeScale", state.scale)
	Workspace:SetAttribute("ScaledAtServerTime", state.serverTime)
	Workspace:SetAttribute("ScaledAtShowTime", state.showTime)
end

return ShowClock
