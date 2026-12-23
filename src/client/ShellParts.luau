--!strict
-- The sparks that climb from the mortars. They are reused, because creating parts during a show costs frames.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local LaunchRules = require(ReplicatedStorage.Shared.LaunchRules)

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

local free: { ShellPart } = {}
for _ = 1, LaunchRules.MAX_IN_AIR do
	table.insert(free, create())
end

--- Shows a spark. No trail is drawn from where the part was before.
function ShellParts.take(position: Vector3): ShellPart
	-- The one that rested longest, so that its old smoke is gone. The finale may need more than there are.
	local part: ShellPart = table.remove(free, 1) or create()
	part.CFrame = CFrame.new(position)
	part.Transparency = 0
	for _, trail in { part.Trail, part.SmokeTrail } do
		trail:Clear()
		trail.Enabled = true
	end
	return part
end

--- Hides the spark and keeps it for later. The rest of its trails fades out by itself.
function ShellParts.giveBack(part: ShellPart)
	hide(part)
	table.insert(free, part)
end

return ShellParts
