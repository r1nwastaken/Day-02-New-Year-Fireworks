--!strict
-- What stays where a shell burst: the glowing core for a moment, then the smoke.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local EffectAnchor = require(script.Parent.EffectAnchor)
local Janitor = require(ReplicatedStorage.Packages.Janitor)
local Pool = require(script.Parent.Pool)
local ShowClock = require(ReplicatedStorage.Shared.ShowClock)

type EmitterHolder = Attachment & { ParticleEmitter: ParticleEmitter }
type Emitters = { core: EmitterHolder, smoke: EmitterHolder }

local BurstSmoke = {}

local kit = ReplicatedStorage.FireworkKit
local coreTime = kit.BurstCore.ParticleEmitter.Lifetime.Max

-- Show seconds until the last puff is gone.
BurstSmoke.DURATION = kit.Smoke.ParticleEmitter.Lifetime.Max

local POOL_SIZE = 24
local PUFFS = NumberRange.new(4, 6)

local function clone(prefab: Instance): EmitterHolder
	local holder = prefab:Clone() :: EmitterHolder
	holder.Parent = EffectAnchor
	return holder
end

local pool: Pool.Pool<Emitters> = Pool.new(POOL_SIZE, function(): Emitters
	return { core = clone(kit.BurstCore), smoke = clone(kit.Smoke) }
end)

--- Shows the core and the smoke of a shell that burst `elapsed` seconds ago. The janitor must live for DURATION.
function BurstSmoke.show(janitor: Janitor.Janitor, position: Vector3, elapsed: number, rng: Random)
	local emitters = Pool.take(pool)
	janitor:Add(function()
		Pool.giveBack(pool, emitters)
	end, true)
	local timeScale = ShowClock.scale()
	emitters.core.ParticleEmitter.TimeScale = timeScale
	emitters.smoke.ParticleEmitter.TimeScale = timeScale
	if elapsed < coreTime then
		emitters.core.WorldPosition = position
		emitters.core.ParticleEmitter:Emit(1)
	end
	emitters.smoke.WorldPosition = position
	emitters.smoke.ParticleEmitter:Emit(rng:NextInteger(PUFFS.Min, PUFFS.Max))
end

return BurstSmoke
