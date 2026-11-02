local Players=game:GetService("Players")
local Workspace=game:GetService("Workspace")
local PathfindingService=game:GetService("PathfindingService")
local StimulusService=require(script.Parent:WaitForChild("StimulusService"))

local CommonInfectedController={}

local DEFAULTS={
 visionRadius=64,
 nearAwareness=12,
 visionHalfAngle=62,
 loseDistance=155,
 memoryTime=3.4,
 hearingMemory=4.2,
 walkSpeed=7.4,
 chaseSpeed=13.2,
 attackRange=5.8,
 attackCooldown=1.18,
 alertDuration=.46,
 pathWalkInterval=1.55,
 pathChaseInterval=.92,
 finalHuntDistance=230,
}

local function aliveTarget(player)
 if not player or not player.Parent then return false end
 if player:GetAttribute("InArena")~=true or player:GetAttribute("Downed")==true or player:GetAttribute("BarnProtected")==true then return false end
 local character=player.Character
 local humanoid=character and character:FindFirstChildOfClass("Humanoid")
 local root=character and character:FindFirstChild("HumanoidRootPart")
 return humanoid~=nil and humanoid.Health>0 and root~=nil
end

local function flatDirection(fromPosition,toPosition)
 local delta=toPosition-fromPosition
 local flat=Vector3.new(delta.X,0,delta.Z)
 return flat.Magnitude>.001 and flat.Unit or Vector3.new(0,0,-1)
end

local function findCreatureAncestor(instance)
 local cursor=instance
 while cursor and cursor~=Workspace do
  if cursor:IsA("Model") and cursor:GetAttribute("IsCreature")==true then return cursor end
  cursor=cursor.Parent
 end
 return nil
end

local function rayClear(origin,destination,model,targetCharacter,ignoreCreatures)
 local direction=destination-origin
 if direction.Magnitude<=.05 then return true end
 local excluded={model}
 local params=RaycastParams.new()
 params.FilterType=Enum.RaycastFilterType.Exclude
 params.IgnoreWater=true
 for _=1,24 do
  params.FilterDescendantsInstances=excluded
  local hit=Workspace:Raycast(origin,direction,params)
  if not hit then return true end
  if targetCharacter and hit.Instance:IsDescendantOf(targetCharacter) then return true end
  if not ignoreCreatures then return false end
  local creature=findCreatureAncestor(hit.Instance)
  if not creature then return false end
  table.insert(excluded,creature)
 end
 return false
end

local function lineOfSight(model,root,targetRoot,ignoreCreatures)
 if not targetRoot or not targetRoot.Parent then return false end
 return rayClear(root.Position+Vector3.new(0,1.8,0),targetRoot.Position+Vector3.new(0,1.2,0),model,targetRoot.Parent,ignoreCreatures==true)
end

local function setState(model,state,target)
 if model:GetAttribute("AIState")~=state then
  model:SetAttribute("AIState",state)
  model:SetAttribute("StateStartedAt",Workspace:GetServerTimeNow())
  model:SetAttribute("StateSerial",(tonumber(model:GetAttribute("StateSerial")) or 0)+1)
 end
 if target and target.Parent then
  model:SetAttribute("TargetUserId",target.UserId)
  local targetRoot=target.Character and target.Character:FindFirstChild("HumanoidRootPart")
  if targetRoot then model:SetAttribute("LookTargetPosition",targetRoot.Position) end
 else
  model:SetAttribute("TargetUserId",0)
  model:SetAttribute("TargetDistance",nil)
  model:SetAttribute("LookTargetPosition",nil)
 end
end

local function faceTarget(root,targetPosition,alpha)
 local direction=flatDirection(root.Position,targetPosition)
 local desired=CFrame.lookAt(root.Position,root.Position+direction,Vector3.yAxis)
 root.CFrame=root.CFrame:Lerp(desired,math.clamp(alpha,0,1))
end

