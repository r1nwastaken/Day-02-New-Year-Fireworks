--!strict
-- One shell in the launch panel. The dot on the right means that it is collected.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Patterns = require(ReplicatedStorage.Shared.Patterns)
local React = require(ReplicatedStorage.Packages.React)
local Shells = require(script.Parent.Shells)
local Theme = require(script.Parent.Theme)

local e = React.createElement

export type Props = {
	shell: Shells.Shell,
	isCollected: boolean,
	-- The next shell is not ready yet.
	isWaiting: boolean,
	size: UDim2,
	layoutOrder: number,
	onPick: (shellId: string) -> (),
}

-- Replaces Roblox's blue selection box: the row lights up instead.
local noSelectionBox = Instance.new("Frame")
noSelectionBox.BackgroundTransparency = 1

local function ShellRow(props: Props): any
	local isHovered, setIsHovered = React.useState(false)
	local isSelected, setIsSelected = React.useState(false)
	local shell = props.shell
	local contentTransparency = if props.isWaiting then Theme.transparency.textWaiting else Theme.transparency.text

	return e("TextButton", {
		AutoButtonColor = false,
		BackgroundColor3 = Theme.color.line,
		BackgroundTransparency = if isHovered or isSelected then Theme.transparency.rowFocused else 1,
		BorderSizePixel = 0,
		LayoutOrder = props.layoutOrder,
		SelectionImageObject = noSelectionBox,
		Size = props.size,
		Text = "",
		-- Fires for a mouse, a finger and a gamepad.
		[React.Event.Activated] = function()
			props.onPick(shell.id)
		end,
		[React.Change.GuiState] = function(button: TextButton)
			setIsHovered(button.GuiState == Enum.GuiState.Hover or button.GuiState == Enum.GuiState.Press)
		end,
		[React.Event.SelectionGained] = function()
			setIsSelected(true)
		end,
		[React.Event.SelectionLost] = function()
			setIsSelected(false)
		end,
	}, {
		Icon = e("ImageLabel", {
			AnchorPoint = Vector2.new(0, 0.5),
			BackgroundTransparency = 1,
			Image = shell.icon,
			ImageColor3 = Theme.color.text,
			ImageTransparency = contentTransparency,
			Position = UDim2.fromScale(Theme.row.iconLeft, 0.5),
			Size = UDim2.fromScale(Theme.row.iconHeight, Theme.row.iconHeight),
			SizeConstraint = Enum.SizeConstraint.RelativeYY,
		}),
		Label = e("TextLabel", {
			AnchorPoint = Vector2.new(0, 0.5),
			BackgroundTransparency = 1,
			FontFace = Theme.font.regular,
			Position = UDim2.fromScale(Theme.row.textLeft, 0.5),
			Size = UDim2.fromScale(1 - Theme.row.textLeft * 2, Theme.row.textHeight),
			Text = shell.name,
			TextColor3 = Theme.color.text,
			TextScaled = true,
			TextTransparency = contentTransparency,
			TextXAlignment = Enum.TextXAlignment.Left,
		}),
		Mark = if props.isCollected
			then e("Frame", {
				AnchorPoint = Vector2.new(1, 0.5),
				BackgroundColor3 = Patterns[shell.id].colors[1],
				BorderSizePixel = 0,
				Position = UDim2.fromScale(1 - Theme.row.markRight, 0.5),
				Size = UDim2.fromScale(Theme.row.markHeight, Theme.row.markHeight),
				SizeConstraint = Enum.SizeConstraint.RelativeYY,
			}, {
				Round = e("UICorner", { CornerRadius = UDim.new(0.5, 0) }),
			})
			else nil,
	})
end

return ShellRow
