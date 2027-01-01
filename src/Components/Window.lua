local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")

local Drag = require("Core/Drag")
local Icons = require("Core/Icons")
local Maid = require("Core/Maid")
local Tab = require("Components/Tab")
local Theme = require("Core/Theme")
local Tween = require("Core/Tween")
local Util = require("Core/Util")

local Window = {}
Window.__index = Window

local TOPBAR_HEIGHT = 38
local CORNER = 8
local SIDEBAR_WIDTH = 140
local CARD_HEIGHT = 44
local CARD_MARGIN = 6
local STRIP_HEIGHT = 36
local COMPACT_WIDTH = 480
local WINDOW_GRAB = 80
local BUTTON_SIZE = 44
local TAP_THRESHOLD = 8
local MAX_WIDTH_RATIO = 0.92
local MAX_HEIGHT_RATIO = 0.85
local STACK_WIDTH = 380
local DEFAULT_SIZE = Vector2.new(560, 380)
local MOBILE_SCALE = 0.85
local MIN_SCALE = 0.5
local MAX_SCALE = 1.5

function Window.FitSize(width, height, viewportWidth, viewportHeight)
	return math.floor(math.min(width, viewportWidth * MAX_WIDTH_RATIO)),
		math.floor(math.min(height, viewportHeight * MAX_HEIGHT_RATIO))
end

function Window.Center(width, height, viewportWidth, viewportHeight)
	return math.floor((viewportWidth - width) / 2), math.floor((viewportHeight - height) / 2)
end

function Window.ButtonHome(viewportWidth)
	return viewportWidth - BUTTON_SIZE - 8, 8
end

function Window.IsCompact(width)
	return width < COMPACT_WIDTH
end

function Window.Stacks(width, compact)
	return compact or width - SIDEBAR_WIDTH < STACK_WIDTH
end

function Window.DefaultScale(mobile)
	return mobile and MOBILE_SCALE or 1
end

local function checkScale(value, label)
	Util.Validate(value, "number", label)
	if value ~= value or value < MIN_SCALE or value > MAX_SCALE then
		error(("Valeria: %s must be between %s and %s, got %s"):format(label, MIN_SCALE, MAX_SCALE, tostring(value)), 3)
	end
	return value
end

