--!strict
-- Installs the Wally packages with their types, the network code, and the Roblox and Lune API types.
local fs = require("@lune/fs")
local net = require("@lune/net")
local process = require("@lune/process")

local commands = require("./lib/commands")

commands.run("wally", { "install" })
commands.run("blink", { "src/network.blink", "--yes" })
commands.run("rojo", { "sourcemap", "test.project.json", "--output", "sourcemap.json" })
commands.runAll({
	{ program = "wally-package-types", args = { "--sourcemap", "sourcemap.json", "Packages/" } },
	{ program = "wally-package-types", args = { "--sourcemap", "sourcemap.json", "ServerPackages/" } },
	{ program = "wally-package-types", args = { "--sourcemap", "sourcemap.json", "DevPackages/" } },
	{ program = "lune", args = { "setup" } },
})

-- The Roblox types come from the same release as the pinned luau-lsp.
local version = process.exec("luau-lsp", { "--version" }).stdout:match("%d+%.%d+%.%d+")
assert(version, "could not read the luau-lsp version")

local response =
	net.request(`https://raw.githubusercontent.com/JohnnyMorganz/luau-lsp/{version}/scripts/globalTypes.d.luau`)
assert(response.ok, `could not download the Roblox types: {response.statusCode} {response.statusMessage}`)
fs.writeFile("globalTypes.d.luau", response.body)
print("ok Roblox types")
