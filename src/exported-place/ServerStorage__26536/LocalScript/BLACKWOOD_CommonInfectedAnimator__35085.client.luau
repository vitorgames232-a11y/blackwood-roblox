local RunService=game:GetService("RunService")
local Workspace=game:GetService("Workspace")
local CollectionService=game:GetService("CollectionService")
local Debris=game:GetService("Debris")

local TAG="BLACKWOOD_CommonInfected"
local rigs=setmetatable({},{__mode="k"})
local pending=setmetatable({},{__mode="k"})
local TAU=math.pi*2

local jointAliases={
 RootJoint="Root",
 Root="Root",
 Neck="Neck",
 ["Right Shoulder"]="RightShoulder",
 RightShoulder="RightShoulder",
 ["Left Shoulder"]="LeftShoulder",
 LeftShoulder="LeftShoulder",
 ["Right Hip"]="RightHip",
 RightHip="RightHip",
 ["Left Hip"]="LeftHip",
 LeftHip="LeftHip",
}

local function collectJoints(model)
 local joints={}
 for _,item in ipairs(model:GetDescendants()) do
  if item:IsA("Motor6D") then
   local channel=jointAliases[item.Name]
   if channel and not joints[channel] then joints[channel]=item end
  end
 end
 return joints
end

local function register(model)
 if not model:IsA("Model") or rigs[model] then return end
 if model:GetAttribute("EnemyType")~="Walker" and not CollectionService:HasTag(model,TAG) then return end
 local humanoid=model:FindFirstChildOfClass("Humanoid")
 local root=model:FindFirstChild("HumanoidRootPart")
 if not humanoid or not root then return end
 local seed=tonumber(model:GetAttribute("AnimSeed")) or math.random()*1000
 rigs[model]={
  humanoid=humanoid,
  root=root,
  joints=collectJoints(model),
  seed=seed,
  phase=(seed*.137)%TAU,
  motion=0,
  hitSerial=tonumber(model:GetAttribute("HitSerial")) or 0,
  hitAt=-math.huge,
  hitRegion="Torso",
 }
end

local function scan(instance)
 if not instance:IsA("Model") or rigs[instance] or pending[instance] then return end
 if instance:GetAttribute("EnemyType")~="Walker" and not CollectionService:HasTag(instance,TAG) then return end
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

for _,model in ipairs(CollectionService:GetTagged(TAG)) do scan(model) end
for _,item in ipairs(Workspace:GetChildren()) do scan(item) end
CollectionService:GetInstanceAddedSignal(TAG):Connect(scan)
Workspace.ChildAdded:Connect(scan)

local function bell(value)
 return math.sin(math.clamp(value,0,1)*math.pi)
end

local function setPose(pose,name,value)
 pose[name]=value
end

local function addPose(pose,name,value)
 pose[name]=(pose[name] or CFrame.identity)*value
end

local function emitImpact(model,region)
 local lower=string.lower(tostring(region or "Torso"))
 local partName=string.find(lower,"head") and "Head"
  or string.find(lower,"leftarm") and "Left Arm"
  or string.find(lower,"rightarm") and "Right Arm"
  or string.find(lower,"leftleg") and "Left Leg"
  or string.find(lower,"rightleg") and "Right Leg"
  or "Torso"
 local part=model:FindFirstChild(partName)
 if not part or not part:IsA("BasePart") then return end
 local attachment=Instance.new("Attachment")
 attachment.Name="LocalHitImpact"
 attachment.Position=Vector3.new(0,0,-part.Size.Z*.48)
 attachment.Parent=part
 local particles=Instance.new("ParticleEmitter")
 particles.Name="RotMist"
 particles.Texture="rbxasset://textures/particles/smoke_main.dds"
 particles.Color=ColorSequence.new({
  ColorSequenceKeypoint.new(0,Color3.fromRGB(103,185,116)),
  ColorSequenceKeypoint.new(1,Color3.fromRGB(21,37,25)),
 })
 particles.LightEmission=.22
 particles.LightInfluence=.4
 particles.Lifetime=NumberRange.new(.12,.24)
 particles.Speed=NumberRange.new(2,5)
 particles.Drag=3
 particles.SpreadAngle=Vector2.new(28,28)
 particles.Rotation=NumberRange.new(0,360)
 particles.RotSpeed=NumberRange.new(-90,90)
 particles.Size=NumberSequence.new({
  NumberSequenceKeypoint.new(0,.32),
  NumberSequenceKeypoint.new(.35,.18),
  NumberSequenceKeypoint.new(1,0),
 })
 particles.Rate=0
 particles.Parent=attachment
 particles:Emit(4)
 Debris:AddItem(attachment,.5)
