--!strict
-- The sparks that climb from the mortars.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local LaunchRules = require(ReplicatedStorage.Shared.LaunchRules)
local Pool = require(script.Parent.Pool)
local ShowClock = require(ReplicatedStorage.Shared.ShowClock)

export type ShellPart = Part & { Trail: Trail, SmokeTrail: Trail }

local ShellParts = {}

local prefab: ShellPart = ReplicatedStorage.FireworkKit.Shell :: any

local folder = Instance.new("Folder")
folder.Name = "Shells"
folder.Parent = Workspace

local function hide(part: ShellPart)
	part.Transparency = 1
	part.Trail.Enabled = false
	part.SmokeTrail.Enabled = false
end

local function create(): ShellPart
	local part = prefab:Clone()
	hide(part)
	part.Parent = folder
	return part
end

local pool: Pool.Pool<ShellPart> = Pool.new(LaunchRules.MAX_IN_AIR, create)

--- Shows a spark. No trail is drawn from where the part was before.
function ShellParts.take(position: Vector3): ShellPart
	local part = Pool.take(pool)
	part.CFrame = CFrame.new(position)
	part.Transparency = 0
	part.Trail.Lifetime = ShowClock.toReal(prefab.Trail.Lifetime)
	part.SmokeTrail.Lifetime = ShowClock.toReal(prefab.SmokeTrail.Lifetime)
	for _, trail in { part.Trail, part.SmokeTrail } do
		trail:Clear()
		trail.Enabled = true
	end
	return part
end

--- Hides the spark and keeps it for later. The rest of its trails fades out by itself.
function ShellParts.giveBack(part: ShellPart)
	hide(part)
	Pool.giveBack(pool, part)
end

return ShellParts
