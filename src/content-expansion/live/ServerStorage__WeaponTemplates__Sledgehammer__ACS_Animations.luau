local TS = game:GetService('TweenService')
local self = {}

self.MainCFrame 	= CFrame.new(0,0,0)

self.GunModelFixed 	= true
self.GunCFrame 		= CFrame.new(0.15, 0, .85) * CFrame.Angles(math.rad(90),math.rad(0),math.rad(0))
self.LArmCFrame	 	= CFrame.new(-1,-.85,-.25) * CFrame.Angles(math.rad(100),math.rad(-30),math.rad(15))
self.RArmCFrame 	= CFrame.new(1,-.85,-.25) * CFrame.Angles(math.rad(100),math.rad(30),math.rad(-15))

self.EquipAnim = function(objs)
	TS:Create(objs[1], TweenInfo.new(0,Enum.EasingStyle.Linear), {C1 = (CFrame.new(1,-1,1) * CFrame.Angles(math.rad(180),math.rad(35),math.rad(-120))):inverse() }):Play()
	TS:Create(objs[2], TweenInfo.new(0,Enum.EasingStyle.Linear), {C1 = (CFrame.new(-1,-1,1) * CFrame.Angles(math.rad(0),math.rad(0),math.rad(0))):inverse() }):Play()
	wait(.15)
	TS:Create(objs[1], TweenInfo.new(.25,Enum.EasingStyle.Sine), {C1 = self.RArmCFrame:Inverse()}):Play()
	TS:Create(objs[2], TweenInfo.new(.25,Enum.EasingStyle.Sine), {C1 = self.LArmCFrame:Inverse()}):Play()
	wait(.25)
end;

self.IdleAnim = function(objs)
	TS:Create(objs[1], TweenInfo.new(.25,Enum.EasingStyle.Sine), {C1 = self.RArmCFrame:Inverse()}):Play()
	TS:Create(objs[2], TweenInfo.new(.25,Enum.EasingStyle.Sine), {C1 = self.LArmCFrame:Inverse()}):Play()
end;

self.LowReady = function(objs)

end;

self.HighReady = function(objs)

end;

self.Patrol = function(objs)

end;

self.SprintAnim = function(objs)
	TS:Create(objs[1], TweenInfo.new(.25,Enum.EasingStyle.Sine), {C1 = (CFrame.new(1,-1,1) * CFrame.Angles(math.rad(0),math.rad(0),math.rad(0))):inverse() }):Play()
	TS:Create(objs[2], TweenInfo.new(.25,Enum.EasingStyle.Sine), {C1 = (CFrame.new(-1,-1,1) * CFrame.Angles(math.rad(0),math.rad(0),math.rad(0))):inverse() }):Play()	
	wait(.25)
end;

self.ReloadAnim = function(objs)

end;

self.TacticalReloadAnim = function(objs)

end;

self.JammedAnim = function(objs)

end;

self.PumpAnim = function(objs)

end;

self.MagCheck = function(objs)

end;

self.meleeAttack = function(objs)
	TS:Create(objs[1], TweenInfo.new(.15,Enum.EasingStyle.Sine), {C1 = (CFrame.new(-1,-.65,0) * CFrame.Angles(math.rad(175),math.rad(15),math.rad(-85))):inverse() }):Play()
	TS:Create(objs[2], TweenInfo.new(.25,Enum.EasingStyle.Sine), {C1 = (CFrame.new(-1,-1,1) * CFrame.Angles(math.rad(0),math.rad(0),math.rad(0))):inverse() }):Play()	
	wait(.2)
	if objs[6] then objs[6]() end
 objs[4].Handle.Swing:Play()
	TS:Create(objs[1], TweenInfo.new(.25,Enum.EasingStyle.Back), {C1 = (CFrame.new(1.5,-.85,0) * CFrame.Angles(math.rad(180),math.rad(160),math.rad(-85))):inverse() }):Play()
	wait(.3)
	TS:Create(objs[1], TweenInfo.new(.35,Enum.EasingStyle.Back), {C1 = self.RArmCFrame:Inverse()}):Play()
	TS:Create(objs[2], TweenInfo.new(.35,Enum.EasingStyle.Back), {C1 = self.LArmCFrame:Inverse()}):Play()
	wait(.1)
