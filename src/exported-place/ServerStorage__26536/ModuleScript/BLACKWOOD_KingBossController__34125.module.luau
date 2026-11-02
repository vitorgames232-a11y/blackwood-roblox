local TweenService=game:GetService("TweenService")
local RunService=game:GetService("RunService")
local Debris=game:GetService("Debris")
local ReplicatedStorage=game:GetService("ReplicatedStorage")
local ServerStorage=game:GetService("ServerStorage")
local Workspace=game:GetService("Workspace")

local Balance=require(ServerStorage:WaitForChild("BLACKWOOD_BalanceConfig"))
local VFXLibrary=ServerStorage:WaitForChild("BLACKWOOD_KingBossVFXLibrary")
local CinematicRemote=ReplicatedStorage:WaitForChild("BLACKWOOD_BossCinematic")
local Controller={}

local RED=Color3.fromRGB(238,32,42)
local DEEP_RED=Color3.fromRGB(84,8,15)
local GOLD=Color3.fromRGB(255,177,48)
local ASH=Color3.fromRGB(55,22,24)

local function easeInOut(a)
 a=math.clamp(a,0,1)
 return a<.5 and 4*a*a*a or 1-((-2*a+2)^3)/2
end
local function easeOut(a) a=math.clamp(a,0,1); return 1-(1-a)^4 end
local function rot(x,y,z) return CFrame.Angles(math.rad(x or 0),math.rad(y or 0),math.rad(z or 0)) end

local POSES={
 AwakenCrouch={
  BW_Root=CFrame.new(0,-1.35,.5)*rot(11,0,0), BW_Neck=rot(20,0,0),
  BW_LeftShoulder=rot(24,-10,24), BW_RightShoulder=rot(24,10,-24),
  BW_LeftElbow=rot(-34,0,-8), BW_RightElbow=rot(-34,0,8),
  BW_LeftHip=rot(-15,0,-4), BW_RightHip=rot(-15,0,4),
  BW_LeftKnee=rot(28,0,0), BW_RightKnee=rot(28,0,0),
 },
 Roar={
  BW_Root=CFrame.new(0,.35,-.3)*rot(-9,0,0), BW_Neck=rot(-25,0,0),
  BW_LeftShoulder=rot(-30,-12,-42), BW_RightShoulder=rot(-30,12,42),
  BW_LeftElbow=rot(-18,0,-18), BW_RightElbow=rot(-18,0,18),
  BW_LeftHip=rot(6,0,-3), BW_RightHip=rot(6,0,3),
 },
 SwingWindup={
  BW_Root=rot(0,-25,-3), BW_Neck=rot(0,19,0),
  BW_RightShoulder=rot(-38,-12,68), BW_RightElbow=rot(-48,0,20),
  BW_LeftShoulder=rot(12,0,-18), BW_LeftHip=rot(-11,0,0), BW_RightHip=rot(13,0,0),
 },
 SwingImpact={
  BW_Root=CFrame.new(0,0,-.2)*rot(4,34,4), BW_Neck=rot(2,-25,0),
  BW_RightShoulder=rot(28,8,-58), BW_RightElbow=rot(10,0,-12),
  BW_LeftShoulder=rot(-8,0,24), BW_LeftHip=rot(12,0,0), BW_RightHip=rot(-12,0,0),
 },
 SlamLift={
  BW_Root=CFrame.new(0,.2,.25)*rot(-7,0,0), BW_Neck=rot(-10,0,0),
  BW_LeftShoulder=rot(-70,0,-18), BW_RightShoulder=rot(-70,0,18),
  BW_LeftElbow=rot(-38,0,-8), BW_RightElbow=rot(-38,0,8),
  BW_LeftHip=rot(8,0,-3), BW_RightHip=rot(8,0,3),
 },
 SlamImpact={
  BW_Root=CFrame.new(0,-1.05,-1)*rot(25,0,0), BW_Neck=rot(18,0,0),
  BW_LeftShoulder=rot(62,0,10), BW_RightShoulder=rot(62,0,-10),
  BW_LeftElbow=rot(26,0,0), BW_RightElbow=rot(26,0,0),
  BW_LeftHip=rot(-23,0,-4), BW_RightHip=rot(-23,0,4),
  BW_LeftKnee=rot(38,0,0), BW_RightKnee=rot(38,0,0),
 },
 Charge={
  BW_Root=CFrame.new(0,-.55,-1.15)*rot(19,0,0), BW_Neck=rot(-4,0,0),
  BW_LeftShoulder=rot(28,0,14), BW_RightShoulder=rot(28,0,-14),
  BW_LeftElbow=rot(-18,0,-6), BW_RightElbow=rot(-18,0,6),
  BW_LeftHip=rot(-14,0,0), BW_RightHip=rot(-14,0,0),
  BW_LeftKnee=rot(24,0,0), BW_RightKnee=rot(24,0,0),
 },
 Burst={
  BW_Root=CFrame.new(0,.35,0)*rot(-5,0,0), BW_Neck=rot(-18,0,0),
  BW_LeftShoulder=rot(-18,-24,-62), BW_RightShoulder=rot(-18,24,62),
  BW_LeftElbow=rot(-8,0,-16), BW_RightElbow=rot(-8,0,16),
  BW_LeftHip=rot(5,0,-5), BW_RightHip=rot(5,0,5),
 },
 Stagger={
  BW_Root=CFrame.new(0,0,1)*rot(-16,-8,4), BW_Neck=rot(22,15,-8),
  BW_LeftShoulder=rot(-15,0,28), BW_RightShoulder=rot(-15,0,-28),
  BW_LeftElbow=rot(22,0,8), BW_RightElbow=rot(22,0,-8),
  BW_LeftHip=rot(18,0,0), BW_RightHip=rot(18,0,0),
 },
}

