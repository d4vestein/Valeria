local EXPECTED_VERSION = "0.10.1"
local CONFIG_FOLDER = "ValeriaSelfTest"

local UserInputService = game:GetService("UserInputService")

local env = getgenv and getgenv() or _G
local SOURCE = env.ValeriaSelfTestSource or "https://raw.githubusercontent.com/d4vestein/Valeria/main/dist/Valeria.lua"
local lines = {}
local passed, failed = 0, 0

local function log(text)
	table.insert(lines, text)
	print(text)
end

local function check(name, fn)
	local ok, result = pcall(fn)
	if ok and result ~= false then
		passed += 1
		log("[PASS] " .. name)
	else
		failed += 1
		log("[FAIL] " .. name .. (ok and "" or (": " .. tostring(result))))
	end
end

local function settle()
	for _ = 1, 3 do
		task.wait()
	end
end

local executorName = "unknown"
if type(env.identifyexecutor) == "function" then
	local ok, name, version = pcall(env.identifyexecutor)
	if ok then
		executorName = tostring(name) .. (version and (" " .. tostring(version)) or "")
	end
end
local camera = workspace.CurrentCamera
log("Valeria self-test " .. EXPECTED_VERSION)
log("Source: " .. SOURCE)
log("Executor: " .. executorName)
log(("Device: touch=%s keyboard=%s viewport=%dx%d"):format(
	tostring(UserInputService.TouchEnabled),
	tostring(UserInputService.KeyboardEnabled),
	camera and camera.ViewportSize.X or 0,
	camera and camera.ViewportSize.Y or 0
))
local functions = {}
for _, name in ipairs({"getgenv", "gethui", "protectgui", "writefile", "readfile", "isfile", "delfile",
	"makefolder", "isfolder", "listfiles", "setclipboard", "identifyexecutor"}) do
	table.insert(functions, name .. "=" .. (type(env[name]) == "function" and "yes" or "no"))
end
log("Functions: " .. table.concat(functions, " "))
log("syn.protect_gui: " .. ((type(env.syn) == "table" and type(env.syn.protect_gui) == "function") and "yes" or "no"))

local source
check("download bundle", function()
	source = game:HttpGet(SOURCE)
	return type(source) == "string" and #source > 1000
end)

local function fresh()
	local chunk, message = loadstring(source)
	assert(chunk, message)
	return chunk()
end

local Valeria
check("load bundle", function()
	Valeria = fresh()
	return type(Valeria) == "table" and type(Valeria.CreateWindow) == "function"
end)

if not Valeria then
	log(("RESULT: %d passed, %d failed (stopped: library did not load)"):format(passed, failed))
	if type(env.setclipboard) == "function" then
		pcall(env.setclipboard, table.concat(lines, "\n"))
	end
	return
end

log("Version: " .. tostring(Valeria.Version))
check("library version matches self-test", function()
	assert(Valeria.Version == EXPECTED_VERSION, ("loaded %s, expected %s (old cached file)"):format(tostring(Valeria.Version), EXPECTED_VERSION))
end)
log("GUI parent: " .. Valeria.Gui.Parent:GetFullName())

check("re-execute keeps a single GUI", function()
	local parent = Valeria.Gui.Parent
	Valeria = fresh()
	settle()
	local count = 0
	for _, child in ipairs(parent:GetChildren()) do
		if child.Name == "Valeria" and child:IsA("ScreenGui") then
			count += 1
		end
	end
	assert(count == 1, "found " .. count .. " Valeria GUIs")
end)

local Window, Tab, Left, Right
check("create window, tab and groupboxes", function()
	Window = Valeria:CreateWindow({Title = "Valeria", Subtitle = "self-test"})
	Tab = Window:AddTab("Main", "house")
	Window:AddTab("Second", "swords")
	Left = Tab:AddGroupbox("Left side")
	Right = Tab:AddGroupbox("Right side", "Right")
end)

if not Window then
	log(("RESULT: %d passed, %d failed (stopped: window failed)"):format(passed, failed))
	return
end

local callbacks = {}
local function track(name)
	return function(value)
		callbacks[name] = value
	end
end

