local Util = require("Core/Util")

local Signal = {}
Signal.__index = Signal

local Connection = {}
Connection.__index = Connection

function Connection:Disconnect()
	self.Connected = false
end

function Signal.new()
	return setmetatable({Handlers = {}}, Signal)
end

function Signal:Connect(callback)
	local connection = setmetatable({Connected = true, Callback = callback}, Connection)
	table.insert(self.Handlers, connection)
	return connection
end

function Signal:Fire(...)
	local live = {}
	for _, connection in ipairs(self.Handlers) do
		if connection.Connected then
			table.insert(live, connection)
		end
	end
	self.Handlers = live
	for _, connection in ipairs(Util.Copy(live)) do
		if connection.Connected then
			Util.SafeCall(connection.Callback, ...)
		end
	end
end

function Signal:Destroy()
	for _, connection in ipairs(self.Handlers) do
		connection.Connected = false
	end
	self.Handlers = {}
end

return Signal
