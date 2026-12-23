--!strict
-- A player's collection: the ids of the shells they have launched at least once.
local Patterns = require(script.Parent.Patterns)

-- A set. Never changed in place: Charm freezes it in Studio and compares the tables.
export type Collection = { [string]: boolean }

local Album = {}

--- The collection with the shell in it. Unknown and collected ids return the same table.
function Album.add(collection: Collection, shellId: string): Collection
	if not Patterns[shellId] or collection[shellId] then
		return collection
	end
	local added = table.clone(collection)
	added[shellId] = true
	return added
end

--- How many different shells are in the collection.
function Album.count(collection: Collection): number
	local count = 0
	for _ in collection do
		count += 1
	end
	return count
end

--- CharmSync needs a different key for every player.
function Album.syncKey(userId: number): string
	return `album-{userId}`
end

return Album