check("create every element", function()
	Left:AddLabel("A label long enough to wrap onto a second line inside the groupbox.")
	Left:AddButton({Text = "Button", Callback = track("Button")})
	Left:AddToggle("SelfToggle", {Text = "Toggle", Callback = track("Toggle")})
	Left:AddSlider("SelfSlider", {Text = "Slider", Min = 0, Max = 100, Default = 25, Rounding = 1, Suffix = "%", Callback = track("Slider")})
	Left:AddInput("SelfInput", {Text = "Input", Default = "abc", Placeholder = "type", Callback = track("Input")})
	Right:AddDropdown("SelfDropdown", {Text = "Dropdown", Values = {"A", "B", "C"}, Default = "A", Callback = track("Dropdown")})
	Right:AddDropdown("SelfMulti", {Text = "Multi", Values = {"X", "Y", "Z"}, Multi = true, Default = {X = true}})
	Right:AddKeybind("SelfKeybind", {Text = "Keybind", Default = Enum.KeyCode.F})
	Right:AddColorPicker("SelfColor", {Text = "Color", Default = Color3.fromRGB(255, 0, 0), Callback = track("Color")})
end)
settle()

local function onScreen(item)
	local origin = Valeria.Gui.AbsolutePosition
	local viewport = Valeria.Gui.AbsoluteSize
	local position = item.AbsolutePosition - origin
	local size = item.AbsoluteSize
	assert(position.X >= -1 and position.Y >= -1, ("position %d, %d"):format(position.X, position.Y))
	assert(position.X + size.X <= viewport.X + 1, ("right edge %d > %d"):format(position.X + size.X, viewport.X))
	assert(position.Y + size.Y <= viewport.Y + 1, ("bottom edge %d > %d"):format(position.Y + size.Y, viewport.Y))
end

log(("GUI area: position %s size %s"):format(tostring(Valeria.Gui.AbsolutePosition), tostring(Valeria.Gui.AbsoluteSize)))

check("window is inside the screen", function()
	assert(Window.Frame.AbsoluteSize.X > 100 and Window.Frame.AbsoluteSize.Y > 100, "window size " .. tostring(Window.Frame.AbsoluteSize))
	onScreen(Window.Frame)
end)

check("groupboxes grow to fit their elements", function()
	assert(Left.Frame.AbsoluteSize.Y > 150, "left groupbox height " .. Left.Frame.AbsoluteSize.Y)
	assert(Right.Frame.AbsoluteSize.Y > 120, "right groupbox height " .. Right.Frame.AbsoluteSize.Y)
end)

check("Lucide icon set loads", function()
	local descriptor, reason = Valeria.Icons.Resolve("swords")
	assert(descriptor, "swords: " .. tostring(reason))
	return descriptor.Image:match("^rbxassetid://%d+$") ~= nil and descriptor.RectSize.X > 0
end)

check("tab icons are shown", function()
	for _, tab in ipairs(Window.Tabs) do
		assert(tab.Icon, tab.Name .. " has no icon")
		local size = tab.Icon.AbsoluteSize
		assert(size.X >= 12 and size.Y >= 12, tab.Name .. " icon size " .. tostring(size))
		local button = tab.Button
		local iconLeft = tab.Icon.AbsolutePosition.X
		assert(iconLeft >= button.AbsolutePosition.X - 1, tab.Name .. " icon sticks out of its tab")
		assert(iconLeft + size.X <= button.AbsolutePosition.X + button.AbsoluteSize.X + 1, tab.Name .. " icon sticks out on the right")
	end
end)

