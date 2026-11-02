local TS = game:GetService('TweenService')
local self = {}

self.SlideEx 		= CFrame.new(0,0,-0.3)
self.SlideLock 		= false

self.canAim 		= true
self.Zoom 			= 60
self.Zoom2 			= 50

self.gunName 		= script.Parent.Name
self.Type 			= "Gun"
self.EnableHUD		= true
self.IncludeChamberedBullet = false
self.Ammo 			= 100
self.StoredAmmo 	= 10000
self.AmmoInGun 		= self.Ammo
self.MaxStoredAmmo	= 10000
self.CanCheckMag 	= true
self.MagCount		= true
self.ShellInsert	= false
self.ShootRate 		= 750
self.Bullets 		= 1
self.BurstShot 		= 2
self.ShootType 		= 3				--[1 = SEMI; 2 = BURST; 3 = AUTO; 4 = PUMP ACTION; 5 = BOLT ACTION]
self.FireModes = {
	ChangeFiremode = true;		
	Semi = true;
	Burst = true;
	Auto = true;}

self.LimbDamage 	= {25,30}
self.TorsoDamage 	= {52,65} 
self.HeadDamage 	= {95,150} 
self.DamageFallOf 	= 1
self.MinDamage 		= 5
self.IgnoreProtection = false
self.BulletPenetration = 70

self.adsTime 		= 0.8

self.CrossHair 		= false
self.CenterDot 		= false
self.CrosshairOffset= 0
self.CanBreachDoor 	= false

self.SightAtt 		= ""
self.BarrelAtt		= ""
self.UnderBarrelAtt = ""
self.OtherAtt 		= ""

self.camRecoil = {
	camRecoilUp 	= {13,16}
	,camRecoilTilt 	= {10,15}
	,camRecoilLeft 	= {8,12}
	,camRecoilRight = {7,11}
}

self.gunRecoil = {
	gunRecoilUp 	= {30,35}
	,gunRecoilTilt 	= {10,20}
	,gunRecoilLeft 	= {18,25}
	,gunRecoilRight = {18,25}
}

self.AimRecoilReduction 		= 6
self.AimSpreadReduction 		= 1

self.MinRecoilPower 			= .5
self.MaxRecoilPower 			= 1.2
self.RecoilPowerStepAmount 		= .05

self.MinSpread 					= 0.85
self.MaxSpread 					= 85					
self.AimInaccuracyStepAmount 	= .75
self.AimInaccuracyDecrease 		= .25
self.WalkMult 					= 0

self.EnableZeroing 				= true
self.MaxZero 					= 500
self.ZeroIncrement 				= 50
self.CurrentZero 				= 0

self.BulletType 				= "5.45x39mm"
self.MuzzleVelocity 			= 910 --m/s
self.BulletDrop 				= .20 --Between 0 - 1
self.Tracer						= true
self.BulletFlare 				= true
self.TracerColor				= Color3.fromRGB(255,255,255)
self.RandomTracer				= {
	Enabled = false
	,Chance = 25 -- 0-100%
}
self.TracerEveryXShots			= 3
self.RainbowMode 				= false
self.InfraRed 					= false

self.CanBreak	= false
self.Jammed		= false

return self