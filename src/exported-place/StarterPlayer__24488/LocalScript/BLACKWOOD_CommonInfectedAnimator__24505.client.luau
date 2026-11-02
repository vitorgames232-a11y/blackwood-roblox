local RunService=game:GetService("RunService")
local Workspace=game:GetService("Workspace")
local CollectionService=game:GetService("CollectionService")
local Debris=game:GetService("Debris")

local TAG="BLACKWOOD_CommonInfected"
-- Referências fortes: Instances parentadas podem perder o wrapper Luau se forem apenas chaves fracas.
-- A limpeza explícita abaixo remove rigs mortos sem congelar a animação durante a horda.
local rigs={}
local pending={}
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
  lastPosition=root.Position,
  lastPoseAt=0,
  limpRight=math.floor(seed)%2==0,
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

local function smoothstep(value)
 local t=math.clamp(value,0,1)
 return t*t*(3-2*t)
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
 local footfall=math.abs(math.sin(phase))
 local double=math.sin(phase*2)
 local stagger=math.sin(now*1.55+rig.seed*.37)
 local twitch=math.sin(now*3.1+rig.seed*.61)*.5+.5*math.sin(now*.72+rig.seed)
 local chasing=state=="Chase"
 local investigate=state=="Investigate"
 local strideScale=(chasing and .72 or investigate and .52 or .44)*motion
 local limpScale=.72
 local rightScale=rig.limpRight and limpScale or 1
 local leftScale=rig.limpRight and 1 or limpScale
 local lean=chasing and math.rad(-8) or investigate and math.rad(-3) or math.rad(-1)
 local armRaise=chasing and 1.24 or investigate and .50 or .20
 local rightDrag=rig.limpRight and .13 or 0
 local leftDrag=rig.limpRight and 0 or .13

 setPose(pose,"Root",CFrame.new(0,footfall*.055*motion,-(chasing and .07 or 0))
  *CFrame.Angles(lean,stride*.026*motion,double*.027*motion+(rig.limpRight and -.018 or .018)))
 setPose(pose,"Neck",CFrame.Angles(.045+stagger*.022+twitch*.012,stride*.022,-stagger*.025))
 setPose(pose,"RightHip",CFrame.Angles(stride*strideScale*rightScale-.035*motion,0,.032+rightDrag*.18))
 setPose(pose,"LeftHip",CFrame.Angles(opposite*strideScale*leftScale-.028*motion,0,-.032-leftDrag*.18))

 if chasing then
  setPose(pose,"RightShoulder",CFrame.Angles(armRaise+opposite*.13*motion+rightDrag,0,-.17+stagger*.05))
  setPose(pose,"LeftShoulder",CFrame.Angles(armRaise+stride*.12*motion+leftDrag,0,.17-stagger*.045))
 else
  setPose(pose,"RightShoulder",CFrame.Angles(armRaise+opposite*.25*motion+rightDrag,0,-.11+stagger*.038))
  setPose(pose,"LeftShoulder",CFrame.Angles(armRaise+stride*.23*motion+leftDrag,0,.12-stagger*.033))
 end
end

local function idlePose(pose,rig,now)
 local breathe=math.sin(now*1.45+rig.seed*.23)
 local slowSway=math.sin(now*.58+rig.seed*.31)
 local twitchGate=math.max(0,math.sin(now*.29+rig.seed*.77))^9
 local twitch=math.sin(now*8.6+rig.seed)*twitchGate
 local side=rig.limpRight and -1 or 1
 setPose(pose,"Root",CFrame.new(0,breathe*.022,0)*CFrame.Angles(math.rad(-1.5),slowSway*.018,side*.025+breathe*.012))
 setPose(pose,"Neck",CFrame.Angles(.065+breathe*.03,twitch*.11+slowSway*.035,-twitch*.055-side*.025))
 setPose(pose,"RightShoulder",CFrame.Angles(.16+breathe*.03,0,-.10+(rig.limpRight and -.05 or 0)))
 setPose(pose,"LeftShoulder",CFrame.Angles(.20-breathe*.025,0,.11+(rig.limpRight and 0 or .05)))
 setPose(pose,"RightHip",CFrame.Angles(-.032,0,.024))
 setPose(pose,"LeftHip",CFrame.Angles(.026,0,-.024))
end

