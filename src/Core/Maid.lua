local Maid = {}
Maid.__index = Maid

function Maid.new()
	return setmetatable({Tasks = {}}, Maid)
end

local function dispose(item)
	local kind = typeof(item)
	if kind == "RBXScriptConnection" then
		item:Disconnect()
	elseif kind == "Instance" then
		item:Destroy()
	elseif kind == "function" then
		item()
	elseif kind == "table" and type(item.Destroy) == "function" then
		item:Destroy()
	end
end

function Maid:Give(item)
	table.insert(self.Tasks, item)
	return item
end

function Maid:Clean()
	local tasks = self.Tasks
	self.Tasks = {}
	for index = #tasks, 1, -1 do
		pcall(dispose, tasks[index])
	end
end

Maid.Destroy = Maid.Clean

return Maid