function Window.new(valeria, config)
	Util.Validate(config, "table", "CreateWindow config")

	local title = config.Title == nil and "Valeria" or Util.Validate(config.Title, "string", "Title")
	local subtitle = config.Subtitle == nil and "" or Util.Validate(config.Subtitle, "string", "Subtitle")
	local toggleKey = config.ToggleKey == nil and Enum.KeyCode.RightShift
		or Util.Validate(config.ToggleKey, "EnumItem", "ToggleKey")
	local size = config.Size == nil and UDim2.fromOffset(DEFAULT_SIZE.X, DEFAULT_SIZE.Y)
		or Util.Validate(config.Size, "UDim2", "Size")
	local scale = config.Scale == nil and Window.DefaultScale(Util.IsMobile()) or checkScale(config.Scale, "Scale")
	if config.Icon ~= nil then
		Icons.Check(config.Icon, "Icon")
	end
	local userCard = true
	if config.UserCard ~= nil then
		userCard = Util.Validate(config.UserCard, "boolean", "UserCard")
	end

	local self = setmetatable({}, Window)
	self.Valeria = valeria
	self.Maid = Maid.new()
	self.ToggleKey = toggleKey
	self.DesiredWidth = size.X.Offset
	self.DesiredHeight = size.Y.Offset
	self.Visible = true
	self.Minimized = false
	self.Destroyed = false
	self.Tabs = {}
	self.ActiveTab = nil
	self.Scale = scale
	self.TitleText = title
	self.IconValue = config.Icon

	local viewportWidth, viewportHeight = Util.GetViewport(valeria.Gui)
	self.Width, self.Height = Window.FitSize(self.DesiredWidth, self.DesiredHeight, viewportWidth, viewportHeight)
	self.X, self.Y = Window.Center(self.Width, self.Height, viewportWidth, viewportHeight)
	local logicalWidth, logicalHeight = self:_Logical()
	self.Compact = Window.IsCompact(logicalWidth)
	self.Stacked = Window.Stacks(logicalWidth, self.Compact)

	self.Frame = Util.Create("Frame", {
		Name = "Window",
		Size = UDim2.fromOffset(logicalWidth, logicalHeight),
		Position = UDim2.fromOffset(self.X, self.Y),
		BorderSizePixel = 0,
		ClipsDescendants = true,
		Active = true,
		Parent = valeria.Gui,
	}, {
		Util.Create("UICorner", {CornerRadius = UDim.new(0, CORNER)}),
	})
	self.UIScale = Util.Create("UIScale", {Scale = scale, Parent = self.Frame})
	Theme.Bind(self.Frame, "BackgroundColor3", "Neutral")
	self.Backdrop = Theme.Gradient(self.Frame, "Surface", "Background")
	self.Backdrop.Rotation = 90
	self.Maid:Give(self.Frame)

	local stroke = Util.Create("UIStroke", {
		Thickness = 1,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
		Parent = self.Frame,
	})
	Theme.Bind(stroke, "Color", "Outline")

	self.TopBar = Util.Create("Frame", {
		Name = "TopBar",
		Size = UDim2.new(1, 0, 0, TOPBAR_HEIGHT),
		BorderSizePixel = 0,
		Parent = self.Frame,
	}, {
		Util.Create("UICorner", {CornerRadius = UDim.new(0, CORNER)}),
	})
	Theme.Bind(self.TopBar, "BackgroundColor3", "Surface")

	self.TopBarFill = Util.Create("Frame", {
		Name = "Fill",
		Size = UDim2.new(1, 0, 0, CORNER),
		Position = UDim2.new(0, 0, 1, -CORNER),
		BorderSizePixel = 0,
		Parent = self.TopBar,
	})
	Theme.Bind(self.TopBarFill, "BackgroundColor3", "Surface")

	self.Divider = Util.Create("Frame", {
		Name = "Divider",
		Size = UDim2.new(1, 0, 0, 1),
		Position = UDim2.new(0, 0, 1, -1),
		BorderSizePixel = 0,
		Parent = self.TopBar,
	})
	Theme.Bind(self.Divider, "BackgroundColor3", "Neutral")
	self.DividerGradient = Theme.Gradient(self.Divider)
	self.DividerGradient.Transparency = NumberSequence.new(0, 0.85)

	local titleHolder = Util.Create("Frame", {
		Name = "TitleHolder",
		Size = UDim2.new(1, -(TOPBAR_HEIGHT * 2 + 12), 1, 0),
		Position = UDim2.fromOffset(12, 0),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ClipsDescendants = true,
		Parent = self.TopBar,
	}, {
		Util.Create("UIListLayout", {
			FillDirection = Enum.FillDirection.Horizontal,
			VerticalAlignment = Enum.VerticalAlignment.Center,
			SortOrder = Enum.SortOrder.LayoutOrder,
			Padding = UDim.new(0, 8),
		}),
	})

	self.Badge = Util.Create("Frame", {
		Name = "Badge",
		Size = UDim2.fromOffset(22, 22),
		BorderSizePixel = 0,
		LayoutOrder = 0,
		Parent = titleHolder,
	}, {
		Util.Create("UICorner", {CornerRadius = UDim.new(0, 6)}),
	})
	Theme.Bind(self.Badge, "BackgroundColor3", "Neutral")
	Theme.Gradient(self.Badge).Rotation = 45

	self.BadgeLabel = Util.Create("TextLabel", Util.Text({
		Name = "Initial",
		Text = "",
		Font = Enum.Font.GothamBlack,
		TextSize = 13,
		Size = UDim2.fromScale(1, 1),
		Parent = self.Badge,
	}))
	Theme.Bind(self.BadgeLabel, "TextColor3", "OnAccent")

	self.TitleLabel = Util.Create("TextLabel", Util.Text({
		Name = "Title",
		Text = title,
		Font = Enum.Font.GothamBlack,
		TextSize = 15,
		Size = UDim2.fromOffset(0, 20),
		AutomaticSize = Enum.AutomaticSize.X,
		TextXAlignment = Enum.TextXAlignment.Left,
		LayoutOrder = 1,
		Parent = titleHolder,
	}))
	Theme.Bind(self.TitleLabel, "TextColor3", "Text")
	self:_RenderBadge()

	self.SubtitleLabel = Util.Create("TextLabel", Util.Text({
		Name = "Subtitle",
		Text = subtitle,
		TextSize = 12,
		Size = UDim2.fromOffset(0, 20),
		AutomaticSize = Enum.AutomaticSize.X,
		TextXAlignment = Enum.TextXAlignment.Left,
		LayoutOrder = 2,
		Parent = titleHolder,
	}))
	Theme.Bind(self.SubtitleLabel, "TextColor3", "TextDim")

	self.MinimizeButton = Util.Create("TextButton", Util.Text({
		Name = "Minimize",
		Text = "\u{2013}",
		TextSize = 18,
		AutoButtonColor = false,
		Size = UDim2.fromOffset(TOPBAR_HEIGHT, TOPBAR_HEIGHT - 1),
		Position = UDim2.new(1, -TOPBAR_HEIGHT * 2, 0, 0),
		Parent = self.TopBar,
	}))
	Theme.Bind(self.MinimizeButton, "TextColor3", "TextDim")

	self.CloseButton = Util.Create("TextButton", Util.Text({
		Name = "Close",
		Text = "\u{00D7}",
		TextSize = 22,
		AutoButtonColor = false,
		Size = UDim2.fromOffset(TOPBAR_HEIGHT, TOPBAR_HEIGHT - 1),
		Position = UDim2.new(1, -TOPBAR_HEIGHT, 0, 0),
		Parent = self.TopBar,
	}))
	Theme.Bind(self.CloseButton, "TextColor3", "Danger")

	self.Body = Util.Create("Frame", {
		Name = "Body",
		Size = UDim2.new(1, 0, 0, logicalHeight - TOPBAR_HEIGHT),
		Position = UDim2.fromOffset(0, TOPBAR_HEIGHT),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Parent = self.Frame,
	})

	self.Sidebar = Util.Create("Frame", {
		Name = "Sidebar",
		BorderSizePixel = 0,
		Parent = self.Body,
	})
	Theme.Bind(self.Sidebar, "BackgroundColor3", "Surface")
	self.SidebarCorner = Util.Create("UICorner", {Parent = self.Sidebar})

	self.SidebarFillTop = Util.Create("Frame", {
		Name = "FillTop",
		Size = UDim2.new(1, 0, 0, CORNER),
		BorderSizePixel = 0,
		Parent = self.Sidebar,
	})
	Theme.Bind(self.SidebarFillTop, "BackgroundColor3", "Surface")

	self.SidebarFillRight = Util.Create("Frame", {
		Name = "FillRight",
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, 0, 0, 0),
		Size = UDim2.new(0, CORNER, 1, 0),
		BorderSizePixel = 0,
		Parent = self.Sidebar,
	})
	Theme.Bind(self.SidebarFillRight, "BackgroundColor3", "Surface")

	self.SidebarEdge = Util.Create("Frame", {
		Name = "Edge",
		BorderSizePixel = 0,
		Parent = self.Sidebar,
	})
	Theme.Bind(self.SidebarEdge, "BackgroundColor3", "Outline")

	self.TabList = Util.Create("ScrollingFrame", {
		Name = "TabList",
		Size = UDim2.new(1, 0, 1, 0),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ScrollBarThickness = 0,
		CanvasSize = UDim2.new(),
		Parent = self.Sidebar,
	}, {
		Util.Create("UIPadding", {
			PaddingTop = UDim.new(0, 6),
			PaddingBottom = UDim.new(0, 6),
			PaddingLeft = UDim.new(0, 6),
			PaddingRight = UDim.new(0, 6),
		}),
	})
	if userCard then
		self:_CreateUserCard()
	end

	self.TabLayout = Util.Create("UIListLayout", {
		SortOrder = Enum.SortOrder.LayoutOrder,
		Padding = UDim.new(0, 4),
		Parent = self.TabList,
	})

	self.Content = Util.Create("Frame", {
		Name = "Content",
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ClipsDescendants = true,
		Parent = self.Body,
	})

	self:_ApplyMode()

	self.Maid:Give(self.MinimizeButton.Activated:Connect(function()
		self:SetMinimized(not self.Minimized)
	end))
	self.Maid:Give(self.CloseButton.Activated:Connect(function()
		self:Destroy()
	end))

	Drag.Attach(self.TopBar, self.Maid, {
		GetPosition = function()
			return self.X, self.Y
		end,
		SetPosition = function(x, y)
			self:SetPosition(x, y)
		end,
	})

	self.Maid:Give(UserInputService.InputBegan:Connect(function(input, processed)
		if not processed and input.KeyCode == self.ToggleKey then
			self:Toggle()
		end
	end))

	self.Maid:Give(valeria.Gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
		self:Refit()
	end))

	local showButton = config.ToggleButton
	if showButton == nil then
		showButton = Util.IsMobile()
	end
	if showButton then
		self:_CreateToggleButton()
	end

	self:_ApplyLayout()
	self:_PlayIntro()

	table.insert(valeria.Windows, self)
	valeria.Maid:Give(self)

	return self
