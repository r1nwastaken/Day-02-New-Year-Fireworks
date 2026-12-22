--!strict
-- Builds the test place, uploads it to the separate test experience and runs every spec in tests/ there.
local process = require("@lune/process")
local stdio = require("@lune/stdio")

local env = require("./lib/env")

-- The runner also accepts these names without JEST_. They are not enough here: they could point at the real game.
local REQUIRED = { "JEST_ROBLOX_OPEN_CLOUD_API_KEY", "JEST_ROBLOX_UNIVERSE_ID", "JEST_ROBLOX_PLACE_ID" }

local file = env.read(".env")
local values: { [string]: string } = {}
local missing = {}
for _, name in REQUIRED do
	local value = process.env[name] or file[name]
	if value and value:match("%S") then
		values[name] = value
	else
		table.insert(missing, name)
	end
end
if #missing > 0 then
	stdio.ewrite(`Tests did not run. Fill these in in .env (see .env.example): {table.concat(missing, ", ")}\n`)
	process.exit(1)
end

local result = process.exec("jest-roblox", {}, { env = values, stdio = "forward" })
process.exit(result.code)
