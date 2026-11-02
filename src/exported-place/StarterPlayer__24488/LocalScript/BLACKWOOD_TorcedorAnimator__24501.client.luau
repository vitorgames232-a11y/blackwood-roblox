local RunService=game:GetService("RunService")
local Workspace=game:GetService("Workspace")
local CollectionService=game:GetService("CollectionService")

local TAG="BLACKWOOD_Torcedor"
local TAU=math.pi*2
local rigs=setmetatable({},{__mode="k"})

local controlNames={
 "Root","Waist","Neck","Jaw",
 "RightShoulder","RightElbow","RightWrist",
 "LeftShoulder","LeftElbow","LeftWrist",
 "RightHip","RightKnee","RightAnkle",
 "LeftHip","LeftKnee","LeftAnkle",
 "Prop_FlagR_Base","Prop_FlagR_Mid","Prop_FlagR_Tip","Prop_FlagL_Rag",
}

local importedBoneChannels={
 LowerTorso="Root",
 UpperTorso="Waist",
 Head="Neck",
 Jaw="Jaw",
 RightUpperArm="RightShoulder",
 RightLowerArm="RightElbow",
 RightHand="RightWrist",
 LeftUpperArm="LeftShoulder",
 LeftLowerArm="LeftElbow",
 LeftHand="LeftWrist",
 RightUpperLeg="RightHip",
 RightLowerLeg="RightKnee",
 RightFoot="RightAnkle",
 LeftUpperLeg="LeftHip",
 LeftLowerLeg="LeftKnee",
 LeftFoot="LeftAnkle",
 Prop_FlagR_Base="Prop_FlagR_Base",
 Prop_FlagR_Mid="Prop_FlagR_Mid",
 Prop_FlagR_Tip="Prop_FlagR_Tip",
 Prop_FlagL_Rag="Prop_FlagL_Rag",
}

local function clamp01(value)
 return math.clamp(value,0,1)
end

local function smoothstep(value)
 local t=clamp01(value)
 return t*t*(3-2*t)
end

local function bell(value)
 return math.sin(clamp01(value)*math.pi)
end

local function damp(current,target,speed,dt)
 return current+(target-current)*(1-math.exp(-speed*dt))
end

local function collectControls(model)
 local controls={}
 for _,name in ipairs(controlNames) do controls[name]={} end
 for _,item in ipairs(model:GetDescendants()) do
  if item:IsA("Motor6D") and controls[item.Name] then
   table.insert(controls[item.Name],{instance=item,imported=false})
  elseif item:IsA("Bone") then
   local channel=importedBoneChannels[item.Name]
   if channel and controls[channel] then
    table.insert(controls[channel],{instance=item,imported=true})
   end
  end
 end
 return controls
end

local function register(model)
 if not model:IsA("Model") or model:GetAttribute("EnemyType")~="TorcedorBR" or rigs[model] then return end
 local humanoid=model:FindFirstChildOfClass("Humanoid")
 local root=model:FindFirstChild("HumanoidRootPart")
 if not humanoid or not root then return end

 local seed=tonumber(model:GetAttribute("AnimSeed")) or math.random()*1000
 rigs[model]={
  humanoid=humanoid,
  root=root,
  controls=collectControls(model),
  seed=seed,
  phase=(seed*.173)%TAU,
  motion=0,
  lastState=model:GetAttribute("AIState") or "Walk",
  lastStateSerial=tonumber(model:GetAttribute("StateSerial")) or 0,
  hitSerial=tonumber(model:GetAttribute("HitSerial")) or 0,
  hitAt=-math.huge,
  hitRegion="Torso",
  deathSide=(math.floor(seed)%2==0) and -1 or 1,
 }
end

local pending=setmetatable({},{__mode="k"})
local function scan(instance)
 if not instance:IsA("Model") or pending[instance] or rigs[instance] then return end
 if instance:GetAttribute("EnemyType")~="TorcedorBR" and not CollectionService:HasTag(instance,TAG) then return end
 pending[instance]=true
 task.spawn(function()
  for _=1,30 do
   if not instance.Parent then break end
   register(instance)
   if rigs[instance] then break end
   task.wait(.1)
  end
  pending[instance]=nil
 end)
end

for _,item in ipairs(CollectionService:GetTagged(TAG)) do scan(item) end
for _,item in ipairs(Workspace:GetChildren()) do scan(item) end
CollectionService:GetInstanceAddedSignal(TAG):Connect(scan)
Workspace.DescendantAdded:Connect(scan)