end

function Window:_PlayIntro()
	local frame = self.Frame
	local size = frame.Size
	frame.Size = UDim2.fromOffset(math.floor(size.X.Offset * 0.94), math.floor(size.Y.Offset * 0.94))
	frame.BackgroundTransparency = 1
	Tween.Play(frame, {Size = size, BackgroundTransparency = 0}, Tween.Elegant)
end

function Window:_CreateToggleButton()
	local viewportWidth, viewportHeight = Util.GetViewport(self.Valeria.Gui)
	local homeX, homeY = Window.ButtonHome(viewportWidth)
	self.ButtonX, self.ButtonY = Drag.Clamp(
		homeX, homeY, BUTTON_SIZE, BUTTON_SIZE, viewportWidth, viewportHeight, BUTTON_SIZE, BUTTON_SIZE
	)

	self.ToggleButton = Util.Create("TextButton", Util.Text({
		Name = "ToggleButton",
		Text = "V",
		TextSize = 20,
		Font = Enum.Font.GothamBold,
		AutoButtonColor = false,
		BackgroundTransparency = 0,
		Size = UDim2.fromOffset(BUTTON_SIZE, BUTTON_SIZE),
		Position = UDim2.fromOffset(self.ButtonX, self.ButtonY),
		Parent = self.Valeria.Gui,
	}), {
		Util.Create("UICorner", {CornerRadius = UDim.new(1, 0)}),
	})
	Theme.Bind(self.ToggleButton, "BackgroundColor3", "Neutral")
	Theme.Gradient(self.ToggleButton).Rotation = 35
	Theme.Bind(self.ToggleButton, "TextColor3", "OnAccent")
	self.Maid:Give(self.ToggleButton)

	Drag.Attach(self.ToggleButton, self.Maid, {
		GetPosition = function()
			return self.ButtonX, self.ButtonY
		end,
		SetPosition = function(x, y)
			local width, height = Util.GetViewport(self.Valeria.Gui)
			self.ButtonX, self.ButtonY = Drag.Clamp(x, y, BUTTON_SIZE, BUTTON_SIZE, width, height, BUTTON_SIZE, BUTTON_SIZE)
			self.ToggleButton.Position = UDim2.fromOffset(self.ButtonX, self.ButtonY)
		end,
		OnEnd = function(distance)
			if distance < TAP_THRESHOLD then
				self:Toggle()
			end
		end,
	})
