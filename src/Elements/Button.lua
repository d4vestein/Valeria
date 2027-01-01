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
