--!strict
-- The list of shells at the console. Only displays: what happens on a pick is up to the parent.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Album = require(ReplicatedStorage.Shared.Album)
local React = require(ReplicatedStorage.Packages.React)
local ShellRow = require(script.Parent.ShellRow)
local Shells = require(script.Parent.Shells)
local Theme = require(script.Parent.Theme)

local e = React.createElement

export type Props = {
	collected: Album.Collection,
	-- The share of the cooldown that is left, from 1 to 0.
	cooldown: React.Binding<number>,
	isWaiting: boolean,
	onPick: (shellId: string) -> (),
	onClose: () -> (),
}

-- The header is as high as a row.
local ROW_SIZE = UDim2.fromScale(1, 1 / (#Shells + 1))

local function line(transparency: number, width: UDim2 | React.Binding<UDim2>)
	return e("Frame", {
		AnchorPoint = Vector2.new(0, 1),
		BackgroundColor3 = Theme.color.line,
		BackgroundTransparency = transparency,
		BorderSizePixel = 0,
		Position = UDim2.fromScale(0, 1),
		Size = width,
	})
end

local function LaunchPanel(props: Props): any
	local panel = Theme.panel
	local rows: { [string]: any } = {}
	for index, shell in Shells do
		rows[shell.id] = e(ShellRow, {
			shell = shell,
			isCollected = props.collected[shell.id] == true,
			isWaiting = props.isWaiting,
			size = ROW_SIZE,
			layoutOrder = index,
			onPick = props.onPick,
		})
	end

	return e("Frame", {
		-- Clicks beside the rows must not reach the world behind the panel.
		Active = true,
		AnchorPoint = Vector2.new(1, 0.5),
		BackgroundColor3 = Theme.color.panel,
		BackgroundTransparency = Theme.transparency.panel,
		BorderSizePixel = 0,
		Position = UDim2.fromScale(1 - panel.margin, 0.5),
		Size = panel.size,
	}, {
		AspectRatio = e("UIAspectRatioConstraint", { AspectRatio = panel.aspectRatio }),
		MaxSize = e("UISizeConstraint", {
			MaxSize = Vector2.new(panel.maxHeight * panel.aspectRatio, panel.maxHeight),
		}),
		Stroke = e("UIStroke", {
			Color = Theme.color.line,
			Thickness = panel.lineThickness,
			Transparency = Theme.transparency.line,
		}),
		Padding = e("UIPadding", {
			PaddingBottom = UDim.new(panel.padding * panel.aspectRatio, 0),
			PaddingLeft = UDim.new(panel.padding, 0),
			PaddingRight = UDim.new(panel.padding, 0),
			PaddingTop = UDim.new(panel.padding * panel.aspectRatio, 0),
		}),
		List = e("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder }),
		Header = e("Frame", {
			BackgroundTransparency = 1,
			LayoutOrder = 0,
			Size = ROW_SIZE,
		}, {
			Collected = e("TextLabel", {
				AnchorPoint = Vector2.new(0, 0.5),
				BackgroundTransparency = 1,
				FontFace = Theme.font.medium,
				Position = UDim2.fromScale(Theme.row.iconLeft, 0.5),
				Size = UDim2.fromScale(0.75, Theme.row.textHeight),
				Text = `Collected {Album.count(props.collected)}/{#Shells}`,
				TextColor3 = Theme.color.text,
				TextScaled = true,
				TextTransparency = Theme.transparency.text,
				TextXAlignment = Enum.TextXAlignment.Left,
			}),
			Close = e("TextButton", {
				AnchorPoint = Vector2.new(1, 0),
				BackgroundTransparency = 1,
				FontFace = Theme.font.regular,
				Position = UDim2.fromScale(1, 0),
				-- A gamepad closes the panel with B.
				Selectable = false,
				Size = UDim2.fromScale(1, 1),
				SizeConstraint = Enum.SizeConstraint.RelativeYY,
				Text = "×",
				TextColor3 = Theme.color.text,
				TextScaled = true,
				TextTransparency = Theme.transparency.text,
				[React.Event.Activated] = props.onClose,
			}, {
				Padding = e("UIPadding", {
					PaddingBottom = UDim.new(0.2, 0),
					PaddingTop = UDim.new(0.2, 0),
				}),
			}),
			Line = line(Theme.transparency.line, UDim2.new(1, 0, 0, panel.lineThickness)),
			CooldownLine = line(
				Theme.transparency.text,
				props.cooldown:map(function(left)
					return UDim2.new(left, 0, 0, panel.lineThickness)
				end)
			),
		}),
		Rows = e(React.Fragment, nil, rows),
	})
end

return LaunchPanel