local function part(name,color,material)
 local p=Instance.new("Part"); p.Name=name; p.Anchored=true
 p.CanCollide=false; p.CanTouch=false; p.CanQuery=false; p.CastShadow=false
 p.Color=color; p.Material=material or Enum.Material.Neon
 return p
end

local function groundPoint(position,ignore)
 local params=RaycastParams.new(); params.FilterType=Enum.RaycastFilterType.Exclude
 params.FilterDescendantsInstances={ignore}
 local hit=Workspace:Raycast(position+Vector3.new(0,16,0),Vector3.new(0,-90,0),params)
 return hit and hit.Position+hit.Normal*.08 or position
end

local function scaleSequence(sequence,multiplier)
 local keys={}
 for _,key in ipairs(sequence.Keypoints) do
  table.insert(keys,NumberSequenceKeypoint.new(key.Time,key.Value*multiplier,key.Envelope*multiplier))
 end
 return NumberSequence.new(keys)
end

local function emitVFX(position,names,color,sizeMultiplier,counts,lifetime)
 local anchor=part("KingBoss_VFX",color or RED); anchor.Size=Vector3.one*.25
 anchor.Transparency=1; anchor.CFrame=CFrame.new(position); anchor.Parent=Workspace
 local attachment=Instance.new("Attachment"); attachment.Name="BossImpactAttachment"; attachment.Parent=anchor
 for index,name in ipairs(names) do
  local source=VFXLibrary:FindFirstChild(name)
  if source and source:IsA("ParticleEmitter") then
   local emitter=source:Clone(); emitter.Enabled=false; emitter.Rate=0
   if color then emitter.Color=ColorSequence.new(color) end
   if sizeMultiplier and sizeMultiplier~=1 then emitter.Size=scaleSequence(emitter.Size,sizeMultiplier) end
   emitter.Parent=attachment; emitter:Emit((counts and counts[index]) or 12)
  end
 end
 Debris:AddItem(anchor,lifetime or 4)
 return anchor
end

local function playImpactSound(position,volume,speed)
 local source=VFXLibrary:FindFirstChild("Impact")
 if not (source and source:IsA("Sound")) then return end
 local anchor=part("KingBoss_Sound",Color3.new()); anchor.Size=Vector3.one*.2
 anchor.Transparency=1; anchor.Position=position; anchor.Parent=Workspace
 local sound=source:Clone(); sound.Volume=volume or 1; sound.PlaybackSpeed=speed or .72
 sound.RollOffMinDistance=18; sound.RollOffMaxDistance=150; sound.Parent=anchor; sound:Play()
 Debris:AddItem(anchor,math.max(3,sound.TimeLength+1))
end

local function pulse(position,color,startSize,endSize,lifetime)
 local p=part("KingBoss_EnergyPulse",color); p.Shape=Enum.PartType.Ball
 p.Size=Vector3.one*startSize; p.Position=position; p.Transparency=.18; p.Parent=Workspace
 TweenService:Create(p,TweenInfo.new(lifetime,Enum.EasingStyle.Quint,Enum.EasingDirection.Out),{
  Size=Vector3.one*endSize,Transparency=1,
 }):Play()
 Debris:AddItem(p,lifetime+.1)
