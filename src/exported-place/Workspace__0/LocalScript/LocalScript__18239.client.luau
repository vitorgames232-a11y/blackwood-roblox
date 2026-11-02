local enabled = false
script.Parent.Parent.hitbox.ClickDetector.MouseClick:connect(function()
	print("clickd")
	if enabled == false then enabled = true
		script.Parent.On.Value = true
	else if enabled == false then enabled = false script.Parent.On.Value = false end
	end
end)