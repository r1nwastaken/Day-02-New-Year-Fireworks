--!strict
local process = require("@lune/process")
local stdio = require("@lune/stdio")
local task = require("@lune/task")

export type Command = { program: string, args: { string } }

local commands = {}

--- Runs the commands at the same time. Prints the output of the ones that fail, then exits with an error.
function commands.runAll(list: { Command })
	local thread = coroutine.running()
	local pending = #list
	local failed = false

	for _, command in list do
		task.spawn(function()
			local name = `{command.program} {command.args[1]}`
			local started, result = pcall(function()
				return process.exec(command.program, command.args)
			end)
			if not started then
				failed = true
				stdio.ewrite(`FAILED {name}: {result}\n`)
			elseif not result.ok then
				failed = true
				stdio.ewrite(`FAILED {name}\n{result.stdout}{result.stderr}\n`)
			else
				print(`ok {name}`)
			end

			pending -= 1
			if pending == 0 then
				task.defer(thread)
			end
		end)
	end

	coroutine.yield()
	if failed then
		process.exit(1)
	end
end

function commands.run(program: string, args: { string })
	commands.runAll({ { program = program, args = args } })
end

return commands
