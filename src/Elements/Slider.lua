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
