--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Album = require(ReplicatedStorage.Shared.Album)
local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Patterns = require(ReplicatedStorage.Shared.Patterns)

local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it

describe("album", function()
	it("collects every known shell and leaves the old collection alone", function()
		local empty: Album.Collection = {}
		local collection = empty
		local all = {}
		for shellId in Patterns do
			collection = Album.add(collection, shellId)
			all[shellId] = true
		end
		expect(collection).toEqual(all)
		expect(empty).toEqual({})
	end)

	it("rejects an unknown shell", function()
		local collection = { peony = true }
		for _, shellId in { "rocket", "", "Peony" } do
			expect(Album.add(collection, shellId)).toBe(collection)
		end
		expect(collection).toEqual({ peony = true })
	end)

	it("does not add a repeat", function()
		local collection = { peony = true }
		expect(Album.add(collection, "peony")).toBe(collection)
		expect(collection).toEqual({ peony = true })
	end)
end)

it("counts the collected shells", function()
	expect(Album.count({})).toBe(0)
	expect(Album.count({ peony = true, ["2027"] = true })).toBe(2)
end)