end

local function telegraphDisc(center,radius,duration,color)
 local p=part("KingBoss_Telegraph",color or RED); p.Shape=Enum.PartType.Cylinder
 p.Size=Vector3.new(.12,radius*2,radius*2)
 p.CFrame=CFrame.new(center)*CFrame.Angles(0,0,math.rad(90)); p.Transparency=.78; p.Parent=Workspace
 local outline=Instance.new("SelectionBox"); outline.LineThickness=.045; outline.Color3=color or RED
 outline.SurfaceTransparency=1; outline.Adornee=p; outline.Parent=p
 TweenService:Create(p,TweenInfo.new(duration,Enum.EasingStyle.Sine,Enum.EasingDirection.InOut),{
  Transparency=.36,Size=Vector3.new(.14,radius*2.08,radius*2.08),
 }):Play()
 Debris:AddItem(p,duration+.3)
 return p
end

local function telegraphLine(origin,direction,length,width,duration)
 local center=origin+direction*(length*.5)
 local p=part("KingBoss_ChargePath",RED); p.Size=Vector3.new(width,.12,length)
 p.CFrame=CFrame.lookAt(center,center+direction); p.Transparency=.74; p.Parent=Workspace
 TweenService:Create(p,TweenInfo.new(duration,Enum.EasingStyle.Sine,Enum.EasingDirection.InOut),{
  Transparency=.35,Color=GOLD,
 }):Play()
 Debris:AddItem(p,duration+.25)
 return p
end

local function playerRoot(player)
 local character=player and player.Character
 local humanoid=character and character:FindFirstChildOfClass("Humanoid")
 local root=character and character:FindFirstChild("HumanoidRootPart")
 if humanoid and humanoid.Health>0 and root then return root end
end

local function nearestTarget(ctx,position)
 local best,bestRoot,bestDistance
 for _,player in ipairs(ctx.getTargets()) do
  local root=playerRoot(player)
  if root then
   local distance=(Vector3.new(root.Position.X,position.Y,root.Position.Z)-position).Magnitude
   if not bestDistance or distance<bestDistance then best,bestRoot,bestDistance=player,root,distance end
  end
 end
 return best,bestRoot,bestDistance
end

local function hasLineOfSight(model,fromPosition,root)
 local params=RaycastParams.new(); params.FilterType=Enum.RaycastFilterType.Exclude
 params.FilterDescendantsInstances={model}
 local direction=(root.Position+Vector3.new(0,1.5,0))-(fromPosition+Vector3.new(0,1.5,0))
 local hit=Workspace:Raycast(fromPosition+Vector3.new(0,1.5,0),direction,params)
 return not hit or hit.Instance:IsDescendantOf(root.Parent)
end

local function damageArea(ctx,center,radius,multiplier,force,victims,requireSight)
 for _,player in ipairs(ctx.getTargets()) do
  if not victims or not victims[player] then
   local root=playerRoot(player)
   if root then
    local delta=root.Position-center; local horizontal=Vector3.new(delta.X,0,delta.Z)
    local distance=horizontal.Magnitude
    if distance<=radius and (not requireSight or hasLineOfSight(ctx.model,center,root)) then
     local falloff=math.clamp(1-(distance/math.max(radius,1))*.32,.68,1)
     ctx.damagePlayer(player,ctx.damage*multiplier*falloff)
     if victims then victims[player]=true end
     if force and distance>.1 then
      root.AssemblyLinearVelocity+=horizontal.Unit*force+Vector3.new(0,math.min(force*.48,24),0)
     end
    end
   end
  end
 end
end

local function setAction(model,name,duration)
 model:SetAttribute("BossAction",name)
 model:SetAttribute("BossActionStartedAt",Workspace:GetServerTimeNow())
 model:SetAttribute("BossActionDuration",duration or 0)
end
local function cinematic(model,cue,payload) CinematicRemote:FireAllClients(cue,model,payload or {}) end

local function getRig(model)
 local folder=model:FindFirstChild("BLACKWOOD_CinematicRig")
 assert(folder,"Rig cinematográfica ausente no King Zombie")
 local state={motors={},base={}}
 for _,item in ipairs(folder:GetChildren()) do
  if item:IsA("Motor6D") then
   state.motors[item.Name]=item; state.base[item.Name]=item:GetAttribute("BW_RestC0") or item.C0
  end
 end
 assert(state.motors.BW_Root and state.motors.BW_Neck,"Rig cinematográfica incompleta")
 return state
