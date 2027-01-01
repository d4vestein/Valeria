local Groupbox = require("Components/Groupbox")
local Icons = require("Core/Icons")
local Maid = require("Core/Maid")
local Theme = require("Core/Theme")
local Tween = require("Core/Tween")
local Util = require("Core/Util")

local Tab = {}
Tab.__index = Tab

local BUTTON_HEIGHT = 32
local PAGE_PADDING = 8
local COLUMN_GAP = 8
local SELECTED_TINT = 0.84
local HOVER_TINT = 0.93
local PAD = 12
local ICON_SIZE = 16
local ICON_GAP = 8

function Tab.new(window, name, icon)
	local self = setmetatable({}, Tab)
	self.Window = window
	self.Name = name
	self.Maid = Maid.new()
	self.Selected = false
	self.Destroyed = false
	self.Groupboxes = {}

	self.PadLeft = PAD
	self.Padding = Util.Create("UIPadding", {PaddingLeft = UDim.new(0, PAD), PaddingRight = UDim.new(0, PAD)})

	self.Button = Util.Create("TextButton", Util.Text({
		Name = name,
		Text = name,
		TextSize = 13,
		AutoButtonColor = false,
		TextTruncate = Enum.TextTruncate.AtEnd,
		BackgroundTransparency = 1,
		LayoutOrder = #window.Tabs + 1,
		Parent = window.TabList,
	}), {
		Util.Create("UICorner", {CornerRadius = UDim.new(0, 6)}),
		self.Padding,
	})
	Theme.Bind(self.Button, "BackgroundColor3", "Accent")
	Theme.Bind(self.Button, "TextColor3", "TextDim")
	self.Maid:Give(self.Button)

	self.Indicator = Util.Create("Frame", {
		Name = "Indicator",
		BorderSizePixel = 0,
		Visible = false,
		Parent = self.Button,
	}, {
		Util.Create("UICorner", {CornerRadius = UDim.new(1, 0)}),
	})
	Theme.Bind(self.Indicator, "BackgroundColor3", "Neutral")
	self.IndicatorGradient = Theme.Gradient(self.Indicator)
	self.IndicatorGradient.Rotation = 90

	self.Page = Util.Create("ScrollingFrame", {
		Name = name,
		Size = UDim2.new(1, 0, 1, 0),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ScrollBarThickness = 3,
		ScrollingDirection = Enum.ScrollingDirection.Y,
		CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		Visible = false,
		Parent = window.Content,
	}, {
		Util.Create("UIPadding", {
			PaddingTop = UDim.new(0, PAGE_PADDING),
			PaddingBottom = UDim.new(0, PAGE_PADDING),
			PaddingLeft = UDim.new(0, PAGE_PADDING),
			PaddingRight = UDim.new(0, PAGE_PADDING + 4),
		}),
	})
	Theme.Bind(self.Page, "ScrollBarImageColor3", "Accent")
	self.Maid:Give(self.Page)

	self.PageLayout = Util.Create("UIListLayout", {
		SortOrder = Enum.SortOrder.LayoutOrder,
		Padding = UDim.new(0, COLUMN_GAP),
		Parent = self.Page,
	})

	self.Left = self:_CreateColumn("Left", 1)
	self.Right = self:_CreateColumn("Right", 2)

	self.Maid:Give(self.Button.Activated:Connect(function()
		self:Select()
	end))
	self.Maid:Give(self.Button.MouseEnter:Connect(function()
		if not self.Selected then
			self.Button.BackgroundTransparency = HOVER_TINT
		end
	end))
	self.Maid:Give(self.Button.MouseLeave:Connect(function()
		self.Button.BackgroundTransparency = self.Selected and SELECTED_TINT or 1
	end))

	self:SetIcon(icon)
	self:_ApplyMode(window.Compact, window.Stacked)

	return self
end

function Tab:SetIcon(icon)
	if self.Destroyed then
		return
	end
	if icon ~= nil then
		Icons.Check(icon, "tab icon")
	end
	if self.Icon then
		self.Icon:Destroy()
		self.Icon = nil
	end
	if icon ~= nil then
		self.Icon = Icons.Create(self.Button, icon, {
			Size = UDim2.fromOffset(ICON_SIZE, ICON_SIZE),
			AnchorPoint = Vector2.new(0, 0.5),
			Position = UDim2.new(0, -(ICON_SIZE + ICON_GAP), 0.5, 0),
		})
	end
	if self.Icon then
		Theme.Bind(self.Icon, "ImageColor3", self.Selected and "Accent" or "TextDim")
	end
	self.PadLeft = self.Icon and PAD + ICON_SIZE + ICON_GAP or PAD
	self.Padding.PaddingLeft = UDim.new(0, self.PadLeft)
	self:_ApplyIndicator(self.Window.Compact)
