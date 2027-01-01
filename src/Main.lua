local Config = require("Core/Config")
local Executor = require("Core/Executor")
local Icons = require("Core/Icons")
local Maid = require("Core/Maid")
local Notify = require("Components/Notify")
local Theme = require("Core/Theme")
local Util = require("Core/Util")
local Window = require("Components/Window")

local env = getgenv and getgenv() or _G

if type(env.Valeria) == "table" and type(env.Valeria.Unload) == "function" then
	pcall(env.Valeria.Unload, env.Valeria)
end

local Valeria = {
	Version = "0.10.2",
	Options = {},
	Toggles = {},
	Windows = {},
	Notifications = {},
	NotifyOrder = 0,
	ConfigFolder = "Valeria",
	Theme = Theme,
	Icons = Icons,
	Executor = Executor,
	Util = Util,
	Maid = Maid.new(),
	Unloaded = false,
}

Valeria.Gui = Util.Create("ScreenGui", {
	Name = "Valeria",
	ResetOnSpawn = false,
	IgnoreGuiInset = false,
	DisplayOrder = 999,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
})
Executor.Protect(Valeria.Gui)
Valeria.Gui.Parent = Executor.GetGuiParent()
Valeria.Maid:Give(Valeria.Gui)
Valeria.NotifyHolder = Notify.Holder(Valeria)

function Valeria:CreateWindow(config)
	if self.Unloaded then
		error("Valeria: CreateWindow called after Unload", 2)
	end
	return Window.new(self, config or {})
end

function Valeria:Notify(options)
	if self.Unloaded then
		error("Valeria: Notify called after Unload", 2)
	end
	return Notify.new(self, options)
end

function Valeria:SetConfigFolder(name)
	if not Config.ValidName(name) then
		error("Valeria: SetConfigFolder name may only contain letters, digits, spaces, '_' and '-'", 2)
	end
	self.ConfigFolder = name
end

function Valeria:SaveConfig(name)
	return Config.Save(self, name)
end

function Valeria:LoadConfig(name)
	return Config.Load(self, name)
end

function Valeria:DeleteConfig(name)
	return Config.Delete(self, name)
end

function Valeria:ListConfigs()
	return Config.List(self)
end

function Valeria:Unload()
	if self.Unloaded then
		return
	end
	self.Unloaded = true
	for _, notification in ipairs(Util.Copy(self.Notifications)) do
		notification:Dismiss()
	end
	self.Maid:Clean()
	Theme.Reset()
	if env.Valeria == self then
		env.Valeria = nil
	end
end

env.Valeria = Valeria

return Valeria
