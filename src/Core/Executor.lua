local Players = game:GetService("Players")

local Executor = {}

local env = getgenv and getgenv() or _G

local function find(...)
	for _, name in ipairs({...}) do
		local value = env[name]
		if type(value) == "function" then
			return value
		end
	end
	return nil
end

Executor.Has = {
	GetHui = find("gethui") ~= nil,
	ProtectGui = (type(env.syn) == "table" and type(env.syn.protect_gui) == "function") or find("protectgui") ~= nil,
	Files = find("writefile") ~= nil and find("readfile") ~= nil and find("isfile") ~= nil,
	Folders = find("makefolder") ~= nil and find("isfolder") ~= nil,
	ListFiles = find("listfiles") ~= nil,
}

function Executor.Protect(gui)
	if type(env.syn) == "table" and type(env.syn.protect_gui) == "function" then
		pcall(env.syn.protect_gui, gui)
		return
	end
	local protect = find("protectgui")
	if protect then
		pcall(protect, gui)
	end
end

function Executor.GetGuiParent()
	local getHui = find("gethui")
	if getHui then
		local ok, hui = pcall(getHui)
		if ok and typeof(hui) == "Instance" then
			return hui
		end
	end
	local ok, coreGui = pcall(function()
		return game:GetService("CoreGui")
	end)
	if ok and coreGui then
		local canWrite = pcall(function()
			local probe = Instance.new("Folder")
			probe.Parent = coreGui
			probe:Destroy()
		end)
		if canWrite then
			return coreGui
		end
	end
	return Players.LocalPlayer:WaitForChild("PlayerGui")
end

function Executor.WriteFile(path, content)
	local write = find("writefile")
	if not write then
		return false, "writefile unavailable"
	end
	return pcall(write, path, content)
end

function Executor.ReadFile(path)
	local read, exists = find("readfile"), find("isfile")
	if not read or not exists then
		return false, "readfile unavailable"
	end
	local okExists, present = pcall(exists, path)
	if not okExists or not present then
		return false, "file not found"
	end
	return pcall(read, path)
end

function Executor.DeleteFile(path)
	local delete, exists = find("delfile"), find("isfile")
	if not delete or not exists then
		return false, "delfile unavailable"
	end
	local okExists, present = pcall(exists, path)
	if not okExists or not present then
		return false, "file not found"
	end
	return pcall(delete, path)
end

function Executor.EnsureFolder(path)
	local make, exists = find("makefolder"), find("isfolder")
	if not make or not exists then
		return false
	end
	local okExists, present = pcall(exists, path)
	if okExists and present then
		return true
	end
	return (pcall(make, path))
end

function Executor.ListFiles(path)
	local list = find("listfiles")
	if not list then
		return {}
	end
	local ok, result = pcall(list, path)
	return ok and result or {}
end

return Executor
