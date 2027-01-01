local realTypeof = typeof

local genv = {}
function getgenv()
	return genv
end

local function tag(name, methods)
	local mt = {__rbxtype = name, __index = methods}
	return mt
end

function typeof(value)
	if type(value) == "table" then
		local mt = getmetatable(value)
		if mt and mt.__rbxtype then
			return mt.__rbxtype
		end
	end
	return realTypeof(value)
end

local SignalClass = {}
SignalClass.__index = SignalClass

local ConnectionMT = tag("RBXScriptConnection", {
	Disconnect = function(self)
		self.Connected = false
	end,
})

function SignalClass.new()
	return setmetatable({Handlers = {}}, {__rbxtype = "RBXScriptSignal", __index = SignalClass})
end

function SignalClass:Connect(fn)
	local connection = setmetatable({Connected = true, Fn = fn}, ConnectionMT)
	table.insert(self.Handlers, connection)
	return connection
end

function SignalClass:Fire(...)
	for _, connection in ipairs(table.clone(self.Handlers)) do
		if connection.Connected then
			connection.Fn(...)
		end
	end
end

function SignalClass:Count()
	local count = 0
	for _, connection in ipairs(self.Handlers) do
		if connection.Connected then
			count += 1
		end
	end
	return count
end

local warnings = {}
function warn(...)
	table.insert(warnings, table.concat({...}, " "))
end

Mock = {typeof = typeof, warn = warn, Warnings = warnings, Signal = SignalClass, Data = setmetatable({}, {__mode = "k"})}

local Vector2MT = {__rbxtype = "Vector2", __eq = function(a, b)
	return a.X == b.X and a.Y == b.Y
end,
	__tostring = function(v)
		return ("%s, %s"):format(tostring(v.X), tostring(v.Y))
	end}
Vector2 = {new = function(x, y)
	return setmetatable({X = x or 0, Y = y or 0}, Vector2MT)
end}
Vector3 = {new = function(x, y, z)
	return setmetatable({X = x, Y = y, Z = z or 0}, {__rbxtype = "Vector3"})
end}
UDim = {new = function(scale, offset)
	return setmetatable({Scale = scale, Offset = offset}, {__rbxtype = "UDim"})
end}
UDim2 = {
	new = function(xs, xo, ys, yo)
		return setmetatable({X = UDim.new(xs or 0, xo or 0), Y = UDim.new(ys or 0, yo or 0)}, {__rbxtype = "UDim2"})
	end,
	fromOffset = function(x, y)
		return UDim2.new(0, x, 0, y)
	end,
	fromScale = function(x, y)
		return UDim2.new(x, 0, y, 0)
	end,
}
local Color3MT = {__rbxtype = "Color3", __eq = function(a, b)
	return a.R == b.R and a.G == b.G and a.B == b.B
end}
local ColorSequenceMT = {__rbxtype = "ColorSequence"}
ColorSequence = {new = function(first, last)
	return setmetatable({Keypoints = {first, last}}, ColorSequenceMT)
end}

local NumberSequenceMT = {__rbxtype = "NumberSequence"}
NumberSequence = {new = function(...)
	return setmetatable({Values = {...}}, NumberSequenceMT)
end}

Color3 = {fromRGB = function(r, g, b)
	return setmetatable({R = r / 255, G = g / 255, B = b / 255}, Color3MT)
end}
TweenInfo = {new = function(time, style, direction)
	return {Time = time, Style = style, Direction = direction}
end}

local EnumItemMT = {__rbxtype = "EnumItem"}
Enum = setmetatable({}, {__index = function(enums, enumName)
	local enum = setmetatable({}, {__index = function(items, itemName)
		local item = setmetatable({Name = itemName, EnumType = enumName}, EnumItemMT)
		rawset(items, itemName, item)
		return item
	end})
	rawset(enums, enumName, enum)
	return enum
end})

local eventNames = {
	InputBegan = true, InputEnded = true, InputChanged = true, Activated = true,
	Completed = true, Destroying = true, MouseButton1Click = true,
	MouseButton1Down = true, MouseButton1Up = true, MouseLeave = true, MouseEnter = true, FocusLost = true, Focused = true,
}

