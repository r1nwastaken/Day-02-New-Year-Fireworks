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

	StarParts.show(starParts, 1, "WillowStar", RED)
	expect(part.Transparency).toBe(0)
	expect(part.Color).toEqual(RED)
	expect(part.Size).toEqual(kit.WillowStar.Size)
	expect(part.Trail.Lifetime).toBe(kit.WillowStar.Trail.Lifetime)

	StarParts.hide(starParts, 1)
	expect(part.Transparency).toBe(1)
	expect(part.Trail.Enabled).toBe(false)

	StarParts.show(starParts, 1, "Star", RED)
	expect(part.Size).toEqual(kit.Star.Size)
	expect(part.Trail.Lifetime).toBe(kit.Star.Trail.Lifetime)
	expect(#folder:GetChildren()).toBe(3)
	folder:Destroy()
end)

it("dresses a part without showing it", function()
	local folder = Instance.new("Folder")
	local starParts = StarParts.new(1, folder)
	local part = starParts.parts[1]
	StarParts.dress(starParts, 0, "WillowStar", RED)
	expect(part.Color).toEqual(RED)
	expect(part.Trail.Color).toEqual(ColorSequence.new(RED))
	expect(part.Size).toEqual(kit.WillowStar.Size)
	expect(part.Transparency).toBe(1)
	expect(part.Trail.Enabled).toBe(false)
	folder:Destroy()
end)

it("knows that the trail outlives its star", function()
	local folder = Instance.new("Folder")
	local starParts = StarParts.new(1, folder)
	expect(StarParts.hasOldTrail(starParts, 0)).toBe(false)
	StarParts.show(starParts, 0, "WillowStar", RED)
	StarParts.hide(starParts, 0)
	expect(StarParts.hasOldTrail(starParts, 0)).toBe(true)
	folder:Destroy()
end)

it("starts a trail one frame after its star", function()
	local folder = Instance.new("Folder")
	local starParts = StarParts.new(2, folder)
	local trail = starParts.parts[1].Trail
	StarParts.show(starParts, 0, "Star", RED)
	StarParts.show(starParts, 1, "Star", RED)
	expect(trail.Enabled).toBe(false)
	StarParts.hide(starParts, 1)
	StarParts.startTrails(starParts)
	expect(trail.Enabled).toBe(true)
	expect(starParts.parts[2].Trail.Enabled).toBe(false)

	-- A new star in a slot that is still visible.
	StarParts.show(starParts, 0, "Star", RED)
	expect(trail.Enabled).toBe(false)
	StarParts.startTrails(starParts)
	expect(trail.Enabled).toBe(true)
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
		StarParts.show(starParts, slot, "Star", RED)
	end
	expect(countGlitter()).toBe(2)
	for slot = 0, 15 do
		StarParts.hide(starParts, slot)
	end
	expect(countGlitter()).toBe(0)
	folder:Destroy()
end)
