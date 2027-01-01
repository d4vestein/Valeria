local UserInputService = game:GetService("UserInputService")

local Tween = require("Core/Tween")
local Util = require("Core/Util")

local Theme = {}

Theme.Presets = {
	Default = {
		Background = Color3.fromRGB(20, 20, 26),
		Surface = Color3.fromRGB(28, 28, 36),
		Element = Color3.fromRGB(36, 36, 46),
		Outline = Color3.fromRGB(56, 56, 70),
		Accent = Color3.fromRGB(150, 110, 255),
		Text = Color3.fromRGB(235, 235, 245),
		TextDim = Color3.fromRGB(150, 150, 168),
		Success = Color3.fromRGB(90, 200, 130),
		Danger = Color3.fromRGB(235, 90, 90),
		Warning = Color3.fromRGB(240, 180, 70),
		OnAccent = Color3.fromRGB(255, 255, 255),
		Accent2 = Color3.fromRGB(190, 90, 230),
		Hover = Color3.fromRGB(46, 46, 58),
		Pressed = Color3.fromRGB(56, 56, 70),
		Neutral = Color3.fromRGB(255, 255, 255),
	},
	Midnight = {
		Background = Color3.fromRGB(10, 12, 20),
		Surface = Color3.fromRGB(16, 20, 32),
		Element = Color3.fromRGB(24, 30, 46),
		Outline = Color3.fromRGB(40, 50, 72),
		Accent = Color3.fromRGB(50, 130, 235),
		Accent2 = Color3.fromRGB(90, 110, 240),
		Hover = Color3.fromRGB(32, 40, 60),
		Pressed = Color3.fromRGB(40, 50, 74),
		Neutral = Color3.fromRGB(255, 255, 255),
		Text = Color3.fromRGB(230, 236, 250),
		TextDim = Color3.fromRGB(130, 145, 175),
		Success = Color3.fromRGB(80, 200, 140),
		Danger = Color3.fromRGB(235, 90, 100),
		Warning = Color3.fromRGB(240, 180, 70),
		OnAccent = Color3.fromRGB(255, 255, 255),
	},
	Rose = {
		Background = Color3.fromRGB(24, 18, 22),
		Surface = Color3.fromRGB(34, 25, 31),
		Element = Color3.fromRGB(44, 33, 40),
		Outline = Color3.fromRGB(66, 50, 60),
		Accent = Color3.fromRGB(220, 80, 135),
		Accent2 = Color3.fromRGB(200, 70, 150),
		Hover = Color3.fromRGB(56, 42, 52),
		Pressed = Color3.fromRGB(68, 51, 63),
		Neutral = Color3.fromRGB(255, 255, 255),
		Text = Color3.fromRGB(245, 235, 240),
		TextDim = Color3.fromRGB(170, 150, 160),
		Success = Color3.fromRGB(90, 200, 130),
		Danger = Color3.fromRGB(235, 90, 90),
		Warning = Color3.fromRGB(240, 180, 70),
		OnAccent = Color3.fromRGB(255, 255, 255),
	},
	Light = {
		Background = Color3.fromRGB(245, 245, 250),
		Surface = Color3.fromRGB(234, 234, 242),
		Element = Color3.fromRGB(222, 222, 233),
		Outline = Color3.fromRGB(198, 198, 212),
		Accent = Color3.fromRGB(120, 80, 230),
		Accent2 = Color3.fromRGB(160, 70, 220),
		Hover = Color3.fromRGB(208, 208, 221),
		Pressed = Color3.fromRGB(196, 196, 211),
		Neutral = Color3.fromRGB(255, 255, 255),
		Text = Color3.fromRGB(28, 28, 38),
		TextDim = Color3.fromRGB(96, 96, 116),
		Success = Color3.fromRGB(24, 130, 70),
		Danger = Color3.fromRGB(210, 60, 60),
		Warning = Color3.fromRGB(160, 100, 0),
		OnAccent = Color3.fromRGB(255, 255, 255),
	},
}

Theme.Name = "Default"
Theme.Colors = Util.Copy(Theme.Presets.Default)

local bindings = {}
local lookup = {}
local pruneLimit = 256

