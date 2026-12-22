--!strict
-- Builds the test place, uploads it to the separate test experience and runs every spec in tests/ there.
local process = require("@lune/process")
local stdio = require("@lune/stdio")

-- The runner also accepts these names without JEST_. They are not enough here: they could point at the real game.
local REQUIRED = { "JEST_ROBLOX_OPEN_CLOUD_API_KEY", "JEST_ROBLOX_UNIVERSE_ID", "JEST_ROBLOX_PLACE_ID" }

local missing = {}
for _, name in REQUIRED do
	local value = process.env[name]
	if not value or value:match("^%s*$") then
		table.insert(missing, name)
	end
end
if #missing > 0 then
	stdio.ewrite(`Tests did not run. Set these environment variables first: {table.concat(missing, ", ")}\n`)
	process.exit(1)
end

local result = process.exec("jest-roblox", {}, { stdio = "forward" })
process.exit(result.code)
