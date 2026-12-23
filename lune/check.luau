--!strict
-- Network code, format, lint, type check and build. Run `lune run install` first.
local fs = require("@lune/fs")
local process = require("@lune/process")
local stdio = require("@lune/stdio")

local commands = require("./lib/commands")
local env = require("./lib/env")

if next(env.read(".env.example")) then
	stdio.ewrite("FAILED .env.example has values in it. It is public: move them to .env\n")
	process.exit(1)
end

fs.writeDir("build")
commands.run("blink", { "src/network.blink", "--yes" })
-- With non-scripts, so that code using FireworkKit is type checked too.
commands.run("rojo", { "sourcemap", "test.project.json", "--include-non-scripts", "--output", "sourcemap.json" })
commands.runAll({
	{ program = "stylua", args = { "--check", "src", "tests", "lune", "jest.config.luau" } },
	{ program = "selene", args = { "src", "tests", "lune", "jest.config.luau" } },
	{
		program = "luau-lsp",
		args = {
			"analyze",
			"--platform=roblox",
			"--sourcemap=sourcemap.json",
			"--definitions=@roblox=globalTypes.d.luau",
			"--base-luaurc=.luaurc",
			"--ignore=Packages/**",
			"--ignore=ServerPackages/**",
			"--ignore=DevPackages/**",
			"--ignore=src/*/Network.luau",
			"src",
			"tests",
		},
	},
	{ program = "luau-lsp", args = { "analyze", "--platform=standard", "--base-luaurc=.luaurc", "lune" } },
	{ program = "rojo", args = { "build", "default.project.json", "--output", "build/new-year-fireworks.rbxl" } },
})
