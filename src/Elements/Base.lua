local Util = require("Core/Util")

local Base = {}

function Base.ClaimIndex(registry, index, kind)
	Util.Validate(index, "string", kind .. " index")
	if index == "" then
		error(("Valeria: %s index must not be empty"):format(kind), 3)
	end
	if registry[index] ~= nil then
		error(("Valeria: %s index '%s' already exists"):format(kind, index), 3)
	end
	return registry
end

function Base.ValidateCallback(options, label)
	if options.Callback ~= nil then
		Util.Validate(options.Callback, "function", label .. " Callback")
	end
end

function Base.OnChanged(self, callback)
	Util.Validate(callback, "function", "OnChanged callback")
	return self.Changed:Connect(callback)
end

function Base.Fire(self, value)
	self.Changed:Fire(value)
	if self.Callback then
		Util.SafeCall(self.Callback, value)
	end
end

function Base.Destroy(self, registry, frame)
	if self.Destroyed then
		return
	end
	self.Destroyed = true
	if registry[self.Index] == self then
		registry[self.Index] = nil
	end
	self.Changed:Destroy()
	frame:Destroy()
end

return Base
