--!strict
-- Who may run the admin commands.

local Admins = {}

local USER_IDS = { 11301463363 }

--- Everyone in Studio, only the admins in a live game.
function Admins.isAllowed(userId: number, isStudio: boolean): boolean
	return isStudio or table.find(USER_IDS, userId) ~= nil
end

return Admins