end

local function locomotionPose(pose,rig,state,now)
 local phase=rig.phase
 local motion=rig.motion
 local stride=math.sin(phase)
 local opposite=-stride
 local stagger=math.sin(now*1.7+rig.seed*.37)
 local double=math.sin(phase*2)
 local chasing=state=="Chase"
 local investigate=state=="Investigate"
 local intensity=chasing and 1 or investigate and .72 or .58
 local armRaise=chasing and 1.18 or investigate and .42 or .18
 local strideScale=(chasing and .62 or .43)*motion

 setPose(pose,"Root",CFrame.new(0,math.abs(stride)*.045*motion,-(chasing and .05 or 0))*CFrame.Angles(chasing and math.rad(-4) or 0,stride*.025*motion,double*.018*motion))
 setPose(pose,"Neck",CFrame.Angles(.035+stagger*.025,stride*.025,-stagger*.02))
 setPose(pose,"RightHip",CFrame.Angles(stride*strideScale,0,.025))
 setPose(pose,"LeftHip",CFrame.Angles(opposite*strideScale,0,-.025))
 setPose(pose,"RightShoulder",CFrame.Angles(armRaise+opposite*.12*motion*intensity,0,-.10+stagger*.035))
 setPose(pose,"LeftShoulder",CFrame.Angles(armRaise+stride*.11*motion*intensity,0,.11-stagger*.03))
end

local function idlePose(pose,rig,now)
 local breathe=math.sin(now*1.55+rig.seed*.23)
 local twitch=math.sin(now*.73+rig.seed)*math.sin(now*2.7+rig.seed*.4)
 setPose(pose,"Root",CFrame.new(0,breathe*.018,0)*CFrame.Angles(0,0,breathe*.012))
 setPose(pose,"Neck",CFrame.Angles(.05+breathe*.025,twitch*.045,-twitch*.025))
 setPose(pose,"RightShoulder",CFrame.Angles(.14+breathe*.025,0,-.09))
 setPose(pose,"LeftShoulder",CFrame.Angles(.18-breathe*.02,0,.10))
 setPose(pose,"RightHip",CFrame.Angles(-.025,0,.018))
 setPose(pose,"LeftHip",CFrame.Angles(.025,0,-.018))
end

