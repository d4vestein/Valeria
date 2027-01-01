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
