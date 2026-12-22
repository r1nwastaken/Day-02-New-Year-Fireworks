--!strict
local fs = require("@lune/fs")

local env = {}

--- Reads the NAME=value lines of a file. Names without a value are left out.
function env.read(path: string): { [string]: string }
	local values = {}
	if not fs.isFile(path) then
		return values
	end

	for _, line in fs.readFile(path):split("\n") do
		local name, value = line:match("^%s*([%w_]+)%s*=%s*(.-)%s*$")
		if name and value then
			value = value:match('^"(.*)"$') or value:match("^'(.*)'$") or value
			if value ~= "" then
				values[name] = value
			end
		end
	end
	return values
end

return env