local InstanceClass = {}

local function newInstance(className)
	local data = {ClassName = className, Children = {}, Signals = {}, Changed = {}, Props = {}, Destroyed = false}
	local proxy = setmetatable({}, {
		__rbxtype = "Instance",
		__index = function(_, key)
			if InstanceClass[key] then
				return InstanceClass[key]
			end
			if key == "ClassName" then
				return className
			end
			if key == "Parent" then
				return data.Parent
			end
			if key == "AbsolutePosition" and data.Props.AbsolutePosition == nil then
				return Vector2.new(data.Props.Position and data.Props.Position.X.Offset or 0, data.Props.Position and data.Props.Position.Y.Offset or 0)
			end
			if data.Props[key] ~= nil then
				return data.Props[key]
			end
			if eventNames[key] then
				data.Signals[key] = data.Signals[key] or SignalClass.new()
				return data.Signals[key]
			end
			return nil
		end,
		__newindex = function(self, key, value)
			if key == "Parent" then
				if data.Parent then
					local siblings = Mock.ChildrenOf(data.Parent)
					for index, child in ipairs(siblings) do
						if child == self then
							table.remove(siblings, index)
							break
						end
					end
				end
				data.Parent = value
				if value then
					table.insert(Mock.ChildrenOf(value), self)
				end
				return
			end
			local old = data.Props[key]
			data.Props[key] = value
			if key == "Size" and typeof(value) == "UDim2" then
				data.Props.AbsoluteSize = Vector2.new(value.X.Offset, value.Y.Offset)
			end
			if old ~= value and data.Changed[key] then
				data.Changed[key]:Fire()
			end
		end,
	})
	Mock.Data[proxy] = data
	return proxy
end

function Mock.ChildrenOf(instance)
	return Mock.Data[instance].Children
end

function InstanceClass.GetPropertyChangedSignal(self, name)
	local data = Mock.Data[self]
	data.Changed[name] = data.Changed[name] or SignalClass.new()
	return data.Changed[name]
end

function InstanceClass.Destroy(self)
	local data = Mock.Data[self]
	if data.Destroyed then
		return
	end
	data.Destroyed = true
	for _, child in ipairs(table.clone(data.Children)) do
		child:Destroy()
	end
	self.Parent = nil
	for _, signal in pairs(data.Signals) do
		signal.Handlers = {}
	end
end

function InstanceClass.FindFirstChildOfClass(self, className)
	for _, child in ipairs(Mock.ChildrenOf(self)) do
		if Mock.Data[child].ClassName == className then
			return child
		end
	end
	return nil
end

function InstanceClass.GetFullName(self)
	local names, node = {}, self
	while node do
		table.insert(names, 1, node.Name or node.ClassName)
		node = node.Parent
	end
	return table.concat(names, ".")
end

function InstanceClass.IsA(self, className)
	local data = Mock.Data[self]
	if className == "TextButton" or className == "TextLabel" or className == "Frame" then
		return data.ClassName == "TextButton" or data.ClassName == "TextLabel" or data.ClassName == "Frame"
	end
	return data.ClassName == className
end

function InstanceClass.IsDestroyed(self)
	return Mock.Data[self].Destroyed
end

function InstanceClass.WaitForChild(self, name)
	for _, child in ipairs(Mock.ChildrenOf(self)) do
		if child.Name == name then
			return child
		end
	end
	return nil
end

function InstanceClass.GetChildren(self)
	return table.clone(Mock.ChildrenOf(self))
end

function InstanceClass.GetDescendants(self)
	local result = {}
	local function walk(node)
		for _, child in ipairs(Mock.ChildrenOf(node)) do
			table.insert(result, child)
			walk(child)
		end
	end
	walk(self)
	return result
end

Instance = {new = function(className)
	local instance = newInstance(className)
	if className == "ScreenGui" then
		instance.AbsoluteSize = Vector2.new(1280, 720)
	end
	return instance
end}

