local __modules, __cache = {}, {}
local function __require(name)
	local cached = __cache[name]
	if cached == nil then
		cached = __modules[name](__require)
		__cache[name] = cached
	end
	return cached
end
__modules["Components/Groupbox"] = function(require)
local Button = require("Elements/Button")
local ColorPicker = require("Elements/ColorPicker")
local Dropdown = require("Elements/Dropdown")
local Input = require("Elements/Input")
local Keybind = require("Elements/Keybind")
local Label = require("Elements/Label")
local Theme = require("Core/Theme")
local Slider = require("Elements/Slider")
local Toggle = require("Elements/Toggle")
local Util = require("Core/Util")

local Groupbox = {}
Groupbox.__index = Groupbox

local TITLE_HEIGHT = 28

function Groupbox.new(tab, column, title)
	local self = setmetatable({}, Groupbox)
	self.Tab = tab
	self.Elements = {}
	self.Order = 0
	self.Destroyed = false

	self.Frame = Util.Create("Frame", {
		Name = "Groupbox",
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BorderSizePixel = 0,
		Parent = column,
	}, {
		Util.Create("UICorner", {CornerRadius = UDim.new(0, 6)}),
		Util.Create("UIListLayout", {
			FillDirection = Enum.FillDirection.Vertical,
			SortOrder = Enum.SortOrder.LayoutOrder,
		}),
	})
	Theme.Bind(self.Frame, "BackgroundColor3", "Surface")

	local stroke = Util.Create("UIStroke", {
		Thickness = 1,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
		Parent = self.Frame,
	})
	Theme.Bind(stroke, "Color", "Outline")

	self.TitleLabel = Util.Create("TextLabel", Util.Text({
		Name = "Title",
		Text = string.upper(title),
		Font = Enum.Font.GothamMedium,
		TextSize = 11,
		Size = UDim2.new(1, 0, 0, TITLE_HEIGHT),
		TextXAlignment = Enum.TextXAlignment.Left,
		TextTruncate = Enum.TextTruncate.AtEnd,
		LayoutOrder = 1,
		Parent = self.Frame,
	}), {
		Util.Create("UIPadding", {PaddingLeft = UDim.new(0, 20), PaddingRight = UDim.new(0, 10)}),
	})
	Theme.Bind(self.TitleLabel, "TextColor3", "TextDim")

	self.Marker = Util.Create("Frame", {
		Name = "Marker",
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, -10, 0.5, 0),
		Size = UDim2.fromOffset(3, 12),
		BorderSizePixel = 0,
		Parent = self.TitleLabel,
	}, {
		Util.Create("UICorner", {CornerRadius = UDim.new(1, 0)}),
	})
	Theme.Bind(self.Marker, "BackgroundColor3", "Neutral")
	Theme.Gradient(self.Marker).Rotation = 90

	local divider = Util.Create("Frame", {
		Name = "Divider",
		Size = UDim2.new(1, 0, 0, 1),
		BorderSizePixel = 0,
		LayoutOrder = 2,
		Parent = self.Frame,
	})
	Theme.Bind(divider, "BackgroundColor3", "Outline")

	self.Container = Util.Create("Frame", {
		Name = "Container",
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		LayoutOrder = 3,
		Parent = self.Frame,
	}, {
		Util.Create("UIListLayout", {
			FillDirection = Enum.FillDirection.Vertical,
			SortOrder = Enum.SortOrder.LayoutOrder,
			Padding = UDim.new(0, 6),
		}),
		Util.Create("UIPadding", {
			PaddingTop = UDim.new(0, 8),
			PaddingBottom = UDim.new(0, 8),
			PaddingLeft = UDim.new(0, 8),
			PaddingRight = UDim.new(0, 8),
		}),
	})

	return self
end

function Groupbox:_CheckAlive()
	if self.Destroyed then
		error("Valeria: element added to a destroyed groupbox", 3)
	end
end

function Groupbox:_NextOrder()
	self.Order += 1
	return self.Order
end

function Groupbox:_Track(element)
	table.insert(self.Elements, element)
end

function Groupbox:AddLabel(text)
	return Label.new(self, text)
end

function Groupbox:AddButton(options)
	return Button.new(self, options)
end

function Groupbox:AddToggle(index, options)
	return Toggle.new(self, index, options)
end

function Groupbox:AddSlider(index, options)
	return Slider.new(self, index, options)
end

function Groupbox:AddDropdown(index, options)
	return Dropdown.new(self, index, options)
end

function Groupbox:AddInput(index, options)
	return Input.new(self, index, options)
end

function Groupbox:AddKeybind(index, options)
	return Keybind.new(self, index, options)
end

function Groupbox:AddColorPicker(index, options)
	return ColorPicker.new(self, index, options)
end

function Groupbox:SetTitle(text)
	self.TitleLabel.Text = string.upper(Util.Validate(text, "string", "SetTitle text"))
end

function Groupbox:Destroy()
	if self.Destroyed then
		return
	end
	self.Destroyed = true
	for _, element in ipairs(self.Elements) do
		element:Destroy()
	end
	self.Frame:Destroy()
end

return Groupbox
end
__modules["Components/Notify"] = function(require)
local Icons = require("Core/Icons")
local Theme = require("Core/Theme")
local Tween = require("Core/Tween")
local Util = require("Core/Util")

local Notify = {}

local ALLOWED = {Title = true, Text = true, Duration = true, Icon = true, Type = true}
local TYPES = {
	Info = {Key = "Accent", Icon = "info"},
	Success = {Key = "Success", Icon = "circle-check"},
	Warning = {Key = "Warning", Icon = "triangle-alert"},
	Error = {Key = "Danger", Icon = "circle-x"},
}
local ICON_SIZE = 18
local ICON_GAP = 10
local PAD_LEFT = 14
local WIDTH = 280
local MARGIN = 12
local MAX_VISIBLE = 5

local Notification = {}
Notification.__index = Notification

function Notify.Holder(valeria)
	local holder = Util.Create("Frame", {
		Name = "Notifications",
		AnchorPoint = Vector2.new(1, 1),
		Position = UDim2.new(1, -MARGIN, 1, -MARGIN),
		Size = UDim2.new(0, WIDTH, 1, -MARGIN * 2),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ZIndex = 10,
		Parent = valeria.Gui,
	}, {
		Util.Create("UIListLayout", {
			SortOrder = Enum.SortOrder.LayoutOrder,
			VerticalAlignment = Enum.VerticalAlignment.Bottom,
			HorizontalAlignment = Enum.HorizontalAlignment.Right,
			Padding = UDim.new(0, 8),
		}),
	})
	local function fit()
		local viewportWidth = Util.GetViewport(valeria.Gui)
		holder.Size = UDim2.new(0, math.min(WIDTH, viewportWidth - MARGIN * 2), 1, -MARGIN * 2)
	end
	fit()
	valeria.Maid:Give(valeria.Gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit))
	return holder
end

function Notify.new(valeria, options)
	Util.CheckOptions(options, ALLOWED, "Notify")
	local title = options.Title == nil and "Valeria" or Util.Validate(options.Title, "string", "Notify Title")
	local text = Util.Validate(options.Text, "string", "Notify Text")
	local duration = 5
	if options.Duration ~= nil then
		duration = Util.Validate(options.Duration, "number", "Notify Duration")
		if duration <= 0 then
			error("Valeria: Notify Duration must be positive", 3)
		end
	end

	local kind = nil
	if options.Type ~= nil then
		kind = TYPES[options.Type]
		if not kind then
			error(("Valeria: Notify Type must be \"Info\", \"Success\", \"Warning\" or \"Error\", got %s"):format(tostring(options.Type)), 3)
		end
	end
	local iconValue = options.Icon
	if iconValue ~= nil then
		Icons.Check(iconValue, "Notify Icon")
	elseif kind then
		iconValue = kind.Icon
	end
	local colorKey = kind and kind.Key or "Accent"

	local active = valeria.Notifications
	while #active >= MAX_VISIBLE do
		active[1]:Dismiss()
	end

	valeria.NotifyOrder += 1
	local self = setmetatable({}, Notification)
	self.Valeria = valeria
	self.Dismissed = false

	self.Frame = Util.Create("TextButton", Util.Text({
		Name = "Notification",
		Text = "",
		AutoButtonColor = false,
		BackgroundTransparency = 0,
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		LayoutOrder = valeria.NotifyOrder,
		ZIndex = 10,
		Parent = valeria.NotifyHolder,
	}), {
		Util.Create("UICorner", {CornerRadius = UDim.new(0, 6)}),
		Util.Create("UIPadding", {
			PaddingTop = UDim.new(0, 10),
			PaddingBottom = UDim.new(0, 12),
			PaddingLeft = UDim.new(0, PAD_LEFT),
			PaddingRight = UDim.new(0, 12),
		}),
	})
	Theme.Bind(self.Frame, "BackgroundColor3", "Surface")
	Theme.Stroke(self.Frame)

	self.Body = Util.Create("Frame", {
		Name = "Body",
		Position = UDim2.fromOffset(0, 0),
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ZIndex = 10,
		Parent = self.Frame,
	}, {
		Util.Create("UIListLayout", {
			SortOrder = Enum.SortOrder.LayoutOrder,
			Padding = UDim.new(0, 4),
		}),
	})

	if iconValue ~= nil then
		self.Icon = Icons.Create(self.Frame, iconValue, {
			Size = UDim2.fromOffset(ICON_SIZE, ICON_SIZE),
			ZIndex = 10,
		})
	end
	if self.Icon then
		Theme.Bind(self.Icon, "ImageColor3", colorKey)
		self.Body.Position = UDim2.fromOffset(ICON_SIZE + ICON_GAP, 0)
		self.Body.Size = UDim2.new(1, -(ICON_SIZE + ICON_GAP), 0, 0)
	end

	self.TitleLabel = Util.Create("TextLabel", Util.Text({
		Name = "Title",
		Text = title,
		Font = Enum.Font.GothamBold,
		TextSize = 14,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextTruncate = Enum.TextTruncate.AtEnd,
		Size = UDim2.new(1, 0, 0, 18),
		LayoutOrder = 1,
		Parent = self.Body,
	}))
	Theme.Bind(self.TitleLabel, "TextColor3", "Text")

	self.TextLabel = Util.Create("TextLabel", Util.Text({
		Name = "Text",
		Text = text,
		TextSize = 13,
		TextWrapped = true,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextYAlignment = Enum.TextYAlignment.Top,
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		LayoutOrder = 2,
		Parent = self.Body,
	}))
	Theme.Bind(self.TextLabel, "TextColor3", "TextDim")

	self.Bar = Util.Create("Frame", {
		Name = "Bar",
		Size = UDim2.new(1, 0, 0, 2),
		BorderSizePixel = 0,
		LayoutOrder = 3,
		Parent = self.Body,
	})
	Theme.Bind(self.Bar, "BackgroundColor3", "Neutral")
	if kind then
		Theme.Gradient(self.Bar, colorKey, colorKey)
	else
		Theme.Gradient(self.Bar)
	end
	Tween.Play(self.Bar, {Size = UDim2.new(0, 0, 0, 2)}, TweenInfo.new(duration, Enum.EasingStyle.Linear))

	self.Frame.Activated:Connect(function()
		self:Dismiss()
	end)

	table.insert(active, self)
	task.delay(duration, function()
		self:Dismiss()
	end)
	return self
end

function Notification:Dismiss()
	if self.Dismissed then
		return
	end
	self.Dismissed = true
	local active = self.Valeria.Notifications
	for index, item in ipairs(active) do
		if item == self then
			table.remove(active, index)
			break
		end
	end
	self.Frame:Destroy()
end

return Notify
end
__modules["Components/Tab"] = function(require)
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
end
__modules["Components/Window"] = function(require)
local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")

local Drag = require("Core/Drag")
local Icons = require("Core/Icons")
local Maid = require("Core/Maid")
local Tab = require("Components/Tab")
local Theme = require("Core/Theme")
local Tween = require("Core/Tween")
local Util = require("Core/Util")

local Window = {}
Window.__index = Window

local TOPBAR_HEIGHT = 38
local CORNER = 8
local SIDEBAR_WIDTH = 140
local CARD_HEIGHT = 44
local CARD_MARGIN = 6
local STRIP_HEIGHT = 36
local COMPACT_WIDTH = 480
local WINDOW_GRAB = 80
local BUTTON_SIZE = 44
local TAP_THRESHOLD = 8
local MAX_WIDTH_RATIO = 0.92
local MAX_HEIGHT_RATIO = 0.85
local STACK_WIDTH = 380
local DEFAULT_SIZE = Vector2.new(560, 380)
local MOBILE_SCALE = 0.85
local MIN_SCALE = 0.5
local MAX_SCALE = 1.5

function Window.FitSize(width, height, viewportWidth, viewportHeight)
	return math.floor(math.min(width, viewportWidth * MAX_WIDTH_RATIO)),
		math.floor(math.min(height, viewportHeight * MAX_HEIGHT_RATIO))
end

function Window.Center(width, height, viewportWidth, viewportHeight)
	return math.floor((viewportWidth - width) / 2), math.floor((viewportHeight - height) / 2)
end

function Window.ButtonHome(viewportWidth)
	return viewportWidth - BUTTON_SIZE - 8, 8
end

function Window.IsCompact(width)
	return width < COMPACT_WIDTH
end

function Window.Stacks(width, compact)
	return compact or width - SIDEBAR_WIDTH < STACK_WIDTH
end

function Window.DefaultScale(mobile)
	return mobile and MOBILE_SCALE or 1
end

local function checkScale(value, label)
	Util.Validate(value, "number", label)
	if value ~= value or value < MIN_SCALE or value > MAX_SCALE then
		error(("Valeria: %s must be between %s and %s, got %s"):format(label, MIN_SCALE, MAX_SCALE, tostring(value)), 3)
	end
	return value
end