end

function Window:_ApplyMode()
	local cardRoom = (self.UserCard and not self.Compact) and (CARD_HEIGHT + CARD_MARGIN * 2) or 0
	if self.UserCard then
		self.UserCard.Visible = not self.Compact
	end
	self.TabList.Size = UDim2.new(1, 0, 1, -cardRoom)
	self.SidebarCorner.CornerRadius = UDim.new(0, self.Compact and 0 or CORNER)
	self.SidebarFillTop.Visible = not self.Compact
	self.SidebarFillRight.Visible = not self.Compact
	if self.Compact then
		self.Sidebar.Size = UDim2.new(1, 0, 0, STRIP_HEIGHT)
		self.SidebarEdge.Size = UDim2.new(1, 0, 0, 1)
		self.SidebarEdge.Position = UDim2.new(0, 0, 1, -1)
		self.Content.Position = UDim2.fromOffset(0, STRIP_HEIGHT)
		self.Content.Size = UDim2.new(1, 0, 1, -STRIP_HEIGHT)
		self.TabLayout.FillDirection = Enum.FillDirection.Horizontal
		self.TabList.ScrollingDirection = Enum.ScrollingDirection.X
		self.TabList.AutomaticCanvasSize = Enum.AutomaticSize.X
	else
		self.Sidebar.Size = UDim2.new(0, SIDEBAR_WIDTH, 1, 0)
		self.SidebarEdge.Size = UDim2.new(0, 1, 1, 0)
		self.SidebarEdge.Position = UDim2.new(1, -1, 0, 0)
		self.Content.Position = UDim2.fromOffset(SIDEBAR_WIDTH, 0)
		self.Content.Size = UDim2.new(1, -SIDEBAR_WIDTH, 1, 0)
		self.TabLayout.FillDirection = Enum.FillDirection.Vertical
		self.TabList.ScrollingDirection = Enum.ScrollingDirection.Y
		self.TabList.AutomaticCanvasSize = Enum.AutomaticSize.Y
	end
	for _, tab in ipairs(self.Tabs) do
		tab:_ApplyMode(self.Compact, self.Stacked)
	end
