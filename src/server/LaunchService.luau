--!strict
-- Decides which shells fly, when and with which seed.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Flight = require(ReplicatedStorage.Shared.Flight)
local LaunchRules = require(ReplicatedStorage.Shared.LaunchRules)

export type LaunchService = {
	mortars: { Vector3 },
	-- By user id, in real seconds.
	lastLaunch: { [number]: number },
	-- When each shell in the air burns out, in show seconds.
	endTimes: { number },
}

local LaunchService = {}

function LaunchService.new(mortars: { Vector3 }): LaunchService
	assert(#mortars > 0, "there are no mortars to launch from")
	return { mortars = mortars, lastLaunch = {}, endTimes = {} }
end

local function countInAir(service: LaunchService, now: number): number
	local endTimes = service.endTimes
	for index = #endTimes, 1, -1 do
		if endTimes[index] <= now then
			table.remove(endTimes, index)
		end
	end
	return #endTimes
end

local function newLaunch(service: LaunchService, shellId: string, launchTime: number, rng: Random): Flight.Launch
	return {
		shellId = shellId,
		seed = rng:NextInteger(0, Flight.MAX_SEED),
		launchTime = launchTime,
		mortar = service.mortars[rng:NextInteger(1, #service.mortars)],
	}
end

--- The launch to show to every player, or nil and the reason why the shell may not fly.
--- `shellId` comes from the client, `distance` is from the player to the console. `now` is the show time. The cooldown
--- runs on `realNow`, because the launch panel's does too when the show is slowed down.
function LaunchService.launch(
	service: LaunchService,
	userId: number,
	shellId: string,
	distance: number,
	now: number,
	realNow: number,
	rng: Random
): (Flight.Launch?, LaunchRules.Refusal?)
	local refusal = LaunchRules.refusal({
		shellId = shellId,
		distance = distance,
		now = realNow,
		lastLaunch = service.lastLaunch[userId],
		shellsInAir = countInAir(service, now),
		isFinale = false,
	})
	if refusal then
		return nil, refusal
	end

	local launch = newLaunch(service, shellId, now, rng)
	service.lastLaunch[userId] = realNow
	table.insert(service.endTimes, Flight.endTime(launch))
	return launch, nil
end

--- An admin's launch: from anywhere, without the cooldown and the limit. It still counts as a shell in the air.
--- `position` is how far to the player's right of the mortars' middle it bursts, in studs. A random place if missing.
function LaunchService.launchFree(
	service: LaunchService,
	shellId: string,
	launchTime: number,
	rng: Random,
	position: number?
): Flight.Launch
	local launch = newLaunch(service, shellId, launchTime, rng)
	if position then
		local middle = Vector3.zero
		for _, mortar in service.mortars do
			middle += mortar / #service.mortars
		end
		launch.drift = middle.Z + position - launch.mortar.Z
	end
	table.insert(service.endTimes, Flight.endTime(launch))
	return launch
end

--- Call it when the player leaves.
function LaunchService.forget(service: LaunchService, userId: number)
	service.lastLaunch[userId] = nil
end

return LaunchService
