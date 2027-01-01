local Util = require("Core/Util")

local Icons = {}

local DEFAULT_SOURCE = "https://raw.githubusercontent.com/SiriusSoftwareLtd/Rayfield/a0d9da4be077af91f95ed2e6a5a74caf4b665ebf/icons.lua"
local SHEETS = {"48px", "256px"}
local ALIASES = {
	house = "home",
	["chart-bar"] = "bar-chart",
	["chart-line"] = "line-chart",
	["chart-pie"] = "pie-chart",
	["chart-column"] = "bar-chart-2",
}
local DEFAULT_SIZE = 16

local source = DEFAULT_SOURCE
local sheet = nil
local failed = false
local custom = {}
local warned = {}

local function warnOnce(key, message)
	if not warned[key] then
		warned[key] = true
		warn(message)
	end
end

local function validEntry(entry)
	return type(entry) == "table"
		and type(entry[1]) == "number"
		and type(entry[2]) == "table" and type(entry[2][1]) == "number" and type(entry[2][2]) == "number"
		and type(entry[3]) == "table" and type(entry[3][1]) == "number" and type(entry[3][2]) == "number"
end

local function loadSheet()
	if sheet or failed then
		return sheet
	end
	local ok, result = pcall(function()
		local body = game:HttpGet(source)
		local chunk, message = loadstring(body)
		assert(chunk, message)
		local data = chunk()
		assert(type(data) == "table", "the icon set did not return a table")
		for _, key in ipairs(SHEETS) do
			if type(data[key]) == "table" then
				return data[key]
			end
		end
		error("the icon set has no 48px or 256px sheet")
	end)
	if ok then
		sheet = result
	else
		failed = true
		warnOnce("load", "Valeria: could not load the Lucide icon set (" .. tostring(result) .. "). Tabs and notifications are shown without icons.")
	end
	return sheet
end

local function direct(value)
	if type(value) == "number" then
		if value <= 0 or value ~= math.floor(value) then
			return nil
		end
		return {Image = ("rbxassetid://%d"):format(value), RectSize = Vector2.new(0, 0), RectOffset = Vector2.new(0, 0)}
	end
	if value:match("^rbxassetid://%d+$") or value:match("^rbxasset://%S+$") or value:match("^rbxthumb://%S+$") then
		return {Image = value, RectSize = Vector2.new(0, 0), RectOffset = Vector2.new(0, 0)}
	end
	return nil
end

local function describe(name, entry)
	return {
		Name = name,
		Image = ("rbxassetid://%d"):format(math.floor(entry[1])),
		RectSize = Vector2.new(entry[2][1], entry[2][2]),
		RectOffset = Vector2.new(entry[3][1], entry[3][2]),
	}
end

local function normalize(name)
	name = name:lower():gsub("^%s+", ""):gsub("%s+$", "")
	name = name:gsub("^lucide:", "")
	return name
end

function Icons.Check(value, label)
	local kind = type(value)
	if kind ~= "string" and kind ~= "number" then
		error(("Valeria: %s must be a Lucide icon name or an image asset, got %s"):format(label, kind), 3)
	end
	if kind == "string" and value:match("^%s*$") then
		error(("Valeria: %s must not be empty"):format(label), 3)
	end
	return value
end

function Icons.Resolve(value)
	local kind = type(value)
	if kind ~= "string" and kind ~= "number" then
		return nil, "not a string or number"
	end
	local asset = direct(value)
	if asset then
		return asset
	end
	if kind == "number" then
		return nil, "not a valid asset id"
	end
	local name = normalize(value)
	if custom[name] then
		return custom[name]
	end
	local loaded = loadSheet()
	if not loaded then
		return nil, "the Lucide icon set is unavailable"
	end
	local entry = loaded[name]
	if not validEntry(entry) and ALIASES[name] then
		name = ALIASES[name]
		entry = loaded[name]
	end
	if not validEntry(entry) then
		return nil, "unknown Lucide icon"
	end
	return describe(name, entry)
end

function Icons.Has(value)
	return (Icons.Resolve(value)) ~= nil
end

function Icons.Create(parent, value, properties)
	local descriptor, reason = Icons.Resolve(value)
	if not descriptor then
		warnOnce("skip:" .. tostring(value), ("Valeria: icon %q skipped (%s)"):format(tostring(value), reason))
		return nil
	end
	local props = {
		Name = "Icon_" .. (descriptor.Name or "asset"),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Size = UDim2.fromOffset(DEFAULT_SIZE, DEFAULT_SIZE),
		Image = descriptor.Image,
		ImageRectSize = descriptor.RectSize,
		ImageRectOffset = descriptor.RectOffset,
		Parent = parent,
	}
	for key, item in pairs(properties or {}) do
		props[key] = item
	end
	return Util.Create("ImageLabel", props)
end

function Icons.Register(name, value)
	Util.Validate(name, "string", "Icons.Register name")
	local key = name:lower()
	if key == "" then
		error("Valeria: Icons.Register name must not be empty", 2)
	end
	if type(value) == "table" then
		local image = value.Image
		local asset = (type(image) == "string" or type(image) == "number") and direct(image) or nil
		if not asset then
			error("Valeria: Icons.Register Image must be an rbxassetid:// string or an asset id", 2)
		end
		asset.RectSize = value.RectSize == nil and asset.RectSize or Util.Validate(value.RectSize, "Vector2", "Icons.Register RectSize")
		asset.RectOffset = value.RectOffset == nil and asset.RectOffset or Util.Validate(value.RectOffset, "Vector2", "Icons.Register RectOffset")
		asset.Name = key
		custom[key] = asset
		return
	end
	Icons.Check(value, "Icons.Register value")
	local asset = direct(value)
	if not asset then
		error("Valeria: Icons.Register value must be an rbxassetid:// string, an asset id or a table", 2)
	end
	asset.Name = key
	custom[key] = asset
end

function Icons.SetSource(url)
	Util.Validate(url, "string", "Icons.SetSource url")
	if url == "" then
		error("Valeria: Icons.SetSource url must not be empty", 2)
	end
	source = url
	sheet = nil
	failed = false
	warned.load = nil
end

function Icons.List()
	local names = {}
	local loaded = loadSheet()
	if loaded then
		for name, entry in pairs(loaded) do
			if validEntry(entry) then
				table.insert(names, name)
			end
		end
	end
	for name in pairs(custom) do
		table.insert(names, name)
	end
	table.sort(names)
	return names
end

return Icons
