--!strict
-- Who may launch a shell. Pure: the server passes in everything it knows.
local Patterns = require(script.Parent.Patterns)

export type Request = {
	-- Comes from the client, so it can be anything.
	shellId: unknown,
	-- From the player's character to the console, in studs. math.huge without a character.
	distance: number,
	-- Real seconds, like lastLaunch.
	now: number,
	-- When this player last launched a shell.
	lastLaunch: number?,
	-- On the whole server.
	shellsInAir: number,
	-- The admin finale skips the cooldown and the limit, and may use the show-only shells.
	isFinale: boolean,
}

export type Refusal = "unknown shell" | "too far" | "too soon" | "sky full"

local LaunchRules = {}

-- Real seconds between two shells of one player.
LaunchRules.COOLDOWN = 1.5
-- The launch panel waits a little longer: a pick that travels faster than the one before must not come too soon.
LaunchRules.PANEL_COOLDOWN = LaunchRules.COOLDOWN + 0.2
LaunchRules.MAX_IN_AIR = 12
-- The console's prompt reaches 10 studs. The rest is room for lag.
LaunchRules.MAX_DISTANCE = 15

--- Why the shell may not launch, or nil if it may.
function LaunchRules.refusal(request: Request): Refusal?
	local pattern = if type(request.shellId) == "string" then Patterns[request.shellId] else nil
	if not pattern or (pattern.isShowOnly and not request.isFinale) then
		return "unknown shell"
	end
	-- Written so that NaN, from a broken character position, is refused too.
	if not (request.distance <= LaunchRules.MAX_DISTANCE) then
		return "too far"
	end
	if request.isFinale then
		return nil
	end
	if request.lastLaunch and request.now - request.lastLaunch < LaunchRules.COOLDOWN then
		return "too soon"
	end
	if request.shellsInAir >= LaunchRules.MAX_IN_AIR then
		return "sky full"
	end
	return nil
end

return LaunchRules