function Window.new(valeria, config)
	Util.Validate(config, "table", "CreateWindow config")

	local title = config.Title == nil and "Valeria" or Util.Validate(config.Title, "string", "Title")
	local subtitle = config.Subtitle == nil and "" or Util.Validate(config.Subtitle, "string", "Subtitle")
	local toggleKey = config.ToggleKey == nil and Enum.KeyCode.RightShift
		or Util.Validate(config.ToggleKey, "EnumItem", "ToggleKey")
	local size = config.Size == nil and UDim2.fromOffset(DEFAULT_SIZE.X, DEFAULT_SIZE.Y)
		or Util.Validate(config.Size, "UDim2", "Size")
	local scale = config.Scale == nil and Window.DefaultScale(Util.IsMobile()) or checkScale(config.Scale, "Scale")
	if config.Icon ~= nil then
		Icons.Check(config.Icon, "Icon")
	end
	local userCard = true
	if config.UserCard ~= nil then
		userCard = Util.Validate(config.UserCard, "boolean", "UserCard")
	end

	local self = setmetatable({}, Window)
	self.Valeria = valeria
	self.Maid = Maid.new()
	self.ToggleKey = toggleKey
	self.DesiredWidth = size.X.Offset
	self.DesiredHeight = size.Y.Offset
	self.Visible = true
	self.Minimized = false
	self.Destroyed = false
	self.Tabs = {}
	self.ActiveTab = nil
	self.Scale = scale
	self.TitleText = title
	self.IconValue = config.Icon

	local viewportWidth, viewportHeight = Util.GetViewport(valeria.Gui)
	self.Width, self.Height = Window.FitSize(self.DesiredWidth, self.DesiredHeight, viewportWidth, viewportHeight)
	self.X, self.Y = Window.Center(self.Width, self.Height, viewportWidth, viewportHeight)
	local logicalWidth, logicalHeight = self:_Logical()
	self.Compact = Window.IsCompact(logicalWidth)
	self.Stacked = Window.Stacks(logicalWidth, self.Compact)

	self.Frame = Util.Create("Frame", {
		Name = "Window",
		Size = UDim2.fromOffset(logicalWidth, logicalHeight),
		Position = UDim2.fromOffset(self.X, self.Y),
		BorderSizePixel = 0,
		ClipsDescendants = true,
		Active = true,
		Parent = valeria.Gui,
	}, {
		Util.Create("UICorner", {CornerRadius = UDim.new(0, CORNER)}),
	})
	self.UIScale = Util.Create("UIScale", {Scale = scale, Parent = self.Frame})
	Theme.Bind(self.Frame, "BackgroundColor3", "Neutral")
	self.Backdrop = Theme.Gradient(self.Frame, "Surface", "Background")
	self.Backdrop.Rotation = 90
	self.Maid:Give(self.Frame)

	local stroke = Util.Create("UIStroke", {
		Thickness = 1,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
		Parent = self.Frame,
	})
	Theme.Bind(stroke, "Color", "Outline")

	self.TopBar = Util.Create("Frame", {
		Name = "TopBar",
		Size = UDim2.new(1, 0, 0, TOPBAR_HEIGHT),
		BorderSizePixel = 0,
		Parent = self.Frame,
	}, {
		Util.Create("UICorner", {CornerRadius = UDim.new(0, CORNER)}),
	})
	Theme.Bind(self.TopBar, "BackgroundColor3", "Surface")

	self.TopBarFill = Util.Create("Frame", {
		Name = "Fill",
		Size = UDim2.new(1, 0, 0, CORNER),
		Position = UDim2.new(0, 0, 1, -CORNER),
		BorderSizePixel = 0,
		Parent = self.TopBar,
	})
	Theme.Bind(self.TopBarFill, "BackgroundColor3", "Surface")

	self.Divider = Util.Create("Frame", {
		Name = "Divider",
		Size = UDim2.new(1, 0, 0, 1),
		Position = UDim2.new(0, 0, 1, -1),
		BorderSizePixel = 0,
		Parent = self.TopBar,
	})
	Theme.Bind(self.Divider, "BackgroundColor3", "Neutral")
	self.DividerGradient = Theme.Gradient(self.Divider)
	self.DividerGradient.Transparency = NumberSequence.new(0, 0.85)

	local titleHolder = Util.Create("Frame", {
		Name = "TitleHolder",
		Size = UDim2.new(1, -(TOPBAR_HEIGHT * 2 + 12), 1, 0),
		Position = UDim2.fromOffset(12, 0),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ClipsDescendants = true,
		Parent = self.TopBar,
	}, {
		Util.Create("UIListLayout", {
			FillDirection = Enum.FillDirection.Horizontal,
			VerticalAlignment = Enum.VerticalAlignment.Center,
			SortOrder = Enum.SortOrder.LayoutOrder,
			Padding = UDim.new(0, 8),
		}),
	})

	self.Badge = Util.Create("Frame", {
		Name = "Badge",
		Size = UDim2.fromOffset(22, 22),
		BorderSizePixel = 0,
		LayoutOrder = 0,
		Parent = titleHolder,
	}, {
		Util.Create("UICorner", {CornerRadius = UDim.new(0, 6)}),
	})
	Theme.Bind(self.Badge, "BackgroundColor3", "Neutral")
	Theme.Gradient(self.Badge).Rotation = 45

	self.BadgeLabel = Util.Create("TextLabel", Util.Text({
		Name = "Initial",
		Text = "",
		Font = Enum.Font.GothamBlack,
		TextSize = 13,
		Size = UDim2.fromScale(1, 1),
		Parent = self.Badge,
	}))
	Theme.Bind(self.BadgeLabel, "TextColor3", "OnAccent")

	self.TitleLabel = Util.Create("TextLabel", Util.Text({
		Name = "Title",
		Text = title,
		Font = Enum.Font.GothamBlack,
		TextSize = 15,
		Size = UDim2.fromOffset(0, 20),
		AutomaticSize = Enum.AutomaticSize.X,
		TextXAlignment = Enum.TextXAlignment.Left,
		LayoutOrder = 1,
		Parent = titleHolder,
	}))
	Theme.Bind(self.TitleLabel, "TextColor3", "Text")
	self:_RenderBadge()

	self.SubtitleLabel = Util.Create("TextLabel", Util.Text({
		Name = "Subtitle",
		Text = subtitle,
		TextSize = 12,
		Size = UDim2.fromOffset(0, 20),
		AutomaticSize = Enum.AutomaticSize.X,
		TextXAlignment = Enum.TextXAlignment.Left,
		LayoutOrder = 2,
		Parent = titleHolder,
	}))
	Theme.Bind(self.SubtitleLabel, "TextColor3", "TextDim")

	self.MinimizeButton = Util.Create("TextButton", Util.Text({
		Name = "Minimize",
		Text = "\u{2013}",
		TextSize = 18,
		AutoButtonColor = false,
		Size = UDim2.fromOffset(TOPBAR_HEIGHT, TOPBAR_HEIGHT - 1),
		Position = UDim2.new(1, -TOPBAR_HEIGHT * 2, 0, 0),
		Parent = self.TopBar,
	}))
	Theme.Bind(self.MinimizeButton, "TextColor3", "TextDim")

	self.CloseButton = Util.Create("TextButton", Util.Text({
		Name = "Close",
		Text = "\u{00D7}",
		TextSize = 22,
		AutoButtonColor = false,
		Size = UDim2.fromOffset(TOPBAR_HEIGHT, TOPBAR_HEIGHT - 1),
		Position = UDim2.new(1, -TOPBAR_HEIGHT, 0, 0),
		Parent = self.TopBar,
	}))
	Theme.Bind(self.CloseButton, "TextColor3", "Danger")

	self.Body = Util.Create("Frame", {
		Name = "Body",
		Size = UDim2.new(1, 0, 0, logicalHeight - TOPBAR_HEIGHT),
		Position = UDim2.fromOffset(0, TOPBAR_HEIGHT),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Parent = self.Frame,
	})

	self.Sidebar = Util.Create("Frame", {
		Name = "Sidebar",
		BorderSizePixel = 0,
		Parent = self.Body,
	})
	Theme.Bind(self.Sidebar, "BackgroundColor3", "Surface")
	self.SidebarCorner = Util.Create("UICorner", {Parent = self.Sidebar})

	self.SidebarFillTop = Util.Create("Frame", {
		Name = "FillTop",
		Size = UDim2.new(1, 0, 0, CORNER),
		BorderSizePixel = 0,
		Parent = self.Sidebar,
	})
	Theme.Bind(self.SidebarFillTop, "BackgroundColor3", "Surface")

	self.SidebarFillRight = Util.Create("Frame", {
		Name = "FillRight",
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, 0, 0, 0),
		Size = UDim2.new(0, CORNER, 1, 0),
		BorderSizePixel = 0,
		Parent = self.Sidebar,
	})
	Theme.Bind(self.SidebarFillRight, "BackgroundColor3", "Surface")

	self.SidebarEdge = Util.Create("Frame", {
		Name = "Edge",
		BorderSizePixel = 0,
		Parent = self.Sidebar,
	})
	Theme.Bind(self.SidebarEdge, "BackgroundColor3", "Outline")

	self.TabList = Util.Create("ScrollingFrame", {
		Name = "TabList",
		Size = UDim2.new(1, 0, 1, 0),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ScrollBarThickness = 0,
		CanvasSize = UDim2.new(),
		Parent = self.Sidebar,
	}, {
		Util.Create("UIPadding", {
			PaddingTop = UDim.new(0, 6),
			PaddingBottom = UDim.new(0, 6),
			PaddingLeft = UDim.new(0, 6),
			PaddingRight = UDim.new(0, 6),
		}),
	})
	if userCard then
		self:_CreateUserCard()
	end

	self.TabLayout = Util.Create("UIListLayout", {
		SortOrder = Enum.SortOrder.LayoutOrder,
		Padding = UDim.new(0, 4),
		Parent = self.TabList,
	})

	self.Content = Util.Create("Frame", {
		Name = "Content",
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ClipsDescendants = true,
		Parent = self.Body,
	})

	self:_ApplyMode()

	self.Maid:Give(self.MinimizeButton.Activated:Connect(function()
		self:SetMinimized(not self.Minimized)
	end))
	self.Maid:Give(self.CloseButton.Activated:Connect(function()
		self:Destroy()
	end))

	Drag.Attach(self.TopBar, self.Maid, {
		GetPosition = function()
			return self.X, self.Y
		end,
		SetPosition = function(x, y)
			self:SetPosition(x, y)
		end,
	})

	self.Maid:Give(UserInputService.InputBegan:Connect(function(input, processed)
		if not processed and input.KeyCode == self.ToggleKey then
			self:Toggle()
		end
	end))

	self.Maid:Give(valeria.Gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
		self:Refit()
	end))

	local showButton = config.ToggleButton
	if showButton == nil then
		showButton = Util.IsMobile()
	end
	if showButton then
		self:_CreateToggleButton()
	end

	self:_ApplyLayout()
	self:_PlayIntro()

	table.insert(valeria.Windows, self)
	valeria.Maid:Give(self)

	return self
end

function Window:_PlayIntro()
	local frame = self.Frame
	local size = frame.Size
	frame.Size = UDim2.fromOffset(math.floor(size.X.Offset * 0.94), math.floor(size.Y.Offset * 0.94))
	frame.BackgroundTransparency = 1
	Tween.Play(frame, {Size = size, BackgroundTransparency = 0}, Tween.Elegant)
end

function Window:_CreateToggleButton()
	local viewportWidth, viewportHeight = Util.GetViewport(self.Valeria.Gui)
	local homeX, homeY = Window.ButtonHome(viewportWidth)
	self.ButtonX, self.ButtonY = Drag.Clamp(
		homeX, homeY, BUTTON_SIZE, BUTTON_SIZE, viewportWidth, viewportHeight, BUTTON_SIZE, BUTTON_SIZE
	)

	self.ToggleButton = Util.Create("TextButton", Util.Text({
		Name = "ToggleButton",
		Text = "V",
		TextSize = 20,
		Font = Enum.Font.GothamBold,
		AutoButtonColor = false,
		BackgroundTransparency = 0,
		Size = UDim2.fromOffset(BUTTON_SIZE, BUTTON_SIZE),
		Position = UDim2.fromOffset(self.ButtonX, self.ButtonY),
		Parent = self.Valeria.Gui,
	}), {
		Util.Create("UICorner", {CornerRadius = UDim.new(1, 0)}),
	})
	Theme.Bind(self.ToggleButton, "BackgroundColor3", "Neutral")
	Theme.Gradient(self.ToggleButton).Rotation = 35
	Theme.Bind(self.ToggleButton, "TextColor3", "OnAccent")
	self.Maid:Give(self.ToggleButton)

	Drag.Attach(self.ToggleButton, self.Maid, {
		GetPosition = function()
			return self.ButtonX, self.ButtonY
		end,
		SetPosition = function(x, y)
			local width, height = Util.GetViewport(self.Valeria.Gui)
			self.ButtonX, self.ButtonY = Drag.Clamp(x, y, BUTTON_SIZE, BUTTON_SIZE, width, height, BUTTON_SIZE, BUTTON_SIZE)
			self.ToggleButton.Position = UDim2.fromOffset(self.ButtonX, self.ButtonY)
		end,
		OnEnd = function(distance)
			if distance < TAP_THRESHOLD then
				self:Toggle()
			end
		end,
	})
end

function Window:_ApplyMode()
	local cardRoom = (self.UserCard and not self.Compact) and (CARD_HEIGHT + CARD_MARGIN * 2) or 0
	if self.UserCard then
		self.UserCard.Visible = not self.Compact
	end
	self.TabList.Size = UDim2.new(1, 0, 1, -cardRoom)
	self.SidebarCorner.CornerRadius = UDim.new(0, self.Compact and 0 or CORNER)
	self.SidebarFillTop.Visible = not self.Compact
	self.SidebarFillRight.Visible = not self.Compact
	if self.Compact then
		self.Sidebar.Size = UDim2.new(1, 0, 0, STRIP_HEIGHT)
		self.SidebarEdge.Size = UDim2.new(1, 0, 0, 1)
		self.SidebarEdge.Position = UDim2.new(0, 0, 1, -1)
		self.Content.Position = UDim2.fromOffset(0, STRIP_HEIGHT)
		self.Content.Size = UDim2.new(1, 0, 1, -STRIP_HEIGHT)
		self.TabLayout.FillDirection = Enum.FillDirection.Horizontal
		self.TabList.ScrollingDirection = Enum.ScrollingDirection.X
		self.TabList.AutomaticCanvasSize = Enum.AutomaticSize.X
	else
		self.Sidebar.Size = UDim2.new(0, SIDEBAR_WIDTH, 1, 0)
		self.SidebarEdge.Size = UDim2.new(0, 1, 1, 0)
		self.SidebarEdge.Position = UDim2.new(1, -1, 0, 0)
		self.Content.Position = UDim2.fromOffset(SIDEBAR_WIDTH, 0)
		self.Content.Size = UDim2.new(1, -SIDEBAR_WIDTH, 1, 0)
		self.TabLayout.FillDirection = Enum.FillDirection.Vertical
		self.TabList.ScrollingDirection = Enum.ScrollingDirection.Y
		self.TabList.AutomaticCanvasSize = Enum.AutomaticSize.Y
	end
	for _, tab in ipairs(self.Tabs) do
		tab:_ApplyMode(self.Compact, self.Stacked)
	end