function Mock.SetViewport(gui, width, height)
	gui.AbsoluteSize = Vector2.new(width, height)
end

Mock.Pending = {}

function Mock.Flush()
	local queue = Mock.Pending
	Mock.Pending = {}
	for _, fn in ipairs(queue) do
		fn()
	end
end

Mock.Clock = 0
Mock.Timers = {}

task = {spawn = function(fn, ...)
	fn(...)
end, delay = function(seconds, fn, ...)
	local args = table.pack(...)
	table.insert(Mock.Timers, {At = Mock.Clock + seconds, Fn = function()
		fn(table.unpack(args, 1, args.n))
	end})
end}

function Mock.Advance(seconds)
	Mock.Clock += seconds
	local due, pending = {}, {}
	for _, timer in ipairs(Mock.Timers) do
		table.insert(timer.At <= Mock.Clock and due or pending, timer)
	end
	Mock.Timers = pending
	table.sort(due, function(a, b)
		return a.At < b.At
	end)
	for _, timer in ipairs(due) do
		timer.Fn()
	end
end

Mock.UserInputService = {
	InputBegan = SignalClass.new(),
	InputChanged = SignalClass.new(),
	InputEnded = SignalClass.new(),
	TouchEnabled = false,
	KeyboardEnabled = true,
}

Mock.TweenService = {Create = function(_, instance, info, properties)
	local tween = {Completed = SignalClass.new()}
	function tween.Play()
		if Mock.FreezeLongTweens and info and info.Time and info.Time > 1 then
			return
		end
		for key, value in pairs(properties) do
			instance[key] = value
		end
		table.insert(Mock.Pending, function()
			tween.Completed:Fire(Enum.PlaybackState.Completed)
		end)
	end
	return tween
end}

Mock.CoreGui = Instance.new("Folder")
Mock.PlayerGui = Instance.new("Folder")
Mock.PlayerGui.Name = "PlayerGui"
Mock.LocalPlayer = {DisplayName = "Dave", Name = "davesteinn", UserId = 42, WaitForChild = function(_, name)
	assert(name == "PlayerGui")
	return Mock.PlayerGui
end}

local function encodeJson(value)
	local kind = type(value)
	if kind == "nil" then
		return "null"
	elseif kind == "boolean" then
		return tostring(value)
	elseif kind == "number" then
		if value ~= value or value == math.huge or value == -math.huge then
			error("cannot encode number")
		end
		return ("%.17g"):format(value)
	elseif kind == "string" then
		return '"' .. value:gsub('[%c"\\]', function(c)
			return ("\\u%04x"):format(c:byte())
		end) .. '"'
	elseif kind == "table" then
		if next(value) == nil then
			return "[]"
		end
		if #value > 0 then
			local parts = {}
			for _, item in ipairs(value) do
				table.insert(parts, encodeJson(item))
			end
			return "[" .. table.concat(parts, ",") .. "]"
		end
		local parts = {}
		for key, item in pairs(value) do
			table.insert(parts, encodeJson(tostring(key)) .. ":" .. encodeJson(item))
		end
		table.sort(parts)
		return "{" .. table.concat(parts, ",") .. "}"
	end
	error("cannot encode " .. kind)
end

