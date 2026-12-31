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
		OnAccent = Color3.fromRGB(255, 255, 255),
	},
	Midnight = {
		Background = Color3.fromRGB(10, 12, 20),
		Surface = Color3.fromRGB(16, 20, 32),
		Element = Color3.fromRGB(24, 30, 46),
		Outline = Color3.fromRGB(40, 50, 72),
		Accent = Color3.fromRGB(50, 130, 235),
		Text = Color3.fromRGB(230, 236, 250),
		TextDim = Color3.fromRGB(130, 145, 175),
		Success = Color3.fromRGB(80, 200, 140),
		Danger = Color3.fromRGB(235, 90, 100),
		OnAccent = Color3.fromRGB(255, 255, 255),
	},
	Rose = {
		Background = Color3.fromRGB(24, 18, 22),
		Surface = Color3.fromRGB(34, 25, 31),
		Element = Color3.fromRGB(44, 33, 40),
		Outline = Color3.fromRGB(66, 50, 60),
		Accent = Color3.fromRGB(220, 80, 135),
		Text = Color3.fromRGB(245, 235, 240),
		TextDim = Color3.fromRGB(170, 150, 160),
		Success = Color3.fromRGB(90, 200, 130),
		Danger = Color3.fromRGB(235, 90, 90),
		OnAccent = Color3.fromRGB(255, 255, 255),
	},
	Light = {
		Background = Color3.fromRGB(245, 245, 250),
		Surface = Color3.fromRGB(234, 234, 242),
		Element = Color3.fromRGB(222, 222, 233),
		Outline = Color3.fromRGB(198, 198, 212),
		Accent = Color3.fromRGB(120, 80, 230),
		Text = Color3.fromRGB(28, 28, 38),
		TextDim = Color3.fromRGB(96, 96, 116),
		Success = Color3.fromRGB(40, 160, 90),
		Danger = Color3.fromRGB(210, 60, 60),
		OnAccent = Color3.fromRGB(255, 255, 255),
	},
}

Theme.Name = "Default"
Theme.Colors = Util.Copy(Theme.Presets.Default)

local bindings = {}
local lookup = {}
local pruneLimit = 256

local function apply(binding, animate)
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
			keptLookup[binding.Instance][binding.Property] = binding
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
	bindings = {}
	lookup = {}
	pruneLimit = 256
	Theme.Name = "Default"
	Theme.Colors = Util.Copy(Theme.Presets.Default)
end

return Theme
