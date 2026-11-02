local RunService=game:GetService("RunService")
local Workspace=game:GetService("Workspace")
local CollectionService=game:GetService("CollectionService")
local TAG="BLACKWOOD_Torcedor"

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
 rigs[model]={
  humanoid=humanoid,
  root=root,
  controls=collectControls(model),
  seed=tonumber(model:GetAttribute("AnimSeed")) or math.random()*100,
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

RunService.PreSimulation:Connect(function(dt)
 local now=Workspace:GetServerTimeNow()
 local alpha=1-math.exp(-dt*13)
 for model,rig in pairs(rigs) do
  local humanoid=rig.humanoid
  local root=rig.root
  if not model.Parent or not humanoid.Parent or not root.Parent then
   rigs[model]=nil
   continue
  end

  local state=model:GetAttribute("AIState") or "Walk"
  local stateStart=tonumber(model:GetAttribute("StateStartedAt")) or now
  local localTime=math.max(0,now-stateStart)
  local seed=rig.seed
  local pose={}
  for _,name in ipairs(controlNames) do pose[name]=CFrame.identity end

  local velocity=Vector3.new(root.AssemblyLinearVelocity.X,0,root.AssemblyLinearVelocity.Z).Magnitude
  local motion=math.clamp(velocity/math.max(humanoid.WalkSpeed,1),0,1)
  local isChase=state=="Chase"
  local rate=isChase and 8.4 or 5.1
  local phase=now*rate+seed
  local step=math.sin(phase)
  local opposite=math.sin(phase+math.pi)
  local doubleStep=math.sin(phase*2)
  local stagger=math.sin(now*2.15+seed*.37)
  local gaitWeight=(state=="Walk" or state=="Chase") and math.max(.18,motion) or 0

  if state=="Walk" then
   setPose(pose,"Waist",CFrame.new(0,math.abs(doubleStep)*.025,0)*CFrame.Angles(math.rad(-3)+stagger*.02,0,stagger*.035))
   setPose(pose,"RightHip",CFrame.Angles(step*.38*gaitWeight,0,.025))
   setPose(pose,"LeftHip",CFrame.Angles(opposite*.38*gaitWeight,0,-.025))
   setPose(pose,"RightKnee",CFrame.Angles(math.max(0,-step)*.32*gaitWeight,0,0))
   setPose(pose,"LeftKnee",CFrame.Angles(math.max(0,-opposite)*.32*gaitWeight,0,0))
   setPose(pose,"RightShoulder",CFrame.Angles(.28-opposite*.18*gaitWeight,0,-.06+stagger*.03))
   setPose(pose,"LeftShoulder",CFrame.Angles(.24-step*.18*gaitWeight,0,.06-stagger*.03))
   setPose(pose,"RightElbow",CFrame.Angles(.16+math.max(0,step)*.13,0,0))
   setPose(pose,"LeftElbow",CFrame.Angles(.14+math.max(0,opposite)*.13,0,0))
  elseif state=="Alert" then
   local breathe=math.sin(localTime*10)*.025
   setPose(pose,"Waist",CFrame.Angles(math.rad(-4),0,breathe))
   setPose(pose,"RightShoulder",CFrame.Angles(.48,0,-.08))
   setPose(pose,"LeftShoulder",CFrame.Angles(.42,0,.08))
   setPose(pose,"RightElbow",CFrame.Angles(.28,0,0))
   setPose(pose,"LeftElbow",CFrame.Angles(.22,0,0))
  elseif state=="Signal" then
   local wave=math.sin(localTime*15)
   setPose(pose,"Waist",CFrame.Angles(math.rad(-5),math.rad(-4),wave*.025))
   setPose(pose,"RightShoulder",CFrame.Angles(1.32+wave*.22,0,-.48+wave*.16))
   setPose(pose,"RightElbow",CFrame.Angles(.35+wave*.18,0,-.12))
   setPose(pose,"RightWrist",CFrame.Angles(wave*.16,0,wave*.12))
   setPose(pose,"LeftShoulder",CFrame.Angles(.82,0,.12))
   setPose(pose,"LeftElbow",CFrame.Angles(.3,0,0))
  elseif state=="Chase" then
   setPose(pose,"Waist",CFrame.new(0,math.abs(doubleStep)*.045,0)*CFrame.Angles(math.rad(-10)+stagger*.025,0,step*.045))
   setPose(pose,"RightHip",CFrame.Angles(step*.62*gaitWeight,0,.035))
   setPose(pose,"LeftHip",CFrame.Angles(opposite*.62*gaitWeight,0,-.035))
   setPose(pose,"RightKnee",CFrame.Angles(math.max(0,-step)*.58*gaitWeight,0,0))
   setPose(pose,"LeftKnee",CFrame.Angles(math.max(0,-opposite)*.58*gaitWeight,0,0))
   setPose(pose,"RightAnkle",CFrame.Angles(-step*.12*gaitWeight,0,0))
   setPose(pose,"LeftAnkle",CFrame.Angles(-opposite*.12*gaitWeight,0,0))
   setPose(pose,"RightShoulder",CFrame.Angles(1.17+step*.12,0,-.11+stagger*.07))
   setPose(pose,"LeftShoulder",CFrame.Angles(1.12+opposite*.12,0,.11-stagger*.07))
   setPose(pose,"RightElbow",CFrame.Angles(.38+math.abs(step)*.16,0,0))
   setPose(pose,"LeftElbow",CFrame.Angles(.34+math.abs(opposite)*.16,0,0))
   setPose(pose,"RightWrist",CFrame.Angles(0,0,step*.08))
  elseif state=="LungeWindup" then
   local charge=math.clamp(localTime/.16,0,1)
   setPose(pose,"Waist",CFrame.Angles(math.rad(8)*charge,0,stagger*.02))
   setPose(pose,"RightHip",CFrame.Angles(-.48*charge,0,0))
   setPose(pose,"LeftHip",CFrame.Angles(-.48*charge,0,0))
   setPose(pose,"RightKnee",CFrame.Angles(.68*charge,0,0))
   setPose(pose,"LeftKnee",CFrame.Angles(.68*charge,0,0))
   setPose(pose,"RightShoulder",CFrame.Angles(.72*charge,0,-.18))
   setPose(pose,"LeftShoulder",CFrame.Angles(.72*charge,0,.18))
  elseif state=="Lunge" then
   setPose(pose,"Waist",CFrame.Angles(math.rad(-25),0,0))
   setPose(pose,"RightShoulder",CFrame.Angles(1.52,0,-.12))
   setPose(pose,"LeftShoulder",CFrame.Angles(1.52,0,.12))
   setPose(pose,"RightElbow",CFrame.Angles(.18,0,0))
   setPose(pose,"LeftElbow",CFrame.Angles(.18,0,0))
   setPose(pose,"RightHip",CFrame.Angles(-.35,0,0))
   setPose(pose,"LeftHip",CFrame.Angles(.28,0,0))
  elseif state=="Bite" then
   local snap=math.sin(math.clamp(localTime/.40,0,1)*math.pi)
   setPose(pose,"Waist",CFrame.Angles(math.rad(-19)-snap*.12,0,0))
   setPose(pose,"Neck",CFrame.Angles(-.18-snap*.16,0,0))
   setPose(pose,"Jaw",CFrame.Angles(.48*(1-snap),0,0))
   setPose(pose,"RightShoulder",CFrame.Angles(1.42,0,-.18))
   setPose(pose,"LeftShoulder",CFrame.Angles(1.42,0,.18))
   setPose(pose,"RightElbow",CFrame.Angles(.35,0,0))
   setPose(pose,"LeftElbow",CFrame.Angles(.35,0,0))
  elseif state=="Recover" then
   local settle=math.exp(-localTime*4)
   setPose(pose,"Waist",CFrame.Angles(math.rad(-12)*settle,0,stagger*.02*settle))
   setPose(pose,"RightShoulder",CFrame.Angles(.82*settle,0,-.08))
   setPose(pose,"LeftShoulder",CFrame.Angles(.82*settle,0,.08))
   setPose(pose,"RightKnee",CFrame.Angles(.25*settle,0,0))
   setPose(pose,"LeftKnee",CFrame.Angles(.25*settle,0,0))
  end

  local lookPosition=model:GetAttribute("LookTargetPosition")
  if typeof(lookPosition)=="Vector3" and state~="Dead" then
   local localPoint=root.CFrame:PointToObjectSpace(lookPosition)
   local yaw=math.clamp(math.atan2(-localPoint.X,-localPoint.Z),math.rad(-60),math.rad(60))
   local planar=math.max(.1,Vector2.new(localPoint.X,localPoint.Z).Magnitude)
   local pitch=math.clamp(-math.atan2(localPoint.Y-2.6,planar),math.rad(-16),math.rad(18))
   local current=pose.Neck or CFrame.identity
   pose.Neck=current*CFrame.Angles(pitch,yaw,stagger*.025)
  end

  if state~="Bite" and state~="Dead" then
   pose.Jaw=CFrame.Angles(.035+math.max(0,math.sin(now*3+seed))*.04,0,0)
  end

  if state~="Dead" then
   local flagWave=math.sin(now*(state=="Signal" and 15 or state=="Chase" and 10 or 6)+seed)
   pose.Prop_FlagR_Base=CFrame.Angles(0,0,flagWave*.12)
   pose.Prop_FlagR_Mid=CFrame.Angles(0,0,flagWave*.18)
   pose.Prop_FlagR_Tip=CFrame.Angles(0,0,flagWave*.25)
   pose.Prop_FlagL_Rag=CFrame.Angles(0,0,-flagWave*.13)
  end

  for name,controls in pairs(rig.controls) do
   applyControls(controls,pose[name] or CFrame.identity,alpha,name)
  end
 end
end)