end

function Window:_Logical()
	return self.Width / self.Scale, self.Height / self.Scale
end

function Window:_GrabHeight()
	return TOPBAR_HEIGHT * self.Scale
end

function Window:_ApplyLayout()
	local logicalWidth, logicalHeight = self:_Logical()
	self.Frame.Size = UDim2.fromOffset(logicalWidth, self.Minimized and TOPBAR_HEIGHT or logicalHeight)
	self.Frame.Position = UDim2.fromOffset(self.X, self.Y)
	self.Body.Size = UDim2.new(1, 0, 0, logicalHeight - TOPBAR_HEIGHT)
end

function Window:_UpdateMode()
	local logicalWidth = self:_Logical()
	local compact = Window.IsCompact(logicalWidth)
	local stacked = Window.Stacks(logicalWidth, compact)
	if compact ~= self.Compact or stacked ~= self.Stacked then
		self.Compact = compact
		self.Stacked = stacked
		self:_ApplyMode()
	end
end

function Window:SetScale(scale)
	if self.Destroyed then
		return
	end
	self.Scale = checkScale(scale, "SetScale scale")
	self.UIScale.Scale = self.Scale
	self:_UpdateMode()
	self:_ApplyLayout()
end

function Window:SetPosition(x, y)
	if self.Destroyed then
		return
	end
	local viewportWidth, viewportHeight = Util.GetViewport(self.Valeria.Gui)
	self.X, self.Y = Drag.Clamp(
		x, y, self.Width, self.Height, viewportWidth, viewportHeight, WINDOW_GRAB, self:_GrabHeight()
	)
	self.Frame.Position = UDim2.fromOffset(self.X, self.Y)
end

function Window:Refit()
	if self.Destroyed then
		return
	end
	local viewportWidth, viewportHeight = Util.GetViewport(self.Valeria.Gui)
	self.Width, self.Height = Window.FitSize(self.DesiredWidth, self.DesiredHeight, viewportWidth, viewportHeight)
	self.X, self.Y = Drag.Clamp(
		self.X, self.Y, self.Width, self.Height, viewportWidth, viewportHeight, WINDOW_GRAB, self:_GrabHeight()
	)
	self:_UpdateMode()
	self:_ApplyLayout()
	if self.ToggleButton then
		self.ButtonX, self.ButtonY = Drag.Clamp(
			self.ButtonX, self.ButtonY, BUTTON_SIZE, BUTTON_SIZE, viewportWidth, viewportHeight, BUTTON_SIZE, BUTTON_SIZE
		)
		self.ToggleButton.Position = UDim2.fromOffset(self.ButtonX, self.ButtonY)
	end
end

function Window:SetVisible(state)
	if self.Destroyed then
		return
	end
	self.Visible = state and true or false
	self.Frame.Visible = self.Visible
end

function Window:Toggle()
	self:SetVisible(not self.Visible)
end

function Window:SetMinimized(state)
	state = state and true or false
	if self.Destroyed or state == self.Minimized then
		return
	end
	self.Minimized = state
	self.MinimizeButton.Text = state and "+" or "\u{2013}"
	self.TopBarFill.Visible = not state
	self.Divider.Visible = not state
	if not state then
		self.Body.Visible = true
	end
	local logicalWidth, logicalHeight = self:_Logical()
	local height = state and TOPBAR_HEIGHT or logicalHeight
	local tween = Tween.Play(self.Frame, {Size = UDim2.fromOffset(logicalWidth, height)}, Tween.Normal)
	tween.Completed:Connect(function()
		if self.Minimized and not self.Destroyed then
			self.Body.Visible = false
		end
	end)
end

function Window:AddTab(name, icon)
	if self.Destroyed then
		error("Valeria: AddTab called on a destroyed window", 2)
	end
	Util.Validate(name, "string", "AddTab name")
	if icon ~= nil then
		Icons.Check(icon, "AddTab icon")
	end
	local tab = Tab.new(self, name, icon)
	table.insert(self.Tabs, tab)
	if not self.ActiveTab then
		self:_SelectTab(tab)
	end
	return tab
end

function Window:_SelectTab(tab)
	if self.ActiveTab == tab then
		return
	end
	local previous = self.ActiveTab
	self.ActiveTab = tab
	if previous and not previous.Destroyed then
		previous:_SetSelected(false)
	end
	tab:_SetSelected(true)
end

function Window:_RemoveTab(tab)
	for index, candidate in ipairs(self.Tabs) do
		if candidate == tab then
			table.remove(self.Tabs, index)
			break
		end
	end
	if self.ActiveTab == tab then
		self.ActiveTab = nil
		if self.Tabs[1] and not self.Destroyed then
			self:_SelectTab(self.Tabs[1])
		end
	end
end

function Window:_RenderBadge()
	if self.BadgeIcon then
		self.BadgeIcon:Destroy()
		self.BadgeIcon = nil
	end
	if self.IconValue ~= nil then
		self.BadgeIcon = Icons.Create(self.Badge, self.IconValue, {
			Size = UDim2.fromOffset(14, 14),
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
		})
	end
	if self.BadgeIcon then
		Theme.Bind(self.BadgeIcon, "ImageColor3", "OnAccent")
		self.Badge.Visible = true
		self.BadgeLabel.Text = ""
		return
	end
	local initial = self.TitleText:match("%w")
	self.Badge.Visible = initial ~= nil
	self.BadgeLabel.Text = initial and initial:upper() or ""
end

function Window:_CreateUserCard()
	local displayName, userName, userId = "Player", "", 0
	pcall(function()
		local player = Players.LocalPlayer
		local name = type(player.Name) == "string" and player.Name or "Player"
		local display = type(player.DisplayName) == "string" and player.DisplayName or ""
		displayName = display ~= "" and display or name
		userName = name
		userId = type(player.UserId) == "number" and player.UserId or 0
	end)

	self.UserCard = Util.Create("Frame", {
		Name = "UserCard",
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new(0, CARD_MARGIN, 1, -CARD_MARGIN),
		Size = UDim2.new(1, -CARD_MARGIN * 2, 0, CARD_HEIGHT),
		BorderSizePixel = 0,
		Parent = self.Sidebar,
	}, {
		Util.Create("UICorner", {CornerRadius = UDim.new(0, 8)}),
	})
	Theme.Bind(self.UserCard, "BackgroundColor3", "Element")
	Theme.Stroke(self.UserCard, 0.55)

	local avatar = Util.Create("Frame", {
		Name = "Avatar",
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, 8, 0.5, 0),
		Size = UDim2.fromOffset(28, 28),
		BorderSizePixel = 0,
		Parent = self.UserCard,
	}, {
		Util.Create("UICorner", {CornerRadius = UDim.new(1, 0)}),
	})
	Theme.Bind(avatar, "BackgroundColor3", "Neutral")
	Theme.Gradient(avatar).Rotation = 45

	local initial = Util.Create("TextLabel", Util.Text({
		Name = "Initial",
		Text = displayName:match("%w") and displayName:match("%w"):upper() or "?",
		Font = Enum.Font.GothamBlack,
		TextSize = 13,
		Size = UDim2.fromScale(1, 1),
		Parent = avatar,
	}))
	Theme.Bind(initial, "TextColor3", "OnAccent")

	local photo = Util.Create("ImageLabel", {
		Name = "Photo",
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Visible = false,
		Parent = avatar,
	}, {
		Util.Create("UICorner", {CornerRadius = UDim.new(1, 0)}),
	})

	local nameLabel = Util.Create("TextLabel", Util.Text({
		Name = "DisplayName",
		Text = displayName,
		Font = Enum.Font.GothamBold,
		TextSize = 12,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextTruncate = Enum.TextTruncate.AtEnd,
		Position = UDim2.fromOffset(44, 7),
		Size = UDim2.new(1, -52, 0, 16),
		Parent = self.UserCard,
	}))
	Theme.Bind(nameLabel, "TextColor3", "Text")

	local handleLabel = Util.Create("TextLabel", Util.Text({
		Name = "UserName",
		Text = userName ~= "" and "@" .. userName or "",
		TextSize = 11,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextTruncate = Enum.TextTruncate.AtEnd,
		Position = UDim2.fromOffset(44, 23),
		Size = UDim2.new(1, -52, 0, 14),
		Parent = self.UserCard,
	}))
	Theme.Bind(handleLabel, "TextColor3", "TextDim")

	task.spawn(function()
		local ok, content = pcall(function()
			return Players:GetUserThumbnailAsync(userId, Enum.ThumbnailType.HeadShot, Enum.ThumbnailSize.Size48x48)
		end)
		if ok and type(content) == "string" and content ~= "" and not self.Destroyed then
			photo.Image = content
			photo.Visible = true
			initial.Visible = false
		end
	end)
end

function Window:SetIcon(icon)
	if self.Destroyed then
		return
	end
	if icon ~= nil then
		Icons.Check(icon, "SetIcon icon")
	end
	self.IconValue = icon
	self:_RenderBadge()
end

function Window:SetTitle(text)
	self.TitleLabel.Text = Util.Validate(text, "string", "SetTitle text")
	self.TitleText = text
	self:_RenderBadge()
end

function Window:SetSubtitle(text)
	self.SubtitleLabel.Text = Util.Validate(text, "string", "SetSubtitle text")
end

function Window:SetToggleKey(key)
	self.ToggleKey = Util.Validate(key, "EnumItem", "SetToggleKey key")
end

function Window:Destroy()
	if self.Destroyed then
		return
	end
	self.Destroyed = true
	for _, tab in ipairs(Util.Copy(self.Tabs)) do
		tab:Destroy()
	end
	self.Maid:Clean()
	local windows = self.Valeria.Windows
	for index, window in ipairs(windows) do
		if window == self then
			table.remove(windows, index)
			break
		end
	end
end

return Window
end
__modules["Core/Config"] = function(require)
local HttpService = game:GetService("HttpService")

local Executor = require("Core/Executor")
local Util = require("Core/Util")

local Config = {}

local VERSION = 1
local MAX_NAME = 64

local function same(element, value)
	element:SetValue(value)
end

local function plain(element)
	return element.Value
end

local Serializers = {
	Slider = {Save = plain, Load = same},
	Input = {Save = plain, Load = same},
	Dropdown = {
		Save = function(element)
			if not element.Multi then
				return element.Value
			end
			local list = {}
			for _, value in ipairs(element.Values) do
				if element.Value[value] then
					table.insert(list, value)
				end
			end
			return list
		end,
		Load = function(element, value)
			if not element.Multi then
				element:SetValue(value)
				return
			end
			Util.Validate(value, "table", "Dropdown config value")
			local set = {}
			for _, item in ipairs(value) do
				set[item] = true
			end
			element:SetValue(set)
		end,
	},
	Keybind = {
		Save = function(element)
			return element.Key.Name
		end,
		Load = function(element, value)
			Util.Validate(value, "string", "Keybind config value")
			element:SetKey(Enum.KeyCode[value])
		end,
	},
	ColorPicker = {
		Save = function(element)
			return Util.ToHex(element.Value)
		end,
		Load = function(element, value)
			element:SetValue(assert(Util.FromHex(value), "invalid color"))
		end,
	},
}

function Config.ValidName(name)
	return type(name) == "string"
		and #name > 0
		and #name <= MAX_NAME
		and name:match("^[%w_%-][%w _%-]*$") ~= nil
		and name:sub(-1) ~= " "
end

local function path(valeria, name)
	return valeria.ConfigFolder .. "/" .. name .. ".json"
end

function Config.Save(valeria, name)
	if not Config.ValidName(name) then
		return false, "invalid config name"
	end
	local data = {Version = VERSION, Toggles = {}, Options = {}}
	for index, toggle in pairs(valeria.Toggles) do
		data.Toggles[index] = toggle.Value
	end
	for index, option in pairs(valeria.Options) do
		local serializer = Serializers[option.Type]
		if serializer then
			data.Options[index] = {Type = option.Type, Value = serializer.Save(option)}
		end
	end
	local encoded, content = pcall(HttpService.JSONEncode, HttpService, data)
	if not encoded then
		return false, "could not encode config"
	end
	Executor.EnsureFolder(valeria.ConfigFolder)
	local written, message = Executor.WriteFile(path(valeria, name), content)
	if not written then
		return false, tostring(message)
	end
	return true, nil
end

function Config.Load(valeria, name)
	if not Config.ValidName(name) then
		return false, "invalid config name"
	end
	local read, content = Executor.ReadFile(path(valeria, name))
	if not read then
		return false, tostring(content)
	end
	local decoded, data = pcall(HttpService.JSONDecode, HttpService, content)
	if not decoded or type(data) ~= "table" or data.Version ~= VERSION then
		return false, "invalid config file"
	end

	local skipped = 0
	if type(data.Toggles) == "table" then
		for index, value in pairs(data.Toggles) do
			local toggle = valeria.Toggles[index]
			if toggle and not pcall(toggle.SetValue, toggle, value) then
				skipped += 1
			end
		end
	end
	if type(data.Options) == "table" then
		for index, entry in pairs(data.Options) do
			local option = valeria.Options[index]
			local serializer = option and Serializers[option.Type]
			if serializer then
				local valid = type(entry) == "table" and entry.Type == option.Type
				if not valid or not pcall(serializer.Load, option, entry.Value) then
					skipped += 1
				end
			end
		end
	end
	if skipped > 0 then
		warn(("Valeria: skipped %d invalid entries while loading config '%s'"):format(skipped, name))
	end
	return true, skipped
end

function Config.Delete(valeria, name)
	if not Config.ValidName(name) then
		return false, "invalid config name"
	end
	local deleted, message = Executor.DeleteFile(path(valeria, name))
	if not deleted then
		return false, tostring(message)
	end
	return true, nil
end

function Config.List(valeria)
	local names = {}
	for _, file in ipairs(Executor.ListFiles(valeria.ConfigFolder)) do
		local name = tostring(file):match("([^/\\]+)%.json$")
		if name and Config.ValidName(name) then
			table.insert(names, name)
		end
	end
	table.sort(names)
	return names
end

return Config
end
__modules["Core/Controls"] = function(require)
local UserInputService = game:GetService("UserInputService")