end

function Window:_Logical()
	return self.Width / self.Scale, self.Height / self.Scale
end

function Window:_GrabHeight()
	return TOPBAR_HEIGHT * self.Scale
end

function Window:_ApplyLayout()
	local logicalWidth, logicalHeight = self:_Logical()
	self.Frame.Size = UDim2.fromOffset(logicalWidth, self.Minimized and TOPBAR_HEIGHT or logicalHeight)
	self.Frame.Position = UDim2.fromOffset(self.X, self.Y)
	self.Body.Size = UDim2.new(1, 0, 0, logicalHeight - TOPBAR_HEIGHT)
end

function Window:_UpdateMode()
	local logicalWidth = self:_Logical()
	local compact = Window.IsCompact(logicalWidth)
	local stacked = Window.Stacks(logicalWidth, compact)
	if compact ~= self.Compact or stacked ~= self.Stacked then
		self.Compact = compact
		self.Stacked = stacked
		self:_ApplyMode()
	end
end

function Window:SetScale(scale)
	if self.Destroyed then
		return
	end
	self.Scale = checkScale(scale, "SetScale scale")
	self.UIScale.Scale = self.Scale
	self:_UpdateMode()
	self:_ApplyLayout()
end

function Window:SetPosition(x, y)
	if self.Destroyed then
		return
	end
	local viewportWidth, viewportHeight = Util.GetViewport(self.Valeria.Gui)
	self.X, self.Y = Drag.Clamp(
		x, y, self.Width, self.Height, viewportWidth, viewportHeight, WINDOW_GRAB, self:_GrabHeight()
	)
	self.Frame.Position = UDim2.fromOffset(self.X, self.Y)
end