end

local function applyPose(rig,pose)
 pose=pose or {}
 for name,motor in pairs(rig.motors) do
  if motor.Parent then motor.C0=rig.base[name]*(pose[name] or CFrame.new()) end
 end
end

local function tweenPose(ctx,rig,duration,pose,easing,allowInactive)
 local starts,targets={},{}
 for name,motor in pairs(rig.motors) do
  starts[name]=motor.C0; targets[name]=rig.base[name]*((pose and pose[name]) or CFrame.new())
 end
 local started=os.clock()
 repeat
  if not ctx.model.Parent then return false end
  if not allowInactive and (ctx.humanoid.Health<=0 or not ctx.isActive()) then return false end
  local alpha=math.clamp((os.clock()-started)/math.max(duration,.01),0,1)
  local eased=(easing or easeInOut)(alpha)
  for name,motor in pairs(rig.motors) do
   if motor.Parent then motor.C0=starts[name]:Lerp(targets[name],eased) end
  end
  if alpha>=1 then break end
  RunService.Heartbeat:Wait()
 until false
 return true
end

local function facePosition(ctx,position,duration)
 local start=ctx.model:GetPivot(); local flat=Vector3.new(position.X,start.Position.Y,position.Z)
 if (flat-start.Position).Magnitude<.05 then return end
 local target=CFrame.lookAt(start.Position,flat); local began=os.clock()
 repeat
  if not ctx.isActive() or ctx.humanoid.Health<=0 then return end
  local alpha=easeOut(math.clamp((os.clock()-began)/math.max(duration,.01),0,1))
  ctx.model:PivotTo(start:Lerp(target,alpha))
  if alpha>=.999 then break end
  RunService.Heartbeat:Wait()
 until false
end

local function footstep(ctx,side)
 local root=ctx.root
 local offset=root.CFrame.RightVector*(side*4)+root.CFrame.LookVector*.8
 local point=groundPoint(root.Position+offset,ctx.model)
 emitVFX(point+Vector3.new(0,.15,0),{"SpecsDark","Wind"},ASH,.55,{7,2},2.5)
 playImpactSound(point,.26,.58+math.random()*.08)
 cinematic(ctx.model,"Footstep",{position=point,strength=.16})
end

local function gaitPose(rig,phase,speedRatio,hitPulse)
 local swing=math.sin(phase)*.34*speedRatio
 local bob=math.sin(phase*2)*.12*speedRatio
 local twitch=math.max(0,hitPulse or 0)
 applyPose(rig,{
  BW_Root=CFrame.new(0,bob,0)*rot(twitch*-5,math.sin(phase*.5)*2,math.sin(phase)*1.5),
  BW_Neck=rot(twitch*8,math.sin(phase*.5)*4+twitch*-7,0),
  BW_LeftShoulder=rot(math.deg(swing)*.55,0,-7), BW_RightShoulder=rot(-math.deg(swing)*.55,0,7),
  BW_LeftElbow=rot(-8,0,-4), BW_RightElbow=rot(-8,0,4),
  BW_LeftHip=rot(-math.deg(swing),0,-2), BW_RightHip=rot(math.deg(swing),0,2),
  BW_LeftKnee=rot(math.max(0,math.deg(swing))*.48,0,0),
  BW_RightKnee=rot(math.max(0,-math.deg(swing))*.48,0,0),
 })
end