local Signal = require("Core/Signal")
local Theme = require("Core/Theme")
local Util = require("Core/Util")

local Controls = {}

local function formatValue(value, suffix)
	local text
	if math.abs(value - math.floor(value + 0.5)) < 1e-9 then
		text = ("%d"):format(math.floor(value + 0.5))
	else
		text = ("%.2f"):format(value)
	end
	return text .. suffix
end

function Controls.Slider(parent, order, config)
	local min = Util.Validate(config.Min, "number", "Slider Min")
	local max = Util.Validate(config.Max, "number", "Slider Max")
	if max <= min then
		error("Valeria: Slider Max must be greater than Min", 3)
	end
	local rounding = 0
	if config.Rounding ~= nil then
		rounding = Util.Validate(config.Rounding, "number", "Slider Rounding")
	end
	if rounding < 0 then
		error("Valeria: Slider Rounding must not be negative", 3)
	end
	local suffix = ""
	if config.Suffix ~= nil then
		suffix = Util.Validate(config.Suffix, "string", "Slider Suffix")
	end

	local self = {}
	self.Changed = Signal.new()
	self.Callback = nil

	local frame = Util.Create("Frame", {
		Name = "Slider",
		BorderSizePixel = 0,
		Size = UDim2.new(1, 0, 0, 46),
		LayoutOrder = order,
		Parent = parent,
	}, {
		Util.Create("UICorner", {CornerRadius = UDim.new(0, 5)}),
	})
	Theme.Bind(frame, "BackgroundColor3", "Element")
	Theme.Stroke(frame, Theme.RowStroke)
	self.Frame = frame

	local label = Util.Create("TextLabel", Util.Text({
		Name = "Text",
		Text = config.Text,
		TextSize = 13,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextTruncate = Enum.TextTruncate.AtEnd,
		Position = UDim2.fromOffset(10, 4),
		Size = UDim2.new(1, -110, 0, 20),
		Parent = frame,
	}))
	Theme.Bind(label, "TextColor3", "Text")
	self.Label = label

	local valueLabel = Util.Create("TextLabel", Util.Text({
		Name = "Value",
		Text = "",
		TextSize = 12,
		BackgroundTransparency = 0,
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -10, 0, 4),
		Size = UDim2.new(0, 0, 0, 20),
		AutomaticSize = Enum.AutomaticSize.X,
		TextXAlignment = Enum.TextXAlignment.Center,
		Parent = frame,
	}), {
		Util.Create("UICorner", {CornerRadius = UDim.new(0, 5)}),
		Util.Create("UIPadding", {PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8)}),
	})
	Theme.Bind(valueLabel, "BackgroundColor3", "Surface")
	Theme.Bind(valueLabel, "TextColor3", "Text")
	self.ValueLabel = valueLabel

	local track = Util.Create("Frame", {
		Name = "Track",
		Active = true,
		Size = UDim2.new(1, -20, 0, 6),
		Position = UDim2.fromOffset(10, 30),
		BorderSizePixel = 0,
		Parent = frame,
	}, {
		Util.Create("UICorner", {CornerRadius = UDim.new(1, 0)}),
	})
	Theme.Bind(track, "BackgroundColor3", "Outline")
	self.Track = track

	local fill = Util.Create("Frame", {
		Name = "Fill",
		Size = UDim2.new(0, 0, 1, 0),
		BorderSizePixel = 0,
		Parent = track,
	}, {
		Util.Create("UICorner", {CornerRadius = UDim.new(1, 0)}),
	})
	Theme.Bind(fill, "BackgroundColor3", "Neutral")
	Theme.Gradient(fill)

	local knob = Util.Create("Frame", {
		Name = "Knob",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Size = UDim2.fromOffset(14, 14),
		Position = UDim2.new(0, 0, 0.5, 0),
		BorderSizePixel = 0,
		Parent = track,
	}, {
		Util.Create("UICorner", {CornerRadius = UDim.new(1, 0)}),
	})
	Theme.Bind(knob, "BackgroundColor3", "OnAccent")
	local knobStroke = Util.Create("UIStroke", {
		Thickness = 2,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
		Parent = knob,
	})
	Theme.Bind(knobStroke, "Color", "Accent2")
	self.Fill = fill
	self.Knob = knob

	local function normalize(input)
		local result = Util.Clamp(input, min, max)
		if rounding > 0 then
			result = Util.Clamp(Util.Round(result, rounding), min, max)
		end
		return result
	end

	local value = normalize(config.Default == nil and min or Util.Validate(config.Default, "number", "Slider Default"))
	self.Value = value

	local function render()
		local fraction = (value - min) / (max - min)
		fill.Size = UDim2.new(fraction, 0, 1, 0)
		knob.Position = UDim2.new(fraction, 0, 0.5, 0)
		valueLabel.Text = formatValue(value, suffix)
	end

	local function apply(input, silent)
		local nextValue = normalize(input)
		if nextValue == value then
			return
		end
		value = nextValue
		self.Value = value
		render()
		if not silent then
			self.Changed:Fire(value)
		end
	end

	function self:SetValue(input)
		Util.Validate(input, "number", "SetValue value")
		apply(input, false)
	end

	function self:SetText(text)
		label.Text = Util.Validate(text, "string", "SetText text")
	end

	render()

	local activeInput = nil

	local function updateFromX(x)
		local width = track.AbsoluteSize.X
		if width <= 0 then
			return
		end
		local fraction = Util.Clamp((x - track.AbsolutePosition.X) / width, 0, 1)
		self:SetValue(min + (max - min) * fraction)
	end

	local function samePointer(input, reference)
		if input == reference then
			return true
		end
		return input.UserInputType == Enum.UserInputType.MouseMovement
			and reference.UserInputType == Enum.UserInputType.MouseButton1
	end

	local connections = {}
	table.insert(connections, track.InputBegan:Connect(function(input)
		if activeInput or not Util.IsPointerInput(input) then
			return
		end
		activeInput = input
		updateFromX(input.Position.X)
	end))
	table.insert(connections, UserInputService.InputChanged:Connect(function(input)
		if activeInput and Util.IsMovementInput(input) and samePointer(input, activeInput) then
			updateFromX(input.Position.X)
		end
	end))
	table.insert(connections, UserInputService.InputEnded:Connect(function(input)
		if activeInput and (input == activeInput or input.UserInputType == activeInput.UserInputType) then
			activeInput = nil
		end
	end))

	function self:Destroy()
		for _, connection in ipairs(connections) do
			connection:Disconnect()
		end
		connections = {}
		self.Changed:Destroy()
		frame:Destroy()
	end

	return self
end

return Controls
end
__modules["Core/Drag"] = function(require)
local UserInputService = game:GetService("UserInputService")

local Util = require("Core/Util")

local Drag = {}

function Drag.Clamp(x, y, width, height, viewportWidth, viewportHeight, grabX, grabY)
	return Util.Clamp(x, grabX - width, viewportWidth - grabX),
		Util.Clamp(y, 0, viewportHeight - grabY)
end

function Drag.Attach(handle, maid, callbacks)
	local state

	maid:Give(handle.InputBegan:Connect(function(input)
		if state or not Util.IsPointerInput(input) then
			return
		end
		local originX, originY = callbacks.GetPosition()
		state = {
			Input = input,
			StartX = input.Position.X,
			StartY = input.Position.Y,
			OriginX = originX,
			OriginY = originY,
			Distance = 0,
		}
	end))

	maid:Give(UserInputService.InputChanged:Connect(function(input)
		if not state or not Util.IsMovementInput(input) then
			return
		end
		if input.UserInputType == Enum.UserInputType.Touch and input ~= state.Input then
			return
		end
		local deltaX = input.Position.X - state.StartX
		local deltaY = input.Position.Y - state.StartY
		state.Distance = math.max(state.Distance, math.sqrt(deltaX * deltaX + deltaY * deltaY))
		callbacks.SetPosition(state.OriginX + deltaX, state.OriginY + deltaY)
	end))

	maid:Give(UserInputService.InputEnded:Connect(function(input)
		if not state then
			return
		end
		local sameInput = input == state.Input
			or (state.Input.UserInputType == Enum.UserInputType.MouseButton1
				and input.UserInputType == Enum.UserInputType.MouseButton1)
		if not sameInput then
			return
		end
		local distance = state.Distance
		state = nil
		if callbacks.OnEnd then
			callbacks.OnEnd(distance)
		end
	end))
end

return Drag
end
__modules["Core/Executor"] = function(require)
local Players = game:GetService("Players")

local Executor = {}

local env = getgenv and getgenv() or _G

local function find(...)
	for _, name in ipairs({...}) do
		local value = env[name]
		if type(value) == "function" then
			return value
		end
	end
	return nil
end

Executor.Has = {
	GetHui = find("gethui") ~= nil,
	ProtectGui = (type(env.syn) == "table" and type(env.syn.protect_gui) == "function") or find("protectgui") ~= nil,
	Files = find("writefile") ~= nil and find("readfile") ~= nil and find("isfile") ~= nil,
	Folders = find("makefolder") ~= nil and find("isfolder") ~= nil,
	ListFiles = find("listfiles") ~= nil,
}

function Executor.Protect(gui)
	if type(env.syn) == "table" and type(env.syn.protect_gui) == "function" then
		pcall(env.syn.protect_gui, gui)
		return
	end
	local protect = find("protectgui")
	if protect then
		pcall(protect, gui)
	end
end

function Executor.GetGuiParent()
	local getHui = find("gethui")
	if getHui then
		local ok, hui = pcall(getHui)
		if ok and typeof(hui) == "Instance" then
			return hui
		end
	end
	local ok, coreGui = pcall(function()
		return game:GetService("CoreGui")
	end)
	if ok and coreGui then
		local canWrite = pcall(function()
			local probe = Instance.new("Folder")
			probe.Parent = coreGui
			probe:Destroy()
		end)
		if canWrite then
			return coreGui
		end
	end
	return Players.LocalPlayer:WaitForChild("PlayerGui")
end

function Executor.WriteFile(path, content)
	local write = find("writefile")
	if not write then
		return false, "writefile unavailable"
	end
	return pcall(write, path, content)
end

function Executor.ReadFile(path)
	local read, exists = find("readfile"), find("isfile")
	if not read or not exists then
		return false, "readfile unavailable"
	end
	local okExists, present = pcall(exists, path)
	if not okExists or not present then
		return false, "file not found"
	end
	return pcall(read, path)
end

function Executor.DeleteFile(path)
	local delete, exists = find("delfile"), find("isfile")
	if not delete or not exists then
		return false, "delfile unavailable"
	end
	local okExists, present = pcall(exists, path)
	if not okExists or not present then
		return false, "file not found"
	end
	return pcall(delete, path)
end

function Executor.EnsureFolder(path)
	local make, exists = find("makefolder"), find("isfolder")
	if not make or not exists then
		return false
	end
	local okExists, present = pcall(exists, path)
	if okExists and present then
		return true
	end
	return (pcall(make, path))
end

function Executor.ListFiles(path)
	local list = find("listfiles")
	if not list then
		return {}
	end
	local ok, result = pcall(list, path)
	return ok and result or {}
end

return Executor
end
__modules["Core/Icons"] = function(require)
local Util = require("Core/Util")

local Icons = {}

local DEFAULT_SOURCE = "https://raw.githubusercontent.com/SiriusSoftwareLtd/Rayfield/a0d9da4be077af91f95ed2e6a5a74caf4b665ebf/icons.lua"
local SHEETS = {"48px", "256px"}
local ALIASES = {
	house = "home",
	["chart-bar"] = "bar-chart",
	["chart-line"] = "line-chart",
	["chart-pie"] = "pie-chart",
	["chart-column"] = "bar-chart-2",
}
local DEFAULT_SIZE = 16

local source = DEFAULT_SOURCE
local sheet = nil
local failed = false
local custom = {}
local warned = {}

local function warnOnce(key, message)
	if not warned[key] then
		warned[key] = true
		warn(message)
	end
end

local function validEntry(entry)
	return type(entry) == "table"
		and type(entry[1]) == "number"
		and type(entry[2]) == "table" and type(entry[2][1]) == "number" and type(entry[2][2]) == "number"
		and type(entry[3]) == "table" and type(entry[3][1]) == "number" and type(entry[3][2]) == "number"
end

local function loadSheet()
	if sheet or failed then
		return sheet
	end
	local ok, result = pcall(function()
		local body = game:HttpGet(source)
		local chunk, message = loadstring(body)
		assert(chunk, message)
		local data = chunk()
		assert(type(data) == "table", "the icon set did not return a table")
		for _, key in ipairs(SHEETS) do
			if type(data[key]) == "table" then
				return data[key]
			end
		end
		error("the icon set has no 48px or 256px sheet")
	end)
	if ok then
		sheet = result
	else
		failed = true
		warnOnce("load", "Valeria: could not load the Lucide icon set (" .. tostring(result) .. "). Tabs and notifications are shown without icons.")
	end
	return sheet
end

local function direct(value)
	if type(value) == "number" then
		if value <= 0 or value ~= math.floor(value) then
			return nil
		end
		return {Image = ("rbxassetid://%d"):format(value), RectSize = Vector2.new(0, 0), RectOffset = Vector2.new(0, 0)}
	end
	if value:match("^rbxassetid://%d+$") or value:match("^rbxasset://%S+$") or value:match("^rbxthumb://%S+$") then
		return {Image = value, RectSize = Vector2.new(0, 0), RectOffset = Vector2.new(0, 0)}
	end
	return nil
end

local function describe(name, entry)
	return {
		Name = name,
		Image = ("rbxassetid://%d"):format(math.floor(entry[1])),
		RectSize = Vector2.new(entry[2][1], entry[2][2]),
		RectOffset = Vector2.new(entry[3][1], entry[3][2]),
	}
end

local function normalize(name)
	name = name:lower():gsub("^%s+", ""):gsub("%s+$", "")
	name = name:gsub("^lucide:", "")
	return name
end

function Icons.Check(value, label)
	local kind = type(value)
	if kind ~= "string" and kind ~= "number" then
		error(("Valeria: %s must be a Lucide icon name or an image asset, got %s"):format(label, kind), 3)
	end
	if kind == "string" and value:match("^%s*$") then
		error(("Valeria: %s must not be empty"):format(label), 3)
	end
	return value
end

