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