local function actionPose(pose,rig,state,elapsed)
 if state=="Alert" then
  local t=math.clamp(elapsed/.46,0,1)
  local snap=smoothstep(math.min(1,t*2.8))
  local settle=1-smoothstep(math.clamp((t-.48)/.52,0,1))*.18
  local shudder=math.sin(elapsed*38)*(1-t)*.07
  setPose(pose,"Root",CFrame.new(0,.04*snap,0)*CFrame.Angles(math.rad(-5)*snap,0,shudder))
  setPose(pose,"Neck",CFrame.Angles(-.24*snap*settle,.05*math.sin(elapsed*18),-shudder))
  setPose(pose,"RightShoulder",CFrame.Angles(.70*snap,0,-.20))
  setPose(pose,"LeftShoulder",CFrame.Angles(.62*snap,0,.20))
  setPose(pose,"RightHip",CFrame.Angles(-.08*snap,0,.03))
  setPose(pose,"LeftHip",CFrame.Angles(-.05*snap,0,-.03))
 elseif state=="AttackWindupRight" then
  local wind=smoothstep(elapsed/.28)
  setPose(pose,"Root",CFrame.new(0,0,.04*wind)*CFrame.Angles(.05*wind,-.30*wind,-.14*wind))
  setPose(pose,"Neck",CFrame.Angles(.06,.22*wind,.10*wind))
  setPose(pose,"RightShoulder",CFrame.Angles(-.92*wind,-.16,-.38))
  setPose(pose,"LeftShoulder",CFrame.Angles(.82,0,.13))
  setPose(pose,"RightHip",CFrame.Angles(-.12*wind,0,.05))
  setPose(pose,"LeftHip",CFrame.Angles(.10*wind,0,-.05))
 elseif state=="AttackWindupLeft" then
  local wind=smoothstep(elapsed/.28)
  setPose(pose,"Root",CFrame.new(0,0,.04*wind)*CFrame.Angles(.05*wind,.30*wind,.14*wind))
  setPose(pose,"Neck",CFrame.Angles(.06,-.22*wind,-.10*wind))
  setPose(pose,"LeftShoulder",CFrame.Angles(-.92*wind,.16,.38))
  setPose(pose,"RightShoulder",CFrame.Angles(.82,0,-.13))
  setPose(pose,"LeftHip",CFrame.Angles(-.12*wind,0,-.05))
  setPose(pose,"RightHip",CFrame.Angles(.10*wind,0,.05))
 elseif state=="AttackRight" then
  local hit=bell(math.clamp(elapsed/.22,0,1))
  local thrust=smoothstep(math.clamp(elapsed/.11,0,1))
  setPose(pose,"Root",CFrame.new(0,0,-.10*hit)*CFrame.Angles(-.16*hit,.40*hit,.15*hit))
  setPose(pose,"Neck",CFrame.Angles(.10,-.20*hit,-.09*hit))
  setPose(pose,"RightShoulder",CFrame.Angles(1.86*thrust,0,-.18))
  setPose(pose,"LeftShoulder",CFrame.Angles(.72,0,.12))
  setPose(pose,"RightHip",CFrame.Angles(.18*hit,0,.04))
 elseif state=="AttackLeft" then
  local hit=bell(math.clamp(elapsed/.22,0,1))
  local thrust=smoothstep(math.clamp(elapsed/.11,0,1))
  setPose(pose,"Root",CFrame.new(0,0,-.10*hit)*CFrame.Angles(-.16*hit,-.40*hit,-.15*hit))
  setPose(pose,"Neck",CFrame.Angles(.10,.20*hit,.09*hit))
  setPose(pose,"LeftShoulder",CFrame.Angles(1.86*thrust,0,.18))
  setPose(pose,"RightShoulder",CFrame.Angles(.72,0,-.12))
  setPose(pose,"LeftHip",CFrame.Angles(.18*hit,0,-.04))
 elseif state=="Recover" then
  local recover=1-smoothstep(elapsed/.26)
  setPose(pose,"Root",CFrame.new(0,0,-.04*recover)*CFrame.Angles(-.14*recover,0,0))
  setPose(pose,"Neck",CFrame.Angles(.09*recover,0,0))
  setPose(pose,"RightShoulder",CFrame.Angles(.86*recover,0,-.13))
  setPose(pose,"LeftShoulder",CFrame.Angles(.86*recover,0,.13))
 elseif state=="Stagger" then
  local kick=bell(math.clamp(elapsed/.25,0,1))
  local side=rig.limpRight and -1 or 1
  setPose(pose,"Root",CFrame.new(0,0,.14*kick)*CFrame.Angles(.28*kick,.08*side*kick,.15*side*kick))
  setPose(pose,"Neck",CFrame.Angles(-.27*kick,.13*side*kick,-.10*side*kick))
  setPose(pose,"RightShoulder",CFrame.Angles(-.34*kick,0,-.20))
  setPose(pose,"LeftShoulder",CFrame.Angles(-.28*kick,0,.20))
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

