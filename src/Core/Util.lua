local UserInputService = game:GetService("UserInputService")

local Util = {}

function Util.Create(className, properties, children)
	local instance = Instance.new(className)
	local parent
	for key, value in pairs(properties or {}) do
		if key == "Parent" then
			parent = value
		else
			instance[key] = value
		end
	end
	for _, child in ipairs(children or {}) do
		child.Parent = instance
	end
	instance.Parent = parent
	return instance
end

function Util.Text(properties)
	if properties.BackgroundTransparency == nil then
		properties.BackgroundTransparency = 1
	end
	properties.BorderSizePixel = 0
	properties.Font = properties.Font or Enum.Font.GothamMedium
	properties.TextSize = properties.TextSize or 14
	return properties
end

function Util.Copy(source)
	local result = {}
	for key, value in pairs(source) do
		result[key] = value
	end
	return result
end

function Util.Clamp(value, min, max)
	return math.max(min, math.min(max, value))
end

function Util.Round(value, step)
	if step == nil or step <= 0 then
		return value
	end
	return math.floor(value / step + 0.5) * step
end

function Util.IsMobile()
	return UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
end

function Util.IsPointerInput(input)
	return input.UserInputType == Enum.UserInputType.MouseButton1
		or input.UserInputType == Enum.UserInputType.Touch
end

function Util.IsMovementInput(input)
	return input.UserInputType == Enum.UserInputType.MouseMovement
		or input.UserInputType == Enum.UserInputType.Touch
end

function Util.GetViewport(gui)
	local size = gui.AbsoluteSize
	if size.X > 0 and size.Y > 0 then
		return size.X, size.Y
	end
	local camera = workspace.CurrentCamera
	if camera and camera.ViewportSize.X > 0 and camera.ViewportSize.Y > 0 then
		return camera.ViewportSize.X, camera.ViewportSize.Y
	end
	return 1280, 720
end

function Util.CheckOptions(options, allowed, label)
	Util.Validate(options, "table", label .. " options")
	for key in pairs(options) do
		if not allowed[key] then
			error(("Valeria: unknown option '%s' for %s"):format(tostring(key), label), 3)
		end
	end
end

function Util.SafeCall(callback, ...)
	local ok, message = xpcall(callback, function(err)
		return debug.traceback(tostring(err), 2)
	end, ...)
	if not ok then
		warn("Valeria: callback error: " .. message)
	end
	return ok
end

function Util.ToHex(color)
	return ("#%02X%02X%02X"):format(
		math.floor(color.R * 255 + 0.5), math.floor(color.G * 255 + 0.5), math.floor(color.B * 255 + 0.5)
	)
end

function Util.FromHex(text)
	if type(text) ~= "string" then
		return nil
	end
	local r, g, b = text:match("^#?(%x%x)(%x%x)(%x%x)$")
	if not r then
		return nil
	end
	return Color3.fromRGB(tonumber(r, 16), tonumber(g, 16), tonumber(b, 16))
end

function Util.Validate(value, expected, label)
	if typeof(value) ~= expected then
		error(("Valeria: %s must be a %s, got %s"):format(label, expected, typeof(value)), 3)
	end
	return value
end

return Util