end

function Tab:_ApplyIndicator(compact)
	local left = self.PadLeft
	if compact then
		self.Indicator.Size = UDim2.new(1, left - PAD, 0, 2)
		self.Indicator.Position = UDim2.new(0, PAD - left, 1, -3)
	else
		self.Indicator.Size = UDim2.new(0, 3, 0.6, 0)
		self.Indicator.Position = UDim2.new(0, 3 - left, 0.2, 0)
	end
end

function Tab:_CreateColumn(name, order)
	return Util.Create("Frame", {
		Name = name,
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		AutomaticSize = Enum.AutomaticSize.Y,
		LayoutOrder = order,
		Parent = self.Page,
	}, {
		Util.Create("UIListLayout", {
			FillDirection = Enum.FillDirection.Vertical,
			SortOrder = Enum.SortOrder.LayoutOrder,
			Padding = UDim.new(0, COLUMN_GAP),
		}),
	})
end

function Tab:_ApplyMode(compact, stacked)
	if stacked == nil then
		stacked = compact
	end
	if stacked then
		self.PageLayout.FillDirection = Enum.FillDirection.Vertical
		self.Left.Size = UDim2.new(1, 0, 0, 0)
		self.Right.Size = UDim2.new(1, 0, 0, 0)
	else
		self.PageLayout.FillDirection = Enum.FillDirection.Horizontal
		self.Left.Size = UDim2.new(0.5, -COLUMN_GAP / 2, 0, 0)
		self.Right.Size = UDim2.new(0.5, -COLUMN_GAP / 2, 0, 0)
	end
	if compact then
		self.Button.Size = UDim2.new(0, 0, 1, 0)
		self.Button.AutomaticSize = Enum.AutomaticSize.X
		self.Button.TextXAlignment = Enum.TextXAlignment.Center
		self.Button.TextTruncate = Enum.TextTruncate.None
	else
		self.Button.Size = UDim2.new(1, 0, 0, BUTTON_HEIGHT)
		self.Button.AutomaticSize = Enum.AutomaticSize.None
		self.Button.TextXAlignment = Enum.TextXAlignment.Left
		self.Button.TextTruncate = Enum.TextTruncate.AtEnd
	end
	self:_ApplyIndicator(compact)
end

function Tab:_SetSelected(state)
	self.Selected = state
	self.Page.Visible = state
	if state then
		self.Page.Position = UDim2.fromOffset(0, 6)
		Tween.Play(self.Page, {Position = UDim2.fromOffset(0, 0)}, Tween.Normal)
	end
	self.Indicator.Visible = state
	self.Button.BackgroundTransparency = state and SELECTED_TINT or 1
	Theme.Bind(self.Button, "TextColor3", state and "Text" or "TextDim", true)
	if self.Icon then
		Theme.Bind(self.Icon, "ImageColor3", state and "Accent" or "TextDim", true)
	end
end

function Tab:Select()
	if self.Destroyed then
		return
	end
	self.Window:_SelectTab(self)
end

function Tab:SetName(text)
	self.Name = Util.Validate(text, "string", "SetName text")
	self.Button.Text = text
end

function Tab:AddGroupbox(title, side)
	if self.Destroyed then
		error("Valeria: AddGroupbox called on a destroyed tab", 2)
	end
	Util.Validate(title, "string", "AddGroupbox title")
	side = side == nil and "Left" or side
	if side ~= "Left" and side ~= "Right" then
		error(("Valeria: AddGroupbox side must be \"Left\" or \"Right\", got %s"):format(tostring(side)), 2)
	end
	local groupbox = Groupbox.new(self, side == "Left" and self.Left or self.Right, title)
	table.insert(self.Groupboxes, groupbox)
	return groupbox
end

function Tab:Destroy()
	if self.Destroyed then
		return
	end
	self.Destroyed = true
	for _, groupbox in ipairs(Util.Copy(self.Groupboxes)) do
		groupbox:Destroy()
	end
	self.Window:_RemoveTab(self)
	self.Maid:Clean()
end

return Tab
