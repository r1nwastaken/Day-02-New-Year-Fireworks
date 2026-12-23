--!strict
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local StarterPlayer = game:GetService("StarterPlayer")
local Workspace = game:GetService("Workspace")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Client = StarterPlayer.StarterPlayerScripts.Client
local BurstSmoke = require(Client.BurstSmoke)
local EffectAnchor = require(Client.EffectAnchor)
local Flashes = require(Client.Flashes)
local Janitor = require(ReplicatedStorage.Packages.Janitor)
local LaunchRules = require(ReplicatedStorage.Shared.LaunchRules)
local Pool = require(Client.Pool)
local ShellSounds = require(Client.ShellSounds)

local expect = JestGlobals.expect
local it = JestGlobals.it

local RED = Color3.fromRGB(255, 62, 48)
local BLUE = Color3.fromRGB(122, 158, 240)
local BURST = Vector3.new(275, 150, 0)

local function litLights(): { PointLight }
	local lit = {}
	for _, instance in EffectAnchor:GetDescendants() do
		if instance:IsA("PointLight") and instance.Enabled then
			table.insert(lit, instance)
		end
	end
	return lit
end

it("reuses what rested longest and grows only when empty", function()
	local made = 0
	local pool = Pool.new(2, function()
		made += 1
		return made
	end)
	expect(Pool.take(pool)).toBe(1)
	Pool.giveBack(pool, 1)
	expect(Pool.take(pool)).toBe(2)
	expect(Pool.take(pool)).toBe(1)
	expect(Pool.take(pool)).toBe(3)
end)

it("burns at most four lights and recycles the dimmest", function()
	for index = 0, 4 do
		local now = 100 + index * 0.05
		Flashes.add(if index == 0 then RED else BLUE, BURST, false, now, now)
	end
	local lit = litLights()
	expect(#lit).toBe(4)
	for _, light in lit do
		-- The red flash was the first, so it is the one that is gone.
		expect(light.Color).toEqual(BLUE)
	end
	Flashes.update(200)
	expect(#litLights()).toBe(0)
end)

it("puts the ambient light back exactly after overlapping flashes", function()
	local before = Lighting.OutdoorAmbient
	Lighting.OutdoorAmbient = Color3.new(0.0412, 0.0533, 0.0871)
	local base = Lighting.OutdoorAmbient
	for step = 0, 60 do
		local now = 300 + step / 30
		if step < 40 and step % 5 == 0 then
			Flashes.add(if step % 2 == 0 then RED else BLUE, BURST, false, now, now)
		end
		Flashes.update(now)
		if step < 40 then
			expect(Lighting.OutdoorAmbient).never.toEqual(base)
		end
	end
	expect(Lighting.OutdoorAmbient == base).toBe(true)
	Lighting.OutdoorAmbient = before
end)

it("keeps the instance count flat over 20 shells", function()
	local function count(): number
		return #Workspace:GetDescendants() + #SoundService:GetDescendants()
	end
	local before = count()
	local rng = Random.new(1)
	local flying: { Janitor.Janitor } = {}
	for _ = 1, 20 do
		-- As many at once as the server allows.
		if #flying == LaunchRules.MAX_IN_AIR then
			(table.remove(flying, 1) :: Janitor.Janitor):Destroy()
		end
		local janitor = Janitor.new()
		local whistle = ShellSounds.launch(janitor, Vector3.new(275, 9, 0), 0)
		BurstSmoke.show(janitor, BURST, 0, rng)
		ShellSounds.burst(janitor, true, BURST, 0, rng, whistle)
		table.insert(flying, janitor)
	end
	for _, janitor in flying do
		janitor:Destroy()
	end
	expect(count()).toBe(before)
end)
