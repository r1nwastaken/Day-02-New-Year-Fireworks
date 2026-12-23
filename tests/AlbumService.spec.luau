--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Album = require(ReplicatedStorage.Shared.Album)
local AlbumService = require(ServerScriptService.Server.AlbumService)
local CharmSync = require(ReplicatedStorage.Packages.CharmSync)
local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

-- DataKeep takes up to 2 s to clean up a released keep before it can load again.
local LOAD_TIMEOUT = 4

local lastUserId = 0

--- A stand-in with a new user id, because Player instances can't be created.
local function newPlayer(): Player
	lastUserId += 1
	return { UserId = lastUserId, Kick = jest.fn() } :: any
end

describe("album service", function()
	local service: AlbumService.AlbumService

	beforeEach(function()
		-- DataKeep's in-memory store: tests must not write to real data.
		service = AlbumService.new((AlbumService.loadStore() :: any).Mock)
	end)

	afterEach(function()
		CharmSync.server.reset()
	end)

	local function waitForKeep(player: Player): any
		local deadline = os.clock() + LOAD_TIMEOUT
		while os.clock() < deadline do
			local album = service.albums[player.UserId]
			if album.keep then
				return album.keep
			end
			task.wait()
		end
		error("the album did not load")
	end

	local function collected(player: Player): Album.Collection
		return service.albums[player.UserId].collected()
	end

	it("keeps the shells after the player leaves and rejoins", function()
		local player = newPlayer()
		AlbumService.open(service, player)
		local keep = waitForKeep(player)
		expect(keep.UserIds).toEqual({ player.UserId })
		AlbumService.collect(service, player, "2027")
		AlbumService.collect(service, player, "2027")
		AlbumService.collect(service, player, "rocket")
		AlbumService.close(service, player)

		AlbumService.open(service, player)
		expect(waitForKeep(player).Data).toEqual({ Patterns = { ["2027"] = true } })
		expect(collected(player)).toEqual({ ["2027"] = true })
		expect(player.Kick).never.toHaveBeenCalled()
	end)

	it("adds shells launched while the saved ones are loading", function()
		local player = newPlayer()
		AlbumService.open(service, player)
		waitForKeep(player)
		AlbumService.collect(service, player, "peony")
		AlbumService.close(service, player)

		AlbumService.open(service, player)
		expect(service.albums[player.UserId].keep).toBeNil()
		AlbumService.collect(service, player, "ring")
		expect(waitForKeep(player).Data.Patterns).toEqual({ peony = true, ring = true })
		expect(collected(player)).toEqual({ peony = true, ring = true })
	end)

	it("gives the saved data to a player who left and came back while it was loading", function()
		local player = newPlayer()
		AlbumService.open(service, player)
		waitForKeep(player)
		AlbumService.collect(service, player, "heart")
		AlbumService.close(service, player)

		AlbumService.open(service, player)
		AlbumService.close(service, player)
		AlbumService.open(service, player)
		local keep = waitForKeep(player)
		expect(collected(player)).toEqual({ heart = true })
		expect(keep:IsActive()).toBe(true)
		expect(player.Kick).never.toHaveBeenCalled()
	end)

	it("kicks a player whose keep is released or fails to release", function()
		for _, signal in { "Released", "ReleaseFailed" } do
			local player = newPlayer()
			AlbumService.open(service, player)
			waitForKeep(player)[signal]:Fire()
			expect(player.Kick).toHaveBeenCalledTimes(1)
		end
	end)

	it("kicks a player whose data does not load", function()
		local broken: any = {}
		function broken.LoadKeep()
			return (AlbumService.loadStore() :: any):LoadKeep("unused", "not a function")
		end
		service = AlbumService.new(broken)
		local player = newPlayer()
		AlbumService.open(service, player)
		task.wait()
		expect(player.Kick).toHaveBeenCalledTimes(1)
	end)

	it("sends players only their own collection, and only what is new", function()
		local sent: { [Player]: { CharmSync.SyncPayload } } = {}
		CharmSync.server.connect(function(player, payloads)
			sent[player] = payloads
		end)
		CharmSync.server.disconnect()

		local first, second = newPlayer(), newPlayer()
		AlbumService.open(service, first)
		AlbumService.open(service, second)
		waitForKeep(first)
		waitForKeep(second)
		AlbumService.collect(service, first, "peony")
		CharmSync.server.flush()
		expect(sent[first]).toEqual({ { type = "init", data = { [Album.syncKey(first.UserId)] = { peony = true } } } })
		expect(sent[second]).toEqual({ { type = "init", data = { [Album.syncKey(second.UserId)] = {} } } })

		sent = {}
		AlbumService.collect(service, first, "willow")
		CharmSync.server.flush()
		expect(sent[first]).toEqual({
			{ type = "patch", data = { [Album.syncKey(first.UserId)] = { willow = true } } },
		})
		expect(sent[second]).toBeNil()

		sent = {}
		AlbumService.collect(service, first, "willow")
		AlbumService.close(service, second)
		CharmSync.server.flush()
		expect(sent).toEqual({})
	end)
end)