local function setPose(pose,name,value)
 pose[name]=value
end

local function addPose(pose,name,value)
 pose[name]=(pose[name] or CFrame.identity)*value
end

local function importedBonePose(channel,target)
 local x,_,z=target:ToOrientation()
 if channel=="RightShoulder" then
  return CFrame.Angles(math.pi/2+z,0,0)*CFrame.Angles(0,0,x)
 elseif channel=="LeftShoulder" then
  return CFrame.Angles(math.pi/2-z,0,0)*CFrame.Angles(0,0,-x)
 elseif channel=="RightElbow" then
  return CFrame.Angles(0,0,x)
 elseif channel=="LeftElbow" then
  return CFrame.Angles(0,0,-x)
 end
 return target
end

local function applyControls(controlList,target,alpha,channel)
 for _,entry in ipairs(controlList) do
  local control=entry.instance
  if control and control.Parent then
   local desired=entry.imported and importedBonePose(channel,target) or target
   control.Transform=control.Transform:Lerp(desired,alpha)
  end
 end
end

local function walkingPose(pose,phase,motion,now,seed)
 local stride=math.sin(phase)
 local opposite=-stride
 local rightLift=math.max(0,-stride)
 local leftLift=math.max(0,stride)
 local doubleStep=math.sin(phase*2)
 local stagger=math.sin(now*1.75+seed*.41)
 local limp=math.sin(phase*.5+seed*.23)
 local bob=math.abs(math.sin(phase))*.052*motion

 setPose(pose,"Root",CFrame.new(0,bob,0)*CFrame.Angles(0,stride*.018*motion,stride*.024*motion))
 setPose(pose,"Waist",CFrame.Angles(math.rad(-6)+stagger*.018,stride*.032*motion,limp*.032+doubleStep*.018*motion))
 setPose(pose,"Neck",CFrame.Angles(.035+stagger*.018,0,-limp*.025))

 setPose(pose,"RightHip",CFrame.Angles(stride*.48*motion-.035*motion,0,.028))
 setPose(pose,"LeftHip",CFrame.Angles(opposite*.45*motion-.025*motion,0,-.028))
 setPose(pose,"RightKnee",CFrame.Angles((rightLift*.55+math.max(0,stride)*.06)*motion,0,0))
 setPose(pose,"LeftKnee",CFrame.Angles((leftLift*.50+math.max(0,opposite)*.06)*motion,0,0))
 setPose(pose,"RightAnkle",CFrame.Angles((-stride*.13-rightLift*.08)*motion,0,0))
 setPose(pose,"LeftAnkle",CFrame.Angles((-opposite*.13-leftLift*.08)*motion,0,0))

 setPose(pose,"RightShoulder",CFrame.Angles(.48-opposite*.15*motion,0,-.10+stagger*.035))
 setPose(pose,"LeftShoulder",CFrame.Angles(.39-stride*.14*motion,0,.11-stagger*.028))
 setPose(pose,"RightElbow",CFrame.Angles(.22+math.max(0,stride)*.16*motion,0,-.025))
 setPose(pose,"LeftElbow",CFrame.Angles(.18+math.max(0,opposite)*.14*motion,0,.02))
 setPose(pose,"RightWrist",CFrame.Angles(0,0,-stride*.055*motion))
 setPose(pose,"LeftWrist",CFrame.Angles(0,0,opposite*.04*motion))
end