local function actionPose(pose,rig,state,elapsed)
 local t=math.clamp(elapsed/.28,0,1)
 local snap=math.sin(t*math.pi*.5)
 if state=="Alert" then
  local shudder=math.sin(elapsed*34)*(1-t)*.08
  setPose(pose,"Root",CFrame.Angles(math.rad(-3)*snap,0,shudder))
  setPose(pose,"Neck",CFrame.Angles(-.18*snap,0,-shudder))
  setPose(pose,"RightShoulder",CFrame.Angles(.62*snap,0,-.18))
  setPose(pose,"LeftShoulder",CFrame.Angles(.54*snap,0,.18))
 elseif state=="AttackWindupRight" then
  setPose(pose,"Root",CFrame.Angles(0,-.18*snap,-.10*snap))
  setPose(pose,"Neck",CFrame.Angles(.05,.14*snap,.08*snap))
  setPose(pose,"RightShoulder",CFrame.Angles(-.72*snap,-.12,-.30))
  setPose(pose,"LeftShoulder",CFrame.Angles(.72,0,.12))
 elseif state=="AttackWindupLeft" then
  setPose(pose,"Root",CFrame.Angles(0,.18*snap,.10*snap))
  setPose(pose,"Neck",CFrame.Angles(.05,-.14*snap,-.08*snap))
  setPose(pose,"LeftShoulder",CFrame.Angles(-.72*snap,.12,.30))
  setPose(pose,"RightShoulder",CFrame.Angles(.72,0,-.12))
 elseif state=="AttackRight" then
  local hit=bell(math.clamp(elapsed/.30,0,1))
  setPose(pose,"Root",CFrame.Angles(-.10*hit,.32*hit,.12*hit))
  setPose(pose,"Neck",CFrame.Angles(.08,-.16*hit,-.08*hit))
  setPose(pose,"RightShoulder",CFrame.Angles(1.72*hit,0,-.22))
  setPose(pose,"LeftShoulder",CFrame.Angles(.62,0,.10))
 elseif state=="AttackLeft" then
  local hit=bell(math.clamp(elapsed/.30,0,1))
  setPose(pose,"Root",CFrame.Angles(-.10*hit,-.32*hit,-.12*hit))
  setPose(pose,"Neck",CFrame.Angles(.08,.16*hit,.08*hit))
  setPose(pose,"LeftShoulder",CFrame.Angles(1.72*hit,0,.22))
  setPose(pose,"RightShoulder",CFrame.Angles(.62,0,-.10))
 elseif state=="Recover" then
  local recover=1-math.clamp(elapsed/.28,0,1)
  setPose(pose,"Root",CFrame.Angles(-.10*recover,0,0))
  setPose(pose,"RightShoulder",CFrame.Angles(.78*recover,0,-.12))
  setPose(pose,"LeftShoulder",CFrame.Angles(.78*recover,0,.12))
 elseif state=="Stagger" then
  local kick=bell(math.clamp(elapsed/.25,0,1))
  setPose(pose,"Root",CFrame.new(0,0,.10*kick)*CFrame.Angles(.24*kick,0,.12*kick))
  setPose(pose,"Neck",CFrame.Angles(-.22*kick,.10*kick,-.08*kick))
  setPose(pose,"RightShoulder",CFrame.Angles(-.28*kick,0,-.18))
  setPose(pose,"LeftShoulder",CFrame.Angles(-.22*kick,0,.18))
 end
end

local function deathPose(pose,rig,elapsed,variant)
 local t=math.clamp(elapsed/.72,0,1)
 local eased=1-(1-t)^3
 local side=(math.floor(rig.seed)%2==0) and -1 or 1
 if variant==1 then
  setPose(pose,"Root",CFrame.new(0,-.22*eased,.32*eased)*CFrame.Angles(-1.18*eased,0,.08*side*eased))
  setPose(pose,"Neck",CFrame.Angles(.44*eased,0,.18*side*eased))
  setPose(pose,"RightShoulder",CFrame.Angles(.25*eased,0,-.65*eased))
  setPose(pose,"LeftShoulder",CFrame.Angles(.22*eased,0,.65*eased))
 elseif variant==2 then
  setPose(pose,"Root",CFrame.new(0,-.45*eased,0)*CFrame.Angles(.82*eased,0,.62*side*eased))
  setPose(pose,"RightHip",CFrame.Angles(-.62*eased,0,.28*eased))
  setPose(pose,"LeftHip",CFrame.Angles(-.38*eased,0,-.25*eased))
  setPose(pose,"Neck",CFrame.Angles(-.38*eased,.22*side*eased,0))
 else
  setPose(pose,"Root",CFrame.new(0,-.35*eased,.18*eased)*CFrame.Angles(.30*eased,.75*side*eased,1.02*side*eased))
  setPose(pose,"Neck",CFrame.Angles(.28*eased,-.36*side*eased,-.25*side*eased))
  setPose(pose,"RightShoulder",CFrame.Angles(1.05*eased,0,-.35*eased))
  setPose(pose,"LeftShoulder",CFrame.Angles(.55*eased,0,.55*eased))
 end
