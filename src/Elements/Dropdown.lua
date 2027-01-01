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