local function chasePose(pose,phase,motion,now,seed)
 local stride=math.sin(phase)
 local opposite=-stride
 local rightLift=math.max(0,-stride)
 local leftLift=math.max(0,stride)
 local doubleStep=math.sin(phase*2)
 local stagger=math.sin(now*3.2+seed*.37)
 local bob=math.abs(math.sin(phase))*.082*motion

 setPose(pose,"Root",CFrame.new(0,bob,-.035*motion)*CFrame.Angles(math.rad(-3)*motion,stride*.025*motion,stride*.038*motion))
 setPose(pose,"Waist",CFrame.Angles(math.rad(-12)+stagger*.022,stride*.045*motion,stride*.055*motion))
 setPose(pose,"Neck",CFrame.Angles(.08+stagger*.025,0,-stride*.025*motion))

 setPose(pose,"RightHip",CFrame.Angles(stride*.72*motion-.055,0,.035))
 setPose(pose,"LeftHip",CFrame.Angles(opposite*.70*motion-.045,0,-.035))
 setPose(pose,"RightKnee",CFrame.Angles((rightLift*.76+math.max(0,stride)*.08)*motion,0,0))
 setPose(pose,"LeftKnee",CFrame.Angles((leftLift*.72+math.max(0,opposite)*.08)*motion,0,0))
 setPose(pose,"RightAnkle",CFrame.Angles((-stride*.18-rightLift*.10)*motion,0,0))
 setPose(pose,"LeftAnkle",CFrame.Angles((-opposite*.18-leftLift*.10)*motion,0,0))

 setPose(pose,"RightShoulder",CFrame.Angles(1.26+stride*.13*motion,0,-.16+stagger*.075))
 setPose(pose,"LeftShoulder",CFrame.Angles(1.18+opposite*.12*motion,0,.17-stagger*.065))
 setPose(pose,"RightElbow",CFrame.Angles(.42+math.abs(stride)*.18*motion,0,-.035))
 setPose(pose,"LeftElbow",CFrame.Angles(.36+math.abs(opposite)*.16*motion,0,.03))
 setPose(pose,"RightWrist",CFrame.Angles(.04,0,stride*.10*motion))
 setPose(pose,"LeftWrist",CFrame.Angles(.02,0,-opposite*.07*motion))
end

local function applyHitReaction(pose,rig,now,state)
 if state=="Dead" then return end
 local serial=tonumber(rig.model:GetAttribute("HitSerial")) or 0
 if serial~=rig.hitSerial then
  rig.hitSerial=serial
  rig.hitAt=now
  rig.hitRegion=tostring(rig.model:GetAttribute("LastHitRegion") or "Torso")
 end

 local elapsed=now-rig.hitAt
 if elapsed<0 or elapsed>.28 then return end
 local progress=elapsed/.28
 local kick=bell(progress)*(1-progress*.35)
 local side=(serial%2==0) and -1 or 1
 local region=string.lower(rig.hitRegion)

 if string.find(region,"head") then
  addPose(pose,"Neck",CFrame.Angles(-.30*kick,.14*side*kick,.10*side*kick))
  addPose(pose,"Jaw",CFrame.Angles(.18*kick,0,0))
 elseif string.find(region,"leftarm") then
  addPose(pose,"LeftShoulder",CFrame.Angles(-.24*kick,0,.22*kick))
  addPose(pose,"Waist",CFrame.Angles(.06*kick,-.08*kick,-.09*kick))
 elseif string.find(region,"rightarm") then
  addPose(pose,"RightShoulder",CFrame.Angles(-.24*kick,0,-.22*kick))
  addPose(pose,"Waist",CFrame.Angles(.06*kick,.08*kick,.09*kick))
 elseif string.find(region,"leftleg") then
  addPose(pose,"LeftHip",CFrame.Angles(.18*kick,0,.10*kick))
  addPose(pose,"LeftKnee",CFrame.Angles(.22*kick,0,0))
  addPose(pose,"Waist",CFrame.Angles(.05*kick,0,-.07*kick))
 elseif string.find(region,"rightleg") then
  addPose(pose,"RightHip",CFrame.Angles(.18*kick,0,-.10*kick))
  addPose(pose,"RightKnee",CFrame.Angles(.22*kick,0,0))
  addPose(pose,"Waist",CFrame.Angles(.05*kick,0,.07*kick))
 elseif string.find(region,"leg") then
  addPose(pose,"RightHip",CFrame.Angles(.11*kick,0,-.05*kick))
  addPose(pose,"LeftHip",CFrame.Angles(.11*kick,0,.05*kick))
  addPose(pose,"RightKnee",CFrame.Angles(.14*kick,0,0))
  addPose(pose,"LeftKnee",CFrame.Angles(.14*kick,0,0))
 else
  addPose(pose,"Waist",CFrame.Angles(.15*kick,.10*side*kick,.11*side*kick))
  addPose(pose,"Root",CFrame.new(0,0,.08*kick))
 end
end

