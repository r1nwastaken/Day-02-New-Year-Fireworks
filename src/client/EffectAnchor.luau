--!strict
-- An invisible part that holds the attachments of lights, smoke and sounds. They only work inside a part.
local Workspace = game:GetService("Workspace")

local anchor = Instance.new("Part")
anchor.Name = "Effects"
anchor.Anchored = true
anchor.CanCollide = false
anchor.CanQuery = false
anchor.CanTouch = false
anchor.CastShadow = false
anchor.Transparency = 1
anchor.Size = Vector3.one
anchor.CFrame = CFrame.identity
anchor.Parent = Workspace

return anchor
