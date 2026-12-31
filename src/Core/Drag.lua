local UserInputService = game:GetService("UserInputService")

local Util = require("Core/Util")

local Drag = {}

function Drag.Clamp(x, y, width, height, viewportWidth, viewportHeight, grabX, grabY)
	return Util.Clamp(x, grabX - width, viewportWidth - grabX),
		Util.Clamp(y, 0, viewportHeight - grabY)
end

function Drag.Attach(handle, maid, callbacks)
	local state

	maid:Give(handle.InputBegan:Connect(function(input)
		if state or not Util.IsPointerInput(input) then
			return
		end
		local originX, originY = callbacks.GetPosition()
		state = {
			Input = input,
			StartX = input.Position.X,
			StartY = input.Position.Y,
			OriginX = originX,
			OriginY = originY,
			Distance = 0,
		}
	end))

	maid:Give(UserInputService.InputChanged:Connect(function(input)
		if not state or not Util.IsMovementInput(input) then
			return
		end
		if input.UserInputType == Enum.UserInputType.Touch and input ~= state.Input then
			return
		end
		local deltaX = input.Position.X - state.StartX
		local deltaY = input.Position.Y - state.StartY
		state.Distance = math.max(state.Distance, math.sqrt(deltaX * deltaX + deltaY * deltaY))
		callbacks.SetPosition(state.OriginX + deltaX, state.OriginY + deltaY)
	end))

	maid:Give(UserInputService.InputEnded:Connect(function(input)
		if not state then
			return
		end
		local sameInput = input == state.Input
			or (state.Input.UserInputType == Enum.UserInputType.MouseButton1
				and input.UserInputType == Enum.UserInputType.MouseButton1)
		if not sameInput then
			return
		end
		local distance = state.Distance
		state = nil
		if callbacks.OnEnd then
			callbacks.OnEnd(distance)
		end
	end))
end

return Drag