function Icons.Resolve(value)
	local kind = type(value)
	if kind ~= "string" and kind ~= "number" then
		return nil, "not a string or number"
	end
	local asset = direct(value)
	if asset then
		return asset
	end
	if kind == "number" then
		return nil, "not a valid asset id"
	end
	local name = normalize(value)
	if custom[name] then
		return custom[name]
	end
	local loaded = loadSheet()
	if not loaded then
		return nil, "the Lucide icon set is unavailable"
	end
	local entry = loaded[name]
	if not validEntry(entry) and ALIASES[name] then
		name = ALIASES[name]
		entry = loaded[name]
	end
	if not validEntry(entry) then
		return nil, "unknown Lucide icon"
	end
	return describe(name, entry)
end

function Icons.Has(value)
	return (Icons.Resolve(value)) ~= nil
end

function Icons.Create(parent, value, properties)
	local descriptor, reason = Icons.Resolve(value)
	if not descriptor then
		warnOnce("skip:" .. tostring(value), ("Valeria: icon %q skipped (%s)"):format(tostring(value), reason))
		return nil
	end
	local props = {
		Name = "Icon_" .. (descriptor.Name or "asset"),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Size = UDim2.fromOffset(DEFAULT_SIZE, DEFAULT_SIZE),
		Image = descriptor.Image,
		ImageRectSize = descriptor.RectSize,
		ImageRectOffset = descriptor.RectOffset,
		Parent = parent,
	}
	for key, item in pairs(properties or {}) do
		props[key] = item
	end
	return Util.Create("ImageLabel", props)
end

function Icons.Register(name, value)
	Util.Validate(name, "string", "Icons.Register name")
	local key = name:lower()
	if key == "" then
		error("Valeria: Icons.Register name must not be empty", 2)
	end
	if type(value) == "table" then
		local image = value.Image
		local asset = (type(image) == "string" or type(image) == "number") and direct(image) or nil
		if not asset then
			error("Valeria: Icons.Register Image must be an rbxassetid:// string or an asset id", 2)
		end
		asset.RectSize = value.RectSize == nil and asset.RectSize or Util.Validate(value.RectSize, "Vector2", "Icons.Register RectSize")
		asset.RectOffset = value.RectOffset == nil and asset.RectOffset or Util.Validate(value.RectOffset, "Vector2", "Icons.Register RectOffset")
		asset.Name = key
		custom[key] = asset
		return
	end
	Icons.Check(value, "Icons.Register value")
	local asset = direct(value)
	if not asset then
		error("Valeria: Icons.Register value must be an rbxassetid:// string, an asset id or a table", 2)
	end
	asset.Name = key
	custom[key] = asset
end

function Icons.SetSource(url)
	Util.Validate(url, "string", "Icons.SetSource url")
	if url == "" then
		error("Valeria: Icons.SetSource url must not be empty", 2)
	end
	source = url
	sheet = nil
	failed = false
	warned.load = nil
end

function Icons.List()
	local names = {}
	local loaded = loadSheet()
	if loaded then
		for name, entry in pairs(loaded) do
			if validEntry(entry) then
				table.insert(names, name)
			end
		end
	end
	for name in pairs(custom) do
		table.insert(names, name)
	end
	table.sort(names)
	return names
end

return Icons
end
__modules["Core/Maid"] = function(require)
local Maid = {}
Maid.__index = Maid

function Maid.new()
	return setmetatable({Tasks = {}}, Maid)
end

local function dispose(item)
	local kind = typeof(item)
	if kind == "RBXScriptConnection" then
		item:Disconnect()
	elseif kind == "Instance" then
		item:Destroy()
	elseif kind == "function" then
		item()
	elseif kind == "table" and type(item.Destroy) == "function" then
		item:Destroy()
	end
end

function Maid:Give(item)
	table.insert(self.Tasks, item)
	return item
end

function Maid:Clean()
	local tasks = self.Tasks
	self.Tasks = {}
	for index = #tasks, 1, -1 do
		pcall(dispose, tasks[index])
	end
end

Maid.Destroy = Maid.Clean

return Maid
end
__modules["Core/Signal"] = function(require)
local Util = require("Core/Util")

local Signal = {}
Signal.__index = Signal

local Connection = {}
Connection.__index = Connection

function Connection:Disconnect()
	self.Connected = false
end

function Signal.new()
	return setmetatable({Handlers = {}}, Signal)
end

function Signal:Connect(callback)
	local connection = setmetatable({Connected = true, Callback = callback}, Connection)
	table.insert(self.Handlers, connection)
	return connection
end

function Signal:Fire(...)
	local live = {}
	for _, connection in ipairs(self.Handlers) do
		if connection.Connected then
			table.insert(live, connection)
		end
	end
	self.Handlers = live
	for _, connection in ipairs(Util.Copy(live)) do
		if connection.Connected then
			Util.SafeCall(connection.Callback, ...)
		end
	end
end

function Signal:Destroy()
	for _, connection in ipairs(self.Handlers) do
		connection.Connected = false
	end
	self.Handlers = {}
end

return Signal
end
__modules["Core/Theme"] = function(require)
local UserInputService = game:GetService("UserInputService")

local Tween = require("Core/Tween")
local Util = require("Core/Util")

local Theme = {}

Theme.Presets = {
	Default = {
		Background = Color3.fromRGB(20, 20, 26),
		Surface = Color3.fromRGB(28, 28, 36),
		Element = Color3.fromRGB(36, 36, 46),
		Outline = Color3.fromRGB(56, 56, 70),
		Accent = Color3.fromRGB(150, 110, 255),
		Text = Color3.fromRGB(235, 235, 245),
		TextDim = Color3.fromRGB(150, 150, 168),
		Success = Color3.fromRGB(90, 200, 130),
		Danger = Color3.fromRGB(235, 90, 90),
		Warning = Color3.fromRGB(240, 180, 70),
		OnAccent = Color3.fromRGB(255, 255, 255),
		Accent2 = Color3.fromRGB(190, 90, 230),
		Hover = Color3.fromRGB(46, 46, 58),
		Pressed = Color3.fromRGB(56, 56, 70),
		Neutral = Color3.fromRGB(255, 255, 255),
	},
	Midnight = {
		Background = Color3.fromRGB(10, 12, 20),
		Surface = Color3.fromRGB(16, 20, 32),
		Element = Color3.fromRGB(24, 30, 46),
		Outline = Color3.fromRGB(40, 50, 72),
		Accent = Color3.fromRGB(50, 130, 235),
		Accent2 = Color3.fromRGB(90, 110, 240),
		Hover = Color3.fromRGB(32, 40, 60),
		Pressed = Color3.fromRGB(40, 50, 74),
		Neutral = Color3.fromRGB(255, 255, 255),
		Text = Color3.fromRGB(230, 236, 250),
		TextDim = Color3.fromRGB(130, 145, 175),
		Success = Color3.fromRGB(80, 200, 140),
		Danger = Color3.fromRGB(235, 90, 100),
		Warning = Color3.fromRGB(240, 180, 70),
		OnAccent = Color3.fromRGB(255, 255, 255),
	},
	Rose = {
		Background = Color3.fromRGB(24, 18, 22),
		Surface = Color3.fromRGB(34, 25, 31),
		Element = Color3.fromRGB(44, 33, 40),
		Outline = Color3.fromRGB(66, 50, 60),
		Accent = Color3.fromRGB(220, 80, 135),
		Accent2 = Color3.fromRGB(200, 70, 150),
		Hover = Color3.fromRGB(56, 42, 52),
		Pressed = Color3.fromRGB(68, 51, 63),
		Neutral = Color3.fromRGB(255, 255, 255),
		Text = Color3.fromRGB(245, 235, 240),
		TextDim = Color3.fromRGB(170, 150, 160),
		Success = Color3.fromRGB(90, 200, 130),
		Danger = Color3.fromRGB(235, 90, 90),
		Warning = Color3.fromRGB(240, 180, 70),
		OnAccent = Color3.fromRGB(255, 255, 255),
	},
	Light = {
		Background = Color3.fromRGB(245, 245, 250),
		Surface = Color3.fromRGB(234, 234, 242),
		Element = Color3.fromRGB(222, 222, 233),
		Outline = Color3.fromRGB(198, 198, 212),
		Accent = Color3.fromRGB(120, 80, 230),
		Accent2 = Color3.fromRGB(160, 70, 220),
		Hover = Color3.fromRGB(208, 208, 221),
		Pressed = Color3.fromRGB(196, 196, 211),
		Neutral = Color3.fromRGB(255, 255, 255),
		Text = Color3.fromRGB(28, 28, 38),
		TextDim = Color3.fromRGB(96, 96, 116),
		Success = Color3.fromRGB(24, 130, 70),
		Danger = Color3.fromRGB(210, 60, 60),
		Warning = Color3.fromRGB(160, 100, 0),
		OnAccent = Color3.fromRGB(255, 255, 255),
	},
}

Theme.Name = "Default"
Theme.Colors = Util.Copy(Theme.Presets.Default)

local bindings = {}
local lookup = {}
local pruneLimit = 256

local function apply(binding, animate)
	if binding.Gradient then
		binding.Gradient.Color = ColorSequence.new(Theme.Colors[binding.From], Theme.Colors[binding.To])
		return
	end
	local color = Theme.Colors[binding.Key]
	if not color then
		return
	end
	if animate then
		Tween.Play(binding.Instance, {[binding.Property] = color}, Tween.Fast)
	else
		binding.Instance[binding.Property] = color
	end
end