local function moveToward(ctx,rig,state,duration,stopDistance,speed)
 local began=os.clock(); local previousStep=state.stepIndex or 0
 setAction(ctx.model,"Hunting",duration)
 repeat
  if not ctx.isActive() or ctx.humanoid.Health<=0 then return end
  local _,targetRoot,distance=nearestTarget(ctx,ctx.root.Position)
  if not targetRoot or distance<=stopDistance then gaitPose(rig,state.gaitPhase,0,0); task.wait(.06); return end
  local dt=RunService.Heartbeat:Wait()
  local current=ctx.model:GetPivot()
  local delta=Vector3.new(targetRoot.Position.X-current.Position.X,0,targetRoot.Position.Z-current.Position.Z)
  if delta.Magnitude<.05 then return end
  local direction=delta.Unit; local step=math.min(speed*dt,math.max(0,distance-stopDistance))
  local nextPosition=current.Position+direction*step
  local homeDelta=Vector3.new(nextPosition.X-state.home.Position.X,0,nextPosition.Z-state.home.Position.Z)
  if homeDelta.Magnitude>state.config.ArenaRadius then nextPosition=state.home.Position+homeDelta.Unit*state.config.ArenaRadius end
  local currentLook=Vector3.new(current.LookVector.X,0,current.LookVector.Z)
  local facing=currentLook.Magnitude>.05 and currentLook.Unit:Lerp(direction,math.clamp(dt*7,0,1)).Unit or direction
  ctx.model:PivotTo(CFrame.lookAt(nextPosition,nextPosition+facing))
  state.gaitPhase+=dt*(speed*.82)
  local hitAge=os.clock()-(state.lastHitClock or -100)
  gaitPose(rig,state.gaitPhase,1,hitAge<.13 and (1-hitAge/.13) or 0)
  local stepIndex=math.floor(state.gaitPhase/math.pi)
  if stepIndex~=previousStep then
   previousStep=stepIndex; state.stepIndex=stepIndex; footstep(ctx,stepIndex%2==0 and -1 or 1)
  end
 until os.clock()-began>=duration
end

local function awakening(ctx,rig,state)
 local model,root=ctx.model,ctx.root; local duration=state.config.IntroDuration
 model:SetAttribute("BossInvulnerable",true)
 model:SetAttribute("BossInvulnerableUntil",Workspace:GetServerTimeNow()+duration+1)
 model:SetAttribute("BossPhase",1)
 setAction(model,"Awakening",duration)
 state.home=model:GetPivot(); local start=state.home*CFrame.new(0,-8.5,0)
 model:PivotTo(start); applyPose(rig,POSES.AwakenCrouch)
 cinematic(model,"Awakening",{duration=duration,home=state.home})
 local center=groundPoint(state.home.Position,model)
 local rune=telegraphDisc(center,19,2.1,DEEP_RED)
 emitVFX(center+Vector3.new(0,.2,0),{"RuneCircle","Wind","SpecsDark"},RED,1.15,{3,6,12},5)
 local riseStart=os.clock(); local riseDuration=math.max(2.2,duration*.38)
 repeat
  if not model.Parent or ctx.humanoid.Health<=0 then return false end
  local alpha=easeOut(math.clamp((os.clock()-riseStart)/riseDuration,0,1))
  model:PivotTo(start:Lerp(state.home,alpha))
  if alpha>=.999 then break end
  RunService.Heartbeat:Wait()
 until false
 if rune and rune.Parent then rune:Destroy() end
 model:PivotTo(state.home); tweenPose(ctx,rig,1.05,POSES.Roar,easeOut)
 pulse(root.Position+Vector3.new(0,2,0),RED,3,23,.62)
 emitVFX(root.Position+Vector3.new(0,2,0),{"Shockwave","Shards","Spark","Wind1"},RED,1.35,{3,24,22,7},4)
 playImpactSound(root.Position,1.25,.52); cinematic(model,"Roar",{position=root.Position,strength=1})
 task.wait(math.max(.35,duration-riseDuration-1.85))
 tweenPose(ctx,rig,.6,nil,easeInOut)
 model:SetAttribute("BossInvulnerable",false)
 model:SetAttribute("BossInvulnerableUntil",nil)
 setAction(model,"Hunting",0)
 return true
end

local function brutalSwing(ctx,rig,state,phaseTwo)
 local _,targetRoot=nearestTarget(ctx,ctx.root.Position); if not targetRoot then return end
 setAction(ctx.model,"BrutalSwing",1.65); facePosition(ctx,targetRoot.Position,.28)
 local center=groundPoint(ctx.root.Position+ctx.root.CFrame.LookVector*9,ctx.model)
 local warning=telegraphDisc(center,13.5,.72,RED)
 cinematic(ctx.model,"Telegraph",{attack="BrutalSwing",position=center,duration=.72})
 if not tweenPose(ctx,rig,.58,POSES.SwingWindup,easeInOut) then return end
 if warning and warning.Parent then warning:Destroy() end
 if not tweenPose(ctx,rig,.17,POSES.SwingImpact,easeOut) then return end
 center=groundPoint(ctx.root.Position+ctx.root.CFrame.LookVector*9,ctx.model)
 emitVFX(center+Vector3.new(0,1.1,0),{"Shockwave","Spark","Specs"},RED,.75,{2,18,14},3)
 playImpactSound(center,.8,.76)
 damageArea(ctx,center,14.5,phaseTwo and 1.15 or 1,phaseTwo and 38 or 31,nil,false)
 cinematic(ctx.model,"Impact",{position=center,strength=.65,radius=42})
 task.wait(.22); tweenPose(ctx,rig,.42,nil,easeInOut)