function Window:Refit()
	if self.Destroyed then
		return
	end
	local viewportWidth, viewportHeight = Util.GetViewport(self.Valeria.Gui)
	self.Width, self.Height = Window.FitSize(self.DesiredWidth, self.DesiredHeight, viewportWidth, viewportHeight)
	self.X, self.Y = Drag.Clamp(
		self.X, self.Y, self.Width, self.Height, viewportWidth, viewportHeight, WINDOW_GRAB, self:_GrabHeight()
	)
	self:_UpdateMode()
	self:_ApplyLayout()
	if self.ToggleButton then
		self.ButtonX, self.ButtonY = Drag.Clamp(
			self.ButtonX, self.ButtonY, BUTTON_SIZE, BUTTON_SIZE, viewportWidth, viewportHeight, BUTTON_SIZE, BUTTON_SIZE
		)
		self.ToggleButton.Position = UDim2.fromOffset(self.ButtonX, self.ButtonY)
	end
end

function Window:SetVisible(state)
	if self.Destroyed then
		return
	end
	self.Visible = state and true or false
	self.Frame.Visible = self.Visible
end

function Window:Toggle()
	self:SetVisible(not self.Visible)
end

function Window:SetMinimized(state)
	state = state and true or false
	if self.Destroyed or state == self.Minimized then
		return
	end
	self.Minimized = state
	self.MinimizeButton.Text = state and "+" or "\u{2013}"
	self.TopBarFill.Visible = not state
	self.Divider.Visible = not state
	if not state then
		self.Body.Visible = true
	end
	local logicalWidth, logicalHeight = self:_Logical()
	local height = state and TOPBAR_HEIGHT or logicalHeight
	local tween = Tween.Play(self.Frame, {Size = UDim2.fromOffset(logicalWidth, height)}, Tween.Normal)
	tween.Completed:Connect(function()
		if self.Minimized and not self.Destroyed then
			self.Body.Visible = false
		end
	end)
end

function Window:AddTab(name, icon)
	if self.Destroyed then
		error("Valeria: AddTab called on a destroyed window", 2)
	end
	Util.Validate(name, "string", "AddTab name")
	if icon ~= nil then
		Icons.Check(icon, "AddTab icon")
	end
	local tab = Tab.new(self, name, icon)
	table.insert(self.Tabs, tab)
	if not self.ActiveTab then
		self:_SelectTab(tab)
	end
	return tab
end

function Window:_SelectTab(tab)
	if self.ActiveTab == tab then
		return
	end
	local previous = self.ActiveTab
	self.ActiveTab = tab
	if previous and not previous.Destroyed then
		previous:_SetSelected(false)
	end
	tab:_SetSelected(true)
end

function Window:_RemoveTab(tab)
	for index, candidate in ipairs(self.Tabs) do
		if candidate == tab then
			table.remove(self.Tabs, index)
			break
		end
	end
	if self.ActiveTab == tab then
		self.ActiveTab = nil
		if self.Tabs[1] and not self.Destroyed then
			self:_SelectTab(self.Tabs[1])
		end
	end
end

function Window:_RenderBadge()
	if self.BadgeIcon then
		self.BadgeIcon:Destroy()
		self.BadgeIcon = nil
	end
	if self.IconValue ~= nil then
		self.BadgeIcon = Icons.Create(self.Badge, self.IconValue, {
			Size = UDim2.fromOffset(14, 14),
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
		})
	end
	if self.BadgeIcon then
		Theme.Bind(self.BadgeIcon, "ImageColor3", "OnAccent")
		self.Badge.Visible = true
		self.BadgeLabel.Text = ""
		return
	end
	local initial = self.TitleText:match("%w")
	self.Badge.Visible = initial ~= nil
	self.BadgeLabel.Text = initial and initial:upper() or ""
end

