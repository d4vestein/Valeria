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

local function reset()
	env.Valeria = nil
	Mock.UserInputService.TouchEnabled = false
	Mock.UserInputService.KeyboardEnabled = true
	env.gethui = nil
	Mock.Services.CoreGui = Mock.CoreGui
end

local function mouse(kind, x, y)
	return Mock.Input(kind, x, y)
end

local function key(code, processed)
	return {
		KeyCode = code,
		UserInputType = Enum.UserInputType.Keyboard,
	}, processed
end

reset()
local V = load()
local W = V:CreateWindow({})
local T = W:AddTab("Elements")
local G = T:AddGroupbox("Group")

local slider = G:AddSlider("Speed", {Text = "Speed", Min = 16, Max = 200, Default = 16, Rounding = 0, Callback = function(v)
	sliderSeen = v
end})
check(V.Options.Speed == slider and slider.Value == 16, "slider registered with default 16")
check(slider.Control.ValueLabel.Text == "16", "slider shows int value")
check(slider.Control.Fill.Size.X.Scale == 0 and slider.Control.Track.BackgroundColor3 == V.Theme.Colors.Outline, "slider at min")
check(not pcall(G.AddSlider, G, "Speed", {Text = "Dup", Min = 0, Max = 1}), "duplicate slider index rejected")
check(not pcall(G.AddSlider, G, "NoMin", {Text = "x", Max = 1}), "slider requires Min and Max")
check(not pcall(G.AddSlider, G, "Bad", {Text = "x", Min = 5, Max = 5}), "slider requires Max > Min")
local clamped = G:AddSlider("Clamped", {Text = "x", Min = 0, Max = 1, Default = 5})
check(clamped.Value == 1, "slider default clamped to max")
clamped:Destroy()
check(not pcall(G.AddSlider, G, "Bad", {Text = "x", Min = 0, Max = 1, Rounding = -1}), "negative rounding rejected")
check(not pcall(G.AddSlider, G, "Bad", {Text = "x", Min = 0, Max = 1, Suffix = 5}), "suffix must be string")
check(not pcall(G.AddSlider, G, "Bad", {Text = "x", Min = 0, Max = 1, Callback = 5}), "slider callback must be function")
check(V.Options.Bad == nil, "failed slider registers nothing")

Mock.Data[slider.Control.Track].Props.AbsoluteSize = Vector2.new(200, 6)
Mock.Data[slider.Control.Track].Props.AbsolutePosition = Vector2.new(100, 100)
local tap = mouse("MouseButton1", 200, 103)
slider.Control.Track.InputBegan:Fire(tap)
check(math.abs(slider.Value - 108) < 1e-6, "click sets slider value by position")
check(sliderSeen == slider.Value and slider.Value > 100, "callback fired on click")
check(slider.Control.Knob.Position.X.Scale > 0.4 and slider.Control.Fill.Size.X.Scale > 0.4, "slider visuals follow value")
Mock.UserInputService.InputChanged:Fire(mouse("MouseMovement", 300, 103))
check(math.abs(slider.Value - 200) < 1e-6, "drag clamps at max")
Mock.UserInputService.InputChanged:Fire(mouse("MouseMovement", 0, 103))
check(math.abs(slider.Value - 16) < 1e-6, "drag clamps at min")
Mock.UserInputService.InputChanged:Fire(mouse("MouseMovement", 200, 103))
local held = slider.Value
Mock.UserInputService.InputEnded:Fire(mouse("MouseButton1", 200, 103))
Mock.UserInputService.InputChanged:Fire(mouse("MouseMovement", 300, 103))
check(slider.Value == held, "release stops dragging")
slider:SetValue(100)
check(slider.Value == 100 and slider.Control.ValueLabel.Text == "100", "SetValue updates")
local seenCount = 0
local sliderConn = slider:OnChanged(function()
	seenCount += 1
end)
slider:SetValue(100)
check(seenCount == 0, "same value fires nothing")
slider:SetValue(50)
check(seenCount == 1 and sliderSeen == 50, "OnChanged fires")
sliderConn:Disconnect()
slider:SetValue(60)
check(seenCount == 1, "disconnect works")
check(not pcall(slider.SetValue, slider, "x"), "slider SetValue validates number")

