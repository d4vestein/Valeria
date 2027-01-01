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