end

local function graveSlam(ctx,rig,state,phaseTwo)
 setAction(ctx.model,"GraveSlam",2.35)
 local center=groundPoint(ctx.root.Position,ctx.model); local radius=phaseTwo and 26 or 22
 local warning=telegraphDisc(center,radius,1.35,RED)
 emitVFX(center+Vector3.new(0,.15,0),{"RuneCircle","SpecsDark"},RED,.9,{2,8},3)
 cinematic(ctx.model,"Telegraph",{attack="GraveSlam",position=center,duration=1.35})
 if not tweenPose(ctx,rig,.82,POSES.SlamLift,easeInOut) then return end
 task.wait(.38); if warning and warning.Parent then warning:Destroy() end
 if not tweenPose(ctx,rig,.16,POSES.SlamImpact,easeOut) then return end
 center=groundPoint(ctx.root.Position,ctx.model)
 pulse(center+Vector3.new(0,.7,0),RED,4,radius*2,.55)
 emitVFX(center+Vector3.new(0,.2,0),{"Shockwave","Shards","Spark","SpecsDark","Wind"},RED,1.4,{4,38,28,28,12},4)
 playImpactSound(center,1.15,.58)
 damageArea(ctx,center,radius,phaseTwo and 1.55 or 1.35,phaseTwo and 48 or 39,nil,true)
 cinematic(ctx.model,"Impact",{position=center,strength=1,radius=85})
 task.wait(.28); tweenPose(ctx,rig,.55,nil,easeInOut)
end

local function charge(ctx,rig,state,phaseTwo)
 local _,targetRoot,distance=nearestTarget(ctx,ctx.root.Position); if not targetRoot then return end
 facePosition(ctx,targetRoot.Position,.3)
 local look=ctx.root.CFrame.LookVector
 local direction=Vector3.new(look.X,0,look.Z).Unit
 local travel=math.clamp((distance or 36)+5,25,phaseTwo and 72 or 60)
 setAction(ctx.model,"ChargeWindup",1.05)
 local warning=telegraphLine(groundPoint(ctx.root.Position,ctx.model)+Vector3.new(0,.12,0),direction,travel,9,.95)
 cinematic(ctx.model,"Telegraph",{attack="GolemCharge",position=ctx.root.Position,duration=.95})
 if not tweenPose(ctx,rig,.72,POSES.Charge,easeInOut) then return end
 task.wait(.18); if warning and warning.Parent then warning:Destroy() end
 setAction(ctx.model,"GolemCharge",2); cinematic(ctx.model,"Charge",{position=ctx.root.Position,strength=.55})
 local victims={}; local params=RaycastParams.new(); params.FilterType=Enum.RaycastFilterType.Exclude
 local excluded={ctx.model}
 for _,player in ipairs(ctx.getTargets()) do if player.Character then table.insert(excluded,player.Character) end end
 params.FilterDescendantsInstances=excluded
 local speed=phaseTwo and 35 or 29; local traveled=0; local started=os.clock()
 while ctx.isActive() and ctx.humanoid.Health>0 and traveled<travel and os.clock()-started<2.25 do
  local dt=RunService.Heartbeat:Wait(); local current=ctx.model:GetPivot()
  local step=math.min(speed*dt,travel-traveled)
  if Workspace:Blockcast(ctx.root.CFrame,Vector3.new(10,13,9),direction*(step+1.3),params) then break end
  local nextPosition=current.Position+direction*step
  local homeDelta=Vector3.new(nextPosition.X-state.home.Position.X,0,nextPosition.Z-state.home.Position.Z)
  if homeDelta.Magnitude>state.config.ArenaRadius then break end
  ctx.model:PivotTo(CFrame.lookAt(nextPosition,nextPosition+direction)); traveled+=step
  damageArea(ctx,ctx.root.Position+direction*3,9,phaseTwo and 1.45 or 1.28,46,victims,false)
  if math.floor(traveled/8)>math.floor((traveled-step)/8) then
   emitVFX(groundPoint(ctx.root.Position,ctx.model),{"SpecsDark","Wind"},ASH,.7,{10,3},2.5)
  end
 end
 local impact=groundPoint(ctx.root.Position+direction*3,ctx.model)
 emitVFX(impact,{"Shockwave","Shards","Spark"},RED,1,{3,24,18},3)
 playImpactSound(impact,.9,.66); cinematic(ctx.model,"Impact",{position=impact,strength=.78,radius=65})
 setAction(ctx.model,"ChargeRecover",.72); tweenPose(ctx,rig,.72,POSES.Stagger,easeOut); tweenPose(ctx,rig,.35,nil,easeInOut)
