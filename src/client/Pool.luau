--!strict
-- Things that are made once and then reused, because creating instances during a show costs frames.

export type Pool<T> = { free: { T }, create: () -> T }

local Pool = {}

function Pool.new<T>(count: number, create: () -> T): Pool<T>
	local free = table.create(count) :: { T }
	for _ = 1, count do
		table.insert(free, create())
	end
	return { free = free, create = create }
end

--- The item that rested longest, so that its old trails and smoke are gone. Makes one more if all are in use.
function Pool.take<T>(pool: Pool<T>): T
	if #pool.free == 0 then
		return pool.create()
	end
	return table.remove(pool.free, 1) :: T
end

function Pool.giveBack<T>(pool: Pool<T>, item: T)
	table.insert(pool.free, item)
end

return Pool
