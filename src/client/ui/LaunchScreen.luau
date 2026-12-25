--!strict
-- Opens the launch panel at the console and connects it to the game.
local ContextActionService = game:GetService("ContextActionService")
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Client = script.Parent.Parent
local Album = require(ReplicatedStorage.Shared.Album)
local AlbumStore = require(Client.AlbumStore)
local Charm = require(ReplicatedStorage.Packages.Charm)
local Console = require(ReplicatedStorage.Shared.Console)
local LaunchPanel = require(script.Parent.LaunchPanel)
local LaunchRules = require(ReplicatedStorage.Shared.LaunchRules)
local Network = require(Client.Network)
local React = require(ReplicatedStorage.Packages.React)
local useCooldown = require(script.Parent.useCooldown)

local PROMPT_NAME = "LaunchPrompt"
local CLOSE_ACTION = "CloseLaunchPanel"

local function LaunchScreen(): any
	local collected, setCollected = React.useState({} :: Album.Collection)
	-- The console whose panel is open.
	local console, setConsole = React.useState(nil :: PVInstance?)
	-- Lives here, so that closing the panel doesn't end the cooldown.
	local cooldown, isWaiting, startCooldown = useCooldown(LaunchRules.PANEL_COOLDOWN)
	local screen = React.useRef(nil :: ScreenGui?)

	React.useEffect(function()
		return Charm.listen(AlbumStore.collected, function(collection: Album.Collection)
			setCollected(collection)
		end)
	end, {})

	React.useEffect(function()
		-- Listens to all prompts, because with streaming the console may come and go.
		local triggered = ProximityPromptService.PromptTriggered:Connect(function(prompt)
			local parent = prompt.Parent
			if prompt.Name == PROMPT_NAME and parent and parent:IsA("PVInstance") then
				setConsole(parent)
			end
		end)
		return function()
			triggered:Disconnect()
		end
	end, {})

	local function close()
		setConsole(nil)
	end

	React.useEffect(function(): () -> ()
		if not console then
			return function() end
		end
		local openConsole = console
		-- The panel takes the prompt's place.
		ProximityPromptService.Enabled = false

		-- As far as the server lets the player launch from.
		local walking = RunService.Heartbeat:Connect(function()
			if Console.distanceTo(openConsole, Players.LocalPlayer) > LaunchRules.MAX_DISTANCE then
				close()
			end
		end)

		local function selectForGamepad()
			local gui = screen.current
			if gui and UserInputService.PreferredInput == Enum.PreferredInput.Gamepad then
				GuiService:Select(gui)
			end
		end
		selectForGamepad()
		local inputChanged = UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(selectForGamepad)
		ContextActionService:BindActionAtPriority(CLOSE_ACTION, function(_, state: Enum.UserInputState)
			if state == Enum.UserInputState.Begin then
				close()
			end
			return Enum.ContextActionResult.Sink
		end, false, Enum.ContextActionPriority.High.Value, Enum.KeyCode.ButtonB)

		return function()
			ContextActionService:UnbindAction(CLOSE_ACTION)
			inputChanged:Disconnect()
			walking:Disconnect()
			ProximityPromptService.Enabled = true
		end
	end, { console })

	local function pick(shellId: string)
		if not isWaiting then
			Network.Launch.Fire(shellId)
			startCooldown()
		end
	end

	return React.createElement("ScreenGui", {
		-- The full height of a phone, without the notch.
		ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets,
		ResetOnSpawn = false,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
		ref = screen,
	}, {
		Panel = if console
			then React.createElement(LaunchPanel, {
				collected = collected,
				cooldown = cooldown,
				isWaiting = isWaiting,
				onPick = pick,
				onClose = close,
			})
			else nil,
	})
end

return LaunchScreen