RunService.PreSimulation:Connect(function(dt)
 local now=Workspace:GetServerTimeNow()
 for model,rig in pairs(rigs) do
  rig.model=model
  local humanoid=rig.humanoid
  local root=rig.root
  if not model.Parent or not humanoid.Parent or not root.Parent then
   rigs[model]=nil
   continue
  end

  local state=model:GetAttribute("AIState") or "Walk"
  local stateSerial=tonumber(model:GetAttribute("StateSerial")) or 0
  local stateStart=tonumber(model:GetAttribute("StateStartedAt")) or now
  local localTime=math.max(0,now-stateStart)
  local seed=rig.seed
  local pose={}
  for _,name in ipairs(controlNames) do pose[name]=CFrame.identity end

  if state~=rig.lastState or stateSerial~=rig.lastStateSerial then
   rig.lastState=state
   rig.lastStateSerial=stateSerial
  end

  local planarVelocity=Vector3.new(root.AssemblyLinearVelocity.X,0,root.AssemblyLinearVelocity.Z).Magnitude
  local targetMotion=math.clamp(planarVelocity/math.max(humanoid.WalkSpeed,1),0,1)
  local locomoting=state=="Walk" or state=="Chase"
  if not locomoting then targetMotion=0 end
  rig.motion=damp(rig.motion,targetMotion,state=="Chase" and 14 or 10,dt)

  if locomoting and rig.motion>.012 then
   local cadence=state=="Chase" and 9.15 or 5.65
   rig.phase=(rig.phase+dt*cadence*(.34+.66*rig.motion))%TAU
  end

  local phase=rig.phase
  local stagger=math.sin(now*2.1+seed*.37)

  if state=="Walk" then
   walkingPose(pose,phase,rig.motion,now,seed)
  elseif state=="Alert" then
   local p=smoothstep(localTime/.22)
   local shock=bell(localTime/.22)
   setPose(pose,"Root",CFrame.new(0,-.04*shock,0)*CFrame.Angles(0,0,-.025*shock))
   setPose(pose,"Waist",CFrame.Angles(math.rad(-5)-.09*p,-.04*p,.05*shock))
   setPose(pose,"Neck",CFrame.Angles(-.09*shock,.05*shock,-.04*shock))
   setPose(pose,"Jaw",CFrame.Angles(.12+.34*shock,0,0))
   setPose(pose,"RightShoulder",CFrame.Angles(.52+.20*shock,0,-.12))
   setPose(pose,"LeftShoulder",CFrame.Angles(.46+.18*shock,0,.12))
   setPose(pose,"RightElbow",CFrame.Angles(.30+.10*shock,0,0))
   setPose(pose,"LeftElbow",CFrame.Angles(.25+.09*shock,0,0))
  elseif state=="Signal" then
   local p=clamp01(localTime/.55)
   local raise=smoothstep(p/.24)
   local wave=math.sin(math.max(0,p-.12)*math.pi*5.2)*raise
   local follow=math.sin(math.max(0,p-.08)*math.pi*3.1)*raise
   setPose(pose,"Root",CFrame.Angles(0,-.045*raise,-.025*wave))
   setPose(pose,"Waist",CFrame.Angles(math.rad(-7),math.rad(-7)*raise,.07*follow))
   setPose(pose,"Neck",CFrame.Angles(-.04,.06*raise,-.03*wave))
   setPose(pose,"RightShoulder",CFrame.Angles(1.50*raise+wave*.20,0,-.50*raise+wave*.18))
   setPose(pose,"RightElbow",CFrame.Angles(.40*raise+wave*.17,0,-.14*raise))
   setPose(pose,"RightWrist",CFrame.Angles(.08*raise,0,wave*.18))
   setPose(pose,"LeftShoulder",CFrame.Angles(.90*raise,0,.15))
   setPose(pose,"LeftElbow",CFrame.Angles(.34*raise,0,0))
   setPose(pose,"LeftWrist",CFrame.Angles(0,0,-.04*follow))
   setPose(pose,"Prop_FlagR_Base",CFrame.Angles(0,0,wave*.20))
   setPose(pose,"Prop_FlagR_Mid",CFrame.Angles(0,0,wave*.28))
   setPose(pose,"Prop_FlagR_Tip",CFrame.Angles(0,0,wave*.36))
  elseif state=="Chase" then
   chasePose(pose,phase,rig.motion,now,seed)
  elseif state=="LungeWindup" then
   local p=smoothstep(localTime/.16)
   local tension=math.sin(p*math.pi)
   setPose(pose,"Root",CFrame.new(0,-.20*p,.08*p)*CFrame.Angles(.08*p,0,.025*stagger))
   setPose(pose,"Waist",CFrame.Angles(.20*p,0,-.05*tension))
   setPose(pose,"Neck",CFrame.Angles(-.15*p,0,.03*tension))
   setPose(pose,"Jaw",CFrame.Angles(.18+.30*p,0,0))
   setPose(pose,"RightHip",CFrame.Angles(-.55*p,0,.04))
   setPose(pose,"LeftHip",CFrame.Angles(-.50*p,0,-.04))
   setPose(pose,"RightKnee",CFrame.Angles(.82*p,0,0))
   setPose(pose,"LeftKnee",CFrame.Angles(.76*p,0,0))
   setPose(pose,"RightAnkle",CFrame.Angles(-.22*p,0,0))
   setPose(pose,"LeftAnkle",CFrame.Angles(-.20*p,0,0))
   setPose(pose,"RightShoulder",CFrame.Angles(.64*p,0,-.24*p))
   setPose(pose,"LeftShoulder",CFrame.Angles(.62*p,0,.24*p))
   setPose(pose,"RightElbow",CFrame.Angles(.48*p,0,0))
   setPose(pose,"LeftElbow",CFrame.Angles(.45*p,0,0))
  elseif state=="Lunge" then
   local p=clamp01(localTime/.36)
   local reach=smoothstep(p/.25)
   local flight=bell(p)
   setPose(pose,"Root",CFrame.new(0,.09*flight,-.10*reach)*CFrame.Angles(math.rad(-5)*reach,0,0))
   setPose(pose,"Waist",CFrame.Angles(math.rad(-28)*reach,0,.025*stagger))
   setPose(pose,"Neck",CFrame.Angles(.13*reach,0,0))
   setPose(pose,"Jaw",CFrame.Angles(.54*reach,0,0))
   setPose(pose,"RightShoulder",CFrame.Angles(1.60*reach,0,-.16))
   setPose(pose,"LeftShoulder",CFrame.Angles(1.60*reach,0,.16))
   setPose(pose,"RightElbow",CFrame.Angles(.14,0,0))
   setPose(pose,"LeftElbow",CFrame.Angles(.14,0,0))
   setPose(pose,"RightHip",CFrame.Angles(-.44*reach,0,.03))
   setPose(pose,"LeftHip",CFrame.Angles(.34*reach,0,-.03))
   setPose(pose,"RightKnee",CFrame.Angles(.24*flight,0,0))
   setPose(pose,"LeftKnee",CFrame.Angles(.44*flight,0,0))
  elseif state=="Bite" then
   local p=clamp01(localTime/.46)
   local thrust=bell(math.min(1,p/.62))
   local snap=smoothstep(localTime/.10)
   local reopen=smoothstep((localTime-.17)/.18)
   local jawOpen=math.max(.055,.58*(1-snap)+.24*reopen)
   setPose(pose,"Root",CFrame.new(0,0,-.08*thrust)*CFrame.Angles(math.rad(-4)*thrust,0,0))
   setPose(pose,"Waist",CFrame.Angles(math.rad(-21)-.14*thrust,0,.02*stagger))
   setPose(pose,"Neck",CFrame.Angles(-.18-.25*thrust,0,.025*stagger))
   setPose(pose,"Jaw",CFrame.Angles(jawOpen,0,0))
   setPose(pose,"RightShoulder",CFrame.Angles(1.47,0,-.20))
   setPose(pose,"LeftShoulder",CFrame.Angles(1.47,0,.20))
   setPose(pose,"RightElbow",CFrame.Angles(.36,0,0))
   setPose(pose,"LeftElbow",CFrame.Angles(.36,0,0))
   setPose(pose,"RightWrist",CFrame.Angles(.05,0,-.05*thrust))
   setPose(pose,"LeftWrist",CFrame.Angles(.05,0,.05*thrust))
  elseif state=="Recover" then
   local settle=math.exp(-localTime*4.7)
   local recoil=math.sin(localTime*12)*math.exp(-localTime*5.5)
   setPose(pose,"Root",CFrame.new(0,-.06*settle,.05*settle)*CFrame.Angles(.04*settle,0,.025*recoil))
   setPose(pose,"Waist",CFrame.Angles(math.rad(-15)*settle,0,.06*recoil))
   setPose(pose,"Neck",CFrame.Angles(-.10*settle,0,-.04*recoil))
   setPose(pose,"Jaw",CFrame.Angles(.14*settle,0,0))
   setPose(pose,"RightShoulder",CFrame.Angles(.92*settle,0,-.10))
   setPose(pose,"LeftShoulder",CFrame.Angles(.92*settle,0,.10))
   setPose(pose,"RightElbow",CFrame.Angles(.30*settle,0,0))
   setPose(pose,"LeftElbow",CFrame.Angles(.30*settle,0,0))
   setPose(pose,"RightKnee",CFrame.Angles(.30*settle,0,0))
   setPose(pose,"LeftKnee",CFrame.Angles(.30*settle,0,0))
  elseif state=="Dead" then
   local fall=smoothstep(localTime/.82)
   local settle=smoothstep((localTime-.62)/.35)
   local side=rig.deathSide
   setPose(pose,"Root",CFrame.new(.32*side*fall,-1.18*fall,.16*fall)*CFrame.Angles(math.rad(77)*fall,.10*side*fall,.28*side*fall))
   setPose(pose,"Waist",CFrame.Angles(-.18*fall,.14*side*fall,.22*side*fall))
   setPose(pose,"Neck",CFrame.Angles(.20*fall,-.12*side*fall,.24*side*fall))
   setPose(pose,"Jaw",CFrame.Angles(.24*fall,0,0))
   setPose(pose,"RightShoulder",CFrame.Angles(.45*fall,0,-.50*fall))
   setPose(pose,"LeftShoulder",CFrame.Angles(.22*fall,0,.62*fall))
   setPose(pose,"RightElbow",CFrame.Angles(.55*fall,0,0))
   setPose(pose,"LeftElbow",CFrame.Angles(.72*fall,0,0))
   setPose(pose,"RightHip",CFrame.Angles(-.28*fall,0,.13*side*fall))
   setPose(pose,"LeftHip",CFrame.Angles(.48*fall,0,-.18*side*fall))
   setPose(pose,"RightKnee",CFrame.Angles(.54*fall+.10*settle,0,0))
   setPose(pose,"LeftKnee",CFrame.Angles(.82*fall+.08*settle,0,0))
  end

  local lookPosition=model:GetAttribute("LookTargetPosition")
  if typeof(lookPosition)=="Vector3" and state~="Dead" then
   local localPoint=root.CFrame:PointToObjectSpace(lookPosition)
   local yaw=math.clamp(math.atan2(-localPoint.X,-localPoint.Z),math.rad(-58),math.rad(58))
   local planar=math.max(.1,Vector2.new(localPoint.X,localPoint.Z).Magnitude)
   local pitch=math.clamp(-math.atan2(localPoint.Y-2.6,planar),math.rad(-16),math.rad(18))
   addPose(pose,"Neck",CFrame.Angles(pitch,yaw,stagger*.022))
  end

  applyHitReaction(pose,rig,now,state)

  if state~="Bite" and state~="Dead" and state~="Alert" and state~="Lunge" and state~="LungeWindup" then
   pose.Jaw=CFrame.Angles(.035+math.max(0,math.sin(now*2.7+seed))*.045,0,0)
  end

  if state~="Dead" then
   local flagRate=state=="Signal" and 15 or state=="Chase" and 11.5 or 6.2
   local speedScale=state=="Chase" and (.55+.45*rig.motion) or 1
   local flagWave=math.sin(now*flagRate*speedScale+seed)
   local flutter=math.sin(now*flagRate*1.73+seed*.7)
   addPose(pose,"Prop_FlagR_Base",CFrame.Angles(0,0,flagWave*.11))
   addPose(pose,"Prop_FlagR_Mid",CFrame.Angles(0,0,flagWave*.16+flutter*.035))
   addPose(pose,"Prop_FlagR_Tip",CFrame.Angles(0,0,flagWave*.22+flutter*.06))
   addPose(pose,"Prop_FlagL_Rag",CFrame.Angles(0,0,-flagWave*.12+flutter*.04))
  end

  local blendSpeed=state=="Dead" and 9 or ((state=="Lunge" or state=="Bite") and 19 or 14)
  local alpha=1-math.exp(-dt*blendSpeed)
  for name,controls in pairs(rig.controls) do
   applyControls(controls,pose[name] or CFrame.identity,alpha,name)
  end
 end
end)