check("tab icon images load", function()
	local images = {}
	for _, tab in ipairs(Window.Tabs) do
		table.insert(images, tab.Icon)
	end
	local waited = 0
	local pending
	repeat
		pending = {}
		for _, image in ipairs(images) do
			local ok, state = pcall(function()
				return image.IsLoaded
			end)
			if not ok then
				error("IsLoaded is not readable on this executor")
			end
			if not state then
				table.insert(pending, image.Image)
			end
		end
		if #pending > 0 then
			task.wait(0.25)
			waited += 0.25
		end
	until #pending == 0 or waited >= 8
	assert(#pending == 0, "images not loaded after 8 s: " .. table.concat(pending, ", "))
end)

check("tab buttons have a visible size", function()
	for _, tab in ipairs(Window.Tabs) do
		local size = tab.Button.AbsoluteSize
		assert(size.X > 20 and size.Y > 20, tab.Name .. " button size " .. tostring(size))
	end
end)

check("no element sticks out of its groupbox horizontally", function()
	local problems = {}
	for _, box in ipairs({Left, Right}) do
		local minX = box.Frame.AbsolutePosition.X - 1
		local maxX = minX + box.Frame.AbsoluteSize.X + 2
		for _, item in ipairs(box.Frame:GetDescendants()) do
			if item:IsA("GuiObject") and item.Visible and item.AbsoluteSize.X > 0 and item.Name ~= "Knob" then
				local x = item.AbsolutePosition.X
				if x < minX or x + item.AbsoluteSize.X > maxX then
					table.insert(problems, item:GetFullName())
				end
			end
		end
	end
	assert(#problems == 0, table.concat(problems, ", "))
end)

check("untruncated text fits its box", function()
	local problems = {}
	for _, item in ipairs(Window.Frame:GetDescendants()) do
		if (item:IsA("TextLabel") or item:IsA("TextButton")) and item.Visible and item.Text ~= ""
			and item.TextTruncate == Enum.TextTruncate.None and not item.TextWrapped
			and item.AutomaticSize == Enum.AutomaticSize.None and item.AbsoluteSize.X > 0 then
			if item.TextBounds.X > item.AbsoluteSize.X + 1 then
				table.insert(problems, ("%s (%q)"):format(item:GetFullName(), item.Text))
			end
		end
	end
	assert(#problems == 0, table.concat(problems, ", "))
end)

check("wrapped label grows in height", function()
	for _, item in ipairs(Left.Container:GetChildren()) do
		if item:IsA("TextLabel") and item.TextWrapped then
			assert(item.AbsoluteSize.Y >= item.TextBounds.Y - 1, "label height " .. item.AbsoluteSize.Y)
			return true
		end
	end
	error("wrapped label not found")
end)

check("toggle SetValue and callback", function()
	Valeria.Toggles.SelfToggle:SetValue(true)
	return Valeria.Toggles.SelfToggle.Value == true and callbacks.Toggle == true
end)

check("slider SetValue clamps and rounds", function()
	local slider = Valeria.Options.SelfSlider
	slider:SetValue(150)
	assert(slider.Value == 100, "clamp gave " .. tostring(slider.Value))
	slider:SetValue(42.4)
	assert(slider.Value == 42, "round gave " .. tostring(slider.Value))
	return callbacks.Slider == 42
end)

check("input SetValue", function()
	Valeria.Options.SelfInput:SetValue("hello")
	return Valeria.Options.SelfInput.TextBox.Text == "hello" and callbacks.Input == "hello"
end)

check("dropdown open, select and close", function()
	local dropdown = Valeria.Options.SelfDropdown
	dropdown:SetOpen(true)
	task.wait(0.4)
	assert(dropdown.List.Visible and dropdown.List.AbsoluteSize.Y > 60, "list height after open animation " .. dropdown.List.AbsoluteSize.Y)
	dropdown:SetValue("C")
	dropdown:SetOpen(false)
	return dropdown.Value == "C" and callbacks.Dropdown == "C"
end)

check("multi dropdown SetValue", function()
	local multi = Valeria.Options.SelfMulti
	multi:SetValue({Y = true, Z = true})
	return multi.Value.Y and multi.Value.Z and not multi.Value.X
end)

check("keybind SetKey", function()
	local keybind = Valeria.Options.SelfKeybind
	local seen
	keybind:OnKeyChanged(function(key)
		seen = key
	end)
	keybind:SetKey(Enum.KeyCode.G)
	return keybind.Key == Enum.KeyCode.G and seen == Enum.KeyCode.G and keybind.Button.Text == "G"
end)

check("color picker SetValue and hex", function()
	local picker = Valeria.Options.SelfColor
	picker:SetValue(Color3.fromRGB(18, 52, 86))
	return picker.HexLabel.Text == "#123456" and callbacks.Color ~= nil
end)

check("minimize and restore", function()
	Window:SetMinimized(true)
	task.wait(0.4)
	assert(Window.Frame.AbsoluteSize.Y < 60, "minimized height " .. Window.Frame.AbsoluteSize.Y)
	Window:SetMinimized(false)
	task.wait(0.4)
	assert(Window.Frame.AbsoluteSize.Y > 100, "restored height " .. Window.Frame.AbsoluteSize.Y)
end)

check("every theme applies", function()
	for _, name in ipairs(Valeria.Theme.List()) do
		assert(Valeria.Theme.Set(name), "could not set " .. name)
	end
	task.wait(0.3)
	Valeria.Theme.Set("Default")
end)

check("notification appears above the window", function()
	local note = Valeria:Notify({Title = "Valeria", Text = "Self-test notification", Duration = 3, Type = "Success"})
	settle()
	assert(note.Icon, "typed notification has no icon")
	assert(note.Icon.AbsolutePosition.X + note.Icon.AbsoluteSize.X <= note.TitleLabel.AbsolutePosition.X + 1, "notification icon overlaps the title")
	assert(note.Frame.AbsoluteSize.Y > 30, "notification height " .. note.Frame.AbsoluteSize.Y)
	assert(Valeria.NotifyHolder.ZIndex > Window.Frame.ZIndex, "notification is not above the window")
end)

if UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled then
	check("mobile toggle button exists and is on screen", function()
		assert(Window.ToggleButton, "no toggle button")
		onScreen(Window.ToggleButton)
	end)
end

local fileApi = type(env.writefile) == "function" and type(env.readfile) == "function" and type(env.isfile) == "function"
if fileApi then
	check("config save, change, load round trip", function()
		Valeria.Toggles.SelfToggle:SetValue(true)
		Valeria.Options.SelfSlider:SetValue(42)
		Valeria.Options.SelfInput:SetValue("hello")
		Valeria.Options.SelfDropdown:SetValue("C")
		Valeria.Options.SelfMulti:SetValue({Y = true, Z = true})
		Valeria.Options.SelfKeybind:SetKey(Enum.KeyCode.G)
		Valeria.Options.SelfColor:SetValue(Color3.fromRGB(18, 52, 86))
		Valeria:SetConfigFolder(CONFIG_FOLDER)
		local ok, message = Valeria:SaveConfig("selftest")
		assert(ok, "save failed: " .. tostring(message))
		Valeria.Toggles.SelfToggle:SetValue(false)
		Valeria.Options.SelfSlider:SetValue(1)
		Valeria.Options.SelfInput:SetValue("changed")
		Valeria.Options.SelfDropdown:SetValue("A")
		Valeria.Options.SelfMulti:SetValue({})
		Valeria.Options.SelfKeybind:SetKey(Enum.KeyCode.H)
		Valeria.Options.SelfColor:SetValue(Color3.fromRGB(0, 0, 0))
		local loaded, skipped = Valeria:LoadConfig("selftest")
		assert(loaded, "load failed: " .. tostring(skipped))
		assert(skipped == 0, "skipped " .. tostring(skipped))
		assert(Valeria.Toggles.SelfToggle.Value == true, "toggle")
		assert(Valeria.Options.SelfSlider.Value == 42, "slider")
		assert(Valeria.Options.SelfInput.Value == "hello", "input")
		assert(Valeria.Options.SelfDropdown.Value == "C", "dropdown")
		assert(Valeria.Options.SelfMulti.Value.Y and Valeria.Options.SelfMulti.Value.Z, "multi")
		assert(Valeria.Options.SelfKeybind.Key == Enum.KeyCode.G, "keybind")
		assert(Valeria.Options.SelfColor.HexLabel.Text == "#123456", "color")
	end)
	if type(env.listfiles) == "function" then
		check("config list", function()
			local names = Valeria:ListConfigs()
			return table.find(names, "selftest") ~= nil
		end)
	end
	if type(env.delfile) == "function" then
		check("config delete", function()
			local ok, message = Valeria:DeleteConfig("selftest")
			assert(ok, tostring(message))
			return not env.isfile(CONFIG_FOLDER .. "/selftest.json")
		end)
	end
else
	check("config reports missing file functions without erroring", function()
		local ok, message = Valeria:SaveConfig("selftest")
		return ok == false and type(message) == "string"
	end)
end

check("unload removes the GUI", function()
	local probe = fresh()
	local gui = probe.Gui
	probe:Unload()
	settle()
	return gui.Parent == nil and env.Valeria == nil
end)

log(("RESULT: %d passed, %d failed"):format(passed, failed))

local reloaded = fresh()
local window = reloaded:CreateWindow({Title = "Valeria", Subtitle = "self-test done", Icon = "zap"})
local tab = window:AddTab("Result", "clipboard-check")
local box = tab:AddGroupbox("Self-test")
box:AddLabel(("%d passed, %d failed"):format(passed, failed))
box:AddLabel("Executor: " .. executorName)
box:AddButton({Text = "Close", Callback = function()
	reloaded:Unload()
end})

local copied = false
if type(env.setclipboard) == "function" then
	copied = pcall(env.setclipboard, table.concat(lines, "\n"))
end
reloaded:Notify({
	Title = failed == 0 and "Self-test passed" or "Self-test found problems",
	Text = copied and "The report was copied to your clipboard. Paste it into the chat."
		or "Copy the report from the developer console (F9) and paste it into the chat.",
	Duration = 15,
})
