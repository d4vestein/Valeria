local env = getgenv()
local passed = 0

local function check(condition, message)
	if not condition then
		error("FAIL: " .. message, 2)
	end
	passed += 1
end

local function load()
	return loadstring("local typeof, warn = Mock.typeof, Mock.warn " .. BUNDLE, "=Valeria")()
end

env.Valeria = nil
local V = load()
local names = V.Theme.List()
check(table.concat(names, ",") == "Default,Light,Midnight,Rose", "built-in themes listed in order")
local keys = {}
for key in pairs(V.Theme.Presets.Default) do
	table.insert(keys, key)
end
table.sort(keys)
for _, name in ipairs(names) do
	for _, key in ipairs(keys) do
		check(typeof(V.Theme.Presets[name][key]) == "Color3", ("theme %s defines %s"):format(name, key))
	end
end

local function luminance(c)
	local function channel(v)
		return v <= 0.03928 and v / 12.92 or ((v + 0.055) / 1.055) ^ 2.4
	end
	return 0.2126 * channel(c.R) + 0.7152 * channel(c.G) + 0.0722 * channel(c.B)
end
local function contrast(a, b)
	local la, lb = luminance(a), luminance(b)
	return (math.max(la, lb) + 0.05) / (math.min(la, lb) + 0.05)
end
for _, name in ipairs(names) do
	local t = V.Theme.Presets[name]
	check(contrast(t.Text, t.Element) >= 4.5, name .. " text on element meets 4.5:1")
	check(contrast(t.Text, t.Background) >= 4.5, name .. " text on background meets 4.5:1")
	check(contrast(t.TextDim, t.Surface) >= 3, name .. " dim text on surface meets 3:1")
	check(contrast(t.OnAccent, t.Accent) >= 3.3, name .. " text on accent meets 3:1 with margin")
end

V.Theme.Register("Custom", {Accent = Color3.fromRGB(1, 2, 3)})
check(V.Theme.Presets.Custom.OnAccent == V.Theme.Presets.Default.OnAccent, "custom theme inherits missing colors")
check(table.find(V.Theme.List(), "Custom") ~= nil, "registered theme listed")
check(V.Theme.Set("Nope") == false and V.Theme.Name == "Default", "unknown theme rejected")

Mock.UserInputService.TouchEnabled = true
Mock.UserInputService.KeyboardEnabled = false
Mock.SetViewport(V.Gui, 800, 360)
local W = V:CreateWindow({})
local G = W:AddTab("Main"):AddGroupbox("G")
check(W.ButtonX == 748 and W.ButtonY == 8, "mobile button starts top-right, away from notifications")

local toggle = G:AddToggle("T", {Text = "t", Default = true})
check(toggle.Knob.BackgroundColor3 == V.Theme.Colors.OnAccent, "toggle knob uses OnAccent")
V.Theme.Set("Light")
check(toggle.Knob.BackgroundColor3 == V.Theme.Presets.Light.OnAccent, "knob follows theme")
check(W.ToggleButton.TextColor3 == V.Theme.Presets.Light.OnAccent, "mobile button text uses OnAccent")

local input = G:AddInput("I", {Text = "i", Placeholder = "p"})
check(input.TextBox.PlaceholderColor3 == V.Theme.Presets.Light.TextDim, "placeholder follows theme")

local button = G:AddButton({Text = "b"})
button.Frame.MouseButton1Down:Fire()
check(button.Frame.TextColor3 == V.Theme.Colors.OnAccent, "pressed button text uses OnAccent")
button.Frame.MouseButton1Up:Fire()
check(button.Frame.TextColor3 == V.Theme.Colors.Text, "released button text restored")

local values = {}
for index = 1, 20 do
	values[index] = "Item " .. index
