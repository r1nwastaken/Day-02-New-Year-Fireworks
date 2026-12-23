--!strict
-- The launch console, measured the same way on the server and the client.

local Console = {}

--- Studs from the player's character to the console. math.huge without a character.
function Console.distanceTo(console: PVInstance, player: Player): number
	local character = player.Character
	local root = character and character.PrimaryPart
	return if root then (root.Position - console:GetPivot().Position).Magnitude else math.huge
end

return Console
