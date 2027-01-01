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

local SOURCE = "https://raw.githubusercontent.com/SiriusSoftwareLtd/Rayfield/a0d9da4be077af91f95ed2e6a5a74caf4b665ebf/icons.lua"
local FIXTURE = [[return {
	["48px"] = {
		swords = {111, {48, 48}, {10, 20}},
		settings = {111, {48, 48}, {30, 40}},
		home = {222, {48, 48}, {0, 0}},
		info = {333, {48, 48}, {1, 1}},
		["circle-check"] = {333, {48, 48}, {2, 2}},
		["triangle-alert"] = {333, {48, 48}, {3, 3}},
		["circle-x"] = {333, {48, 48}, {4, 4}},
		["bar-chart"] = {444, {48, 48}, {5, 5}},
		broken = {"x"},
	},
	["256px"] = {swords = {999, {256, 256}, {0, 0}}},
}]]

local calls, urls, behavior = 0, {}, "fixture"
game.HttpGet = function(_, url)
	calls += 1
	table.insert(urls, url)
	if behavior == "error" then
		error("HTTP 404")
	elseif behavior == "number" then
		return "return 5"
	elseif behavior == "syntax" then
		return "return {"
	elseif behavior == "empty" then
		return "return {}"
	elseif behavior == "only256" then
		return [[return {["256px"] = {swords = {999, {256, 256}, {0, 0}}}}]]
	end
	return FIXTURE
end

local function fresh()
	env.Valeria = nil
	Mock.NoThumbnail = false
	Mock.UserInputService.TouchEnabled = false
	Mock.UserInputService.KeyboardEnabled = true
	calls, urls, behavior = 0, {}, "fixture"
	return load()
end

local function stroke(instance)
	return instance:FindFirstChildOfClass("UIStroke")
end

local V = fresh()
local Icons = V.Icons
check(Icons == V.Icons and type(Icons.Resolve) == "function", "Valeria.Icons is exposed")

local W = V:CreateWindow({})
local T = W:AddTab("Plain")
local G = T:AddGroupbox("G")
G:AddToggle("a", {Text = "a"})
V:Notify({Text = "plain notification"})
check(calls == 0, "no download happens until a Lucide icon is requested")

local swords = Icons.Resolve("swords")
check(calls == 1 and urls[1] == SOURCE, "first Lucide icon downloads the pinned icon set once")
check(swords.Image == "rbxassetid://111" and swords.RectSize == Vector2.new(48, 48) and swords.RectOffset == Vector2.new(10, 20), "descriptor carries image, rect size and offset")
Icons.Resolve("settings")
Icons.Resolve("nope")
check(calls == 1, "icon set is cached")
check(Icons.Resolve("Swords").Image == swords.Image and Icons.Resolve("  swords  ").Image == swords.Image and Icons.Resolve("lucide:swords").Image == swords.Image, "names are case-insensitive, trimmed and accept the lucide: prefix")
check(Icons.Resolve("house").Name == "home" and Icons.Resolve("chart-bar").Name == "bar-chart", "renamed Lucide icons resolve through aliases")
local missing, reason = Icons.Resolve("nope")
check(missing == nil and reason == "unknown Lucide icon", "unknown names are reported")
check(Icons.Resolve("broken") == nil, "malformed entries are treated as unknown")
check(Icons.Has("swords") and not Icons.Has("nope"), "Has reports availability")

check(Icons.Resolve("rbxassetid://123").Image == "rbxassetid://123", "rbxassetid strings are used directly")
check(Icons.Resolve("rbxassetid://123").RectSize == Vector2.new(0, 0), "direct assets use the whole image")
check(Icons.Resolve(123).Image == "rbxassetid://123", "numbers are asset ids")
check(Icons.Resolve("rbxasset://textures/x.png") ~= nil and Icons.Resolve("rbxthumb://type=Asset&id=1&w=48&h=48") ~= nil, "rbxasset and rbxthumb content is allowed")
check(Icons.Resolve(0) == nil and Icons.Resolve(-5) == nil and Icons.Resolve(1.5) == nil, "invalid asset ids are rejected")
local web = Icons.Resolve("http://example.com/icon.png")
check(web == nil, "web URLs are never loaded as images")
check(Icons.Resolve({}) == nil and Icons.Resolve(nil) == nil and Icons.Resolve(true) == nil, "other types resolve to nothing")