function CommonInfectedController.Run(context)
 local model=context.model
 local humanoid=context.humanoid
 local root=context.root
 if not model or not humanoid or not root then return end

 local config={}
 for key,value in pairs(DEFAULTS) do config[key]=value end
 for key,value in pairs(context.config or {}) do config[key]=value end

 model:SetAttribute("AIController","BLACKWOOD_CommonInfectedController")
 model:SetAttribute("AIState","Walk")
 model:SetAttribute("StateStartedAt",Workspace:GetServerTimeNow())
 model:SetAttribute("StateSerial",tonumber(model:GetAttribute("StateSerial")) or 0)
 model:SetAttribute("AnimSeed",tonumber(model:GetAttribute("AnimSeed")) or math.random()*1000)
 model:SetAttribute("Alerted",false)
 model:SetAttribute("TargetUserId",0)
 model:SetAttribute("HitSerial",tonumber(model:GetAttribute("HitSerial")) or 0)

 local currentTarget=nil
 local alerted=false
 local lastSeenAt=0
 local lastSeenPosition=nil
 local heardPosition=nil
 local lastHeardAt=-math.huge
 local lastAttackAt=-math.huge
 local rightAttack=true
 local nextTargetScan=0
 local nextPathAt=0
 local pathWaypoints={}
 local waypointIndex=1
 local patrolOrigin=root.Position
 local patrolPoint=root.Position
 local nextPatrolAt=0
 local lastPosition=root.Position
 local nextStuckCheck=os.clock()+1.3
 local seenHitSerial=tonumber(model:GetAttribute("HitSerial")) or 0
 local lastStaggerAt=-math.huge

 local function stillActive()
  return model.Parent~=nil and humanoid.Parent~=nil and humanoid.Health>0 and (not context.isActive or context.isActive())
 end

 local function clearPath()
  table.clear(pathWaypoints)
  waypointIndex=1
 end

 local function insideVision(targetRoot,distance)
  if distance<=config.nearAwareness then return true end
  if distance>config.visionRadius then return false end
  local look=Vector3.new(root.CFrame.LookVector.X,0,root.CFrame.LookVector.Z)
  local direction=flatDirection(root.Position,targetRoot.Position)
  return look.Magnitude<.01 or look.Unit:Dot(direction)>=math.cos(math.rad(config.visionHalfAngle))
 end

 local function nearestTarget(maxDistance)
  local best,bestDistance
  for _,player in ipairs(Players:GetPlayers()) do
   if aliveTarget(player) then
    local targetRoot=player.Character.HumanoidRootPart
    local distance=(targetRoot.Position-root.Position).Magnitude
    if distance<=(maxDistance or math.huge) and (not bestDistance or distance<bestDistance) then
     best=player
     bestDistance=distance
    end
   end
  end
  return best,bestDistance
 end

 local function visibleCandidate()
  local best,bestDistance
  for _,player in ipairs(Players:GetPlayers()) do
   if aliveTarget(player) then
    local targetRoot=player.Character.HumanoidRootPart
    local distance=(targetRoot.Position-root.Position).Magnitude
    if (not bestDistance or distance<bestDistance) and insideVision(targetRoot,distance)
     and lineOfSight(model,root,targetRoot,true) then
     best=player
     bestDistance=distance
    end
   end
  end
  return best,bestDistance
 end

 local function navigationPoint(destination,isChasing,targetCharacter)
  if rayClear(root.Position+Vector3.new(0,1.1,0),destination+Vector3.new(0,.8,0),model,targetCharacter,true) then
   clearPath()
   return destination
  end
  local current=os.clock()
  if current>=nextPathAt then
   nextPathAt=current+(isChasing and config.pathChaseInterval or config.pathWalkInterval)+math.random()*.22
   local path=PathfindingService:CreatePath({
    AgentRadius=2.1,
    AgentHeight=6.2,
    AgentCanJump=true,
    AgentCanClimb=true,
    WaypointSpacing=4.5,
   })
   local ok=pcall(function() path:ComputeAsync(root.Position,destination) end)
   if ok and path.Status==Enum.PathStatus.Success then
    pathWaypoints=path:GetWaypoints()
    waypointIndex=math.min(2,#pathWaypoints)
   else
    clearPath()
   end
  end
  local waypoint=pathWaypoints[waypointIndex]
  while waypoint and (waypoint.Position-root.Position).Magnitude<2.6 do
   waypointIndex+=1
   waypoint=pathWaypoints[waypointIndex]
  end
  if waypoint and waypoint.Action==Enum.PathWaypointAction.Jump then humanoid.Jump=true end
  return waypoint and waypoint.Position or destination
 end

 local function moveToward(destination,isChasing,targetCharacter)
  humanoid:MoveTo(navigationPoint(destination,isChasing,targetCharacter))
  local current=os.clock()
  if current>=nextStuckCheck then
   local travelled=(Vector3.new(root.Position.X,0,root.Position.Z)-Vector3.new(lastPosition.X,0,lastPosition.Z)).Magnitude
   if travelled<.5 and (destination-root.Position).Magnitude>5 then
    clearPath()
    nextPathAt=0
    humanoid.Jump=true
   end
   lastPosition=root.Position
   nextStuckCheck=current+1.3
  end
 end

 local function pauseFacing(state,target,duration)
  setState(model,state,target)
  humanoid:Move(Vector3.zero)
  humanoid.WalkSpeed=0
  humanoid.AutoRotate=false
  local deadline=os.clock()+duration
  while stillActive() and os.clock()<deadline do
   local targetRoot=target and target.Character and target.Character:FindFirstChild("HumanoidRootPart")
   if not targetRoot then break end
   model:SetAttribute("LookTargetPosition",targetRoot.Position)
   faceTarget(root,targetRoot.Position,.32)
   task.wait(.04)
  end
 end

 local function performAttack(target)
  local targetRoot=target.Character and target.Character:FindFirstChild("HumanoidRootPart")
  if not targetRoot then return end
  lastAttackAt=os.clock()
  local side=rightAttack and "Right" or "Left"
  rightAttack=not rightAttack
  pauseFacing("AttackWindup"..side,target,.28)
  if not stillActive() then return end
  setState(model,"Attack"..side,target)
  task.wait(.10)
  targetRoot=target.Character and target.Character:FindFirstChild("HumanoidRootPart")
  if targetRoot and aliveTarget(target)
   and (targetRoot.Position-root.Position).Magnitude<=config.attackRange
   and lineOfSight(model,root,targetRoot,false) then
   context.damagePlayer(target,context.damage)
   model:SetAttribute("LastAttackAt",Workspace:GetServerTimeNow())
   model:SetAttribute("LastAttackSide",side)
  end
  task.wait(.20)
  if not stillActive() then return end
  setState(model,"Recover",target)
  task.wait(.26)
  humanoid.AutoRotate=true
 end

 local function reactToSignificantHit()
  local serial=tonumber(model:GetAttribute("HitSerial")) or 0
  if serial==seenHitSerial then return false end
  seenHitSerial=serial
  local current=os.clock()
  local damage=tonumber(model:GetAttribute("LastHitDamage")) or 0
  if damage<humanoid.MaxHealth*.065 or current-lastStaggerAt<.65 then return false end
  local state=tostring(model:GetAttribute("AIState") or "")
  if string.find(state,"Attack") or state=="Dead" then return false end
  lastStaggerAt=current
  clearPath()
  setState(model,"Stagger",currentTarget)
  humanoid:Move(Vector3.zero)
  humanoid.WalkSpeed=0
  task.wait(.25)
  if stillActive() then humanoid.AutoRotate=true end
  return true
 end

 local function patrol()
  local current=os.clock()
  local distance=(Vector3.new(root.Position.X,0,root.Position.Z)-Vector3.new(patrolPoint.X,0,patrolPoint.Z)).Magnitude
  if current>=nextPatrolAt or distance<2.4 then
   local angle=math.random()*math.pi*2
   local radius=7+math.random()*14
   patrolPoint=patrolOrigin+Vector3.new(math.cos(angle)*radius,0,math.sin(angle)*radius)
   nextPatrolAt=current+3+math.random()*2
  end
  moveToward(patrolPoint,false,nil)
 end

 while stillActive() do
  local current=os.clock()
  if reactToSignificantHit() then
   task.wait(.05)
   continue
  end

  if current>=nextTargetScan then
   nextTargetScan=current+.42+math.random()*.18
   local candidate,candidateDistance=visibleCandidate()
   if not currentTarget or not aliveTarget(currentTarget) then
    currentTarget=candidate
    if currentTarget then clearPath() end
   elseif candidate and candidate~=currentTarget then
    local currentRoot=currentTarget.Character and currentTarget.Character:FindFirstChild("HumanoidRootPart")
    local currentDistance=currentRoot and (currentRoot.Position-root.Position).Magnitude or math.huge
    if candidateDistance and candidateDistance+9<currentDistance then
     currentTarget=candidate
     clearPath()
     nextPathAt=0
    end
   end
   local remaining=tonumber(Workspace:GetAttribute("ZombieRemaining")) or math.huge
   if not currentTarget and remaining<=5 then
    currentTarget=nearestTarget(config.finalHuntDistance)
    if currentTarget then
     alerted=true
     model:SetAttribute("Alerted",true)
     model:SetAttribute("FinalHunt",true)
    end
   end
  end

  if not currentTarget then
   alerted=false
   model:SetAttribute("Alerted",false)
   model:SetAttribute("FinalHunt",false)
   local stimulus=StimulusService.Query(root.Position,config.hearingMemory)
   if stimulus and stimulus.createdAt>lastHeardAt then
    lastHeardAt=stimulus.createdAt
    local uncertainty=stimulus.kind=="SuppressedShot" and 5 or 2.5
    local angle=math.random()*math.pi*2
    heardPosition=stimulus.position+Vector3.new(math.cos(angle)*uncertainty,0,math.sin(angle)*uncertainty)
    clearPath()
    nextPathAt=0
   end
   if heardPosition then
    setState(model,"Investigate",nil)
    humanoid.WalkSpeed=config.walkSpeed+1.2
    humanoid.AutoRotate=true
    if (heardPosition-root.Position).Magnitude<3.2 then
     heardPosition=nil
     setState(model,"Idle",nil)
     humanoid:Move(Vector3.zero)
     task.wait(.45)
    else
     model:SetAttribute("LookTargetPosition",heardPosition)
     moveToward(heardPosition,false,nil)
    end
   else
    setState(model,"Walk",nil)
    humanoid.WalkSpeed=config.walkSpeed
    humanoid.AutoRotate=true
    patrol()
   end
   task.wait(.12)
   continue
  end

  local targetRoot=currentTarget.Character and currentTarget.Character:FindFirstChild("HumanoidRootPart")
  if not targetRoot or not aliveTarget(currentTarget) then
   currentTarget=nil
   clearPath()
   task.wait(.08)
   continue
  end

  local distance=(targetRoot.Position-root.Position).Magnitude
  local visible=lineOfSight(model,root,targetRoot,true)
  model:SetAttribute("TargetDistance",math.floor(distance*10)/10)
  if visible then
   lastSeenAt=current
   lastSeenPosition=targetRoot.Position
   model:SetAttribute("LookTargetPosition",targetRoot.Position)
  end

  if not alerted then
   if visible and insideVision(targetRoot,distance) then
    alerted=true
    heardPosition=nil
    model:SetAttribute("Alerted",true)
    pauseFacing("Alert",currentTarget,config.alertDuration)
    if stillActive() then
     humanoid.AutoRotate=true
     humanoid.WalkSpeed=config.chaseSpeed
     setState(model,"Chase",currentTarget)
    end
   else
    currentTarget=nil
   end
  elseif distance>config.loseDistance and model:GetAttribute("FinalHunt")~=true then
   currentTarget=nil
   alerted=false
   model:SetAttribute("Alerted",false)
   clearPath()
  elseif visible and distance<=config.attackRange and current-lastAttackAt>=config.attackCooldown then
   performAttack(currentTarget)
  elseif visible then
   setState(model,"Chase",currentTarget)
   humanoid.WalkSpeed=config.chaseSpeed
   humanoid.AutoRotate=true
   moveToward(targetRoot.Position,true,targetRoot.Parent)
  elseif lastSeenPosition and current-lastSeenAt<=config.memoryTime then
   setState(model,"Chase",currentTarget)
   humanoid.WalkSpeed=config.chaseSpeed
   humanoid.AutoRotate=true
   moveToward(lastSeenPosition,true,nil)
  else
   currentTarget=nil
   alerted=false
   lastSeenPosition=nil
   model:SetAttribute("Alerted",false)
   clearPath()
  end

  task.wait(.08)
 end

 humanoid.AutoRotate=true
 if model.Parent and humanoid.Health<=0 then setState(model,"Dead",nil) end
end

return CommonInfectedController