local function decodeJson(text)
	local pos = 1
	local function skip()
		pos = text:find("[^ \t\r\n]", pos) or #text + 1
	end
	local parseValue
	local function parseString()
		pos += 1
		local out = {}
		while true do
			local c = text:sub(pos, pos)
			if c == "" then
				error("unterminated string")
			elseif c == '"' then
				pos += 1
				return table.concat(out)
			elseif c == "\\" then
				local n = text:sub(pos + 1, pos + 1)
				if n == "u" then
					table.insert(out, utf8.char(tonumber(text:sub(pos + 2, pos + 5), 16)))
					pos += 6
				else
					local map = {n = "\n", t = "\t", r = "\r", b = "\b", f = "\f"}
					table.insert(out, map[n] or n)
					pos += 2
				end
			else
				table.insert(out, c)
				pos += 1
			end
		end
	end
	function parseValue()
		skip()
		local c = text:sub(pos, pos)
		if c == "{" then
			pos += 1
			local result = {}
			skip()
			if text:sub(pos, pos) == "}" then
				pos += 1
				return result
			end
			while true do
				skip()
				if text:sub(pos, pos) ~= '"' then
					error("expected key")
				end
				local key = parseString()
				skip()
				if text:sub(pos, pos) ~= ":" then
					error("expected colon")
				end
				pos += 1
				result[key] = parseValue()
				skip()
				local d = text:sub(pos, pos)
				pos += 1
				if d == "}" then
					return result
				elseif d ~= "," then
					error("expected comma")
				end
			end
		elseif c == "[" then
			pos += 1
			local result = {}
			skip()
			if text:sub(pos, pos) == "]" then
				pos += 1
				return result
			end
			while true do
				table.insert(result, parseValue())
				skip()
				local d = text:sub(pos, pos)
				pos += 1
				if d == "]" then
					return result
				elseif d ~= "," then
					error("expected comma")
				end
			end
		elseif c == '"' then
			return parseString()
		elseif text:sub(pos, pos + 3) == "true" then
			pos += 4
			return true
		elseif text:sub(pos, pos + 4) == "false" then
			pos += 5
			return false
		elseif text:sub(pos, pos + 3) == "null" then
			pos += 4
			return nil
		end
		local number = text:match("^-?%d+%.?%d*[eE]?[-+]?%d*", pos)
		if not number or number == "" then
			error("unexpected character at " .. pos)
		end
		pos += #number
		return tonumber(number)
	end
	local result = parseValue()
	skip()
	if pos <= #text then
		error("trailing data")
	end
	return result
end

Mock.HttpService = {
	JSONEncode = function(_, value)
		return encodeJson(value)
	end,
	JSONDecode = function(_, text)
		return decodeJson(text)
	end,
}

Mock.Files = {}
Mock.Folders = {}

function Mock.InstallFileApi()
	local g = getgenv()
	g.writefile = function(path, content)
		assert(type(content) == "string")
		Mock.Files[path] = content
	end
	g.readfile = function(path)
		return assert(Mock.Files[path], "no file")
	end
	g.isfile = function(path)
		return Mock.Files[path] ~= nil
	end
	g.delfile = function(path)
		Mock.Files[path] = nil
	end
	g.makefolder = function(path)
		Mock.Folders[path] = true
	end
	g.isfolder = function(path)
		return Mock.Folders[path] == true
	end
	g.listfiles = function(path)
		local result = {}
		for file in pairs(Mock.Files) do
			if file:sub(1, #path + 1) == path .. "/" then
				table.insert(result, file)
			end
		end
		return result
	end
end

function Mock.RemoveFileApi()
	local g = getgenv()
	for _, name in ipairs({"writefile", "readfile", "isfile", "delfile", "makefolder", "isfolder", "listfiles"}) do
		g[name] = nil
	end
end

local services = {
	HttpService = Mock.HttpService,
	UserInputService = Mock.UserInputService,
	TweenService = Mock.TweenService,
	CoreGui = Mock.CoreGui,
	Players = {LocalPlayer = Mock.LocalPlayer, GetUserThumbnailAsync = function(_, userId)
		if Mock.NoThumbnail then
			error("thumbnail unavailable")
		end
		return "rbxthumb://type=AvatarHeadShot&id=" .. userId .. "&w=48&h=48"
	end},
}

Mock.Services = services

game = {GetService = function(_, name)
	return assert(services[name], "unmocked service " .. name)
end}

workspace = {CurrentCamera = {ViewportSize = Vector2.new(1280, 720)}}

function Mock.Input(inputType, x, y, keyCode)
	return {
		UserInputType = Enum.UserInputType[inputType],
		KeyCode = keyCode or Enum.KeyCode.Unknown,
		Position = Vector3.new(x or 0, y or 0, 0),
	}
end
