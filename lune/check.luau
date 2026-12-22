--!strict
-- Format, lint, type check and build. Run `lune run install` first.
local fs = require("@lune/fs")

local commands = require("./lib/commands")

fs.writeDir("build")
commands.run("rojo", { "sourcemap", "test.project.json", "--output", "sourcemap.json" })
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
			"src",
			"tests",
		},
	},
	{ program = "luau-lsp", args = { "analyze", "--platform=standard", "--base-luaurc=.luaurc", "lune" } },
	{ program = "rojo", args = { "build", "default.project.json", "--output", "build/new-year-fireworks.rbxl" } },
})
