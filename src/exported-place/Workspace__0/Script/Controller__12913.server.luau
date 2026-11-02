
Switch = script.Parent.Parent.Parent.Parent.Switch.IsOn
Motor = script.Parent.Motor

function Active()
	if Switch.Value == true then
		Motor.Sound:Play()
		Motor.Sound.PlaybackSpeed = 0
			while true do
			Motor.BottomParamB = Motor.BottomParamB + 0.05
			Motor.Sound.PlaybackSpeed =  Motor.BottomParamB
			wait()
			if  Motor.BottomParamB >= 1 then break end
			if Switch.Value == false then break end
			
			end
	elseif Switch.Value == false then
			while true do
			script.Parent.Motor.BottomParamB = Motor.BottomParamB - 0.01
			Motor.Sound.PlaybackSpeed =  Motor.BottomParamB
			wait()
			if Switch.Value == true then break end
			if Motor.BottomParamB <= 0 then break end
			end
			Motor.BottomParamB = 0
	end
	end
Switch.Changed:connect(Active)