local function prune()
	local keptBindings, keptLookup = {}, {}
	for _, binding in ipairs(bindings) do
		if binding.Instance.Parent ~= nil then
			table.insert(keptBindings, binding)
			keptLookup[binding.Instance] = keptLookup[binding.Instance] or {}
			if binding.Property then
				keptLookup[binding.Instance][binding.Property] = binding
			else
				keptLookup[binding.Instance].Gradient = binding
			end
		end
	end
	bindings, lookup = keptBindings, keptLookup
	pruneLimit = math.max(256, #keptBindings * 2)
end

function Theme.Bind(instance, property, key, animate)
	if #bindings >= pruneLimit then
		prune()
	end
	local properties = lookup[instance]
	if not properties then
		properties = {}
		lookup[instance] = properties
	end
	local binding = properties[property]
	if binding then
		binding.Key = key
	else
		binding = {Instance = instance, Property = property, Key = key}
		properties[property] = binding
		table.insert(bindings, binding)
	end
	apply(binding, animate == true)
	return instance
end

function Theme.Gradient(instance, from, to)
	local gradient = Util.Create("UIGradient", {Parent = instance})
	local properties = lookup[instance]
	if not properties then
		properties = {}
		lookup[instance] = properties
	end
	properties.Gradient = {Instance = instance, Gradient = gradient, From = from or "Accent", To = to or "Accent2"}
	table.insert(bindings, properties.Gradient)
	apply(properties.Gradient, false)
	return gradient
end

Theme.RowStroke = 0.55

function Theme.Stroke(instance, transparency)
	local stroke = Util.Create("UIStroke", {
		Thickness = 1,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
		Transparency = transparency or 0,
		Parent = instance,
	})
	Theme.Bind(stroke, "Color", "Outline")
	return stroke
end

local pressed = nil
local releaseConnection = nil

local function ensureRelease()
	if releaseConnection then
		return
	end
	releaseConnection = UserInputService.InputEnded:Connect(function()
		if pressed then
			Theme.Bind(pressed.Button, "BackgroundColor3", pressed.Base(), true)
			pressed = nil
		end
	end)
end

function Theme.Interactive(button, base)
	local function resolve()
		return type(base) == "function" and base() or base
	end
	local function set(state)
		Theme.Bind(button, "BackgroundColor3", state == "Base" and resolve() or state, true)
	end
	ensureRelease()
	if not Util.IsMobile() then
		button.MouseEnter:Connect(function()
			set("Hover")
		end)
		button.MouseLeave:Connect(function()
			set("Base")
		end)
	end
	button.InputBegan:Connect(function(input)
		if Util.IsPointerInput(input) then
			set("Pressed")
			pressed = {Button = button, Base = resolve}
		end
	end)
	button.InputEnded:Connect(function(input)
		if Util.IsPointerInput(input) and pressed and pressed.Button == button then
			set("Base")
			pressed = nil
		end
	end)
	return button
end

function Theme.Set(name)
	local preset = Theme.Presets[name]
	if not preset then
		return false
	end
	Theme.Name = name
	Theme.Colors = Util.Copy(preset)
	prune()
	for _, binding in ipairs(bindings) do
		apply(binding, true)
	end
	return true
end

function Theme.List()
	local names = {}
	for name in pairs(Theme.Presets) do
		table.insert(names, name)
	end
	table.sort(names)
	return names
end

function Theme.Register(name, colors)
	local complete = Util.Copy(Theme.Presets.Default)
	for key, color in pairs(colors) do
		complete[key] = color
	end
	Theme.Presets[name] = complete
end

function Theme.Reset()
	if releaseConnection then
		releaseConnection:Disconnect()
		releaseConnection = nil
	end
	pressed = nil
	bindings = {}
	lookup = {}
	pruneLimit = 256
	Theme.Name = "Default"
	Theme.Colors = Util.Copy(Theme.Presets.Default)
end

return Theme
end
__modules["Core/Tween"] = function(require)
local TweenService = game:GetService("TweenService")

local Tween = {}

Tween.Fast = TweenInfo.new(0.15, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
Tween.Normal = TweenInfo.new(0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
Tween.Slow = TweenInfo.new(0.4, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
Tween.Elegant = TweenInfo.new(0.35, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)

function Tween.Play(instance, properties, info)
	local tween = TweenService:Create(instance, info or Tween.Normal, properties)
	tween:Play()
	return tween
end

return Tween
end
__modules["Core/Util"] = function(require)
local UserInputService = game:GetService("UserInputService")

local Util = {}

function Util.Create(className, properties, children)
	local instance = Instance.new(className)
	local parent
	for key, value in pairs(properties or {}) do
		if key == "Parent" then
			parent = value
		else
			instance[key] = value
		end
	end
	for _, child in ipairs(children or {}) do
		child.Parent = instance
	end
	instance.Parent = parent
	return instance
end

function Util.Text(properties)
	if properties.BackgroundTransparency == nil then
		properties.BackgroundTransparency = 1
	end
	properties.BorderSizePixel = 0
	properties.Font = properties.Font or Enum.Font.GothamMedium
	properties.TextSize = properties.TextSize or 14
	return properties
end

function Util.Copy(source)
	local result = {}
	for key, value in pairs(source) do
		result[key] = value
	end
	return result
end

function Util.Clamp(value, min, max)
	return math.max(min, math.min(max, value))
end

function Util.Round(value, step)
	if step == nil or step <= 0 then
		return value
	end
	return math.floor(value / step + 0.5) * step
end

function Util.IsMobile()
	return UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
end

function Util.IsPointerInput(input)
	return input.UserInputType == Enum.UserInputType.MouseButton1
		or input.UserInputType == Enum.UserInputType.Touch
end

function Util.IsMovementInput(input)
	return input.UserInputType == Enum.UserInputType.MouseMovement
		or input.UserInputType == Enum.UserInputType.Touch
end

function Util.GetViewport(gui)
	local size = gui.AbsoluteSize
	if size.X > 0 and size.Y > 0 then
		return size.X, size.Y
	end
	local camera = workspace.CurrentCamera
	if camera and camera.ViewportSize.X > 0 and camera.ViewportSize.Y > 0 then
		return camera.ViewportSize.X, camera.ViewportSize.Y
	end
	return 1280, 720
end

function Util.CheckOptions(options, allowed, label)
	Util.Validate(options, "table", label .. " options")
	for key in pairs(options) do
		if not allowed[key] then
			error(("Valeria: unknown option '%s' for %s"):format(tostring(key), label), 3)
		end
	end
end

function Util.SafeCall(callback, ...)
	local ok, message = xpcall(callback, function(err)
		return debug.traceback(tostring(err), 2)
	end, ...)
	if not ok then
		warn("Valeria: callback error: " .. message)
	end
	return ok
end

function Util.ToHex(color)
	return ("#%02X%02X%02X"):format(
		math.floor(color.R * 255 + 0.5), math.floor(color.G * 255 + 0.5), math.floor(color.B * 255 + 0.5)
	)
end

function Util.FromHex(text)
	if type(text) ~= "string" then
		return nil
	end
	local r, g, b = text:match("^#?(%x%x)(%x%x)(%x%x)$")
	if not r then
		return nil
	end
	return Color3.fromRGB(tonumber(r, 16), tonumber(g, 16), tonumber(b, 16))
end

function Util.Validate(value, expected, label)
	if typeof(value) ~= expected then
		error(("Valeria: %s must be a %s, got %s"):format(label, expected, typeof(value)), 3)
	end
	return value
end

return Util
end
__modules["Elements/Base"] = function(require)
local Util = require("Core/Util")

local Base = {}

function Base.ClaimIndex(registry, index, kind)
	Util.Validate(index, "string", kind .. " index")
	if index == "" then
		error(("Valeria: %s index must not be empty"):format(kind), 3)
	end
	if registry[index] ~= nil then
		error(("Valeria: %s index '%s' already exists"):format(kind, index), 3)
	end
	return registry
end

function Base.ValidateCallback(options, label)
	if options.Callback ~= nil then
		Util.Validate(options.Callback, "function", label .. " Callback")
	end
end

function Base.OnChanged(self, callback)
	Util.Validate(callback, "function", "OnChanged callback")
	return self.Changed:Connect(callback)
end

function Base.Fire(self, value)
	self.Changed:Fire(value)
	if self.Callback then
		Util.SafeCall(self.Callback, value)
	end
end

function Base.Destroy(self, registry, frame)
	if self.Destroyed then
		return
	end
	self.Destroyed = true
	if registry[self.Index] == self then
		registry[self.Index] = nil
	end
	self.Changed:Destroy()
	frame:Destroy()
end

return Base
end
__modules["Elements/Button"] = function(require)
local Theme = require("Core/Theme")
local Util = require("Core/Util")

local Button = {}
Button.__index = Button

local ALLOWED = {Text = true, Callback = true}

function Button.new(groupbox, options)
	groupbox:_CheckAlive()
	Util.CheckOptions(options, ALLOWED, "AddButton")
	local text = Util.Validate(options.Text, "string", "AddButton Text")
	if options.Callback ~= nil then
		Util.Validate(options.Callback, "function", "AddButton Callback")
	end

	local self = setmetatable({}, Button)
	self.Groupbox = groupbox
	self.Callback = options.Callback
	self.Destroyed = false

	self.Frame = Util.Create("TextButton", Util.Text({
		Name = "Button",
		Text = text,
		TextSize = 13,
		AutoButtonColor = false,
		BackgroundTransparency = 0,
		Size = UDim2.new(1, 0, 0, 32),
		LayoutOrder = groupbox:_NextOrder(),
		Parent = groupbox.Container,
	}), {
		Util.Create("UICorner", {CornerRadius = UDim.new(0, 5)}),
	})
	Theme.Bind(self.Frame, "BackgroundColor3", "Element")
	Theme.Stroke(self.Frame, Theme.RowStroke)
	Theme.Bind(self.Frame, "TextColor3", "Text")

	self.Frame.MouseButton1Down:Connect(function()
		Theme.Bind(self.Frame, "BackgroundColor3", "Accent", true)
		Theme.Bind(self.Frame, "TextColor3", "OnAccent", true)
	end)
	local function release()
		Theme.Bind(self.Frame, "BackgroundColor3", "Element", true)
		Theme.Bind(self.Frame, "TextColor3", "Text", true)
	end
	if not Util.IsMobile() then
		self.Frame.MouseEnter:Connect(function()
			Theme.Bind(self.Frame, "BackgroundColor3", "Hover", true)
		end)
	end
	self.Frame.MouseButton1Up:Connect(release)
	self.Frame.MouseLeave:Connect(release)
	self.Frame.Activated:Connect(function()
		if self.Callback then
			Util.SafeCall(self.Callback)
		end
	end)

	groupbox:_Track(self)
	return self
end

function Button:SetText(text)
	self.Frame.Text = Util.Validate(text, "string", "SetText text")
end

function Button:Destroy()
	if self.Destroyed then
		return
	end
	self.Destroyed = true
	self.Frame:Destroy()
end

return Button
end
__modules["Elements/ColorPicker"] = function(require)
local Base = require("Elements/Base")
local Signal = require("Core/Signal")
local Theme = require("Core/Theme")
local Util = require("Core/Util")

local ColorPicker = {}
ColorPicker.__index = ColorPicker
ColorPicker.Type = "ColorPicker"

local ALLOWED = {Text = true, Default = true, Callback = true}
local SWATCHES = {
	Color3.fromRGB(235, 90, 90),
	Color3.fromRGB(235, 160, 90),
	Color3.fromRGB(230, 220, 90),
	Color3.fromRGB(90, 200, 130),
	Color3.fromRGB(90, 180, 235),
	Color3.fromRGB(150, 110, 255),
	Color3.fromRGB(235, 235, 245),
	Color3.fromRGB(60, 60, 72),
}

function ColorPicker.new(groupbox, index, options)
	groupbox:_CheckAlive()
	Util.CheckOptions(options, ALLOWED, "AddColorPicker")
	local valeria = groupbox.Tab.Window.Valeria
	Base.ClaimIndex(valeria.Options, index, "ColorPicker")
	local text = Util.Validate(options.Text, "string", "AddColorPicker Text")
	local default = options.Default == nil and Color3.fromRGB(255, 255, 255)
		or Util.Validate(options.Default, "Color3", "AddColorPicker Default")
	Base.ValidateCallback(options, "AddColorPicker")

	local self = setmetatable({}, ColorPicker)
	self.Groupbox = groupbox
	self.Index = index
	self.Value = default
	self.Callback = options.Callback
	self.Changed = Signal.new()
	self.Destroyed = false

	self.Frame = Util.Create("Frame", {
		Name = "ColorPicker",
		BorderSizePixel = 0,
		Size = UDim2.new(1, 0, 0, 36),
		LayoutOrder = groupbox:_NextOrder(),
		Parent = groupbox.Container,
	}, {
		Util.Create("UICorner", {CornerRadius = UDim.new(0, 5)}),
	})
	Theme.Bind(self.Frame, "BackgroundColor3", "Element")
	Theme.Stroke(self.Frame, Theme.RowStroke)

	self.Label = Util.Create("TextLabel", Util.Text({
		Name = "Text",
		Text = text,
		TextSize = 13,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextTruncate = Enum.TextTruncate.AtEnd,
		Position = UDim2.fromOffset(10, 0),
		Size = UDim2.new(1, -118, 0, 36),
		Parent = self.Frame,
	}))
	Theme.Bind(self.Label, "TextColor3", "Text")

	self.HexLabel = Util.Create("TextLabel", Util.Text({
		Name = "Hex",
		Text = "",
		TextSize = 12,
		TextXAlignment = Enum.TextXAlignment.Right,
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -40, 0, 8),
		Size = UDim2.fromOffset(64, 20),
		Parent = self.Frame,
	}))
	Theme.Bind(self.HexLabel, "TextColor3", "TextDim")

	self.Swatch = Util.Create("TextButton", Util.Text({
		Name = "Swatch",
		Text = "",
		AutoButtonColor = false,
		BackgroundTransparency = 0,
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -6, 0, 6),
		Size = UDim2.fromOffset(24, 24),
		Parent = self.Frame,
	}), {
		Util.Create("UICorner", {CornerRadius = UDim.new(0, 5)}),
	})
	local stroke = Util.Create("UIStroke", {
		Thickness = 1,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
		Parent = self.Swatch,
	})
	Theme.Bind(stroke, "Color", "Outline")
	self.Palette = Util.Create("Frame", {
		Name = "Palette",
		Position = UDim2.fromOffset(8, 36),
		Size = UDim2.new(1, -16, 0, 28),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Visible = false,
		Parent = self.Frame,
	}, {
		Util.Create("UIListLayout", {
			FillDirection = Enum.FillDirection.Horizontal,
			SortOrder = Enum.SortOrder.LayoutOrder,
			Padding = UDim.new(0, 4),
		}),
	})
	for order, color in ipairs(SWATCHES) do
		local tick = Util.Create("TextButton", Util.Text({
			Name = "Color",
			Text = "",
			AutoButtonColor = false,
			BackgroundTransparency = 0,
			BackgroundColor3 = color,
			Size = UDim2.new(1 / #SWATCHES, -4, 0, 24),
			LayoutOrder = order,
			Parent = self.Palette,
		}), {
			Util.Create("UICorner", {CornerRadius = UDim.new(0, 5)}),
		})
		tick.Activated:Connect(function()
			self:SetValue(color)
		end)
	end

	self:_Render()

	self.Swatch.Activated:Connect(function()
		self:SetOpen(not self.Palette.Visible)
	end)

	valeria.Options[index] = self
	groupbox:_Track(self)
	return self
end

function ColorPicker:SetOpen(state)
	if self.Destroyed then
		return
	end
	state = state and true or false
	self.Palette.Visible = state
	self.Frame.Size = UDim2.new(1, 0, 0, state and 72 or 36)
end

function ColorPicker:_Render()
	self.Swatch.BackgroundColor3 = self.Value
	self.HexLabel.Text = Util.ToHex(self.Value)
end

function ColorPicker:SetValue(color, silent)
	if self.Destroyed then
		return
	end
	Util.Validate(color, "Color3", "SetValue value")
	if color == self.Value then
		return
	end
	self.Value = color
	self:_Render()
	if not silent then
		Base.Fire(self, color)
	end
end

function ColorPicker:SetText(text)
	self.Label.Text = Util.Validate(text, "string", "SetText text")
end

function ColorPicker:OnChanged(callback)
	return Base.OnChanged(self, callback)
end

function ColorPicker:Destroy()
	if self.Destroyed then
		return
	end
	Base.Destroy(self, self.Groupbox.Tab.Window.Valeria.Options, self.Frame)
end

return ColorPicker
end
__modules["Elements/Dropdown"] = function(require)
local Base = require("Elements/Base")
local Signal = require("Core/Signal")
local Theme = require("Core/Theme")
local Tween = require("Core/Tween")
local Util = require("Core/Util")

local Dropdown = {}
Dropdown.__index = Dropdown
Dropdown.Type = "Dropdown"

local ALLOWED = {Text = true, Values = true, Default = true, Multi = true, Callback = true}
local ROW_HEIGHT = 32
local OPTION_HEIGHT = 28
local OPTION_GAP = 2
local MAX_ROWS = 6

local function validateValue(value)
	if type(value) ~= "string" and type(value) ~= "number" then
		error("Valeria: Dropdown values must be strings or numbers", 3)
	end
	return value
end

function Dropdown.new(groupbox, index, options)
	groupbox:_CheckAlive()
	Util.CheckOptions(options, ALLOWED, "AddDropdown")
	local valeria = groupbox.Tab.Window.Valeria
	Base.ClaimIndex(valeria.Options, index, "Dropdown")
	local text = Util.Validate(options.Text, "string", "AddDropdown Text")
	Util.Validate(options.Values, "table", "AddDropdown Values")
	local multi = false
	if options.Multi ~= nil then
		multi = Util.Validate(options.Multi, "boolean", "AddDropdown Multi")
	end
	Base.ValidateCallback(options, "AddDropdown")

	local self = setmetatable({}, Dropdown)
	self.Groupbox = groupbox
	self.Index = index
	self.Values = {}
	self.Selected = {}
	self.Multi = multi
	self.Open = false
	self.Callback = options.Callback
	self.Changed = Signal.new()
	self.Destroyed = false
	self.Rows = {}

	self.Frame = Util.Create("Frame", {
		Name = "Dropdown",
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Size = UDim2.new(1, 0, 0, ROW_HEIGHT),
		AutomaticSize = Enum.AutomaticSize.Y,
		LayoutOrder = groupbox:_NextOrder(),
		Parent = groupbox.Container,
	})

	self.Button = Util.Create("TextButton", Util.Text({
		Name = "Button",
		Text = "",
		AutoButtonColor = false,
		BackgroundTransparency = 0,
		Size = UDim2.new(1, 0, 0, ROW_HEIGHT),
		Parent = self.Frame,
	}), {
		Util.Create("UICorner", {CornerRadius = UDim.new(0, 5)}),
	})
	Theme.Bind(self.Button, "BackgroundColor3", "Element")
	Theme.Stroke(self.Button, Theme.RowStroke)
	Theme.Interactive(self.Button, "Element")

	self.Label = Util.Create("TextLabel", Util.Text({
		Name = "Text",
		Text = text,
		TextSize = 13,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextTruncate = Enum.TextTruncate.AtEnd,
		Position = UDim2.fromOffset(10, 0),
		Size = UDim2.new(1, -64, 1, 0),
		Parent = self.Button,
	}))
	Theme.Bind(self.Label, "TextColor3", "Text")

	self.ValueLabel = Util.Create("TextLabel", Util.Text({
		Name = "Value",
		Text = "",
		TextSize = 12,
		TextXAlignment = Enum.TextXAlignment.Right,
		TextTruncate = Enum.TextTruncate.AtEnd,
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -24, 0.5, 0),
		Size = UDim2.new(0.45, 0, 1, 0),
		Parent = self.Button,
	}))
	Theme.Bind(self.ValueLabel, "TextColor3", "TextDim")

	self.Arrow = Util.Create("TextLabel", Util.Text({
		Name = "Arrow",
		Text = "\u{25BE}",
		TextSize = 12,
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -8, 0.5, 0),
		Size = UDim2.fromOffset(14, 14),
		Parent = self.Button,
	}))
	Theme.Bind(self.Arrow, "TextColor3", "TextDim")

	self.List = Util.Create("ScrollingFrame", {
		Name = "List",
		Position = UDim2.fromOffset(0, ROW_HEIGHT + 2),
		Size = UDim2.new(1, 0, 0, 0),
		CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		ScrollingDirection = Enum.ScrollingDirection.Y,
		ScrollBarThickness = 3,
		BorderSizePixel = 0,
		Visible = false,
		Parent = self.Frame,
	}, {
		Util.Create("UICorner", {CornerRadius = UDim.new(0, 5)}),
		Util.Create("UIListLayout", {
			SortOrder = Enum.SortOrder.LayoutOrder,
			Padding = UDim.new(0, OPTION_GAP),
		}),
		Util.Create("UIPadding", {
			PaddingTop = UDim.new(0, 4),
			PaddingBottom = UDim.new(0, 4),
			PaddingLeft = UDim.new(0, 4),
			PaddingRight = UDim.new(0, 4),
		}),
	})
	Theme.Bind(self.List, "BackgroundColor3", "Surface")
	Theme.Bind(self.List, "ScrollBarImageColor3", "Accent")
	local listStroke = Util.Create("UIStroke", {
		Thickness = 1,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
		Parent = self.List,
	})
	Theme.Bind(listStroke, "Color", "Outline")

	self.Button.Activated:Connect(function()
		self:SetOpen(not self.Open)
	end)

	self:_SetValues(options.Values)
	if options.Default ~= nil then
		self:_Apply(options.Default)
	end
	self:_UpdateText()

	valeria.Options[index] = self
	groupbox:_Track(self)
	return self
end

function Dropdown:_UpdateText()
	local labels = {}
	for _, value in ipairs(self.Values) do
		if self.Selected[value] then
			table.insert(labels, tostring(value))
		end
	end
	self.ValueLabel.Text = table.concat(labels, ", ")
	self.Value = self:GetValue()
end

function Dropdown:_RebuildList()
	for _, row in ipairs(self.Rows) do
		row:Destroy()
	end
	self.Rows = {}
	local visible = math.min(#self.Values, MAX_ROWS)
	self.List.Size = UDim2.new(1, 0, 0, 8 + visible * OPTION_HEIGHT + math.max(visible - 1, 0) * OPTION_GAP)
	for order, value in ipairs(self.Values) do
		local row = Util.Create("TextButton", Util.Text({
			Name = tostring(value),
			Text = tostring(value),
			TextSize = 13,
			AutoButtonColor = false,
			BackgroundTransparency = self.Selected[value] and 0 or 1,
			TextTruncate = Enum.TextTruncate.AtEnd,
			TextXAlignment = Enum.TextXAlignment.Left,
			Size = UDim2.new(1, 0, 0, OPTION_HEIGHT),
			LayoutOrder = order,
			Parent = self.List,
		}), {
			Util.Create("UICorner", {CornerRadius = UDim.new(0, 4)}),
			Util.Create("UIPadding", {PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8)}),
		})
		Theme.Bind(row, "BackgroundColor3", "Accent")
		Theme.Bind(row, "TextColor3", self.Selected[value] and "OnAccent" or "TextDim")
		if not self.Selected[value] then
			row.MouseEnter:Connect(function()
				row.BackgroundTransparency = 0
				Theme.Bind(row, "BackgroundColor3", "Hover", true)
			end)
			row.MouseLeave:Connect(function()
				row.BackgroundTransparency = 1
			end)
		end
		row.Activated:Connect(function()
			self:_Click(value)
		end)
		table.insert(self.Rows, row)
	end
end

function Dropdown:_Click(value)
	if self.Destroyed then
		return
	end
	if self.Multi then
		self:SetValue(self:_Toggled(value))
	else
		self:SetValue(value)
		self:SetOpen(false)
	end
end

function Dropdown:_Toggled(value)
	local result = {}
	for _, item in ipairs(self.Values) do
		if self.Selected[item] then
			result[item] = true
		end
	end
	result[value] = not result[value] or nil
	return result
end

function Dropdown:_Apply(value)
	self.Selected = {}
	if self.Multi then
		for _, item in ipairs(self.Values) do
			if value[item] then
				self.Selected[item] = true
			end
		end
	else
		self.Selected[value] = true
	end
end

function Dropdown:_IsSame(value)
	if self.Multi then
		for _, item in ipairs(self.Values) do
			if (self.Selected[item] == true) ~= (value[item] == true) then
				return false
			end
		end
		return true
	end
	for _, item in ipairs(self.Values) do
		if (self.Selected[item] == true) ~= (item == value) then
			return false
		end
	end
	return true
end

function Dropdown:_SetValues(values)
	self.Values = {}
	for _, value in ipairs(values) do
		table.insert(self.Values, validateValue(value))
	end
	local previous = self.Selected
	self.Selected = {}
	for _, value in ipairs(self.Values) do
		if previous[value] then
			self.Selected[value] = true
		end
	end
	self:_RebuildList()
end

function Dropdown:_ValidateValue(value)
	if self.Multi then
		Util.Validate(value, "table", "SetValue value")
		return
	end
	for _, item in ipairs(self.Values) do
		if item == value then
			return
		end
	end
	error(("Valeria: Dropdown value '%s' is not in Values"):format(tostring(value)), 3)
end

function Dropdown:SetValues(values)
	if self.Destroyed then
		return
	end
	Util.Validate(values, "table", "SetValues values")
	self:_SetValues(values)
	self:_UpdateText()
end

function Dropdown:GetValue()
	if not self.Multi then
		for _, value in ipairs(self.Values) do
			if self.Selected[value] then
				return value
			end
		end
		return nil
	end
	local result = {}
	for _, value in ipairs(self.Values) do
		if self.Selected[value] then
			result[value] = true
		end
	end
	return result
end

function Dropdown:SetValue(value, silent)
	if self.Destroyed then
		return
	end
	self:_ValidateValue(value)
	if self:_IsSame(value) then
		return
	end
	self:_Apply(value)
	self:_UpdateText()
	self:_RebuildList()
	if not silent then
		Base.Fire(self, self:GetValue())
	end
end

function Dropdown:SetOpen(state)
	state = state and true or false
	if self.Destroyed or state == self.Open then
		return
	end
	self.Open = state
	self.List.Visible = state
	self.Arrow.Text = state and "\u{25B4}" or "\u{25BE}"
	if state then
		self:_RebuildList()
		local target = self.List.Size
		self.List.Size = UDim2.new(1, 0, 0, 0)
		Tween.Play(self.List, {Size = target}, Tween.Fast)
	end
end

function Dropdown:SetText(text)
	self.Label.Text = Util.Validate(text, "string", "SetText text")
end

function Dropdown:OnChanged(callback)
	return Base.OnChanged(self, callback)
end

function Dropdown:Destroy()
	if self.Destroyed then
		return
	end
	Base.Destroy(self, self.Groupbox.Tab.Window.Valeria.Options, self.Frame)
end

return Dropdown
end
__modules["Elements/Input"] = function(require)
local Base = require("Elements/Base")
local Signal = require("Core/Signal")
local Theme = require("Core/Theme")
local Util = require("Core/Util")

local Input = {}
Input.__index = Input
Input.Type = "Input"

local ALLOWED = {Text = true, Default = true, Placeholder = true, Callback = true}

function Input.new(groupbox, index, options)
	groupbox:_CheckAlive()
	Util.CheckOptions(options, ALLOWED, "AddInput")
	local valeria = groupbox.Tab.Window.Valeria
	Base.ClaimIndex(valeria.Options, index, "Input")
	local text = Util.Validate(options.Text, "string", "AddInput Text")
	local default = options.Default == nil and "" or Util.Validate(options.Default, "string", "AddInput Default")
	local placeholder = options.Placeholder == nil and "" or Util.Validate(options.Placeholder, "string", "AddInput Placeholder")
	Base.ValidateCallback(options, "AddInput")

	local self = setmetatable({}, Input)
	self.Groupbox = groupbox
	self.Index = index
	self.Value = default
	self.Callback = options.Callback
	self.Changed = Signal.new()
	self.Destroyed = false

	self.Frame = Util.Create("Frame", {
		Name = "Input",
		BorderSizePixel = 0,
		Size = UDim2.new(1, 0, 0, 36),
		LayoutOrder = groupbox:_NextOrder(),
		Parent = groupbox.Container,
	}, {
		Util.Create("UICorner", {CornerRadius = UDim.new(0, 5)}),
	})
	Theme.Bind(self.Frame, "BackgroundColor3", "Element")
	Theme.Stroke(self.Frame, Theme.RowStroke)

	self.TitleLabel = Util.Create("TextLabel", Util.Text({
		Name = "Text",
		Text = text,
		TextSize = 13,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextTruncate = Enum.TextTruncate.AtEnd,
		Position = UDim2.fromOffset(10, 0),
		Size = UDim2.new(0.4, -10, 1, 0),
		Parent = self.Frame,
	}))
	Theme.Bind(self.TitleLabel, "TextColor3", "Text")

	self.FrameBG = Util.Create("Frame", {
		Name = "Box",
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -4, 0.5, 0),
		Size = UDim2.new(0.6, -4, 0, 28),
		BorderSizePixel = 0,
		Parent = self.Frame,
	}, {
		Util.Create("UICorner", {CornerRadius = UDim.new(0, 5)}),
	})
	Theme.Bind(self.FrameBG, "BackgroundColor3", "Surface")
	local stroke = Util.Create("UIStroke", {
		Thickness = 1,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
		Parent = self.FrameBG,
	})
	Theme.Bind(stroke, "Color", "Outline")

	self.TextBox = Util.Create("TextBox", {
		Name = "TextBox",
		Text = default,
		PlaceholderText = placeholder,
		Font = Enum.Font.GothamMedium,
		TextSize = 13,
		TextXAlignment = Enum.TextXAlignment.Left,
		ClearTextOnFocus = false,
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Size = UDim2.new(1, 0, 1, 0),
		ClipsDescendants = true,
		Parent = self.FrameBG,
	}, {
		Util.Create("UIPadding", {PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8)}),
	})
	Theme.Bind(self.TextBox, "TextColor3", "Text")
	Theme.Bind(self.TextBox, "PlaceholderColor3", "TextDim")

	self.TextBox.FocusLost:Connect(function()
		self:SetValue(self.TextBox.Text)
	end)

	valeria.Options[index] = self
	groupbox:_Track(self)
	return self
