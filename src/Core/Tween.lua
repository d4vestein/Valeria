local TweenService = game:GetService("TweenService")

local Tween = {}

Tween.Fast = TweenInfo.new(0.15, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
Tween.Normal = TweenInfo.new(0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
Tween.Slow = TweenInfo.new(0.4, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
Tween.Elegant = TweenInfo.new(0.35, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)

function Tween.Play(instance, properties, info)
	local tween = TweenService:Create(instance, info or Tween.Normal, properties)
	tween:Play()
	return tween
end

return Tween
