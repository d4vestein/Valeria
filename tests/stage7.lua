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
local holder = V.NotifyHolder
check(holder.Parent == V.Gui and holder.Size.X.Offset == 280, "holder sits in gui with fixed width")
check(holder.ZIndex > 1, "holder draws above windows")

local first = V:Notify({Title = "Hello", Text = "World", Duration = 3})
check(#V.Notifications == 1 and first.Frame.Parent == holder, "notification added to holder")
check(first.TitleLabel.Text == "Hello" and first.TextLabel.Text == "World", "title and text set")
check(first.TextLabel.TextWrapped == true, "body wraps")

local default = V:Notify({Text = "Only text"})
check(default.TitleLabel.Text == "Valeria", "default title")
check(default.Frame.LayoutOrder > first.Frame.LayoutOrder, "newer notification stacks after older")

Mock.Advance(2.9)
check(not first.Dismissed, "not dismissed before duration")
Mock.Advance(0.2)
check(first.Dismissed and Mock.Data[first.Frame].Destroyed, "auto-dismiss after duration")
check(#V.Notifications == 1 and V.Notifications[1] == default, "active list updated")
Mock.Advance(2)
check(default.Dismissed, "default duration is 5 seconds")

local tapped = V:Notify({Text = "Tap me", Duration = 10})
tapped.Frame.Activated:Fire()
check(tapped.Dismissed and #V.Notifications == 0, "tap dismisses")
Mock.Advance(20)
check(#V.Notifications == 0, "late timer after manual dismiss is harmless")

local list = {}
for index = 1, 7 do
	list[index] = V:Notify({Text = "n" .. index, Duration = 30})
end
check(#V.Notifications == 5, "at most five visible")
check(list[1].Dismissed and list[2].Dismissed and not list[3].Dismissed, "oldest dropped first")

check(not pcall(V.Notify, V, {}), "Text required")
check(not pcall(V.Notify, V, {Text = 5}), "Text must be string")
check(not pcall(V.Notify, V, {Text = "x", Duration = 0}), "Duration must be positive")
check(not pcall(V.Notify, V, {Text = "x", Duration = "5"}), "Duration must be number")
check(not pcall(V.Notify, V, {Text = "x", Time = 5}), "unknown option rejected")
check(not pcall(V.Notify, V, "x"), "options must be table")

Mock.SetViewport(V.Gui, 250, 500)
check(holder.Size.X.Offset == 226, "holder shrinks on narrow screens")
Mock.SetViewport(V.Gui, 1280, 720)
check(holder.Size.X.Offset == 280, "holder restores width")

V.Theme.Set("Midnight")
check(list[7].Frame.BackgroundColor3 == V.Theme.Presets.Midnight.Surface, "notification follows theme")
V.Theme.Set("Default")

local remaining = list[7]
V:Unload()
check(remaining.Dismissed and #V.Notifications == 0, "unload dismisses notifications")
check(Mock.Data[holder].Destroyed, "unload destroys holder")
check(V.Gui:GetPropertyChangedSignal("AbsoluteSize"):Count() == 0, "unload disconnects holder resize")
Mock.Advance(60)
check(true, "timers after unload are harmless")
check(not pcall(V.Notify, V, {Text = "x"}), "Notify after unload errors")

print(("all %d checks passed"):format(passed))
