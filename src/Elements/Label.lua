local Theme = require("Core/Theme")
local Util = require("Core/Util")

local Label = {}
Label.__index = Label

function Label.new(groupbox, text)
	groupbox:_CheckAlive()
	Util.Validate(text, "string", "AddLabel text")

	local self = setmetatable({}, Label)
	self.Groupbox = groupbox
	self.Destroyed = false
	self.Frame = Util.Create("TextLabel", Util.Text({
		Name = "Label",
		Text = text,
		TextSize = 13,
		TextWrapped = true,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextYAlignment = Enum.TextYAlignment.Top,
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		LayoutOrder = groupbox:_NextOrder(),
		Parent = groupbox.Container,
	}))
	Theme.Bind(self.Frame, "TextColor3", "TextDim")
	groupbox:_Track(self)
	return self
end

function Label:SetText(text)
	self.Frame.Text = Util.Validate(text, "string", "SetText text")
end

function Label:Destroy()
	if self.Destroyed then
		return
	end
	self.Destroyed = true
	self.Frame:Destroy()
end

return Label