end

local function supernaturalBurst(ctx,rig,state,phaseTwo)
 setAction(ctx.model,"SupernaturalBurst",2.45)
 local center=groundPoint(ctx.root.Position,ctx.model); local radius=phaseTwo and 30 or 25
 local warning=telegraphDisc(center,radius,1.55,GOLD)
 emitVFX(center+Vector3.new(0,.2,0),{"RuneCircle","Wind1","SpecsDark"},RED,1.35,{5,10,16},4)
 cinematic(ctx.model,"Telegraph",{attack="SupernaturalBurst",position=center,duration=1.55})
 if not tweenPose(ctx,rig,.9,POSES.Burst,easeInOut) then return end
 for index=1,4 do
  if not ctx.isActive() then return end
  pulse(ctx.root.Position+Vector3.new(0,2.5,0),index%2==0 and GOLD or RED,2+index,8+index*4,.35)
  task.wait(.16)
 end
 if warning and warning.Parent then warning:Destroy() end
 emitVFX(center+Vector3.new(0,1,0),{"Shockwave","Shards","Spark","Specs","Wind","Wind1"},RED,1.65,{5,48,34,32,16,9},4.5)
 pulse(center+Vector3.new(0,1.4,0),GOLD,4,radius*2.15,.65)
 playImpactSound(center,1.2,.5)
 damageArea(ctx,center,radius,phaseTwo and 1.35 or 1.18,phaseTwo and 42 or 34,nil,true)
 cinematic(ctx.model,"Impact",{position=center,strength=1.1,radius=100})
 task.wait(.28); tweenPose(ctx,rig,.5,nil,easeInOut)
end

local function phaseTransition(ctx,rig,state)
 ctx.model:SetAttribute("BossInvulnerable",true)
 ctx.model:SetAttribute("BossInvulnerableUntil",Workspace:GetServerTimeNow()+3.2)
 ctx.model:SetAttribute("BossPhase",2)
 setAction(ctx.model,"PhaseAwakening",2.2)
 cinematic(ctx.model,"PhaseAwakening",{position=ctx.root.Position,duration=2.2})
 local light=ctx.root:FindFirstChild("CrownAwakeningLight") or Instance.new("PointLight")
 light.Name="CrownAwakeningLight"; light.Color=RED; light.Brightness=0; light.Range=42; light.Shadows=true; light.Parent=ctx.root
 TweenService:Create(light,TweenInfo.new(.5),{Brightness=7}):Play()
 tweenPose(ctx,rig,.65,POSES.Roar,easeOut)
 for index=1,5 do
  pulse(ctx.root.Position+Vector3.new(0,2,0),index%2==0 and GOLD or RED,3,10+index*6,.42)
  task.wait(.15)
 end
 emitVFX(ctx.root.Position+Vector3.new(0,2,0),{"RuneCircle","Shockwave","Spark","Wind1"},RED,1.35,{4,4,26,8},4)
 playImpactSound(ctx.root.Position,1.1,.5); cinematic(ctx.model,"Impact",{position=ctx.root.Position,strength=.9,radius=90})
 tweenPose(ctx,rig,.55,nil,easeInOut)
 TweenService:Create(light,TweenInfo.new(1.1),{Brightness=1.6,Range=28}):Play()
 ctx.model:SetAttribute("BossInvulnerable",false)
 ctx.model:SetAttribute("BossInvulnerableUntil",nil)
 state.poise=0
 state.nextStagger=os.clock()+state.config.StaggerCooldown
end

local function heavyStagger(ctx,rig,state)
 state.pendingStagger=false; state.poise=0; state.nextStagger=os.clock()+state.config.StaggerCooldown
 setAction(ctx.model,"Staggered",1.25); cinematic(ctx.model,"Stagger",{position=ctx.root.Position,strength=.52})
 emitVFX(ctx.root.Position+Vector3.new(0,3,0),{"Spark","SpecsDark"},GOLD,.7,{14,10},2.5)
 tweenPose(ctx,rig,.22,POSES.Stagger,easeOut); task.wait(.42); tweenPose(ctx,rig,.5,nil,easeInOut)