function Window:_CreateUserCard()
	local displayName, userName, userId = "Player", "", 0
	pcall(function()
		local player = Players.LocalPlayer
		local name = type(player.Name) == "string" and player.Name or "Player"
		local display = type(player.DisplayName) == "string" and player.DisplayName or ""
		displayName = display ~= "" and display or name
		userName = name
		userId = type(player.UserId) == "number" and player.UserId or 0
	end)

	self.UserCard = Util.Create("Frame", {
		Name = "UserCard",
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new(0, CARD_MARGIN, 1, -CARD_MARGIN),
		Size = UDim2.new(1, -CARD_MARGIN * 2, 0, CARD_HEIGHT),
		BorderSizePixel = 0,
		Parent = self.Sidebar,
	}, {
		Util.Create("UICorner", {CornerRadius = UDim.new(0, 8)}),
	})
	Theme.Bind(self.UserCard, "BackgroundColor3", "Element")
	Theme.Stroke(self.UserCard, 0.55)

	local avatar = Util.Create("Frame", {
		Name = "Avatar",
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, 8, 0.5, 0),
		Size = UDim2.fromOffset(28, 28),
		BorderSizePixel = 0,
		Parent = self.UserCard,
	}, {
		Util.Create("UICorner", {CornerRadius = UDim.new(1, 0)}),
	})
	Theme.Bind(avatar, "BackgroundColor3", "Neutral")
	Theme.Gradient(avatar).Rotation = 45

	local initial = Util.Create("TextLabel", Util.Text({
		Name = "Initial",
		Text = displayName:match("%w") and displayName:match("%w"):upper() or "?",
		Font = Enum.Font.GothamBlack,
		TextSize = 13,
		Size = UDim2.fromScale(1, 1),
		Parent = avatar,
	}))
	Theme.Bind(initial, "TextColor3", "OnAccent")

	local photo = Util.Create("ImageLabel", {
		Name = "Photo",
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Visible = false,
		Parent = avatar,
	}, {
		Util.Create("UICorner", {CornerRadius = UDim.new(1, 0)}),
	})

	local nameLabel = Util.Create("TextLabel", Util.Text({
		Name = "DisplayName",
		Text = displayName,
		Font = Enum.Font.GothamBold,
		TextSize = 12,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextTruncate = Enum.TextTruncate.AtEnd,
		Position = UDim2.fromOffset(44, 7),
		Size = UDim2.new(1, -52, 0, 16),
		Parent = self.UserCard,
	}))
	Theme.Bind(nameLabel, "TextColor3", "Text")

	local handleLabel = Util.Create("TextLabel", Util.Text({
		Name = "UserName",
		Text = userName ~= "" and "@" .. userName or "",
		TextSize = 11,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextTruncate = Enum.TextTruncate.AtEnd,
		Position = UDim2.fromOffset(44, 23),
		Size = UDim2.new(1, -52, 0, 14),
		Parent = self.UserCard,
	}))
	Theme.Bind(handleLabel, "TextColor3", "TextDim")

	task.spawn(function()
		local ok, content = pcall(function()
			return Players:GetUserThumbnailAsync(userId, Enum.ThumbnailType.HeadShot, Enum.ThumbnailSize.Size48x48)
		end)
		if ok and type(content) == "string" and content ~= "" and not self.Destroyed then
			photo.Image = content
			photo.Visible = true
			initial.Visible = false
		end
	end)
end

function Window:SetIcon(icon)
	if self.Destroyed then
		return
	end
	if icon ~= nil then
		Icons.Check(icon, "SetIcon icon")
	end
	self.IconValue = icon
	self:_RenderBadge()
end

function Window:SetTitle(text)
	self.TitleLabel.Text = Util.Validate(text, "string", "SetTitle text")
	self.TitleText = text
	self:_RenderBadge()
end

function Window:SetSubtitle(text)
	self.SubtitleLabel.Text = Util.Validate(text, "string", "SetSubtitle text")
end

function Window:SetToggleKey(key)
	self.ToggleKey = Util.Validate(key, "EnumItem", "SetToggleKey key")
end

function Window:Destroy()
	if self.Destroyed then
		return
	end
	self.Destroyed = true
	for _, tab in ipairs(Util.Copy(self.Tabs)) do
		tab:Destroy()
	end
	self.Maid:Clean()
	local windows = self.Valeria.Windows
	for index, window in ipairs(windows) do
		if window == self then
			table.remove(windows, index)
			break
		end
	end
end

return Window
