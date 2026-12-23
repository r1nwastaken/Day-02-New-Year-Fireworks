--!strict
-- The console's prompt launches the shells in turn.
local ProximityPromptService = game:GetService("ProximityPromptService")

local Network = require(script.Parent.Network)

local LaunchPrompt = {}

local PROMPT_NAME = "LaunchPrompt"
local SHELL_IDS = { "peony", "willow", "ring", "crossette", "star", "heart", "2027" }

function LaunchPrompt.start()
	local turn = 0
	-- Listens to all prompts, because with streaming the console may come and go.
	ProximityPromptService.PromptTriggered:Connect(function(prompt)
		if prompt.Name == PROMPT_NAME then
			Network.Launch.Fire(SHELL_IDS[turn % #SHELL_IDS + 1])
			turn += 1
		end
	end)
end

return LaunchPrompt