end

local function connectHitReactions(ctx,state)
 local model=ctx.model
 return model:GetAttributeChangedSignal("HitSerial"):Connect(function()
  if model:GetAttribute("BossInvulnerable")==true or ctx.humanoid.Health<=0 then return end
  local amount=math.max(0,tonumber(model:GetAttribute("LastHitDamage")) or 0)
  if amount<=0 then return end
  state.lastHitClock=os.clock(); state.poise+=amount; model:SetAttribute("BossPoise",state.poise)
  if os.clock()>=state.nextStagger and state.poise>=ctx.humanoid.MaxHealth*state.config.StaggerPercent then
   state.pendingStagger=true
  end
 end)
end

local function chooseAttack(ctx,attackIndex)
 local _,_,distance=nearestTarget(ctx,ctx.root.Position); if not distance then return end
 local slot=((attackIndex-1)%4)+1
 if slot==1 then return distance<=17 and "BrutalSwing" or "GolemCharge" end
 if slot==2 then return distance<=31 and "GraveSlam" or "GolemCharge" end
 if slot==3 then return "SupernaturalBurst" end
 return distance>=20 and "GolemCharge" or "BrutalSwing"
end

function Controller.Run(ctx)
 assert(ctx and ctx.model and ctx.humanoid and ctx.root,"Contexto inválido do King Boss")
 local model,humanoid=ctx.model,ctx.humanoid
 local rig=getRig(model)
 local state={
  config=Balance.GetBossCombatConfig(),home=model:GetPivot(),gaitPhase=0,stepIndex=0,
  poise=0,nextStagger=0,pendingStagger=false,lastHitClock=-100,
 }
 model:SetAttribute("BossPoise",0); model:SetAttribute("BossCinematicVersion","2026.10.23.v2")
 local hitConnection=connectHitReactions(ctx,state)
 local ok,controllerError=xpcall(function()
  if not awakening(ctx,rig,state) then return end
  local phaseTwo=false; local attackIndex=0; local nextAttack=os.clock()+1.1
  while model.Parent and humanoid.Health>0 and ctx.isActive() do
   if not phaseTwo and humanoid.Health<=humanoid.MaxHealth*.5 then
    phaseTwo=true; phaseTransition(ctx,rig,state); nextAttack=os.clock()+.8
   end
   if state.pendingStagger and os.clock()>=state.nextStagger then
    heavyStagger(ctx,rig,state); nextAttack=os.clock()+.65
   end
   local _,targetRoot=nearestTarget(ctx,ctx.root.Position)
   if not targetRoot then
    setAction(model,"Hunting",0); gaitPose(rig,state.gaitPhase,0,0); task.wait(.15)
   elseif os.clock()>=nextAttack then
    attackIndex+=1
    local attack=chooseAttack(ctx,attackIndex)
    if attack=="BrutalSwing" then brutalSwing(ctx,rig,state,phaseTwo)
    elseif attack=="GraveSlam" then graveSlam(ctx,rig,state,phaseTwo)
    elseif attack=="GolemCharge" then charge(ctx,rig,state,phaseTwo)
    else supernaturalBurst(ctx,rig,state,phaseTwo) end
    nextAttack=os.clock()+(phaseTwo and state.config.AttackCooldownPhaseTwo or state.config.AttackCooldown)
   else
    local moveTime=math.min(.24,math.max(.06,nextAttack-os.clock()))
    moveToward(ctx,rig,state,moveTime,12.5,phaseTwo and state.config.MoveSpeedPhaseTwo or state.config.MoveSpeed)
   end
  end
 end,debug.traceback)
 if hitConnection then hitConnection:Disconnect() end
 model:SetAttribute("BossInvulnerable",false)
 model:SetAttribute("BossInvulnerableUntil",nil)
 if model.Parent and humanoid.Health<=0 then
  setAction(model,"Defeated",2.2); cinematic(model,"Defeated",{position=ctx.root.Position,strength=.85})
  emitVFX(ctx.root.Position+Vector3.new(0,2,0),{"Shockwave","Shards","SpecsDark","Wind"},RED,1.15,{4,34,26,12},4)
  playImpactSound(ctx.root.Position,1.1,.48); applyPose(rig,POSES.Stagger)
 end
 if not ok then error(controllerError) end
end

return Controller
