while true do
	if script.Parent.Parent.Parent.Parent.Regulator.Value.Value == 0 then
		script.Parent.BodyAngularVelocity.MaxTorque = Vector3.new(0,0,0)
	elseif script.Parent.Parent.Parent.Parent.Regulator.Value.Value == 1 then
		script.Parent.BodyAngularVelocity.MaxTorque = Vector3.new(0,0.6,0)
	elseif script.Parent.Parent.Parent.Parent.Regulator.Value.Value == 2 then
		script.Parent.BodyAngularVelocity.MaxTorque = Vector3.new(0,1.3,0)
	elseif script.Parent.Parent.Parent.Parent.Regulator.Value.Value == 3 then
		script.Parent.BodyAngularVelocity.MaxTorque = Vector3.new(0,2,0)
	elseif script.Parent.Parent.Parent.Parent.Regulator.Value.Value == 4 then
		script.Parent.BodyAngularVelocity.MaxTorque = Vector3.new(0,2.7,0)
	elseif script.Parent.Parent.Parent.Parent.Regulator.Value.Value == 5 then
		script.Parent.BodyAngularVelocity.MaxTorque = Vector3.new(0,3.4,0)
	end
	wait()
end