local rounded = G:AddSlider("Rounded", {Text = "Rounded", Min = 0, Max = 10, Default = 5, Rounding = 1, Suffix = "%"})
check(rounded.Control.ValueLabel.Text == "5%", "suffix shown")
rounded:SetValue(3.4)
check(rounded.Value == 3, "rounding snaps down")
rounded:SetValue(3.6)
check(rounded.Value == 4, "rounding snaps up")
check(rounded.Control.ValueLabel.Text == "4%", "rounded label shows suffix")
local frac = G:AddSlider("Frac", {Text = "Frac", Min = 0, Max = 1, Default = 0.5})
check(frac.Control.ValueLabel.Text == "0.50", "fraction formatted with two decimals")
frac.Control.Track.AbsoluteSize = Vector2.new(100, 6)
frac.Control.Track.AbsolutePosition = Vector2.new(0, 0)
frac.Control.Track.InputBegan:Fire(mouse("MouseButton1", 25, 3))
check(math.abs(frac.Value - 0.25) < 1e-6, "fraction slider by click")
Mock.UserInputService.InputEnded:Fire(mouse("MouseButton1", 25, 3))

local touch = mouse("Touch", 100, 0)
Mock.UserInputService.TouchEnabled = true
frac.Control.Track.InputBegan:Fire(touch)
touch.Position = Vector3.new(75, 0, 0)
Mock.UserInputService.InputChanged:Fire(touch)
check(math.abs(frac.Value - 0.75) < 1e-6, "touch drag moves slider")
Mock.UserInputService.InputEnded:Fire(touch)
Mock.UserInputService.TouchEnabled = false

local input = G:AddInput("Name", {Text = "Name", Default = "abc", Placeholder = "type here", Callback = function(t)
	inputSeen = t
end})
check(V.Options.Name == input and input.Value == "abc" and input.TextBox.Text == "abc", "input registered with default")
check(input.TextBox.PlaceholderText == "type here", "placeholder set")
local focused = 0
local inputConn = input:OnChanged(function()
	focused += 1
end)
input.TextBox.Text = "xyz"
input.TextBox.FocusLost:Fire(false)
check(input.Value == "xyz" and inputSeen == "xyz" and focused == 1, "FocusLost updates value and fires")
input.TextBox.Text = "xyz"
input.TextBox.FocusLost:Fire(true)
check(inputSeen == "xyz", "same text does not fire again even on enter")
input.TextBox.Text = "enter"
input.TextBox.FocusLost:Fire(true)
check(inputSeen == "enter", "FocusLost enter fires callback")
input:SetValue("set")
check(input.Value == "set" and input.TextBox.Text == "set" and inputSeen == "set", "SetValue syncs textbox")
input:SetValue("silent", true)
check(input.Value == "silent" and inputSeen == "set", "silent SetValue skips callback")
inputConn:Disconnect()
check(not pcall(G.AddInput, G, "Name", {Text = "dup"}), "duplicate input index rejected")
check(not pcall(G.AddInput, G, "Bad", {Text = "x", Default = 5}), "input default must be string")
input:SetText("Renamed input")
check(input.TitleLabel.Text == "Renamed input", "input title changes")
input:SetPlaceholder("new placeholder")
check(input.TextBox.PlaceholderText == "new placeholder", "placeholder changes")

