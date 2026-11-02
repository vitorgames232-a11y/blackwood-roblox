function onClicked()
if script.Parent.Parent.Value.Value == 5 then
script.Parent.Parent.Value.Value = 0
script.Parent.Parent.Knob.Switch5.Transparency = 1
script.Parent.Parent.Knob.Switch4.Transparency = 0
wait(.002)
script.Parent.Parent.Knob.Switch4.Transparency = 1
script.Parent.Parent.Knob.Switch3.Transparency = 0
wait(.002)
script.Parent.Parent.Knob.Switch3.Transparency = 1
script.Parent.Parent.Knob.Switch2.Transparency = 0
wait(.002)
script.Parent.Parent.Knob.Switch2.Transparency = 1
script.Parent.Parent.Knob.Switch1.Transparency = 0
wait(.002)
script.Parent.Parent.Knob.Switch1.Transparency = 1
script.Parent.Parent.Knob.Switch0.Transparency = 0
elseif script.Parent.Parent.Value.Value == 0 then
script.Parent.Parent.Value.Value = 1
script.Parent.Parent.Knob.Switch0.Transparency = 1
script.Parent.Parent.Knob.Switch1.Transparency = 0
elseif script.Parent.Parent.Value.Value == 1 then
script.Parent.Parent.Value.Value = 2
script.Parent.Parent.Knob.Switch1.Transparency = 1
script.Parent.Parent.Knob.Switch2.Transparency = 0	
elseif script.Parent.Parent.Value.Value == 2 then
script.Parent.Parent.Value.Value = 3
script.Parent.Parent.Knob.Switch2.Transparency = 1
script.Parent.Parent.Knob.Switch3.Transparency = 0
elseif script.Parent.Parent.Value.Value == 3 then
script.Parent.Parent.Value.Value = 4
script.Parent.Parent.Knob.Switch3.Transparency = 1
script.Parent.Parent.Knob.Switch4.Transparency = 0
elseif script.Parent.Parent.Value.Value == 4 then
script.Parent.Parent.Value.Value = 5
script.Parent.Parent.Knob.Switch4.Transparency = 1
script.Parent.Parent.Knob.Switch5.Transparency = 0
end
end
script.Parent.ClickDetector.MouseClick:connect(onClicked)
