--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterPlayer = game:GetService("StarterPlayer")
local Workspace = game:GetService("Workspace")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local ui = StarterPlayer.StarterPlayerScripts.Client.ui
local Countdown = require(ui.Countdown)
local LaunchPanel = require(ui.LaunchPanel)
local Patterns = require(ReplicatedStorage.Shared.Patterns)
local React = require(ReplicatedStorage.Packages.React)
local ReactRoblox = require(ReplicatedStorage.Packages.ReactRoblox)
local Shells = require(ui.Shells)
local useCooldown = require(ui.useCooldown)

local afterEach = JestGlobals.afterEach
local expect = JestGlobals.expect
local it = JestGlobals.it

local unmount: (() -> ())?

local function render(element: any): Folder
	local container = Instance.new("Folder")
	local root = ReactRoblox.createRoot(container)
	root:render(element)
	unmount = function()
		root:unmount()
		container:Destroy()
	end
	-- React renders on the next frames.
	task.wait(0.1)
	return container
end

local function texts(container: Instance): { string }
	local found = {}
	for _, instance in container:GetDescendants() do
		if instance:IsA("TextLabel") then
			table.insert(found, instance.Text)
		end
	end
	return found
end

local function panel(collected: { [string]: boolean })
	return React.createElement(LaunchPanel, {
		collected = collected,
		cooldown = React.createBinding(0),
		isWaiting = false,
		onPick = function() end,
		onClose = function() end,
	})
end

afterEach(function()
	if unmount then
		unmount()
		unmount = nil
	end
end)

it("lists every shell that players may launch once, with an icon", function()
	local listed: { [string]: boolean } = {}
	for _, shell in Shells do
		expect(listed[shell.id]).toBeNil()
		expect(Patterns[shell.id]).toBeDefined()
		expect(#shell.icon).toBeGreaterThan(0)
		listed[shell.id] = true
	end
	for id, pattern in Patterns do
		expect(listed[id] == true).toBe(not pattern.isShowOnly)
	end
end)

it("shows a row per shell and how many are collected", function()
	local container = render(panel({ peony = true, heart = true }))
	local shown = texts(container)
	expect(shown).toContain(`Collected 2/{#Shells}`)
	for _, shell in Shells do
		expect(shown).toContain(shell.name)
		local row = container:FindFirstChild(shell.id, true) :: Instance
		expect(row:FindFirstChild("Mark") ~= nil).toBe(shell.id == "peony" or shell.id == "heart")
	end
end)

it("runs a cooldown down once and can start it again", function()
	local start: () -> ()
	local left: React.Binding<number>
	local isRunning = false
	render(React.createElement(function(): any
		left, isRunning, start = useCooldown(0.4)
		return nil
	end))
	for _ = 1, 2 do
		expect(isRunning).toBe(false)
		start()
		task.wait(0.15)
		expect(isRunning).toBe(true)
		expect(left:getValue()).toBeGreaterThan(0)
		expect(left:getValue()).toBeLessThan(1)
		task.wait(0.5)
		expect(isRunning).toBe(false)
		expect(left:getValue()).toBe(0)
	end
end)

it("counts down, fades each number and then shows nothing", function()
	local endTime = Workspace:GetServerTimeNow() + 2
	local container = render(React.createElement(Countdown, { endTime = endTime }))
	local function waitUntil(left: number)
		task.wait(endTime - left - Workspace:GetServerTimeNow())
	end

	waitUntil(1.5)
	expect(texts(container)).toEqual({ "2" })
	local label = container:FindFirstChildWhichIsA("TextLabel", true) :: TextLabel
	expect(label.TextTransparency).toBeLessThan(0.3)
	waitUntil(0.5)
	expect(texts(container)).toEqual({ "1" })
	waitUntil(-0.2)
	expect(texts(container)).toEqual({})
end)
