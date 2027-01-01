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
