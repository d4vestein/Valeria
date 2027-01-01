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

reset()
local V = load()
check(V.Gui.Parent == Mock.CoreGui, "falls back to CoreGui when gethui missing")
check(V.Gui.IgnoreGuiInset == false, "gui stays below the Roblox top bar")
check(env.Valeria == V, "single global entry")
check(#Mock.ChildrenOf(Mock.CoreGui) == 1, "one gui in CoreGui")

local second = load()
check(#Mock.ChildrenOf(Mock.CoreGui) == 1, "re-execute leaves exactly one gui")
check(V.Unloaded and not second.Unloaded, "re-execute unloads previous instance")
check(Mock.UserInputService.InputEnded:Count() == 0, "library load alone adds no input listeners")
local third = load()
check(Mock.UserInputService.InputEnded:Count() == 0, "re-execute does not accumulate listeners")
third:Unload()
V = load()
check(Mock.UserInputService.InputEnded:Count() == 0, "reload after unload adds no listeners")

local Window = V:CreateWindow({Title = "Test", Subtitle = "v1"})
check(Window.Frame.Parent == V.Gui, "window parented to gui")
check(Window.Frame.Position.X.Offset == 360 and Window.Frame.Position.Y.Offset == 170, "window centered 1280x720")
check(Window.TitleLabel.Text == "Test" and Window.SubtitleLabel.Text == "v1", "title and subtitle set")
check(Window.ToggleButton == nil, "no toggle button on desktop")
check(Window.Backdrop.Color.Keypoints[1] == V.Theme.Colors.Surface and Window.Backdrop.Color.Keypoints[2] == V.Theme.Colors.Background, "window backdrop fades from Surface to Background")
check(Window.Badge.Visible and Window.BadgeLabel.Text == "T", "title badge shows the title initial")
Window:SetTitle("valeria hub")
check(Window.BadgeLabel.Text == "V", "badge follows SetTitle and is upper case")
Window:SetTitle("---")
check(not Window.Badge.Visible, "badge hides when the title has no letter or digit")
Window:SetTitle("Test")
check(Window.DividerGradient.Color.Keypoints[1] == V.Theme.Colors.Accent, "title divider uses the accent gradient")

local topBar = Window.TopBar
topBar.InputBegan:Fire(mouse("MouseButton1", 500, 180))
Mock.UserInputService.InputChanged:Fire(mouse("MouseMovement", 600, 230))
check(Window.X == 460 and Window.Y == 220 and Window.Frame.Position.X.Offset == 460, "mouse drag moves window by delta")
Mock.UserInputService.InputChanged:Fire(mouse("MouseMovement", 5000, 5000))
check(Window.X == 1280 - 80 and Window.Y == 720 - 38, "drag clamped inside viewport")
Mock.UserInputService.InputChanged:Fire(mouse("MouseMovement", -9000, -9000))
check(Window.X == 80 - 560 and Window.Y == 0, "drag clamped at top-left")
Mock.UserInputService.InputEnded:Fire(mouse("MouseButton1", 0, 0))
local frozenX = Window.X
Mock.UserInputService.InputChanged:Fire(mouse("MouseMovement", 700, 300))
check(Window.X == frozenX, "no movement after release")

topBar.InputBegan:Fire(mouse("MouseMovement", 10, 10))
Mock.UserInputService.InputChanged:Fire(mouse("MouseMovement", 90, 90))
check(Window.X == frozenX, "mouse hover does not start drag")

Window:SetPosition(100, 100)
Window.MinimizeButton.Activated:Fire()
check(Window.Minimized and Window.Frame.Size.Y.Offset == 38, "minimize collapses to topbar")
Mock.Flush()
check(Window.Body.Visible == false and Window.MinimizeButton.Text == "+", "minimize hides body")
check(not Window.TopBarFill.Visible and not Window.Divider.Visible, "minimized bar keeps rounded bottom corners")
Window.MinimizeButton.Activated:Fire()
check(not Window.Minimized and Window.Frame.Size.Y.Offset == Window.Height, "restore expands")
Mock.Flush()
check(Window.Body.Visible == true, "restore shows body")
check(Window.TopBarFill.Visible and Window.Divider.Visible, "restored bar squares its bottom edge again")
Window.MinimizeButton.Activated:Fire()
Window.MinimizeButton.Activated:Fire()
Mock.Flush()
check(Window.Body.Visible == true and not Window.Minimized, "rapid collapse then expand ends expanded")

local key = Enum.KeyCode.RightShift
Mock.UserInputService.InputBegan:Fire({KeyCode = key, UserInputType = Enum.UserInputType.Keyboard}, false)
check(Window.Visible == false and Window.Frame.Visible == false, "hotkey hides")
Mock.UserInputService.InputBegan:Fire({KeyCode = key, UserInputType = Enum.UserInputType.Keyboard}, true)
check(Window.Visible == false, "processed input ignored")
Mock.UserInputService.InputBegan:Fire({KeyCode = key, UserInputType = Enum.UserInputType.Keyboard}, false)
check(Window.Visible == true, "hotkey shows")
Window:SetToggleKey(Enum.KeyCode.F4)
Mock.UserInputService.InputBegan:Fire({KeyCode = key, UserInputType = Enum.UserInputType.Keyboard}, false)
check(Window.Visible == true, "old hotkey ignored after SetToggleKey")

Mock.SetViewport(V.Gui, 400, 300)
check(Window.Width == 368 and Window.Height == 255, "refit shrinks window to viewport")
check(Window.X >= 80 - Window.Width and Window.X <= 400 - 80 and Window.Y <= 300 - 38, "refit keeps window reachable")
Mock.SetViewport(V.Gui, 1280, 720)
check(Window.Width == 560 and Window.Height == 380, "refit restores desired size")

V.Theme.Set("Midnight")
check(Window.Backdrop.Color.Keypoints[2] == V.Theme.Presets.Midnight.Background and Window.TopBar.BackgroundColor3 == V.Theme.Presets.Midnight.Surface, "theme switch recolors bound instances")

check(not pcall(V.CreateWindow, V, {Title = 5}), "invalid title rejected")
check(not pcall(V.CreateWindow, V, {ToggleKey = "RightShift"}), "invalid toggle key rejected")
check(not pcall(V.CreateWindow, V, {Size = 5}), "invalid size rejected")
check(#V.Windows == 1, "failed CreateWindow registers nothing")

local frame = Window.Frame
local viewportListeners = V.Gui:GetPropertyChangedSignal("AbsoluteSize"):Count()
Window.CloseButton.Activated:Fire()
check(Window.Destroyed and #V.Windows == 0, "close destroys window")
check(Mock.Data[frame].Destroyed, "close destroys frame")
check(Mock.UserInputService.InputBegan:Count() == 0, "close disconnects hotkey")
check(Mock.UserInputService.InputChanged:Count() == 0 and Mock.UserInputService.InputEnded:Count() == 0, "close disconnects drag")
check(V.Gui:GetPropertyChangedSignal("AbsoluteSize"):Count() == viewportListeners - 1, "close disconnects viewport listener")
V.Theme.Set("Default")
check(true, "theme survives destroyed bindings")
Window:Destroy()
Window:SetVisible(true)
Window:Refit()
check(true, "destroyed window methods are safe")

Mock.UserInputService.TouchEnabled = true
Mock.UserInputService.KeyboardEnabled = false
local Mobile = V:CreateWindow({Size = UDim2.fromOffset(560, 380)})
Mock.SetViewport(V.Gui, 800, 360)
Mobile:Refit()
check(Mobile.Height == 306 and Mobile.Width == 560, "phone landscape fits height")
check(Mobile.ToggleButton ~= nil, "toggle button on mobile")
local button = Mobile.ToggleButton
check(button.BackgroundTransparency == 0, "toggle button is opaque")
check(button:GetChildren()[1] and button:GetChildren()[1].ClassName == "UICorner", "toggle button is rounded")
local startX, startY = Mobile.ButtonX, Mobile.ButtonY
local tap = mouse("Touch", 400, 20)
button.InputBegan:Fire(tap)
Mock.UserInputService.InputEnded:Fire(tap)
check(Mobile.Visible == false, "tap toggles window")
local tap2 = mouse("Touch", 400, 20)
button.InputBegan:Fire(tap2)
Mock.UserInputService.InputEnded:Fire(tap2)
check(Mobile.Visible == true, "second tap toggles back")

local drag = mouse("Touch", 400, 20)
local other = mouse("Touch", 10, 10)
button.InputBegan:Fire(drag)
Mock.UserInputService.InputChanged:Fire(other)
check(Mobile.ButtonX == startX, "other finger ignored")
local moved = mouse("Touch", 450, 80)
Mock.UserInputService.InputChanged:Fire(moved)
check(Mobile.ButtonX == startX, "foreign touch object ignored")
drag.Position = Vector3.new(350, 100, 0)
Mock.UserInputService.InputChanged:Fire(drag)
check(Mobile.ButtonX == startX - 50 and Mobile.ButtonY == startY + 80, "touch drag moves button")
Mock.UserInputService.InputEnded:Fire(drag)
check(Mobile.Visible == true, "drag does not toggle window")
Mock.SetViewport(V.Gui, 300, 300)
check(Mobile.ButtonX <= 300 - 44 and Mobile.ButtonY <= 300 - 44, "button kept on screen after resize")

local touchBar = mouse("Touch", 100, 20)
Mobile.TopBar.InputBegan:Fire(touchBar)
touchBar.Position = Vector3.new(130, 50, 0)
local beforeX = Mobile.X
Mock.UserInputService.InputChanged:Fire(touchBar)
check(Mobile.X ~= beforeX or Mobile.Y ~= 0, "touch drag moves window")
Mock.UserInputService.InputEnded:Fire(touchBar)

V:Unload()
check(V.Unloaded and env.Valeria == nil, "unload clears global")
check(Mock.Data[V.Gui].Destroyed, "unload destroys gui")
check(Mock.UserInputService.InputBegan:Count() == 0 and Mock.UserInputService.InputChanged:Count() == 0
	and Mock.UserInputService.InputEnded:Count() == 0, "unload disconnects all input")
check(not pcall(V.CreateWindow, V, {}), "CreateWindow after unload errors")
V:Unload()

reset()
local HV = load()
local HW = HV:CreateWindow({})
check(HW.Frame.Size.X.Offset == 560 and HW.Frame.BackgroundTransparency == 0, "intro animation starts from the full window size")
HV:Unload()

reset()
local TV = load()
local TW = TV:CreateWindow({Title = "Tabs"})
check(TW.Compact == false and TW.Sidebar.Size.X.Offset == 140, "wide layout has sidebar")
local tabA = TW:AddTab("Main")
local tabB = TW:AddTab("Misc")
check(TW.ActiveTab == tabA and tabA.Page.Visible and not tabB.Page.Visible, "first tab auto-selected")
check(tabA.Indicator.Visible and not tabB.Indicator.Visible, "indicator follows selection")
check(tabA.IndicatorGradient.Color.Keypoints[2] == TV.Theme.Colors.Accent2, "selected tab indicator uses accent gradient")
check(tabA.Button.BackgroundTransparency == 0.84 and tabB.Button.BackgroundTransparency == 1 and tabA.Button.BackgroundColor3 == TV.Theme.Colors.Accent, "selected tab has a soft accent tint")
tabB.Button.Activated:Fire()
check(TW.ActiveTab == tabB and tabB.Page.Visible and not tabA.Page.Visible, "click selects tab")
check(tabA.Button.TextColor3 == TV.Theme.Colors.TextDim and tabB.Button.TextColor3 == TV.Theme.Colors.Text, "tab text colors follow selection")
TV.Theme.Set("Midnight")
check(tabB.Button.TextColor3 == TV.Theme.Presets.Midnight.Text, "selected tab recolored by theme")
check(tabA.Button.TextColor3 == TV.Theme.Presets.Midnight.TextDim, "unselected tab recolored by theme")
check(tabA.Button.LayoutOrder == 1 and tabB.Button.LayoutOrder == 2, "tab order preserved")
check(not pcall(TW.AddTab, TW, 5), "tab name validated")

local left = tabA:AddGroupbox("Player")
local right = tabA:AddGroupbox("Combat", "Right")
check(left.Frame.Parent == tabA.Left and right.Frame.Parent == tabA.Right, "groupbox sides")
check(left.TitleLabel.Text == "PLAYER" and left.Container.Parent == left.Frame, "groupbox structure")
check(left.Marker.Parent == left.TitleLabel, "groupbox title has an accent marker")
check(not pcall(tabA.AddGroupbox, tabA, "x", "Middle"), "invalid side rejected")
check(not pcall(tabA.AddGroupbox, tabA, 5), "invalid groupbox title rejected")
left:SetTitle("Renamed")
check(left.TitleLabel.Text == "RENAMED", "groupbox title changes")
check(tabA.Left.Size.X.Scale == 0.5 and tabA.PageLayout.FillDirection == Enum.FillDirection.Horizontal, "wide columns side by side")
tabB:Select()
check(tabB.Page.Position.Y.Offset == 0, "tab page settles at its resting position")
tabA:Select()

Mock.SetViewport(TV.Gui, 390, 700)
check(TW.Width == 358 and TW.Compact, "narrow viewport switches to compact")
check(TW.TabLayout.FillDirection == Enum.FillDirection.Horizontal and TW.Sidebar.Size.Y.Offset == 36, "compact tab strip")
check(TW.SidebarCorner.CornerRadius.Offset == 0 and not TW.SidebarFillTop.Visible, "compact strip has square corners")
check(tabA.Left.Size.X.Scale == 1 and tabA.PageLayout.FillDirection == Enum.FillDirection.Vertical, "compact stacks columns")
check(tabA.Button.AutomaticSize == Enum.AutomaticSize.X and tabA.Button.TextTruncate == Enum.TextTruncate.None, "compact tab buttons size to text")
Mock.SetViewport(TV.Gui, 1280, 720)
check(not TW.Compact and tabA.Button.Size.Y.Offset == 32, "returns to wide layout")
check(TW.SidebarCorner.CornerRadius.Offset == 8 and TW.SidebarFillRight.Visible, "wide sidebar rounds only its bottom-left corner")

tabB:Destroy()
check(TW.ActiveTab == tabA and tabA.Page.Visible and #TW.Tabs == 1, "destroying active tab selects another")
check(Mock.Data[tabB.Page].Destroyed and Mock.Data[tabB.Button].Destroyed, "destroyed tab removes its instances")
tabA:Destroy()
check(TW.ActiveTab == nil and #TW.Tabs == 0, "no tabs leaves no active tab")
local tabC = TW:AddTab("Again")
check(TW.ActiveTab == tabC, "tab added after all removed becomes active")
local page = tabC.Page
TW:Destroy()
check(Mock.Data[page].Destroyed, "window destroy destroys tabs")
check(not pcall(tabC.AddGroupbox, tabC, "x"), "destroyed tab rejects groupbox")
check(Mock.UserInputService.InputBegan:Count() == 0, "tab window leaves no connections")
local hx, hy = TW.ButtonHome(800)
check(hx == 748 and hy == 8, "button home is top-right")
check(TW.IsCompact(479) and not TW.IsCompact(480), "compact threshold")
TV:Unload()

reset()
local EV = load()
local EW = EV:CreateWindow({})
local ET = EW:AddTab("Elements")
local EG = ET:AddGroupbox("Group")

local label = EG:AddLabel("Hello")
check(label.Frame.Text == "Hello" and label.Frame.Parent == EG.Container, "label created in container")
label:SetText("Changed")
check(label.Frame.Text == "Changed", "label text changes")
check(not pcall(EG.AddLabel, EG, 5), "label text validated")

local clicks, lastError = 0, nil
local button = EG:AddButton({Text = "Run", Callback = function()
	clicks += 1
end})
check(button.Frame.LayoutOrder > label.Frame.LayoutOrder, "elements keep creation order")
button.Frame.Activated:Fire()
check(clicks == 1, "button callback runs on activation")
button.Frame.MouseButton1Down:Fire()
check(button.Frame.BackgroundColor3 == EV.Theme.Colors.Accent, "button pressed color")
button.Frame.MouseButton1Up:Fire()
check(button.Frame.BackgroundColor3 == EV.Theme.Colors.Element, "button released color")
button.Frame.MouseButton1Down:Fire()
button.Frame.MouseLeave:Fire()
check(button.Frame.BackgroundColor3 == EV.Theme.Colors.Element, "button leave resets color")
local failing = EG:AddButton({Text = "Fail", Callback = function()
	error("boom")
end})
local warningsBefore = #Mock.Warnings
failing.Frame.Activated:Fire()
check(#Mock.Warnings == warningsBefore + 1 and Mock.Warnings[#Mock.Warnings]:find("boom"), "callback error becomes warning")
button.Frame.Activated:Fire()
check(clicks == 2, "button works after another callback failed")
EG:AddButton({Text = "No callback"}).Frame.Activated:Fire()
check(true, "button without callback is safe")
check(not pcall(EG.AddButton, EG, {}), "button requires Text")
check(not pcall(EG.AddButton, EG, {Text = "x", Callbck = function() end}), "button rejects unknown option")
check(not pcall(EG.AddButton, EG, {Text = "x", Callback = 5}), "button validates Callback")
check(not pcall(EG.AddButton, EG, "x"), "button requires options table")
button:SetText("Renamed")
check(button.Frame.Text == "Renamed", "button text changes")

local seen = {}
local toggle = EG:AddToggle("God", {Text = "God mode", Callback = function(value)
	table.insert(seen, value)
end})
check(EV.Toggles.God == toggle and toggle.Value == false, "toggle registered with default false")
check(toggle.Track.BackgroundColor3 == EV.Theme.Colors.Outline and not toggle.Gradient.Enabled and toggle.Knob.Position.X.Offset == 3, "toggle off visuals")
toggle.Row.Activated:Fire()
check(toggle.Value == true and seen[1] == true, "activation turns toggle on and calls back")
check(toggle.Gradient.Enabled and toggle.Gradient.Color.Keypoints[1] == EV.Theme.Colors.Accent and toggle.Gradient.Color.Keypoints[2] == EV.Theme.Colors.Accent2 and toggle.Knob.Position.X.Offset == 21, "toggle on visuals use accent gradient")
EV.Theme.Set("Midnight")
check(toggle.Gradient.Color.Keypoints[1] == EV.Theme.Presets.Midnight.Accent and toggle.Gradient.Color.Keypoints[2] == EV.Theme.Presets.Midnight.Accent2, "toggle gradient follows theme while on")
EV.Theme.Set("Default")
local changes = {}
local connection = toggle:OnChanged(function(value)
	table.insert(changes, value)
end)
toggle:SetValue(true)
check(#seen == 1 and #changes == 0, "setting same value fires nothing")
toggle:SetValue(false)
check(#seen == 2 and seen[2] == false and changes[1] == false, "SetValue fires callback and OnChanged")
connection:Disconnect()
toggle:SetValue(true)
check(#changes == 1 and #seen == 3, "disconnected handler stays silent")
check(not pcall(toggle.SetValue, toggle, "yes"), "SetValue requires boolean")
check(not pcall(toggle.OnChanged, toggle, 5), "OnChanged requires function")

local on = EG:AddToggle("Start", {Text = "Starts on", Default = true})
check(on.Value == true and on.Knob.Position.X.Offset == 21 and on.Gradient.Enabled, "Default true renders on")

check(not pcall(EG.AddToggle, EG, "God", {Text = "Dup"}), "duplicate toggle index rejected")
check(EV.Toggles.God == toggle, "duplicate attempt keeps original")
check(not pcall(EG.AddToggle, EG, "", {Text = "x"}), "empty index rejected")
check(not pcall(EG.AddToggle, EG, 5, {Text = "x"}), "non-string index rejected")
check(not pcall(EG.AddToggle, EG, "A", {Text = "x", Default = 1}), "Default must be boolean")
check(not pcall(EG.AddToggle, EG, "A", {Text = "x", Value = true}), "unknown toggle option rejected")
check(not pcall(EG.AddToggle, EG, "A", {}), "toggle requires Text")
check(EV.Toggles.A == nil, "failed toggle registers nothing")

local row = toggle.Row
toggle:Destroy()
check(EV.Toggles.God == nil and Mock.Data[row].Destroyed, "toggle destroy unregisters and removes row")
toggle:SetValue(false)
check(true, "destroyed toggle ignores SetValue")
local again = EG:AddToggle("God", {Text = "Again"})
check(EV.Toggles.God == again, "index reusable after destroy")
toggle:Destroy()
check(EV.Toggles.God == again, "stale destroy does not unregister newer toggle")

EG:Destroy()
check(next(EV.Toggles) == nil, "groupbox destroy unregisters toggles")
check(not pcall(EG.AddLabel, EG, "x"), "destroyed groupbox rejects elements")
local EG2 = ET:AddGroupbox("Second", "Right")
EG2:AddToggle("Kept", {Text = "k"})
check(EV.Toggles.Kept ~= nil, "toggle in second groupbox")
EW:Destroy()
check(next(EV.Toggles) == nil, "window destroy unregisters toggles")
EV:Unload()

reset()
local hui = Instance.new("Folder")
env.gethui = function()
	return hui
end
local W = load()
check(W.Gui.Parent == hui, "gethui preferred")
W:Unload()

env.gethui = function()
	error("boom")
end
W = load()
check(W.Gui.Parent == Mock.CoreGui, "throwing gethui falls back to CoreGui")
W:Unload()

env.gethui = nil
Mock.Services.CoreGui = {}
W = load()
check(W.Gui.Parent == Mock.PlayerGui, "unwritable CoreGui falls back to PlayerGui")
W:Unload()

reset()
local protected = 0
env.syn = {protect_gui = function()
	protected += 1
end}
W = load()
check(protected == 1, "syn.protect_gui called when present")
W:Unload()
env.syn = nil

local Executor = load().Executor
check(Executor.Has.GetHui == false and Executor.Has.Files == false, "capability flags reflect missing functions")
local okWrite = Executor.WriteFile("x", "y")
check(okWrite == false, "WriteFile reports failure without writefile")
local okRead = Executor.ReadFile("x")
check(okRead == false, "ReadFile reports failure without readfile")
check(#Executor.ListFiles("x") == 0, "ListFiles empty without listfiles")
env.Valeria:Unload()

print(("all %d checks passed"):format(passed))