check(pcall(Icons.Check, "swords", "x") and pcall(Icons.Check, 5, "x"), "Check accepts strings and numbers")
check(not pcall(Icons.Check, nil, "x") and not pcall(Icons.Check, {}, "x") and not pcall(Icons.Check, true, "x"), "Check rejects other types")
check(not pcall(Icons.Check, "", "x") and not pcall(Icons.Check, "   ", "x"), "Check rejects blank names")

local list = Icons.List()
local sorted = true
for index = 2, #list do
	sorted = sorted and list[index - 1] <= list[index]
end
check(sorted and table.find(list, "swords") ~= nil and table.find(list, "broken") == nil, "List is sorted and skips malformed entries")

Icons.Register("mine", "rbxassetid://5")
check(Icons.Resolve("mine").Image == "rbxassetid://5" and Icons.Resolve("MINE").Name == "mine", "custom icons resolve case-insensitively")
Icons.Register("sheet", {Image = 7, RectSize = Vector2.new(16, 16), RectOffset = Vector2.new(32, 0)})
check(Icons.Resolve("sheet").RectOffset == Vector2.new(32, 0) and Icons.Resolve("sheet").Image == "rbxassetid://7", "custom icons can carry a sprite rectangle")
Icons.Register("swords", 9)
check(Icons.Resolve("swords").Image == "rbxassetid://9", "custom icons win over the Lucide set")
check(not pcall(Icons.Register, "x", {Image = "http://bad"}) and not pcall(Icons.Register, "x", "nope") and not pcall(Icons.Register, "", 5) and not pcall(Icons.Register, 5, 5), "Register validates its input")
check(not pcall(Icons.Register, "x", {Image = 5, RectSize = 5}), "Register validates rectangles")

