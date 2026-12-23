--!strict
-- The camera move for the clip: slowly along the shore, with a long lens that makes the bursts look big and far away.
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local ClipCamera = {}

-- Seconds.
ClipCamera.DURATION = 20

local FIELD_OF_VIEW = 35
-- Above the barge, so that the picture holds the houses at the bottom and the highest bursts at the top.
local TARGET = Vector3.new(275, 110, 0)
local PATH = {
	CFrame.lookAt(Vector3.new(0, 6, -50), TARGET),
	CFrame.lookAt(Vector3.new(0, 8, 0), TARGET),
	CFrame.lookAt(Vector3.new(0, 10, 50), TARGET),
}

-- Gives the player's own camera back. nil while the clip camera is off.
local stop: (() -> ())?

--- Where the camera is, `elapsed` seconds after the start. It stays at the end of its path.
function ClipCamera.at(elapsed: number): CFrame
	-- One ease over the whole path. A tween per CFrame would stop in the middle.
	local alpha =
		TweenService:GetValue(elapsed / ClipCamera.DURATION, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)
	local along = alpha * (#PATH - 1)
	local index = math.min(along // 1 + 1, #PATH - 1)
	return PATH[index]:Lerp(PATH[index + 1], along - (index - 1))
end

--- Starts the move, or gives the player's own camera back.
function ClipCamera.toggle()
	if stop then
		stop()
		stop = nil
		return
	end

	local camera = Workspace.CurrentCamera
	local cameraType, fieldOfView = camera.CameraType, camera.FieldOfView
	camera.CameraType = Enum.CameraType.Scriptable
	camera.FieldOfView = FIELD_OF_VIEW
	local elapsed = 0
	local moving = RunService.PreRender:Connect(function(dt)
		elapsed += dt
		camera.CFrame = ClipCamera.at(elapsed)
	end)
	stop = function()
		moving:Disconnect()
		camera.CameraType = cameraType
		camera.FieldOfView = fieldOfView
	end
end

return ClipCamera
