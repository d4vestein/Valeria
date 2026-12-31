local HttpService = game:GetService("HttpService")

local Executor = require("Core/Executor")
local Util = require("Core/Util")

local Config = {}

local VERSION = 1
local MAX_NAME = 64

local function same(element, value)
	element:SetValue(value)
end

local function plain(element)
	return element.Value
end

local Serializers = {
	Slider = {Save = plain, Load = same},
	Input = {Save = plain, Load = same},
	Dropdown = {
		Save = function(element)
			if not element.Multi then
				return element.Value
			end
			local list = {}
			for _, value in ipairs(element.Values) do
				if element.Value[value] then
					table.insert(list, value)
				end
			end
			return list
		end,
		Load = function(element, value)
			if not element.Multi then
				element:SetValue(value)
				return
			end
			Util.Validate(value, "table", "Dropdown config value")
			local set = {}
			for _, item in ipairs(value) do
				set[item] = true
			end
			element:SetValue(set)
		end,
	},
	Keybind = {
		Save = function(element)
			return element.Key.Name
		end,
		Load = function(element, value)
			Util.Validate(value, "string", "Keybind config value")
			element:SetKey(Enum.KeyCode[value])
		end,
	},
	ColorPicker = {
		Save = function(element)
			return Util.ToHex(element.Value)
		end,
		Load = function(element, value)
			element:SetValue(assert(Util.FromHex(value), "invalid color"))
		end,
	},
}

function Config.ValidName(name)
	return type(name) == "string"
		and #name > 0
		and #name <= MAX_NAME
		and name:match("^[%w_%-][%w _%-]*$") ~= nil
		and name:sub(-1) ~= " "
end

local function path(valeria, name)
	return valeria.ConfigFolder .. "/" .. name .. ".json"
end

function Config.Save(valeria, name)
	if not Config.ValidName(name) then
		return false, "invalid config name"
	end
	local data = {Version = VERSION, Toggles = {}, Options = {}}
	for index, toggle in pairs(valeria.Toggles) do
		data.Toggles[index] = toggle.Value
	end
	for index, option in pairs(valeria.Options) do
		local serializer = Serializers[option.Type]
		if serializer then
			data.Options[index] = {Type = option.Type, Value = serializer.Save(option)}
		end
	end
	local encoded, content = pcall(HttpService.JSONEncode, HttpService, data)
	if not encoded then
		return false, "could not encode config"
	end
	Executor.EnsureFolder(valeria.ConfigFolder)
	local written, message = Executor.WriteFile(path(valeria, name), content)
	if not written then
		return false, tostring(message)
	end
	return true, nil
end

function Config.Load(valeria, name)
	if not Config.ValidName(name) then
		return false, "invalid config name"
	end
	local read, content = Executor.ReadFile(path(valeria, name))
	if not read then
		return false, tostring(content)
	end
	local decoded, data = pcall(HttpService.JSONDecode, HttpService, content)
	if not decoded or type(data) ~= "table" or data.Version ~= VERSION then
		return false, "invalid config file"
	end

	local skipped = 0
	if type(data.Toggles) == "table" then
		for index, value in pairs(data.Toggles) do
			local toggle = valeria.Toggles[index]
			if toggle and not pcall(toggle.SetValue, toggle, value) then
				skipped += 1
			end
		end
	end
	if type(data.Options) == "table" then
		for index, entry in pairs(data.Options) do
			local option = valeria.Options[index]
			local serializer = option and Serializers[option.Type]
			if serializer then
				local valid = type(entry) == "table" and entry.Type == option.Type
				if not valid or not pcall(serializer.Load, option, entry.Value) then
					skipped += 1
				end
			end
		end
	end
	if skipped > 0 then
		warn(("Valeria: skipped %d invalid entries while loading config '%s'"):format(skipped, name))
	end
	return true, skipped
end

function Config.Delete(valeria, name)
	if not Config.ValidName(name) then
		return false, "invalid config name"
	end
	local deleted, message = Executor.DeleteFile(path(valeria, name))
	if not deleted then
		return false, tostring(message)
	end
	return true, nil
end

function Config.List(valeria)
	local names = {}
	for _, file in ipairs(Executor.ListFiles(valeria.ConfigFolder)) do
		local name = tostring(file):match("([^/\\]+)%.json$")
		if name and Config.ValidName(name) then
			table.insert(names, name)
		end
	end
	table.sort(names)
	return names
end

return Config
