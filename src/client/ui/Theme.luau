--!strict
-- The look of every screen. Sizes are shares of the parent, unless they say pixels.
local BUILDER_SANS = "rbxasset://fonts/families/BuilderSans.json"

return {
	color = {
		panel = Color3.fromRGB(10, 13, 20),
		line = Color3.fromRGB(200, 210, 230),
		text = Color3.fromRGB(236, 233, 226),
	},
	transparency = {
		panel = 0.4,
		line = 0.75,
		text = 0.05,
		-- While the next shell is not ready.
		textWaiting = 0.6,
		rowFocused = 0.9,
	},
	font = {
		thin = Font.new(BUILDER_SANS, Enum.FontWeight.Thin),
		regular = Font.new(BUILDER_SANS, Enum.FontWeight.Regular),
		medium = Font.new(BUILDER_SANS, Enum.FontWeight.Medium),
	},
	panel = {
		-- Almost the whole height, so that rows are big enough for a finger on a phone.
		size = UDim2.fromScale(0.9, 0.92),
		-- Width divided by height.
		aspectRatio = 0.62,
		-- In pixels, so that the panel stays small on a big screen.
		maxHeight = 480,
		-- From the right edge of the screen: the left side is for the thumbstick.
		margin = 0.02,
		padding = 0.05,
		lineThickness = 1,
	},
	row = {
		iconHeight = 0.62,
		textHeight = 0.46,
		-- From the left edge of the row.
		iconLeft = 0.03,
		textLeft = 0.22,
		markHeight = 0.13,
		markRight = 0.05,
	},
	countdown = {
		height = 0.4,
		-- Seconds to fade in, and the same to fade out. Together they fill the second of each number.
		fadeTime = 0.5,
	},
}
