local env = getgenv()
Mock.NoThumbnail = true
game.HttpGet = function()
	return [[return {["48px"] = {
		swords = {1, {48, 48}, {0, 0}},
		eye = {1, {48, 48}, {0, 0}},
		["map-pin"] = {1, {48, 48}, {0, 0}},
		settings = {1, {48, 48}, {0, 0}},
		home = {1, {48, 48}, {0, 0}},
		info = {1, {48, 48}, {0, 0}},
		["circle-check"] = {1, {48, 48}, {0, 0}},
		["triangle-alert"] = {1, {48, 48}, {0, 0}},
		["circle-x"] = {1, {48, 48}, {0, 0}},
		user = {1, {48, 48}, {0, 0}},
		zap = {1, {48, 48}, {0, 0}},
		crosshair = {1, {48, 48}, {0, 0}},
	}}]]
end
Mock.FreezeLongTweens = true

local function load()
	return loadstring("local typeof, warn = Mock.typeof, Mock.warn " .. BUNDLE, "=Valeria")()
end

local function escape(text)
	return (text:gsub('[%c"\\]', function(c)
		return ("\\u%04x"):format(c:byte())
	end))
end

local function number(n)
	return ("%.4f"):format(n)
end

local function serialize(value)
	local kind = typeof(value)
	if kind == "number" then
		return number(value)
	elseif kind == "boolean" then
		return tostring(value)
	elseif kind == "string" then
		return '"' .. escape(value) .. '"'
	elseif kind == "UDim2" then
		return ('{"t":"UDim2","v":[%s,%s,%s,%s]}'):format(
			number(value.X.Scale), number(value.X.Offset), number(value.Y.Scale), number(value.Y.Offset)
		)
	elseif kind == "UDim" then
		return ('{"t":"UDim","v":[%s,%s]}'):format(number(value.Scale), number(value.Offset))
	elseif kind == "Color3" then
		return ('{"t":"Color3","v":[%s,%s,%s]}'):format(number(value.R), number(value.G), number(value.B))
	elseif kind == "EnumItem" then
		return ('{"t":"Enum","v":"%s"}'):format(value.Name)
	elseif kind == "ColorSequence" then
		return ('{"t":"ColorSequence","v":[[%s,%s,%s],[%s,%s,%s]]}'):format(
			number(value.Keypoints[1].R), number(value.Keypoints[1].G), number(value.Keypoints[1].B),
			number(value.Keypoints[2].R), number(value.Keypoints[2].G), number(value.Keypoints[2].B)
		)
	elseif kind == "NumberSequence" then
		return ('{"t":"NumberSequence","v":[%s,%s]}'):format(number(value.Values[1]), number(value.Values[2] or value.Values[1]))
	elseif kind == "Vector2" then
		return ('{"t":"Vector2","v":[%s,%s]}'):format(number(value.X), number(value.Y))
	end
	return "null"
end

local function dump(instance)
	local data = Mock.Data[instance]
	local props = {}
	for key, value in pairs(data.Props) do
		if key ~= "AbsoluteSize" then
			table.insert(props, ('"%s":%s'):format(key, serialize(value)))
		end
	end
	table.sort(props)
	local kids = {}
	for _, child in ipairs(data.Children) do
		table.insert(kids, dump(child))
	end
	return ('{"c":"%s","p":{%s},"k":[%s]}'):format(data.ClassName, table.concat(props, ","), table.concat(kids, ","))
end

local function fill(window)
	local main = window:AddTab("Main", "home")
	local player = main:AddGroupbox("Player")
	player:AddLabel("Movement options. This label is long enough to wrap onto a second line.")
	player:AddToggle("God", {Text = "God mode", Default = true})
	player:AddToggle("Noclip", {Text = "Noclip"})
	player:AddSlider("Speed", {Text = "Walk speed", Min = 16, Max = 200, Default = 96, Rounding = 1, Suffix = " studs"})
	player:AddInput("Name", {Text = "Display name", Default = "Player", Placeholder = "type here"})
	player:AddButton({Text = "Reset character"})
	local combat = main:AddGroupbox("Combat", "Right")
	combat:AddToggle("Aim", {Text = "Aim assist"})
	combat:AddDropdown("Mode", {Text = "Aim mode", Values = {"Fast", "Balanced", "Accurate"}, Default = "Balanced"})
	combat:AddDropdown("Tags", {Text = "Tags", Values = {"Alpha", "Beta", "Gamma"}, Multi = true, Default = {Alpha = true, Gamma = true}})
	combat:AddKeybind("Fly", {Text = "Fly", Default = Enum.KeyCode.F})
	combat:AddColorPicker("Accent", {Text = "Accent", Default = Color3.fromRGB(150, 110, 255)})
	local more = main:AddGroupbox("Extra settings", "Left")
	more:AddToggle("LongName", {Text = "A toggle with a very long caption that must truncate", Default = true})
	more:AddButton({Text = "Another action"})
	local visuals = window:AddTab("Visuals", "eye")
	visuals:AddGroupbox("ESP"):AddToggle("Boxes", {Text = "Boxes"})
	window:AddTab("Teleport", "map-pin")
	window:AddTab("Settings", "settings")
	window:AddTab("Credits", "user")
	return main
end

local function scenario(name, width, height, touch, action)
	env.Valeria = nil
	Mock.UserInputService.TouchEnabled = touch
	Mock.UserInputService.KeyboardEnabled = not touch
	local V = load()
	Mock.SetViewport(V.Gui, width, height)
	local window = V:CreateWindow({Title = "Valeria", Subtitle = "v" .. V.Version, Icon = "zap"})
	fill(window)
	if action then
		action(V, window)
	end
	Mock.Flush()
	print(("@@SCENARIO %s %d %d"):format(name, width, height))
	print(dump(V.Gui))
	V:Unload()
end

scenario("desktop", 1280, 720, false)
scenario("desktop_second_tab", 1280, 720, false, function(_, window)
	window.Tabs[2]:Select()
end)
scenario("midnight", 1280, 720, false, function(V)
	V.Theme.Set("Midnight")
end)
scenario("minimized", 1280, 720, false, function(_, window)
	window:SetMinimized(true)
end)
scenario("phone_landscape", 800, 360, true)
scenario("delta_landscape", 750, 332, true)
scenario("phone_landscape_dropdown", 800, 360, true, function(V, window)
	local dropdown = V.Options.Mode
	dropdown:SetOpen(true)
end)
scenario("desktop_colors", 1280, 720, false, function(V)
	V.Options.Accent:SetOpen(true)
end)
scenario("phone_landscape_notify", 800, 360, true, function(V)
	V:Notify({Title = "Loaded", Text = "Valeria is ready. Tap a notification to close it.", Duration = 10, Type = "Info"})
	V:Notify({Title = "Config saved", Text = "Saved as main.json", Duration = 10, Type = "Success"})
end)
scenario("phone_portrait", 390, 780, true)
scenario("light", 1280, 720, false, function(V)
	V.Theme.Set("Light")
end)
scenario("rose_dropdown_long", 1280, 720, false, function(V, window)
	V.Theme.Set("Rose")
	local values = {}
	for index = 1, 12 do
		values[index] = "Option " .. index
	end
	V.Options.Mode:SetValues(values)
	V.Options.Mode:SetValue("Option 2")
	V.Options.Mode:SetOpen(true)
end)
scenario("phone_portrait_notify", 390, 780, true, function(V)
	V:Notify({Title = "Loaded", Text = "Valeria is ready.", Duration = 10})
end)