local function apply(binding, animate)
	if binding.Gradient then
		binding.Gradient.Color = ColorSequence.new(Theme.Colors[binding.From], Theme.Colors[binding.To])
		return
	end
	local color = Theme.Colors[binding.Key]
	if not color then
		return
	end
	if animate then
		Tween.Play(binding.Instance, {[binding.Property] = color}, Tween.Fast)
	else
		binding.Instance[binding.Property] = color
	end
end

local function prune()
	local keptBindings, keptLookup = {}, {}
	for _, binding in ipairs(bindings) do
		if binding.Instance.Parent ~= nil then
			table.insert(keptBindings, binding)
			keptLookup[binding.Instance] = keptLookup[binding.Instance] or {}
			if binding.Property then
				keptLookup[binding.Instance][binding.Property] = binding
			else
				keptLookup[binding.Instance].Gradient = binding
			end
		end
	end
	bindings, lookup = keptBindings, keptLookup
	pruneLimit = math.max(256, #keptBindings * 2)
end

function Theme.Bind(instance, property, key, animate)
	if #bindings >= pruneLimit then
		prune()
	end
	local properties = lookup[instance]
	if not properties then
		properties = {}
		lookup[instance] = properties
	end
	local binding = properties[property]
	if binding then
		binding.Key = key
	else
		binding = {Instance = instance, Property = property, Key = key}
		properties[property] = binding
		table.insert(bindings, binding)
	end
	apply(binding, animate == true)
	return instance
end

function Theme.Gradient(instance, from, to)
	local gradient = Util.Create("UIGradient", {Parent = instance})
	local properties = lookup[instance]
	if not properties then
		properties = {}
		lookup[instance] = properties
	end
	properties.Gradient = {Instance = instance, Gradient = gradient, From = from or "Accent", To = to or "Accent2"}
	table.insert(bindings, properties.Gradient)
	apply(properties.Gradient, false)
	return gradient
end

Theme.RowStroke = 0.55

function Theme.Stroke(instance, transparency)
	local stroke = Util.Create("UIStroke", {
		Thickness = 1,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
		Transparency = transparency or 0,
		Parent = instance,
	})
	Theme.Bind(stroke, "Color", "Outline")
	return stroke
end

local pressed = nil
local releaseConnection = nil

local function ensureRelease()
	if releaseConnection then
		return
	end
	releaseConnection = UserInputService.InputEnded:Connect(function()
		if pressed then
			Theme.Bind(pressed.Button, "BackgroundColor3", pressed.Base(), true)
			pressed = nil
		end
	end)
end

function Theme.Interactive(button, base)
	local function resolve()
		return type(base) == "function" and base() or base
	end
	local function set(state)
		Theme.Bind(button, "BackgroundColor3", state == "Base" and resolve() or state, true)
	end
	ensureRelease()
	if not Util.IsMobile() then
		button.MouseEnter:Connect(function()
			set("Hover")
		end)
		button.MouseLeave:Connect(function()
			set("Base")
		end)
	end
	button.InputBegan:Connect(function(input)
		if Util.IsPointerInput(input) then
			set("Pressed")
			pressed = {Button = button, Base = resolve}
		end
	end)
	button.InputEnded:Connect(function(input)
		if Util.IsPointerInput(input) and pressed and pressed.Button == button then
			set("Base")
			pressed = nil
		end
	end)
	return button
end

function Theme.Set(name)
	local preset = Theme.Presets[name]
	if not preset then
		return false
	end
	Theme.Name = name
	Theme.Colors = Util.Copy(preset)
	prune()
	for _, binding in ipairs(bindings) do
		apply(binding, true)
	end
	return true
end

function Theme.List()
	local names = {}
	for name in pairs(Theme.Presets) do
		table.insert(names, name)
	end
	table.sort(names)
	return names
end

function Theme.Register(name, colors)
	local complete = Util.Copy(Theme.Presets.Default)
	for key, color in pairs(colors) do
		complete[key] = color
	end
	Theme.Presets[name] = complete
end

function Theme.Reset()
	if releaseConnection then
		releaseConnection:Disconnect()
		releaseConnection = nil
	end
	pressed = nil
	bindings = {}
	lookup = {}
	pruneLimit = 256
	Theme.Name = "Default"
	Theme.Colors = Util.Copy(Theme.Presets.Default)
end

return Theme