end
local long = G:AddDropdown("Long", {Text = "Long", Values = values})
check(long.List.ClassName == "ScrollingFrame", "dropdown list scrolls")
check(long.List.Size.Y.Offset == 8 + 6 * 28 + 5 * 2, "long list capped at six rows")
local short = G:AddDropdown("Short", {Text = "Short", Values = {"A", "B"}})
check(short.List.Size.Y.Offset == 8 + 2 * 28 + 2, "short list fits its rows")
short:SetValues({"A", "B", "C"})
check(short.List.Size.Y.Offset == 8 + 3 * 28 + 2 * 2, "list height updates after SetValues")
short:SetOpen(true)
check(short.List.Visible and short.List.Size.Y.Offset == 8 + 3 * 28 + 2 * 2, "open animation ends at the full list height")
short:SetOpen(false)
local empty = G:AddDropdown("Empty", {Text = "Empty", Values = {}})
check(empty.List.Size.Y.Offset == 8, "empty list has only padding")

local states, keys2 = {}, {}
local kb = G:AddKeybind("K", {Text = "k", Default = Enum.KeyCode.F, Callback = function(v)
	table.insert(states, v)
end})
kb:OnKeyChanged(function(key)
	table.insert(keys2, key)
end)
kb:SetKey(Enum.KeyCode.G)
check(#states == 0, "changing key does not call the boolean callback")
check(keys2[1] == Enum.KeyCode.G, "OnKeyChanged receives new key")
check(not pcall(kb.OnKeyChanged, kb, 5), "OnKeyChanged validates callback")
kb:Destroy()
kb:SetKey(Enum.KeyCode.H)
check(#keys2 == 1, "destroyed keybind fires nothing")

V:Unload()

env.Valeria = nil
Mock.UserInputService.TouchEnabled = false
Mock.UserInputService.KeyboardEnabled = true
local D = load()
local DW = D:CreateWindow({})
local DG = DW:AddTab("Main"):AddGroupbox("G")
local row = DG:AddToggle("Hover", {Text = "h"}).Row
local colors = D.Theme.Colors
check(row.BackgroundColor3 == colors.Element, "row starts at Element")
row.MouseEnter:Fire()
check(row.BackgroundColor3 == colors.Hover, "hover lightens row on desktop")
row.InputBegan:Fire(Mock.Input("MouseButton1", 0, 0))
check(row.BackgroundColor3 == colors.Pressed, "press darkens row further")
Mock.UserInputService.InputEnded:Fire(Mock.Input("MouseButton1", 0, 0))
check(row.BackgroundColor3 == colors.Element, "release anywhere restores row")
row.MouseEnter:Fire()
row.MouseLeave:Fire()
check(row.BackgroundColor3 == colors.Element, "leaving restores row")
for _, name in ipairs(D.Theme.List()) do
	local theme = D.Theme.Presets[name]
	check(theme.Hover ~= theme.Element and theme.Pressed ~= theme.Hover, name .. " has distinct hover and pressed colors")
end

local kb = DG:AddKeybind("Bind", {Text = "k"})
kb.Button.Activated:Fire()
check(kb.Listening and kb.Button.BackgroundColor3 == colors.Accent and kb.Button.TextColor3 == colors.OnAccent, "listening keybind is highlighted")
kb.Button.InputBegan:Fire(Mock.Input("MouseButton1", 0, 0))
Mock.UserInputService.InputEnded:Fire(Mock.Input("MouseButton1", 0, 0))
check(kb.Listening and kb.Button.BackgroundColor3 == colors.Accent, "press feedback keeps listening highlight")
D:Unload()
check(Mock.UserInputService.InputEnded:Count() == 0, "unload removes press-release listener")

env.Valeria = nil
Mock.UserInputService.TouchEnabled = true
Mock.UserInputService.KeyboardEnabled = false
local M = load()
local MW = M:CreateWindow({})
local mrow = MW:AddTab("Main"):AddGroupbox("G"):AddToggle("Touch", {Text = "t"}).Row
mrow.MouseEnter:Fire()
check(mrow.BackgroundColor3 == M.Theme.Colors.Element, "no sticky hover on touch devices")
mrow.InputBegan:Fire(Mock.Input("Touch", 0, 0))
check(mrow.BackgroundColor3 == M.Theme.Colors.Pressed, "touch press shows feedback")
Mock.UserInputService.InputEnded:Fire(Mock.Input("Touch", 0, 0))
check(mrow.BackgroundColor3 == M.Theme.Colors.Element, "touch release restores row")
M:Unload()

print(("all %d checks passed"):format(passed))
