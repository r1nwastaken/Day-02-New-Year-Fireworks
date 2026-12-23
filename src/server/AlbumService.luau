--!strict
-- Saves the shells that each player has collected and sends every player their own collection.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Album = require(ReplicatedStorage.Shared.Album)
local Charm = require(ReplicatedStorage.Packages.Charm)
local CharmSync = require(ReplicatedStorage.Packages.CharmSync)
local DataKeep = require(ServerScriptService.ServerPackages.DataKeep)

type Data = { Patterns: Album.Collection }

-- The parts of DataKeep that are used here: its own types are too complex for the type checker.
type Signal = { Connect: (self: Signal, listener: () -> ()) -> () }
type Keep = {
	Data: Data,
	Released: Signal,
	ReleaseFailed: Signal,
	Reconcile: (self: Keep) -> (),
	AddUserId: (self: Keep, userId: number) -> (),
	Release: (self: Keep) -> DataKeep.Promise,
}
export type Store = {
	LoadKeep: (self: Store, key: string) -> DataKeep.TypedPromise<Keep>,
}

type OpenAlbum = {
	collected: Charm.Atom<Album.Collection>,
	-- Missing until the saved data has loaded.
	keep: Keep?,
}

export type AlbumService = {
	store: Store,
	-- By user id.
	albums: { [number]: OpenAlbum },
	-- By user id. DataKeep can get stuck when it loads the same key twice at once.
	loading: { [number]: DataKeep.TypedPromise<Keep> },
}

local AlbumService = {}

local STORE_NAME = "Album"
local TEMPLATE: Data = { Patterns = {} }

local KICK_MESSAGE = "Your collection could not be loaded or saved. Please rejoin."

--- Yields until DataKeep knows whether data stores work. In Studio without API access it returns a mock.
function AlbumService.loadStore(): Store
	return (DataKeep :: any).GetStore(STORE_NAME, TEMPLATE):expect()
end

function AlbumService.new(store: Store): AlbumService
	return { store = store, albums = {}, loading = {} }
end

--- Call it when the player joins. Shells can be collected right away, while the saved ones are still loading.
function AlbumService.open(service: AlbumService, player: Player)
	local userId = player.UserId
	local album: OpenAlbum = { collected = Charm.atom({} :: Album.Collection) }
	service.albums[userId] = album
	CharmSync.server.addSignalsToClient(player, { [Album.syncKey(userId)] = album.collected })

	-- Without the session lock nothing is saved, so the player must not go on. Does nothing after they left.
	local function kick()
		if service.albums[userId] == album then
			player:Kick(KICK_MESSAGE)
		end
	end

	local load: DataKeep.TypedPromise<Keep> = service.loading[userId] or service.store:LoadKeep(`Player_{userId}`)
	service.loading[userId] = load
	load:andThen(function(keep)
		service.loading[userId] = nil
		local current = service.albums[userId]
		if current ~= album then
			-- The player left while loading. If they are back already, their new album takes this keep.
			if not current then
				keep:Release()
			end
			return
		end

		keep:Reconcile()
		keep:AddUserId(userId)
		keep.Released:Connect(kick)
		keep.ReleaseFailed:Connect(kick)

		local patterns = keep.Data.Patterns
		for shellId in album.collected() do
			patterns = Album.add(patterns, shellId)
		end
		keep.Data.Patterns = patterns
		album.keep = keep
		album.collected(patterns)
	end):catch(function(problem)
		service.loading[userId] = nil
		warn(`The collection of player {userId} did not load: {problem}`)
		kick()
	end)
end

--- Adds a shell that the player launched. DataKeep saves it with the next autosave or when they leave.
function AlbumService.collect(service: AlbumService, player: Player, shellId: string)
	local album = service.albums[player.UserId]
	if not album then
		return
	end
	local patterns = Album.add(album.collected(), shellId)
	album.collected(patterns)
	if album.keep then
		album.keep.Data.Patterns = patterns
	end
end

--- Call it when the player leaves. Saves the collection and lets other servers load it.
function AlbumService.close(service: AlbumService, player: Player)
	local album = service.albums[player.UserId]
	service.albums[player.UserId] = nil
	CharmSync.server.removeClient(player)
	if album and album.keep then
		album.keep:Release()
	end
end

return AlbumService
