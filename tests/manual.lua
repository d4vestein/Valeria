local env = getgenv and getgenv() or _G
local SOURCE = env.ValeriaSelfTestSource or "https://raw.githubusercontent.com/d4vestein/Valeria/main/dist/Valeria.lua"

local chunk, message = loadstring(game:HttpGet(SOURCE))
assert(chunk, message)
local Valeria = chunk()
local Window = Valeria:CreateWindow({Title = "Valeria", Subtitle = "manual test", Icon = "zap"})
local Tab = Window:AddTab("Manual", "hand")
local IconTab = Window:AddTab("Icons", "palette")
local iconBox = IconTab:AddGroupbox("Icons")
iconBox:AddLabel("Look at the left sidebar and the title badge: Manual shows a hand, Icons shows a palette, the badge shows a lightning bolt. Press Copy report on the Manual tab to record whether the images loaded.")
local startX, startY = Window.X, Window.Y
local startButtonX, startButtonY = Window.ButtonX, Window.ButtonY

local drag = Tab:AddGroupbox("1. Drag")
drag:AddLabel("Drag the window by its title bar. On mobile, also drag the round V button, then tap it twice.")

local sliderBox = Tab:AddGroupbox("2. Slider")
local sliderChanges = 0
local sliderLabel = sliderBox:AddLabel("Value: 50, changes: 0")
sliderBox:AddSlider("ManualSlider", {Text = "Drag me", Min = 0, Max = 100, Default = 50, Rounding = 1, Callback = function(value)
	sliderChanges += 1
	sliderLabel:SetText(("Value: %d, changes: %d"):format(value, sliderChanges))
end})

local inputBox = Tab:AddGroupbox("3. Input")
local inputLabel = inputBox:AddLabel("Saved: (nothing yet)")
inputBox:AddInput("ManualInput", {Text = "Type", Placeholder = "tap and type", Callback = function(text)
	inputLabel:SetText("Saved: " .. text)
end})

local dropdownBox = Tab:AddGroupbox("4. Dropdown", "Right")
local options = {}
for index = 1, 12 do
	options[index] = "Option " .. index
end
local dropdownLabel = dropdownBox:AddLabel("Selected: Option 1")
dropdownBox:AddDropdown("ManualDropdown", {Text = "Open me", Values = options, Default = "Option 1", Callback = function(value)
	dropdownLabel:SetText("Selected: " .. value)
end})

local scrollBox = Tab:AddGroupbox("5. Scroll", "Right")
local accidental = 0
local accidentalLabel = scrollBox:AddLabel("Scroll this page up and down without tapping. Accidental taps: 0")
for index = 1, 12 do
	scrollBox:AddButton({Text = "Do not tap " .. index, Callback = function()
		accidental += 1
		accidentalLabel:SetText("Scroll this page up and down without tapping. Accidental taps: " .. accidental)
	end})
end

local function iconStatus()
	local images = {Window.BadgeIcon}
	for _, tab in ipairs(Window.Tabs) do
		table.insert(images, tab.Icon)
	end
	local loaded, total = 0, 0
	for _, image in pairs(images) do
		total += 1
		local ok, state = pcall(function()
			return image.IsLoaded
		end)
		if ok and state then
			loaded += 1
		end
	end
	return ("%d of %d (expected 3 of 3)"):format(loaded, total)
end

Valeria:Notify({Title = "Manual test", Text = "The sidebar tabs and the title badge should show icons.", Type = "Info", Duration = 8})

local reportBox = Tab:AddGroupbox("6. Report", "Right")
reportBox:AddButton({Text = "Copy report", Callback = function()
	local dropdown = Valeria.Options.ManualDropdown.Value
	local lines = {
		"Valeria manual test " .. tostring(Valeria.Version),
		("Window moved: %s (%d,%d -> %d,%d)"):format(tostring(Window.X ~= startX or Window.Y ~= startY), startX, startY, Window.X, Window.Y),
		Window.ToggleButton and ("V button moved: %s"):format(tostring(Window.ButtonX ~= startButtonX or Window.ButtonY ~= startButtonY)) or "V button: not shown",
		("Slider: value %d, changes %d"):format(Valeria.Options.ManualSlider.Value, sliderChanges),
		"Input: " .. Valeria.Options.ManualInput.Value,
		"Dropdown: " .. tostring(dropdown),
		"Accidental taps while scrolling: " .. accidental,
		"Icon images loaded: " .. iconStatus(),
	}
	local copied = type(env.setclipboard) == "function" and pcall(env.setclipboard, table.concat(lines, "\n"))
	print(table.concat(lines, "\n"))
	Valeria:Notify({
		Title = "Report",
		Text = copied and "Copied to clipboard. Paste it into the chat." or "Printed to the developer console (F9).",
		Duration = 8,
	})
end})
reportBox:AddButton({Text = "Close", Callback = function()
	Valeria:Unload()
end})
