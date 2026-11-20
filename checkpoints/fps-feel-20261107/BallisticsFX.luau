local Players=game:GetService("Players")
local RS=game:GetService("ReplicatedStorage")
local TweenService=game:GetService("TweenService")
local Debris=game:GetService("Debris")
local player=Players.LocalPlayer
local shotFX=RS:WaitForChild("CreatureGameRemotes"):WaitForChild("ShotFX")
local folder=workspace:FindFirstChild("ClientBallisticsFX") or Instance.new("Folder")
folder.Name="ClientBallisticsFX"; folder.Parent=workspace
local function part(name,pos,size,color,material)
 local p=Instance.new("Part"); p.Name=name; p.Anchored=true; p.CanCollide=false
 p.CanTouch=false; p.CanQuery=false; p.CastShadow=false; p.Position=pos
 p.Size=size; p.Color=color; p.Material=material or Enum.Material.Neon; p.Parent=folder
 return p
end
local function flash(position,color)
 local core=part("MuzzleFlash",position,Vector3.new(.16,.16,.16),Color3.new(1,1,1))
 core.Shape=Enum.PartType.Ball
 local light=Instance.new("PointLight"); light.Color=color; light.Brightness=5
 light.Range=12; light.Shadows=true; light.Parent=core
 TweenService:Create(core,TweenInfo.new(.075),{Size=Vector3.new(.72,.72,.72),Transparency=1}):Play()
 TweenService:Create(light,TweenInfo.new(.065),{Brightness=0,Range=2}):Play()
 for i=1,3 do
  local ray=part("MuzzleRay",position,Vector3.new(.04,.04,1.05),color)
  ray.CFrame=CFrame.new(position)*CFrame.Angles(0,0,math.rad((i-1)*60))
  TweenService:Create(ray,TweenInfo.new(.06),{Size=Vector3.new(.01,.01,1.65),Transparency=1}):Play()
  Debris:AddItem(ray,.09)
 end
 Debris:AddItem(core,.1)
end
local function surfaceImpact(position,normal,color)
 local glow=part("ImpactGlow",position+normal*.035,Vector3.new(.18,.18,.18),color)
 glow.Shape=Enum.PartType.Ball
 TweenService:Create(glow,TweenInfo.new(.16),{Size=Vector3.new(.62,.62,.62),Transparency=1}):Play()
 Debris:AddItem(glow,.2)
 for i=1,7 do
  local spark=part("Spark",position+normal*.05,Vector3.new(.025,.025,.20),color)
  local direction=(normal+Vector3.new(math.random()-0.5,math.random()*.8,math.random()-0.5)).Unit
  spark.CFrame=CFrame.lookAt(spark.Position,spark.Position+direction)
  TweenService:Create(spark,TweenInfo.new(.18+math.random()*.12,Enum.EasingStyle.Quad),{
   Position=spark.Position+direction*(1.2+math.random()*1.8),Transparency=1
  }):Play()
  Debris:AddItem(spark,.35)
 end
