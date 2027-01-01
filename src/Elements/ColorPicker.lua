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