local label = Icons.Create(W.Frame, "settings", {Size = UDim2.fromOffset(20, 20)})
check(label.Name == "Icon_settings" and label.Image == "rbxassetid://111" and label.ImageRectOffset == Vector2.new(30, 40) and label.Size.X.Offset == 20 and label.BackgroundTransparency == 1, "Create builds a tinted-ready ImageLabel")
local warningsBefore = #Mock.Warnings
check(Icons.Create(W.Frame, "does-not-exist") == nil, "Create returns nil for an unknown icon")
Icons.Create(W.Frame, "does-not-exist")
check(#Mock.Warnings == warningsBefore + 1 and Mock.Warnings[#Mock.Warnings]:find("does%-not%-exist"), "an unknown icon warns once")
label:Destroy()

Icons.SetSource("https://example.com/other.lua")
local c0 = calls
Icons.Resolve("settings")
check(calls == c0 + 1 and urls[#urls] == "https://example.com/other.lua", "SetSource reloads from the new address")
check(not pcall(Icons.SetSource, "") and not pcall(Icons.SetSource, 5), "SetSource validates its input")
V:Unload()

for _, case in ipairs({"error", "number", "syntax", "empty"}) do
	V = fresh()
	behavior = case
	local before = #Mock.Warnings
	local icon, why = V.Icons.Resolve("swords")
	check(icon == nil and why == "the Lucide icon set is unavailable", "a broken icon set (" .. case .. ") degrades to no icon")
	V.Icons.Resolve("settings")
	V.Icons.Resolve("info")
	check(calls == 1, "a failed download is not retried (" .. case .. ")")
	check(#Mock.Warnings == before + 1 and Mock.Warnings[#Mock.Warnings]:find("Lucide icon set"), "a failed download warns once (" .. case .. ")")
	V.Icons.Register("fallback", 12)
	check(V.Icons.Resolve("fallback") ~= nil and V.Icons.Resolve(55) ~= nil, "custom and direct icons still work when the set is unavailable (" .. case .. ")")
	behavior = "fixture"
	V.Icons.SetSource(SOURCE)
	check(V.Icons.Resolve("swords") ~= nil, "SetSource recovers from a failure (" .. case .. ")")
	V:Unload()
end

V = fresh()
behavior = "only256"
check(V.Icons.Resolve("swords").RectSize == Vector2.new(256, 256), "the 256px sheet is used when 48px is missing")
V:Unload()

V = fresh()
W = V:CreateWindow({})
local a = W:AddTab("Combat", "swords")
local b = W:AddTab("Plain")
local c = W:AddTab("Settings", "rbxassetid://77")
check(a.Icon ~= nil and a.Icon.Parent == a.Button and a.Icon.Name == "Icon_swords", "tab icon is created inside the tab button")
check(a.Icon.Size.X.Offset == 16 and a.Icon.Size.Y.Offset == 16 and a.Icon.ImageRectSize == Vector2.new(48, 48), "tab icon is 16px and uses the sprite rectangle")
check(a.PadLeft == 36 and a.Padding.PaddingLeft.Offset == 36 and a.Icon.Position.X.Offset == -24, "tab text makes room for the icon")
check(b.Icon == nil and b.PadLeft == 12 and b.Padding.PaddingLeft.Offset == 12, "tabs without an icon keep the normal padding")
check(c.Icon.Image == "rbxassetid://77" and c.Icon.Name == "Icon_asset", "tab icons accept asset ids")
check(a.Indicator.Position.X.Offset == 3 - 36 and b.Indicator.Position.X.Offset == 3 - 12, "selection marker stays at the left edge with or without an icon")
check(a.Icon.ImageColor3 == V.Theme.Colors.Accent and c.Icon.ImageColor3 == V.Theme.Colors.TextDim, "selected tab icon is accent coloured, others are dim")
c:Select()
check(c.Icon.ImageColor3 == V.Theme.Colors.Accent and a.Icon.ImageColor3 == V.Theme.Colors.TextDim, "icon colour follows selection")
V.Theme.Set("Rose")
check(c.Icon.ImageColor3 == V.Theme.Presets.Rose.Accent and a.Icon.ImageColor3 == V.Theme.Presets.Rose.TextDim, "icon colour follows the theme")
V.Theme.Set("Default")

Mock.SetViewport(V.Gui, 390, 700)
check(W.Compact and a.Indicator.Size.X.Offset == 36 - 12 and a.Indicator.Position.X.Offset == 12 - 36 and b.Indicator.Size.X.Offset == 0, "compact strip underline covers icon and text")
Mock.SetViewport(V.Gui, 1280, 720)

local before = #W.Tabs
check(not pcall(W.AddTab, W, "Bad", {}) and not pcall(W.AddTab, W, "Bad", "") and #W.Tabs == before, "an invalid tab icon is rejected without creating a tab")
local warnings = #Mock.Warnings
local ghost = W:AddTab("Ghost", "no-such-icon")
check(ghost.Icon == nil and ghost.PadLeft == 12 and #Mock.Warnings == warnings + 1, "an unknown tab icon falls back to a text-only tab with one warning")
ghost:SetIcon("settings")
check(ghost.Icon ~= nil and ghost.PadLeft == 36, "SetIcon adds an icon later")
local oldIcon = ghost.Icon
ghost:SetIcon(nil)
check(ghost.Icon == nil and ghost.PadLeft == 12 and Mock.Data[oldIcon].Destroyed, "SetIcon(nil) removes the icon")
check(not pcall(ghost.SetIcon, ghost, 5.5 == 5.5 and {} or nil), "SetIcon validates its input")
local iconToDestroy = a.Icon
a:Destroy()
check(Mock.Data[iconToDestroy].Destroyed, "destroying a tab destroys its icon")

W:Destroy()
V:Unload()

V = fresh()
W = V:CreateWindow({Title = "Valeria", Icon = "swords"})
check(W.BadgeIcon ~= nil and W.BadgeIcon.Parent == W.Badge and W.BadgeLabel.Text == "" and W.Badge.Visible, "window icon replaces the initial in the badge")
check(W.BadgeIcon.ImageColor3 == V.Theme.Colors.OnAccent, "badge icon uses the on-accent colour")
W:SetIcon(nil)
check(W.BadgeIcon == nil and W.BadgeLabel.Text == "V", "removing the window icon restores the initial")
W:SetIcon("settings")
W:SetTitle("---")
check(W.BadgeIcon ~= nil and W.Badge.Visible, "badge stays visible while an icon is set, even if the title has no letters")
check(not pcall(W.SetIcon, W, {}), "SetIcon validates its input")
check(not pcall(V.CreateWindow, V, {Icon = {}}), "an invalid window icon is rejected")
local W2 = V:CreateWindow({Title = "Hub", Icon = "no-such-icon"})
check(W2.BadgeIcon == nil and W2.BadgeLabel.Text == "H", "an unknown window icon falls back to the initial")
W2:Destroy()
V:Unload()

V = fresh()
W = V:CreateWindow({})
local card = W.UserCard
check(card ~= nil and card.Parent == W.Sidebar, "user card is shown by default")
local function child(parent, name)
	for _, item in ipairs(parent:GetChildren()) do
		if item.Name == name then
			return item
		end
	end
end
check(child(card, "DisplayName").Text == "Dave" and child(card, "UserName").Text == "@davesteinn", "user card shows the display name and handle")
local avatar = child(card, "Avatar")
check(child(avatar, "Photo").Visible and child(avatar, "Photo").Image == "rbxthumb://type=AvatarHeadShot&id=42&w=48&h=48" and not child(avatar, "Initial").Visible, "avatar headshot replaces the initial when it loads")
check(W.TabList.Size.Y.Offset == -56, "tab list leaves room for the user card")
Mock.SetViewport(V.Gui, 390, 700)
check(not card.Visible and W.TabList.Size.Y.Offset == 0, "user card is hidden in the compact layout")
Mock.SetViewport(V.Gui, 1280, 720)
check(card.Visible and W.TabList.Size.Y.Offset == -56, "user card returns in the wide layout")
V:Unload()

V = fresh()
Mock.NoThumbnail = true
W = V:CreateWindow({})
local failedAvatar = child(W.UserCard, "Avatar")
check(not child(failedAvatar, "Photo").Visible and child(failedAvatar, "Initial").Visible ~= false and child(failedAvatar, "Initial").Text == "D", "avatar falls back to the initial when the headshot fails")
V:Unload()

V = fresh()
W = V:CreateWindow({UserCard = false})
check(W.UserCard == nil and W.TabList.Size.Y.Offset == 0, "UserCard = false removes the card")
check(not pcall(V.CreateWindow, V, {UserCard = "yes"}), "UserCard must be a boolean")
V:Unload()

V = fresh()
local plain = V:Notify({Title = "Plain", Text = "no icon"})
check(plain.Icon == nil and calls == 0 and plain.Body.Position.X.Offset == 0, "plain notifications stay icon-free and never download anything")
local ok = V:Notify({Title = "Done", Text = "saved", Type = "Success"})
check(ok.Icon ~= nil and ok.Icon.Name == "Icon_circle-check" and ok.Icon.Parent == ok.Frame, "Type = Success adds the check icon")
check(ok.Icon.ImageColor3 == V.Theme.Colors.Success and ok.Body.Position.X.Offset == 28 and ok.Body.Size.X.Offset == -28, "typed notification colours its icon and puts the text beside it")
check(ok.Body:FindFirstChildOfClass("UIListLayout") ~= nil and ok.Frame:FindFirstChildOfClass("UIListLayout") == nil, "the text list layout never controls the icon")
check(ok.TitleLabel.Parent == ok.Body and ok.TextLabel.Parent == ok.Body, "title and text sit in the body next to the icon")
check(ok.Bar.Parent == ok.Body, "timer bar stays inside the notification body")
local bad = V:Notify({Title = "Oops", Text = "failed", Type = "Error"})
local warn = V:Notify({Title = "Careful", Text = "slow", Type = "Warning"})
local info = V:Notify({Title = "FYI", Text = "info", Type = "Info"})
check(bad.Icon.Name == "Icon_circle-x" and bad.Icon.ImageColor3 == V.Theme.Colors.Danger, "Type = Error uses the x icon in the danger colour")
check(warn.Icon.Name == "Icon_triangle-alert" and warn.Icon.ImageColor3 == V.Theme.Colors.Warning, "Type = Warning uses the triangle icon in the warning colour")
check(info.Icon.Name == "Icon_info" and info.Icon.ImageColor3 == V.Theme.Colors.Accent, "Type = Info uses the info icon in the accent colour")
local custom = V:Notify({Text = "custom", Icon = "swords"})
check(custom.Icon.Name == "Icon_swords" and custom.Icon.ImageColor3 == V.Theme.Colors.Accent, "Icon without Type uses the accent colour")
local override = V:Notify({Text = "override", Type = "Success", Icon = "settings"})
check(override.Icon.Name == "Icon_settings" and override.Icon.ImageColor3 == V.Theme.Colors.Success, "Icon overrides the default icon but keeps the type colour")
V.Theme.Set("Midnight")
check(ok.Dismissed and not override.Dismissed, "the sixth notification pushed out the oldest")
check(override.Icon.ImageColor3 == V.Theme.Presets.Midnight.Success, "notification icon follows the theme")
V.Theme.Set("Default")
check(not pcall(V.Notify, V, {Text = "x", Type = "Loud"}) and not pcall(V.Notify, V, {Text = "x", Type = "success"}), "Type must be Info, Success, Warning or Error")
check(not pcall(V.Notify, V, {Text = "x", Icon = {}}) and not pcall(V.Notify, V, {Text = "x", Icon = ""}), "Notify validates Icon")
V:Unload()

V = fresh()
behavior = "error"
local degraded = V:Notify({Text = "offline", Type = "Success"})
check(degraded.Icon == nil and degraded.Body.Position.X.Offset == 0, "notifications keep working without an icon when the icon set is unavailable")
V:Unload()

V = fresh()
W = V:CreateWindow({})
G = W:AddTab("Main"):AddGroupbox("G")
local rows = {
	toggle = G:AddToggle("T", {Text = "t"}).Row,
	button = G:AddButton({Text = "b"}).Frame,
	slider = G:AddSlider("S", {Text = "s", Min = 0, Max = 10}).Frame,
	dropdown = G:AddDropdown("D", {Text = "d", Values = {"a"}}).Button,
	input = G:AddInput("I", {Text = "i"}).Frame,
	keybind = G:AddKeybind("K", {Text = "k"}).Frame,
	color = G:AddColorPicker("C", {Text = "c"}).Frame,
}
for name, row in pairs(rows) do
	local s = stroke(row)
	check(s ~= nil and s.Transparency == V.Theme.RowStroke and s.Color == V.Theme.Colors.Outline, name .. " row has a soft outline")
end
V.Theme.Set("Light")
check(stroke(rows.toggle).Color == V.Theme.Presets.Light.Outline, "row outline follows the theme")
V.Theme.Set("Default")
local chip = V.Options.S.Control.ValueLabel
check(chip.BackgroundTransparency == 0 and chip.BackgroundColor3 == V.Theme.Colors.Surface and chip:FindFirstChildOfClass("UICorner") ~= nil, "slider value is shown in a rounded chip")
V:Unload()

V = fresh()
W = V:CreateWindow({})
local cardBefore = W.UserCard.Position
local bodyHeight = W.Body.Size.Y.Offset
check(bodyHeight == W.Height - 38 and W.Body.Size.Y.Scale == 0, "body has a fixed pixel height, not a share of the window")
local seen = {}
local realPlay = Mock.TweenService.Create
Mock.TweenService.Create = function(service, instance, info, properties)
	local tween = realPlay(service, instance, info, properties)
	local play = tween.Play
	tween.Play = function(...)
		if instance == W.Frame then
			table.insert(seen, {Body = W.Body.Size.Y.Offset, Card = W.UserCard.Position})
		end
		return play(...)
	end
	return tween
end
W:SetMinimized(true)
check(#seen == 1 and seen[1].Body == bodyHeight, "body keeps its height while the window collapses")
check(W.Body.Size.Y.Offset == bodyHeight and W.UserCard.Position == cardBefore, "profile card does not move during minimize")
check(W.Frame.Size.Y.Offset == 38, "window collapses to the title bar")
Mock.Flush()
check(not W.Body.Visible, "body is hidden once the window has collapsed")
W:SetMinimized(false)
check(W.Body.Visible and W.Body.Size.Y.Offset == bodyHeight and W.UserCard.Position == cardBefore, "restore shows the body at the same height")
Mock.TweenService.Create = realPlay
Mock.SetViewport(V.Gui, 600, 300)
check(W.Body.Size.Y.Offset == W.Height - 38, "body height follows the window when the screen changes")
W:SetMinimized(true)
Mock.SetViewport(V.Gui, 1280, 720)
check(W.Frame.Size.Y.Offset == 38 and W.Body.Size.Y.Offset == W.Height - 38, "resizing while minimized keeps the window collapsed and the body sized")
V:Unload()

V = fresh()
local desktop = V:CreateWindow({})
check(desktop.Width == 560 and desktop.Height == 380 and desktop.Scale == 1, "desktop keeps 560x380 at full scale")
check(desktop.UIScale.Scale == 1 and desktop.Frame.Size.X.Offset == 560, "desktop frame size equals its screen size")
check(not desktop.Compact and not desktop.Stacked, "desktop shows the sidebar and two columns")
V:Unload()

V = fresh()
Mock.UserInputService.TouchEnabled = true
Mock.UserInputService.KeyboardEnabled = false
Mock.SetViewport(V.Gui, 750, 332)
local phone = V:CreateWindow({})
check(phone.Scale == 0.85 and phone.UIScale.Scale == 0.85, "phones scale the content to 85 percent by default")
check(phone.Width == 560 and phone.Height == 282, "the window keeps its normal size on the phone screen")
check(phone.Width <= 750 * 0.92 and phone.Height <= 332 * 0.85, "the window still fits the Delta test screen")
local logicalWidth, logicalHeight = phone:_Logical()
check(math.abs(phone.Frame.Size.X.Offset * phone.Scale - phone.Width) < 0.001, "frame size times scale equals the on-screen width")
check(math.abs(phone.Frame.Size.Y.Offset * phone.Scale - phone.Height) < 0.001, "frame size times scale equals the on-screen height")
check(math.abs(logicalWidth - 560 / 0.85) < 0.001, "content is laid out in a larger logical space, so more of it fits")
check(not phone.Compact and not phone.Stacked, "the scaled phone window has room for the sidebar and two columns")
check(math.abs(phone.Body.Size.Y.Offset - (logicalHeight - 38)) < 0.001, "body height is in logical pixels")
phone:SetMinimized(true)
check(phone.Frame.Size.Y.Offset == 38, "minimized bar is 38 logical pixels, about 32 on screen")
phone:SetMinimized(false)
check(math.abs(phone.Frame.Size.Y.Offset - logicalHeight) < 0.001, "restore returns to the logical height")
phone:SetPosition(5000, 5000)
check(phone.Y == 332 - 38 * 0.85, "dragging uses the scaled title bar height to keep it reachable")
V:Unload()

V = fresh()
Mock.UserInputService.TouchEnabled = true
Mock.UserInputService.KeyboardEnabled = false
Mock.SetViewport(V.Gui, 390, 780)
local portrait = V:CreateWindow({})
check(portrait.Width == 358 and portrait.Height == 380 and portrait.Scale == 0.85, "phone portrait keeps the window size and scales the content")
check(portrait.Compact and portrait.Stacked, "phone portrait still uses the tab strip and one column")
V:Unload()

V = fresh()
W = V:CreateWindow({Scale = 0.7})
check(W.Scale == 0.7 and W.UIScale.Scale == 0.7 and W.Width == 560, "an explicit Scale is honoured on PC")
local before = W.Frame.Size.X.Offset
W:SetScale(1)
check(W.Scale == 1 and W.UIScale.Scale == 1 and W.Frame.Size.X.Offset == 560 and before > 560, "SetScale resizes the content, not the window")
check(W.Width == 560 and W.Height == 380, "SetScale keeps the on-screen window size")
W:SetScale(1.5)
check(W.Stacked, "enlarging the content can switch to one column")
W:SetScale(1)
check(not W.Stacked, "shrinking back restores two columns")
check(not pcall(W.SetScale, W, 0.4) and not pcall(W.SetScale, W, 1.6) and not pcall(W.SetScale, W, "1") and not pcall(W.SetScale, W, 0 / 0), "SetScale rejects values outside 0.5 to 1.5")
check(not pcall(V.CreateWindow, V, {Scale = 2}) and not pcall(V.CreateWindow, V, {Scale = "big"}), "CreateWindow validates Scale")
local wide = V:CreateWindow({Size = UDim2.fromOffset(500, 300)})
check(not wide.Compact and wide.Stacked, "a 500px window at full scale is too narrow for two columns")
check(W.Stacks(519, false) and not W.Stacks(520, false) and W.Stacks(900, true), "columns stack below 380px of content or in the compact layout")
V:Unload()

print(("all %d checks passed"):format(passed))