local dd = G:AddDropdown("Mode", {Text = "Mode", Values = {"A", "B", "C"}, Default = "A", Callback = function(v)
	ddSeen = v
end})
check(V.Options.Mode == dd and dd.Value == "A" and dd.ValueLabel.Text == "A", "dropdown default")
check(#dd.Rows == 3, "dropdown renders all options")
check(dd.List.Visible == false, "dropdown list hidden initially")
dd.Button.Activated:Fire()
check(dd.Open and dd.List.Visible and dd.Arrow.Text == "\u{25B4}", "dropdown opens")
local rowB = dd.Rows[2]
rowB.Activated:Fire()
check(dd.Value == "B" and ddSeen == "B" and dd.ValueLabel.Text == "B", "clicking option selects it")
check(not dd.Open and not dd.List.Visible, "single dropdown closes after choice")
check(dd.Rows[2].BackgroundTransparency == 0 and dd.Rows[1].BackgroundTransparency == 1, "selected row highlighted")
dd:SetValue("A")
check(dd.Value == "A" and ddSeen == "A", "SetValue changes selection")
check(not pcall(dd.SetValue, dd, "Z"), "unknown dropdown value errors")
dd:SetValues({"A", "B"})
check(dd.Value == "A" and #dd.Rows == 2, "SetValues rebuilds list")
check(not pcall(G.AddDropdown, G, "Mode", {Text = "dup", Values = {"A"}}), "duplicate dropdown index rejected")
check(not pcall(G.AddDropdown, G, "Bad", {Text = "x", Values = {true}}), "dropdown values must be string or number")

local mdd = G:AddDropdown("Multi", {Text = "Multi", Values = {"X", "Y", "Z"}, Multi = true, Default = {X = true}})
check(mdd.Value.X == true and mdd.Value.Y == nil and mdd.ValueLabel.Text == "X", "multi default table")
mdd.Button.Activated:Fire()
mdd.Rows[2].Activated:Fire()
check(mdd.Value.X == true and mdd.Value.Y == true and mdd.Open, "multi keeps list open and toggles")
check(mdd.ValueLabel.Text == "X, Y", "multi label lists values in order")
mdd.Rows[1].Activated:Fire()
check(mdd.Value.X == nil and mdd.Value.Y == true, "multi can deselect")
mdd:SetValue({Z = true})
check(mdd.Value.Z == true and mdd.Value.Y == nil and mdd.ValueLabel.Text == "Z", "multi SetValue replaces selection")
check(not pcall(mdd.SetValue, mdd, "Z"), "multi SetValue requires table")

local keybinds = 0
local kbStates = {}
local kb = G:AddKeybind("Fly", {Text = "Fly", Default = Enum.KeyCode.F, Mode = "Toggle", Callback = function(v)
	keybinds += 1
	table.insert(kbStates, v)
end})
check(V.Options.Fly == kb and kb.Key == Enum.KeyCode.F and kb.Value == false, "keybind default state")
check(kb.Button.Text == "F", "keybind shows key name")
Mock.UserInputService.InputBegan:Fire(key(Enum.KeyCode.F, false))
check(kb.Value == true and keybinds == 1 and kbStates[1] == true, "toggle keybind activates")
Mock.UserInputService.InputEnded:Fire(key(Enum.KeyCode.F, false))
check(kb.Value == true, "toggle mode ignores release")
Mock.UserInputService.InputBegan:Fire(key(Enum.KeyCode.F, false))
check(kb.Value == false and keybinds == 2, "toggle keybind deactivates")
Mock.UserInputService.InputBegan:Fire(key(Enum.KeyCode.F, true))
check(kb.Value == false and keybinds == 2, "processed key ignored")
kb.Button.Activated:Fire()
check(kb.Listening and kb.Button.Text == "...", "keybind enters listening mode")
Mock.UserInputService.InputBegan:Fire(key(Enum.KeyCode.G, false))
check(kb.Key == Enum.KeyCode.G and not kb.Listening and kb.Button.Text == "G", "keybind captures next key")
Mock.UserInputService.InputBegan:Fire(key(Enum.KeyCode.F, false))
check(kb.Value == false, "old key no longer works")
Mock.UserInputService.InputBegan:Fire(key(Enum.KeyCode.G, false))
check(kb.Value == true, "new key works")

local holdStates = {}
local hold = G:AddKeybind("Walk", {Text = "Walk", Default = Enum.KeyCode.Z, Mode = "Hold", Callback = function(v)
	table.insert(holdStates, v)
end})
Mock.UserInputService.InputBegan:Fire(key(Enum.KeyCode.Z, false))
check(hold.Value == true and #holdStates == 1, "hold keybind activates while pressed")
Mock.UserInputService.InputBegan:Fire(key(Enum.KeyCode.Z, false))
check(hold.Value == true and #holdStates == 1, "held key does not repeat")
Mock.UserInputService.InputEnded:Fire(key(Enum.KeyCode.Z, false))
check(hold.Value == false and #holdStates == 2 and holdStates[2] == false, "hold keybind releases")
check(not pcall(G.AddKeybind, G, "Bad", {Text = "x", Mode = "Press"}), "invalid keybind mode rejected")
check(not pcall(G.AddKeybind, G, "Bad", {Text = "x", Default = "F"}), "keybind default must be keycode")
kb:SetKey(Enum.KeyCode.H)
check(kb.Key == Enum.KeyCode.H and kb.Button.Text == "H", "SetKey changes binding")

local cp = G:AddColorPicker("Accent", {Text = "Accent", Default = Color3.fromRGB(255, 0, 0), Callback = function(c)
	cpSeen = c
end})
check(cp.Frame.Size.Y.Offset == 36, "closed picker row height")
check(V.Options.Accent == cp and cp.Value.R == 1 and cp.Value.G == 0, "color picker default")
check(cp.Swatch.BackgroundColor3 == cp.Value and cp.HexLabel.Text == "#FF0000", "color picker renders hex")
check(not cp.Palette.Visible, "palette hidden initially")
cp.Swatch.Activated:Fire()
check(cp.Palette.Visible and cp.Frame.Size.Y.Offset == 72, "palette opens on swatch tap and grows row")
local swatchRow
for _, child in ipairs(cp.Palette:GetChildren()) do
	if child:IsA("TextButton") then
		swatchRow = child
		break
	end
end
check(swatchRow ~= nil, "palette has color buttons")
swatchRow.Activated:Fire()
check(cp.Value == Color3.fromRGB(235, 90, 90), "palette click sets color")
check(cpSeen == cp.Value and cp.HexLabel.Text ~= "#FF0000", "callback fired from palette")
cp:SetValue(Color3.fromRGB(0, 255, 0))
check(cp.Value.G == 1 and cp.HexLabel.Text == "#00FF00", "SetValue updates color")
check(not pcall(cp.SetValue, cp, "red"), "color picker validates Color3")
check(not pcall(G.AddColorPicker, G, "Accent", {Text = "dup"}), "duplicate color picker index rejected")
check(not pcall(G.AddColorPicker, G, "Bad", {Text = "x", Default = "white"}), "color default must be Color3")

local connectionsBefore = Mock.UserInputService.InputBegan:Count()
local keybindCount = V.Options.Fly ~= nil
check(keybinds > 0 and keybindCount, "keybind sanity")
local changedBefore = Mock.UserInputService.InputChanged:Count()
slider:Destroy()
check(V.Options.Speed == nil, "slider destroy unregisters")
check(Mock.UserInputService.InputChanged:Count() == changedBefore - 1, "slider destroy disconnects input")
kb:Destroy()
check(V.Options.Fly == nil and Mock.UserInputService.InputBegan:Count() == connectionsBefore - 1, "keybind destroy disconnects")
local reused = G:AddSlider("Speed", {Text = "x", Min = 0, Max = 1})
check(V.Options.Speed == reused, "index reusable after destroy")

G:Destroy()
check(next(V.Options) == nil, "groupbox destroy clears options")
check(Mock.UserInputService.InputBegan:Count() == 1, "groupbox destroy leaves only the window hotkey listener")
check(Mock.UserInputService.InputChanged:Count() == 1 and Mock.UserInputService.InputEnded:Count() == 2, "groupbox destroy leaves only window drag and library listeners")

local G2 = T:AddGroupbox("Second", "Right")
G2:AddSlider("Kept", {Text = "k", Min = 0, Max = 1})
W:Destroy()
check(next(V.Options) == nil, "window destroy clears options")
V:Unload()


print(("all %d checks passed"):format(passed))
