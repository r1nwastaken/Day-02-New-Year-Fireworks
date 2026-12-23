--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterPlayer = game:GetService("StarterPlayer")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local StarParts = require(StarterPlayer.StarterPlayerScripts.Client.sim.StarParts)

local expect = JestGlobals.expect
local it = JestGlobals.it

local kit = ReplicatedStorage.FireworkKit
local RED = Color3.fromRGB(255, 62, 48)

it("shows, restyles and hides a star without making new parts", function()
	local folder = Instance.new("Folder")
	local starParts = StarParts.new(3, folder)
	local part = starParts.parts[2]
	expect(#folder:GetChildren()).toBe(3)
	expect(part.Transparency).toBe(1)

	StarParts.show(starParts, 1, "WillowStar", RED, Vector3.one)
	expect(part.Position).toEqual(Vector3.one)
	expect(part.Transparency).toBe(0)
	expect(part.Color).toEqual(RED)
	expect(part.Size).toEqual(kit.WillowStar.Size)
	expect(part.Trail.Lifetime).toBe(kit.WillowStar.Trail.Lifetime)
	expect(part.Trail.Enabled).toBe(true)

	StarParts.hide(starParts, 1)
	expect(part.Transparency).toBe(1)
	expect(part.Trail.Enabled).toBe(false)

	StarParts.show(starParts, 1, "Star", RED, Vector3.zero)
	expect(part.Size).toEqual(kit.Star.Size)
	expect(part.Trail.Lifetime).toBe(kit.Star.Trail.Lifetime)
	expect(#folder:GetChildren()).toBe(3)
	folder:Destroy()
end)

it("puts glitter on every eighth star", function()
	local folder = Instance.new("Folder")
	local starParts = StarParts.new(16, folder)
	local function countGlitter(): number
		local count = 0
		for _, instance in folder:GetDescendants() do
			if instance:IsA("ParticleEmitter") and instance.Enabled then
				count += 1
			end
		end
		return count
	end

	expect(countGlitter()).toBe(0)
	for slot = 0, 15 do
		StarParts.show(starParts, slot, "Star", RED, Vector3.zero)
	end
	expect(countGlitter()).toBe(2)
	for slot = 0, 15 do
		StarParts.hide(starParts, slot)
	end
	expect(countGlitter()).toBe(0)
	folder:Destroy()
end)