end;

self.GrenadeReady = function(objs)

end;

self.GrenadeThrow = function(objs)

end;

----------------------------------------------------------------------------------------------------
----------------------------------------------------------------------------------------------------
--//Server Animations
------//Idle Position
self.SV_GunPos 		= CFrame.new(-.3, -1, -0.4) * CFrame.Angles(math.rad(-90), math.rad(0), math.rad(0))

self.SV_RightArmPos = CFrame.new(-0.575, 0.65, -1.185) * CFrame.Angles(math.rad(-90), math.rad(0), math.rad(0))
self.SV_LeftArmPos 	= CFrame.new(1.15,-0.1,-1.65) * CFrame.Angles(math.rad(-120),math.rad(20),math.rad(-25))

------//High Ready Animations
self.RightHighReady = CFrame.new(-1, -.5, -1.25) * CFrame.Angles(math.rad(-160), math.rad(0), math.rad(0));
self.LeftHighReady 	= CFrame.new(.85,-0.35,-1.15) * CFrame.Angles(math.rad(-170),math.rad(60),math.rad(15));

------//Low Ready Animations
self.RightLowReady 	= CFrame.new(-1, 0.85, -1.15) * CFrame.Angles(math.rad(-60), math.rad(0), math.rad(0));
self.LeftLowReady 	= CFrame.new(.95,.75,-1.35) * CFrame.Angles(math.rad(-60),math.rad(35),math.rad(-25));

------//Patrol Animations
self.RightPatrol 	= CFrame.new(-1, 1.5, -0.45) * CFrame.Angles(math.rad(-30), math.rad(0), math.rad(0));
self.LeftPatrol 	= CFrame.new(1,1.35,-0.75) * CFrame.Angles(math.rad(-30),math.rad(35),math.rad(-25));

------//Aim Animations
self.RightAim 		= CFrame.new(-.575, 1, -.65) * CFrame.Angles(math.rad(-90), math.rad(0), math.rad(0));
self.LeftAim 		= CFrame.new(1.3,0.35,-1.45) * CFrame.Angles(math.rad(-120),math.rad(35),math.rad(-25));

------//Sprinting Animations
self.RightSprint 	= CFrame.new(-1, 1.5, -0.45) * CFrame.Angles(math.rad(-30), math.rad(0), math.rad(0));
self.LeftSprint 	= CFrame.new(1,1.35,-0.75) * CFrame.Angles(math.rad(-30),math.rad(35),math.rad(-25));

self.meleeAttack=function(objs)
 local t=1.35
 local trail=objs[4].Handle:FindFirstChild("BW_MeleeTrail")
 TS:Create(objs[1],TweenInfo.new(t*.24,Enum.EasingStyle.Sine),{C1=(CFrame.new(.55,-.45,.25)*CFrame.Angles(math.rad(155),math.rad(10),math.rad(-55))):Inverse()}):Play()
 task.wait(t*.24)
 if trail then trail.Enabled=true end
 if objs[6] then objs[6]() end
 objs[4].Handle.Swing:Play()
 TS:Create(objs[1],TweenInfo.new(t*.32,Enum.EasingStyle.Quad),{C1=(CFrame.new(-.65,-.9,-.5)*CFrame.Angles(math.rad(105),math.rad(-55),math.rad(40))):Inverse()}):Play()
 task.wait(t*.32)
 if trail then trail.Enabled=false end
 TS:Create(objs[1],TweenInfo.new(t*.44,Enum.EasingStyle.Sine),{C1=self.RArmCFrame:Inverse()}):Play()
 TS:Create(objs[2],TweenInfo.new(t*.44,Enum.EasingStyle.Sine),{C1=self.LArmCFrame:Inverse()}):Play()
 task.wait(t*.44)
end

self.RArmCFrame=CFrame.new(1.25,-1.25,-.7)*CFrame.Angles(math.rad(95),math.rad(-15),math.rad(-12))
return self