end

function Input:SetValue(text, silent)
	if self.Destroyed then
		return
	end
	Util.Validate(text, "string", "SetValue value")
	if text == self.Value then
		return
	end
	self.Value = text
	self.TextBox.Text = text
	if not silent then
		self.Changed:Fire(text)
		if self.Callback then
			Util.SafeCall(self.Callback, text)
		end
	end
end

function Input:SetText(text)
	self.TitleLabel.Text = Util.Validate(text, "string", "SetText text")
end

function Input:SetPlaceholder(text)
	self.TextBox.PlaceholderText = Util.Validate(text, "string", "SetPlaceholder text")
end

function Input:OnChanged(callback)
	return Base.OnChanged(self, callback)
end

function Input:Destroy()
	if self.Destroyed then
		return
	end
	Base.Destroy(self, self.Groupbox.Tab.Window.Valeria.Options, self.Frame)
end

return Input
end
__modules["Elements/Keybind"] = function(require)
local UserInputService = game:GetService("UserInputService")

local Base = require("Elements/Base")
local Signal = require("Core/Signal")
local Theme = require("Core/Theme")
local Util = require("Core/Util")

local Keybind = {}
Keybind.__index = Keybind
Keybind.Type = "Keybind"

local ALLOWED = {Text = true, Default = true, Mode = true, Callback = true}

function Keybind.new(groupbox, index, options)
	groupbox:_CheckAlive()
	Util.CheckOptions(options, ALLOWED, "AddKeybind")
	local valeria = groupbox.Tab.Window.Valeria
	Base.ClaimIndex(valeria.Options, index, "Keybind")
	local text = Util.Validate(options.Text, "string", "AddKeybind Text")
	local mode = options.Mode == nil and "Toggle" or options.Mode
	if mode ~= "Toggle" and mode ~= "Hold" then
		error(("Valeria: AddKeybind Mode must be \"Toggle\" or \"Hold\", got %s"):format(tostring(mode)), 3)
	end
	local default = options.Default == nil and Enum.KeyCode.RightShift
		or Util.Validate(options.Default, "EnumItem", "AddKeybind Default")
	Base.ValidateCallback(options, "AddKeybind")

	local self = setmetatable({}, Keybind)
	self.Groupbox = groupbox
	self.Index = index
	self.Mode = mode
	self.Key = default
	self.Value = false
	self.Listening = false
	self.Callback = options.Callback
	self.Changed = Signal.new()
	self.KeyChanged = Signal.new()
	self.Destroyed = false

	self.Frame = Util.Create("Frame", {
		Name = "Keybind",
		BorderSizePixel = 0,
		Size = UDim2.new(1, 0, 0, 36),
		LayoutOrder = groupbox:_NextOrder(),
		Parent = groupbox.Container,
	}, {
		Util.Create("UICorner", {CornerRadius = UDim.new(0, 5)}),
	})
	Theme.Bind(self.Frame, "BackgroundColor3", "Element")
	Theme.Stroke(self.Frame, Theme.RowStroke)

	self.Label = Util.Create("TextLabel", Util.Text({
		Name = "Text",
		Text = text,
		TextSize = 13,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextTruncate = Enum.TextTruncate.AtEnd,
		Position = UDim2.fromOffset(10, 0),
		Size = UDim2.new(1, -96, 1, 0),
		Parent = self.Frame,
	}))
	Theme.Bind(self.Label, "TextColor3", "Text")

	self.Button = Util.Create("TextButton", Util.Text({
		Name = "Button",
		Text = "",
		TextSize = 12,
		AutoButtonColor = false,
		BackgroundTransparency = 0,
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -4, 0.5, 0),
		Size = UDim2.fromOffset(76, 28),
		Parent = self.Frame,
	}), {
		Util.Create("UICorner", {CornerRadius = UDim.new(0, 5)}),
	})
	Theme.Bind(self.Button, "BackgroundColor3", "Surface")
	Theme.Interactive(self.Button, function()
		return self.Listening and "Accent" or "Surface"
	end)
	Theme.Bind(self.Button, "TextColor3", "TextDim")

	self:_UpdateKeyText()

	self.Button.Activated:Connect(function()
		self:StartListening(not self.Listening)
	end)

	self.Connections = {}
	table.insert(self.Connections, UserInputService.InputBegan:Connect(function(input, processed)
		if processed then
			return
		end
		if self.Listening then
			if input.UserInputType == Enum.UserInputType.Keyboard then
				self:SetKey(input.KeyCode)
				self:StartListening(false)
			end
			return
		end
		if input.KeyCode ~= Enum.KeyCode.Unknown and input.KeyCode == self.Key then
			self:_Press()
		end
	end))
	table.insert(self.Connections, UserInputService.InputEnded:Connect(function(input)
		if not self.Listening and input.KeyCode == self.Key and self.Value then
			self:_Release()
		end
	end))

	valeria.Options[index] = self
	groupbox:_Track(self)
	return self
