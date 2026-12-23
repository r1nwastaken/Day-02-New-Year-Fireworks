--!strict
-- The light of the bursts: a few point lights for what is near, and a tint of the ambient light for the far houses.
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local EffectAnchor = require(script.Parent.EffectAnchor)
local FlashRules = require(ReplicatedStorage.Shared.FlashRules)

type LightHolder = Attachment & { PointLight: PointLight }

local Flashes = {}

local prefab: LightHolder = ReplicatedStorage.FireworkKit.Flash :: any
local BRIGHTNESS = prefab.PointLight.Brightness

local free: { LightHolder } = {}
for _ = 1, FlashRules.MAX_LIGHTS do
	local holder = prefab:Clone()
	holder.PointLight.Enabled = false
	holder.Parent = EffectAnchor
	table.insert(free, holder)
end

-- Both describe the same flash at the same index.
local active: { FlashRules.Flash } = {}
local lit: { LightHolder } = {}
-- The ambient light from before the first of the active flashes.
local ambientBefore: Color3?

local function putOut(index: number)
	table.remove(active, index)
	local holder = table.remove(lit, index) :: LightHolder
	holder.PointLight.Enabled = false
	table.insert(free, holder)
end

--- Lights a flash. When all lights are in use, the dimmest flash makes room.
function Flashes.add(color: Color3, position: Vector3, hasShadows: boolean, startTime: number, now: number)
	if FlashRules.strength({ color = color, startTime = startTime }, now) <= 0 then
		return
	end
	if #free == 0 then
		putOut(FlashRules.dimmest(active, now))
	end
	local holder = table.remove(free) :: LightHolder
	holder.WorldPosition = position
	holder.PointLight.Color = color
	holder.PointLight.Shadows = hasShadows
	holder.PointLight.Enabled = true
	ambientBefore = ambientBefore or Lighting.OutdoorAmbient
	table.insert(active, { color = color, startTime = startTime })
	table.insert(lit, holder)
end

--- How many lights are on.
function Flashes.count(): number
	return #active
end

--- Fades the flashes. Call it every frame.
function Flashes.update(now: number)
	if not ambientBefore then
		return
	end
	for index = #active, 1, -1 do
		local strength = FlashRules.strength(active[index], now)
		lit[index].PointLight.Brightness = BRIGHTNESS * strength
		if strength <= 0 then
			putOut(index)
		end
	end
	Lighting.OutdoorAmbient = FlashRules.ambient(ambientBefore, active, now)
	if #active == 0 then
		ambientBefore = nil
	end
end

return Flashes