end
local function bloodImpact(position,normal,hitPart)
 local dark=Color3.fromRGB(92,3,8)
 local bright=Color3.fromRGB(180,12,20)
 local mistPart=part("BloodMist",position+normal*.04,Vector3.new(.05,.05,.05),dark,Enum.Material.SmoothPlastic)
 mistPart.Transparency=1
 local emitter=Instance.new("ParticleEmitter")
 emitter.Texture="rbxasset://textures/particles/smoke_main.dds"
 emitter.Color=ColorSequence.new(bright,dark)
 emitter.Size=NumberSequence.new({NumberSequenceKeypoint.new(0,.23),NumberSequenceKeypoint.new(.5,.12),NumberSequenceKeypoint.new(1,0)})
 emitter.Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,.08),NumberSequenceKeypoint.new(.75,.32),NumberSequenceKeypoint.new(1,1)})
 emitter.Lifetime=NumberRange.new(.28,.55); emitter.Speed=NumberRange.new(2.2,5.2)
 emitter.SpreadAngle=Vector2.new(42,42); emitter.Acceleration=Vector3.new(0,-18,0)
 emitter.Drag=3; emitter.Rate=0; emitter.Parent=mistPart; emitter:Emit(18)
 Debris:AddItem(mistPart,.7)
 local stain=part("BloodStain",position+normal*.018,Vector3.new(.025,.34,.34),dark,Enum.Material.SmoothPlastic)
 stain.Shape=Enum.PartType.Cylinder
 stain.CFrame=CFrame.lookAt(position+normal*.018,position+normal)*CFrame.Angles(0,math.rad(90),0)
 stain.Transparency=.18
 TweenService:Create(stain,TweenInfo.new(7),{Transparency=1}):Play()
 Debris:AddItem(stain,7.1)
 for i=1,10 do
  local drop=part("BloodDrop",position+normal*.07,Vector3.new(.055,.055,.055),i%3==0 and bright or dark,Enum.Material.SmoothPlastic)
  drop.Shape=Enum.PartType.Ball
  local sideways=Vector3.new((math.random()-.5)*1.4,math.random()*.35,(math.random()-.5)*1.4)
  local fall=Vector3.new(0,-(1.4+math.random()*2.4),0)
  TweenService:Create(drop,TweenInfo.new(.32+math.random()*.34,Enum.EasingStyle.Quad,Enum.EasingDirection.In),{
   Position=drop.Position+sideways+fall,Size=Vector3.new(.025,.11,.025),Transparency=.18
  }):Play()
  task.delay(.58,function()
   if drop.Parent then TweenService:Create(drop,TweenInfo.new(.35),{Transparency=1}):Play() end
  end)
  Debris:AddItem(drop,1)
 end
end
shotFX.OnClientEvent:Connect(function(ownerId,weaponId,serverOrigin,endPosition,hitInstance,normal,isCreature)
 local color=weaponId=="AegisRifle" and Color3.fromRGB(255,177,65) or Color3.fromRGB(73,238,225)
 local origin=serverOrigin
 local camera=workspace.CurrentCamera
 if ownerId==player.UserId and camera then
  local offset=weaponId=="AegisRifle" and Vector3.new(.48,-.42,-1.55) or Vector3.new(.42,-.36,-1.22)
  origin=camera.CFrame:PointToWorldSpace(offset)
 end
 flash(origin,color)
 local start=part("TracerStart",origin,Vector3.new(.025,.025,.025),color)
 start.Transparency=1
 local finish=part("Projectile",origin,Vector3.new(.09,.09,.28),Color3.new(1,1,1))
 finish.Shape=Enum.PartType.Ball
 local a0=Instance.new("Attachment"); a0.Parent=start
 local a1=Instance.new("Attachment"); a1.Parent=finish
 local beam=Instance.new("Beam"); beam.Attachment0=a0; beam.Attachment1=a1
 beam.FaceCamera=true; beam.LightEmission=1; beam.LightInfluence=0
 beam.Color=ColorSequence.new(Color3.new(1,1,1),color)
 beam.Width0=.075; beam.Width1=.028
 beam.Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,.06),NumberSequenceKeypoint.new(.72,.16),NumberSequenceKeypoint.new(1,.82)})
 beam.Parent=start
 local light=Instance.new("PointLight"); light.Color=color; light.Brightness=2.5; light.Range=6; light.Parent=finish
 local distance=(endPosition-origin).Magnitude
 local travel=math.clamp(distance/520,.035,.32)
 local tween=TweenService:Create(finish,TweenInfo.new(travel,Enum.EasingStyle.Linear),{Position=endPosition})
 tween:Play()
 tween.Completed:Connect(function()
  if hitInstance then
   if isCreature then bloodImpact(endPosition,normal,hitInstance) else surfaceImpact(endPosition,normal,color) end
  end
  TweenService:Create(beam,TweenInfo.new(.09),{Width0=0,Width1=0}):Play()
  TweenService:Create(finish,TweenInfo.new(.08),{Transparency=1,Size=Vector3.new(.02,.02,.02)}):Play()
 end)
 Debris:AddItem(start,travel+.15); Debris:AddItem(finish,travel+.15)
end)

