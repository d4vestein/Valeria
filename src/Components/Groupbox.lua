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