end

local function applyHitReaction(pose,rig,model,state,now)
 local serial=tonumber(model:GetAttribute("HitSerial")) or 0
 if serial~=rig.hitSerial then
  rig.hitSerial=serial
  rig.hitAt=now
  rig.hitRegion=tostring(model:GetAttribute("LastHitRegion") or "Torso")
  emitImpact(model,rig.hitRegion)
 end
 if state=="Dead" then return end
 local elapsed=now-rig.hitAt
 if elapsed<0 or elapsed>.25 then return end
 local kick=bell(elapsed/.25)
 local side=(serial%2==0) and -1 or 1
 local region=string.lower(rig.hitRegion)
 if string.find(region,"head") then
  addPose(pose,"Neck",CFrame.Angles(-.34*kick,.16*side*kick,.10*side*kick))
 elseif string.find(region,"leftarm") then
  addPose(pose,"LeftShoulder",CFrame.Angles(-.32*kick,0,.24*kick))
 elseif string.find(region,"rightarm") then
  addPose(pose,"RightShoulder",CFrame.Angles(-.32*kick,0,-.24*kick))
 elseif string.find(region,"leftleg") then
  addPose(pose,"LeftHip",CFrame.Angles(.24*kick,0,.12*kick))
 elseif string.find(region,"rightleg") then
  addPose(pose,"RightHip",CFrame.Angles(.24*kick,0,-.12*kick))
 elseif string.find(region,"leg") then
  addPose(pose,"RightHip",CFrame.Angles(.15*kick,0,-.07*kick))
  addPose(pose,"LeftHip",CFrame.Angles(.15*kick,0,.07*kick))
 elseif string.find(region,"arm") then
  addPose(pose,"RightShoulder",CFrame.Angles(-.18*kick,0,-.12*kick))
  addPose(pose,"LeftShoulder",CFrame.Angles(-.18*kick,0,.12*kick))
 else
  addPose(pose,"Root",CFrame.Angles(.16*kick,.10*side*kick,.10*side*kick))
 end
end

RunService.PreSimulation:Connect(function(dt)
 local now=Workspace:GetServerTimeNow()
 for model,rig in pairs(rigs) do
  if not model.Parent or not rig.humanoid.Parent or not rig.root.Parent then
   rigs[model]=nil
   continue
  end
  local velocity=rig.root.AssemblyLinearVelocity
  local speed=Vector3.new(velocity.X,0,velocity.Z).Magnitude
  local targetMotion=math.clamp(speed/math.max(rig.humanoid.WalkSpeed,1),0,1)
  rig.motion+=(targetMotion-rig.motion)*(1-math.exp(-10*dt))
  local state=tostring(model:GetAttribute("AIState") or "Idle")
  rig.phase+=dt*((state=="Chase" and 9.1 or 5.4)*(.30+.70*rig.motion))
  local elapsed=math.max(0,now-(tonumber(model:GetAttribute("StateStartedAt")) or now))
  local pose={}
  if state=="Dead" or rig.humanoid.Health<=0 then
   deathPose(pose,rig,elapsed,math.clamp(math.floor(tonumber(model:GetAttribute("DeathVariant")) or 1),1,3))
  elseif state=="Walk" or state=="Investigate" or state=="Chase" then
   locomotionPose(pose,rig,state,now)
  elseif state=="Idle" then
   idlePose(pose,rig,now)
  else
   actionPose(pose,rig,state,elapsed)
  end
  applyHitReaction(pose,rig,model,state,now)
  local alpha=1-math.exp(-(state=="Dead" and 8 or 15)*dt)
  for channel,joint in pairs(rig.joints) do
   if joint.Parent then joint.Transform=joint.Transform:Lerp(pose[channel] or CFrame.identity,alpha) end
  end
 end
end)