local function applyLookTracking(pose,model,root,state)
 if state=="Dead" or state=="Stagger" or string.find(state,"Attack") or state=="Recover" or state=="Alert" then return end
 local target=model:GetAttribute("LookTargetPosition")
 if typeof(target)~="Vector3" then return end
 local offset=target-(root.Position+Vector3.new(0,1.8,0))
 if offset.Magnitude<.1 then return end
 local localDirection=root.CFrame:VectorToObjectSpace(offset.Unit)
 local yaw=math.clamp(math.atan2(-localDirection.X,-localDirection.Z),-.62,.62)
 local pitch=math.clamp(math.asin(math.clamp(localDirection.Y,-1,1)),-.38,.38)
 addPose(pose,"Neck",CFrame.Angles(-pitch*.42,yaw*.55,0))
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
 local camera=Workspace.CurrentCamera
 for model,rig in pairs(rigs) do
  if not model.Parent or not rig.humanoid.Parent or not rig.root.Parent then
   rigs[model]=nil
   continue
  end

  local state=tostring(model:GetAttribute("AIState") or "Idle")
  local currentPosition=rig.root.Position
  local flatCurrent=Vector3.new(currentPosition.X,0,currentPosition.Z)
  local flatPrevious=Vector3.new(rig.lastPosition.X,0,rig.lastPosition.Z)
  local travelled=(flatCurrent-flatPrevious).Magnitude
  rig.lastPosition=currentPosition
  if travelled>8 then travelled=0 end

  local velocity=rig.root.AssemblyLinearVelocity
  local speed=Vector3.new(velocity.X,0,velocity.Z).Magnitude
  local targetMotion=math.clamp(speed/math.max(rig.humanoid.WalkSpeed,1),0,1)
  rig.motion+=(targetMotion-rig.motion)*(1-math.exp(-10*dt))

  local locomoting=state=="Walk" or state=="Investigate" or state=="Chase"
  if locomoting and travelled>0 then
   local strideLength=state=="Chase" and 5.25 or state=="Investigate" and 4.65 or 4.35
   rig.phase=(rig.phase+travelled*(TAU/strideLength))%TAU
  end

  local cameraDistance=camera and (camera.CFrame.Position-currentPosition).Magnitude or 0
  local criticalPose=state=="Dead" or state=="Alert" or state=="Stagger" or state=="Recover" or string.find(state,"Attack")~=nil
  local interval=criticalPose and 0 or cameraDistance>320 and .10 or cameraDistance>180 and .05 or 0
  if interval>0 and now-rig.lastPoseAt<interval then continue end
  local poseDt=math.clamp(now-rig.lastPoseAt,dt,.12)
  rig.lastPoseAt=now

  local elapsed=math.max(0,now-(tonumber(model:GetAttribute("StateStartedAt")) or now))
  local pose={}
  if state=="Dead" or rig.humanoid.Health<=0 then
   deathPose(pose,rig,elapsed,math.clamp(math.floor(tonumber(model:GetAttribute("DeathVariant")) or 1),1,3))
  elseif locomoting then
   locomotionPose(pose,rig,state,now)
  elseif state=="Idle" then
   idlePose(pose,rig,now)
  else
   actionPose(pose,rig,state,elapsed)
  end

  applyLookTracking(pose,model,rig.root,state)
  applyHitReaction(pose,rig,model,state,now)
  local alpha=1-math.exp(-(state=="Dead" and 8 or 15)*poseDt)
  for channel,joint in pairs(rig.joints) do
   if joint.Parent then joint.Transform=joint.Transform:Lerp(pose[channel] or CFrame.identity,alpha) end
  end
 end
end)