end

function Keybind:_UpdateKeyText()
	if self.Listening then
		self.Button.Text = "..."
	else
		self.Button.Text = self.Key.Name
	end
end

function Keybind:StartListening(state)
	state = state and true or false
	if self.Destroyed or state == self.Listening then
		return
	end
	self.Listening = state
	self:_UpdateKeyText()
	Theme.Bind(self.Button, "BackgroundColor3", state and "Accent" or "Surface", true)
	Theme.Bind(self.Button, "TextColor3", state and "OnAccent" or "TextDim", true)
end

function Keybind:SetKey(key)
	if self.Destroyed then
		return
	end
	Util.Validate(key, "EnumItem", "SetKey key")
	if key == self.Key then
		return
	end
	self.Key = key
	self:_UpdateKeyText()
	self.KeyChanged:Fire(key)
end

function Keybind:_Press()
	if self.Mode == "Hold" then
		if self.Value then
			return
		end
		self.Value = true
		self.Changed:Fire(true)
		if self.Callback then
			Util.SafeCall(self.Callback, true)
		end
	else
		self:SetValue(not self.Value)
	end
end

function Keybind:_Release()
	if self.Mode == "Hold" and self.Value then
		self.Value = false
		self.Changed:Fire(false)
		if self.Callback then
			Util.SafeCall(self.Callback, false)
		end
	end
end

function Keybind:SetValue(value)
	if self.Destroyed then
		return
	end
	Util.Validate(value, "boolean", "SetValue value")
	if value == self.Value then
		return
	end
	self.Value = value
	self.Changed:Fire(value)
	if self.Callback then
		Util.SafeCall(self.Callback, value)
	end
end

function Keybind:SetText(text)
	self.Label.Text = Util.Validate(text, "string", "SetText text")
end

function Keybind:OnChanged(callback)
	return Base.OnChanged(self, callback)
end

function Keybind:OnKeyChanged(callback)
	Util.Validate(callback, "function", "OnKeyChanged callback")
	return self.KeyChanged:Connect(callback)
end

function Keybind:Destroy()
	if self.Destroyed then
		return
	end
	for _, connection in ipairs(self.Connections) do
		connection:Disconnect()
	end
	self.Connections = {}
	self.KeyChanged:Destroy()
	Base.Destroy(self, self.Groupbox.Tab.Window.Valeria.Options, self.Frame)
end

return Keybind
end
__modules["Elements/Label"] = function(require)
local Theme = require("Core/Theme")
local Util = require("Core/Util")

local Label = {}
Label.__index = Label

function Label.new(groupbox, text)
	groupbox:_CheckAlive()
	Util.Validate(text, "string", "AddLabel text")

	local self = setmetatable({}, Label)
	self.Groupbox = groupbox
	self.Destroyed = false
	self.Frame = Util.Create("TextLabel", Util.Text({
		Name = "Label",
		Text = text,
		TextSize = 13,
		TextWrapped = true,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextYAlignment = Enum.TextYAlignment.Top,
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		LayoutOrder = groupbox:_NextOrder(),
		Parent = groupbox.Container,
	}))
	Theme.Bind(self.Frame, "TextColor3", "TextDim")
	groupbox:_Track(self)
	return self
end

function Label:SetText(text)
	self.Frame.Text = Util.Validate(text, "string", "SetText text")
end

function Label:Destroy()
	if self.Destroyed then
		return
	end
	self.Destroyed = true
	self.Frame:Destroy()
end

return Label
end
__modules["Elements/Slider"] = function(require)
local Base = require("Elements/Base")
local Controls = require("Core/Controls")
local Signal = require("Core/Signal")
local Util = require("Core/Util")

local Slider = {}
Slider.__index = Slider
Slider.Type = "Slider"

local ALLOWED = {
	Text = true,
	Min = true,
	Max = true,
	Default = true,
	Rounding = true,
	Suffix = true,
	Callback = true,
}

function Slider.new(groupbox, index, options)
	groupbox:_CheckAlive()
	Util.CheckOptions(options, ALLOWED, "AddSlider")
	local valeria = groupbox.Tab.Window.Valeria
	Base.ClaimIndex(valeria.Options, index, "Slider")
	local text = Util.Validate(options.Text, "string", "AddSlider Text")
	Base.ValidateCallback(options, "AddSlider")

	if options.Min == nil or options.Max == nil then
		error("Valeria: AddSlider requires Min and Max", 3)
	end

	local control = Controls.Slider(groupbox.Container, groupbox:_NextOrder(), {
		Text = text,
		Min = options.Min,
		Max = options.Max,
		Default = options.Default,
		Rounding = options.Rounding,
		Suffix = options.Suffix,
	})

	local self = setmetatable({}, Slider)
	self.Groupbox = groupbox
	self.Index = index
	self.Frame = control.Frame
	self.Control = control
	self.Callback = options.Callback
	self.Changed = Signal.new()
	self.Destroyed = false
	self.Value = control.Value

	control.Changed:Connect(function(value)
		if self.Destroyed then
			return
		end
		self.Value = value
		Base.Fire(self, value)
	end)

	valeria.Options[index] = self
	groupbox:_Track(self)
	return self
end

function Slider:SetValue(value)
	if self.Destroyed then
		return
	end
	self.Control:SetValue(value)
end

function Slider:SetText(text)
	if self.Destroyed then
		return
	end
	self.Control:SetText(text)
end

function Slider:OnChanged(callback)
	return Base.OnChanged(self, callback)
end

function Slider:Destroy()
	if self.Destroyed then
		return
	end
	local valeria = self.Groupbox.Tab.Window.Valeria
	Base.Destroy(self, valeria.Options, self.Frame)
	self.Control:Destroy()
end

return Slider
end
__modules["Elements/Toggle"] = function(require)
local Signal = require("Core/Signal")
local Theme = require("Core/Theme")
local Tween = require("Core/Tween")
local Util = require("Core/Util")

local Toggle = {}
Toggle.__index = Toggle
Toggle.Type = "Toggle"

local ALLOWED = {Text = true, Default = true, Callback = true}
local KNOB_OFF = UDim2.new(0, 3, 0.5, 0)
local KNOB_ON = UDim2.new(0, 21, 0.5, 0)

function Toggle.new(groupbox, index, options)
	groupbox:_CheckAlive()
	Util.Validate(index, "string", "AddToggle index")
	if index == "" then
		error("Valeria: AddToggle index must not be empty", 3)
	end
	Util.CheckOptions(options, ALLOWED, "AddToggle")
	local text = Util.Validate(options.Text, "string", "AddToggle Text")
	local default = false
	if options.Default ~= nil then
		default = Util.Validate(options.Default, "boolean", "AddToggle Default")
	end
	if options.Callback ~= nil then
		Util.Validate(options.Callback, "function", "AddToggle Callback")
	end
	local valeria = groupbox.Tab.Window.Valeria
	if valeria.Toggles[index] ~= nil then
		error(("Valeria: toggle index '%s' already exists"):format(index), 3)
	end

	local self = setmetatable({}, Toggle)
	self.Groupbox = groupbox
	self.Index = index
	self.Value = default
	self.Callback = options.Callback
	self.Changed = Signal.new()
	self.Destroyed = false

	self.Row = Util.Create("TextButton", Util.Text({
		Name = "Toggle",
		Text = "",
		AutoButtonColor = false,
		BackgroundTransparency = 0,
		Size = UDim2.new(1, 0, 0, 32),
		LayoutOrder = groupbox:_NextOrder(),
		Parent = groupbox.Container,
	}), {
		Util.Create("UICorner", {CornerRadius = UDim.new(0, 5)}),
	})
	Theme.Bind(self.Row, "BackgroundColor3", "Element")
	Theme.Stroke(self.Row, Theme.RowStroke)

	self.Label = Util.Create("TextLabel", Util.Text({
		Name = "Text",
		Text = text,
		TextSize = 13,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextTruncate = Enum.TextTruncate.AtEnd,
		Position = UDim2.fromOffset(10, 0),
		Size = UDim2.new(1, -62, 1, 0),
		Parent = self.Row,
	}))
	Theme.Bind(self.Label, "TextColor3", "Text")

	self.Track = Util.Create("Frame", {
		Name = "Track",
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -10, 0.5, 0),
		Size = UDim2.fromOffset(36, 18),
		BorderSizePixel = 0,
		Parent = self.Row,
	}, {
		Util.Create("UICorner", {CornerRadius = UDim.new(1, 0)}),
	})

	self.Knob = Util.Create("Frame", {
		Name = "Knob",
		AnchorPoint = Vector2.new(0, 0.5),
		Size = UDim2.fromOffset(12, 12),
		BorderSizePixel = 0,
		Parent = self.Track,
	}, {
		Util.Create("UICorner", {CornerRadius = UDim.new(1, 0)}),
	})
	Theme.Bind(self.Knob, "BackgroundColor3", "OnAccent")
	self.Gradient = Theme.Gradient(self.Track)
	Theme.Interactive(self.Row, "Element")

	self:_Render(false)

	self.Row.Activated:Connect(function()
		self:SetValue(not self.Value)
	end)

	valeria.Toggles[index] = self
	groupbox:_Track(self)
	return self
end

function Toggle:_Render(animate)
	local target = self.Value and KNOB_ON or KNOB_OFF
	if animate then
		Tween.Play(self.Knob, {Position = target}, Tween.Fast)
	else
		self.Knob.Position = target
	end
	self.Gradient.Enabled = self.Value
	Theme.Bind(self.Track, "BackgroundColor3", self.Value and "Neutral" or "Outline", animate)
end

function Toggle:SetValue(value)
	if self.Destroyed then
		return
	end
	Util.Validate(value, "boolean", "SetValue value")
	if value == self.Value then
		return
	end
	self.Value = value
	self:_Render(true)
	self.Changed:Fire(value)
	if self.Callback then
		Util.SafeCall(self.Callback, value)
	end
end

function Toggle:OnChanged(callback)
	Util.Validate(callback, "function", "OnChanged callback")
	return self.Changed:Connect(callback)
end

function Toggle:SetText(text)
	self.Label.Text = Util.Validate(text, "string", "SetText text")
end

function Toggle:Destroy()
	if self.Destroyed then
		return
	end
	self.Destroyed = true
	local toggles = self.Groupbox.Tab.Window.Valeria.Toggles
	if toggles[self.Index] == self then
		toggles[self.Index] = nil
	end
	self.Changed:Destroy()
	self.Row:Destroy()
end

return Toggle
end
__modules["Main"] = function(require)
local Config = require("Core/Config")
local Executor = require("Core/Executor")
local Icons = require("Core/Icons")
local Maid = require("Core/Maid")
local Notify = require("Components/Notify")
local Theme = require("Core/Theme")
local Util = require("Core/Util")
local Window = require("Components/Window")

local env = getgenv and getgenv() or _G

if type(env.Valeria) == "table" and type(env.Valeria.Unload) == "function" then
	pcall(env.Valeria.Unload, env.Valeria)
end

local Valeria = {
	Version = "0.10.2",
	Options = {},
	Toggles = {},
	Windows = {},
	Notifications = {},
	NotifyOrder = 0,
	ConfigFolder = "Valeria",
	Theme = Theme,
	Icons = Icons,
	Executor = Executor,
	Util = Util,
	Maid = Maid.new(),
	Unloaded = false,
}

Valeria.Gui = Util.Create("ScreenGui", {
	Name = "Valeria",
	ResetOnSpawn = false,
	IgnoreGuiInset = false,
	DisplayOrder = 999,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
})
Executor.Protect(Valeria.Gui)
Valeria.Gui.Parent = Executor.GetGuiParent()
Valeria.Maid:Give(Valeria.Gui)
Valeria.NotifyHolder = Notify.Holder(Valeria)

function Valeria:CreateWindow(config)
	if self.Unloaded then
		error("Valeria: CreateWindow called after Unload", 2)
	end
	return Window.new(self, config or {})
end

function Valeria:Notify(options)
	if self.Unloaded then
		error("Valeria: Notify called after Unload", 2)
	end
	return Notify.new(self, options)
end

function Valeria:SetConfigFolder(name)
	if not Config.ValidName(name) then
		error("Valeria: SetConfigFolder name may only contain letters, digits, spaces, '_' and '-'", 2)
	end
	self.ConfigFolder = name
end

function Valeria:SaveConfig(name)
	return Config.Save(self, name)
end

function Valeria:LoadConfig(name)
	return Config.Load(self, name)
end

function Valeria:DeleteConfig(name)
	return Config.Delete(self, name)
end

function Valeria:ListConfigs()
	return Config.List(self)
end

function Valeria:Unload()
	if self.Unloaded then
		return
	end
	self.Unloaded = true
	for _, notification in ipairs(Util.Copy(self.Notifications)) do
		notification:Dismiss()
	end
	self.Maid:Clean()
	Theme.Reset()
	if env.Valeria == self then
		env.Valeria = nil
	end
end

env.Valeria = Valeria

return Valeria
end
return __require("Main")
