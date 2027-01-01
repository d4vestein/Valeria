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
