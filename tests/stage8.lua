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

local function build(V)
	local W = V:CreateWindow({})
	local G = W:AddTab("Main"):AddGroupbox("All")
	G:AddToggle("God", {Text = "God"})
	G:AddSlider("Speed", {Text = "Speed", Min = 0, Max = 100, Default = 10, Rounding = 1})
	G:AddInput("Name", {Text = "Name", Default = "abc"})
	G:AddDropdown("Mode", {Text = "Mode", Values = {"A", "B", "C"}, Default = "A"})
	G:AddDropdown("Tags", {Text = "Tags", Values = {"X", "Y", 3}, Multi = true, Default = {X = true}})
	G:AddKeybind("Fly", {Text = "Fly", Default = Enum.KeyCode.F})
	G:AddColorPicker("Accent", {Text = "Accent", Default = Color3.fromRGB(255, 0, 0)})
	G:AddLabel("Not saved")
	G:AddButton({Text = "Not saved"})
	return W, G
end

check(Mock.HttpService:JSONDecode(Mock.HttpService:JSONEncode({a = {1, 2}, b = "x\"y", c = true})).b == "x\"y", "mock json round trip")

Mock.RemoveFileApi()
env.Valeria = nil
local N = load()
build(N)
local ok, message = N:SaveConfig("main")
check(ok == false and message:find("writefile"), "save without file api fails softly")
ok, message = N:LoadConfig("main")
check(ok == false and message:find("readfile"), "load without file api fails softly")
ok = N:DeleteConfig("main")
check(ok == false, "delete without file api fails softly")
check(#N:ListConfigs() == 0, "list without file api is empty")
N:Unload()

Mock.InstallFileApi()
env.Valeria = nil
local V = load()
local W = build(V)

V.Toggles.God:SetValue(true)
V.Options.Speed:SetValue(42)
V.Options.Name:SetValue("hello \"world\"")
V.Options.Mode:SetValue("C")
V.Options.Tags:SetValue({Y = true, [3] = true})
V.Options.Fly:SetKey(Enum.KeyCode.G)
V.Options.Accent:SetValue(Color3.fromRGB(18, 52, 86))

ok, message = V:SaveConfig("main")
check(ok == true and message == nil, "save succeeds")
check(Mock.Files["Valeria/main.json"] ~= nil, "file written to Valeria/main.json")
check(Mock.Folders.Valeria == true, "config folder created")
local saved = Mock.HttpService:JSONDecode(Mock.Files["Valeria/main.json"])
check(saved.Version == 1 and saved.Toggles.God == true, "toggle saved")
check(saved.Options.Speed.Type == "Slider" and saved.Options.Speed.Value == 42, "slider saved")
check(saved.Options.Accent.Value == "#123456", "color saved as hex")
check(saved.Options.Fly.Value == "G", "keybind saved as key name")
check(#saved.Options.Tags.Value == 2 and saved.Options.Tags.Value[1] == "Y" and saved.Options.Tags.Value[2] == 3, "multi dropdown saved as ordered list with numbers")
check(saved.Options.Mode.Value == "C" and saved.Options.Name.Value == "hello \"world\"", "single dropdown and input saved")

V.Toggles.God:SetValue(false)
V.Options.Speed:SetValue(1)
V.Options.Name:SetValue("other")
V.Options.Mode:SetValue("A")
V.Options.Tags:SetValue({})
V.Options.Fly:SetKey(Enum.KeyCode.H)
V.Options.Accent:SetValue(Color3.fromRGB(0, 0, 0))

local fired = {}
V.Toggles.God:OnChanged(function(value)
	table.insert(fired, value)
end)
local skipped
ok, skipped = V:LoadConfig("main")
check(ok == true and skipped == 0, "load succeeds with no skipped entries")
check(V.Toggles.God.Value == true and fired[1] == true, "toggle restored and fires OnChanged")
check(V.Options.Speed.Value == 42, "slider restored")
check(V.Options.Name.Value == "hello \"world\"", "input restored")
check(V.Options.Mode.Value == "C", "dropdown restored")
check(V.Options.Tags.Value.Y == true and V.Options.Tags.Value[3] == true and V.Options.Tags.Value.X == nil, "multi dropdown restored")
check(V.Options.Fly.Key == Enum.KeyCode.G, "keybind restored")
check(V.Options.Accent.Value == Color3.fromRGB(18, 52, 86), "color restored")

V:SaveConfig("second")
V:SaveConfig("alpha")
Mock.Files["Valeria/notes.txt"] = "x"
Mock.Files["Other/elsewhere.json"] = "{}"
local list = V:ListConfigs()
check(#list == 3 and list[1] == "alpha" and list[2] == "main" and list[3] == "second", "list returns sorted json names in folder only")
ok = V:DeleteConfig("second")
check(ok == true and Mock.Files["Valeria/second.json"] == nil, "delete removes file")
ok, message = V:DeleteConfig("second")
check(ok == false and message == "file not found", "deleting missing file fails softly")
ok, message = V:LoadConfig("missing")
check(ok == false and message == "file not found", "loading missing file fails softly")

for _, bad in ipairs({"", "../escape", "a/b", "a\\b", "con:fig", " lead", "trail ", ("x"):rep(65), 5}) do
	local good, reason = V:SaveConfig(bad)
	check(good == false and reason == "invalid config name", "rejects config name " .. tostring(bad))
end
check(V:SaveConfig("My config_1-2") == true, "accepts letters digits space underscore dash")

Mock.Files["Valeria/broken.json"] = "{not json"
ok, message = V:LoadConfig("broken")
check(ok == false and message == "invalid config file", "corrupt json rejected")
Mock.Files["Valeria/future.json"] = '{"Version":99,"Toggles":{},"Options":{}}'
ok, message = V:LoadConfig("future")
check(ok == false and message == "invalid config file", "unknown version rejected")
Mock.Files["Valeria/array.json"] = '[1,2,3]'
ok = V:LoadConfig("array")
check(ok == false, "non-object config rejected")

V.Options.Speed:SetValue(5)
local warningsBefore = #Mock.Warnings
Mock.Files["Valeria/partial.json"] = Mock.HttpService:JSONEncode({
	Version = 1,
	Toggles = {God = "yes", Ghost = true},
	Options = {
		Speed = {Type = "Slider", Value = 77},
		Mode = {Type = "Dropdown", Value = "Z"},
		Fly = {Type = "Keybind", Value = 5},
		Accent = {Type = "ColorPicker", Value = "#GGGGGG"},
		Name = {Type = "Slider", Value = 1},
		Tags = "garbage",
		Unknown = {Type = "Slider", Value = 1},
	},
})
ok, skipped = V:LoadConfig("partial")
check(ok == true and skipped == 6, "invalid entries skipped and counted")
check(V.Options.Speed.Value == 77, "valid entry still applied")
check(V.Toggles.God.Value == true and V.Options.Mode.Value == "C", "invalid entries leave values untouched")
check(#Mock.Warnings == warningsBefore + 1 and Mock.Warnings[#Mock.Warnings]:find("skipped 6"), "one warning reports skipped count")

V:SetConfigFolder("MyHub")
V:SaveConfig("main")
check(Mock.Files["MyHub/main.json"] ~= nil and Mock.Folders.MyHub, "custom folder used")
check(#V:ListConfigs() == 1, "list uses custom folder")
check(not pcall(V.SetConfigFolder, V, "../x"), "invalid folder rejected")
check(V.ConfigFolder == "MyHub", "folder unchanged after rejection")

local writes = 0
env.writefile = function()
	writes += 1
	error("disk full")
end
ok, message = V:SaveConfig("main")
check(ok == false and message:find("disk full") and writes == 1, "write error reported, not raised")
Mock.InstallFileApi()

W:Destroy()
check(V:SaveConfig("empty") == true, "save with no elements works")
local empty = Mock.HttpService:JSONDecode(Mock.Files["MyHub/empty.json"])
check(next(empty.Toggles) == nil and next(empty.Options) == nil, "empty config has empty sections")
V:Unload()

print(("all %d checks passed"):format(passed))
