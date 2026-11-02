local Players=game:GetService("Players")
local Workspace=game:GetService("Workspace")
local PathfindingService=game:GetService("PathfindingService")

local TorcedorController={}

local DEFAULTS={
 visionRadius=68,
 nearAwareness=18,
 hearingRadius=125,
 hearingDelay=5.5,
 hearingInterval=4.5,
 loseDistance=175,
 memoryTime=3.2,
 walkSpeed=8.8,
 chaseSpeed=15.8,
 lungeMin=2.6,
 lungeMax=6.8,
 lungeCooldown=3.6,
 biteCooldown=1.15,
 lungeSpeed=28,
 pathWalkInterval=1.35,
 pathChaseInterval=.82,
}

local function aliveTarget(player)
 if not player or not player.Parent then return false end
 if player:GetAttribute("InArena")~=true or player:GetAttribute("Downed")==true or player:GetAttribute("BarnProtected")==true then return false end
 local character=player.Character
 local humanoid=character and character:FindFirstChildOfClass("Humanoid")
 local root=character and character:FindFirstChild("HumanoidRootPart")
 return humanoid~=nil and humanoid.Health>0 and root~=nil
end

local function nearestTarget(position)
 local best,bestDistance
 for _,player in ipairs(Players:GetPlayers()) do
  if aliveTarget(player) then
   local targetRoot=player.Character.HumanoidRootPart
   local distance=(targetRoot.Position-position).Magnitude
   if not bestDistance or distance<bestDistance then
    best=player
    bestDistance=distance
   end
  end
 end
 return best,bestDistance
end

local function flatDirection(fromPosition,toPosition)
 local delta=toPosition-fromPosition
 local flat=Vector3.new(delta.X,0,delta.Z)
 return flat.Magnitude>.001 and flat.Unit or Vector3.new(0,0,-1)
end

local function setState(model,state,target)
 if model:GetAttribute("AIState")~=state then
  model:SetAttribute("AIState",state)
  model:SetAttribute("StateStartedAt",Workspace:GetServerTimeNow())
  model:SetAttribute("StateSerial",(model:GetAttribute("StateSerial") or 0)+1)
 end
 if target and target.Parent then
  model:SetAttribute("TargetUserId",target.UserId)
  local targetRoot=target.Character and target.Character:FindFirstChild("HumanoidRootPart")
  if targetRoot then model:SetAttribute("LookTargetPosition",targetRoot.Position) end
 else
  model:SetAttribute("TargetUserId",0)
  model:SetAttribute("LookTargetPosition",nil)
  model:SetAttribute("TargetDistance",nil)
 end
end

local function findCreatureAncestor(instance)
 local cursor=instance
 while cursor and cursor~=Workspace do
  if cursor:IsA("Model") and cursor:GetAttribute("IsCreature")==true then
   return cursor
  end
  cursor=cursor.Parent
 end
 return nil
end

local function rayClearThroughCreatures(origin,destination,initialIgnore,targetCharacter,ignoreCreatures)
 local direction=destination-origin
 if direction.Magnitude<=.05 then return true end
 local excluded={}
 for _,instance in ipairs(initialIgnore or {}) do
  table.insert(excluded,instance)
 end
 local params=RaycastParams.new()
 params.FilterType=Enum.RaycastFilterType.Exclude
 params.IgnoreWater=true

 for _=1,32 do
  params.FilterDescendantsInstances=excluded
  local hit=Workspace:Raycast(origin,direction,params)
  if not hit then return true end
  if targetCharacter and hit.Instance:IsDescendantOf(targetCharacter) then return true end
  if not ignoreCreatures then return false end

  local blockingCreature=findCreatureAncestor(hit.Instance)
  if not blockingCreature then return false end
  table.insert(excluded,blockingCreature)
 end
 return false
end

local function lineOfSight(model,root,targetRoot,creaturesTransparent)
 if not targetRoot or not targetRoot.Parent then return false end
 local origin=root.Position+Vector3.new(0,1.8,0)
 local destination=targetRoot.Position+Vector3.new(0,1.2,0)
 return rayClearThroughCreatures(origin,destination,{model},targetRoot.Parent,creaturesTransparent==true)
end

local function insideVision(root,targetRoot,distance,config)
 if distance<=config.nearAwareness then return true end
 if distance>config.visionRadius then return false end
 local look=Vector3.new(root.CFrame.LookVector.X,0,root.CFrame.LookVector.Z)
 local direction=flatDirection(root.Position,targetRoot.Position)
 return look.Magnitude<.01 or look.Unit:Dot(direction)>=math.cos(math.rad(70))
end

local function faceTarget(root,targetPosition,alpha)
 local direction=flatDirection(root.Position,targetPosition)
 local desired=CFrame.lookAt(root.Position,root.Position+direction,Vector3.yAxis)
 root.CFrame=root.CFrame:Lerp(desired,math.clamp(alpha,0,1))
end

function TorcedorController.Run(context)
 local model=context.model
 local humanoid=context.humanoid
 local root=context.root
 if not model or not humanoid or not root then return end

 local config={}
 for key,value in pairs(DEFAULTS) do config[key]=value end
 for key,value in pairs(context.config or {}) do config[key]=value end

 model:SetAttribute("AIController","BLACKWOOD_TorcedorController")
 model:SetAttribute("AIState","Walk")
 model:SetAttribute("StateStartedAt",Workspace:GetServerTimeNow())
 model:SetAttribute("StateSerial",model:GetAttribute("StateSerial") or 0)
 if model:GetAttribute("AnimSeed")==nil then model:SetAttribute("AnimSeed",math.random()*1000) end
 model:SetAttribute("TargetUserId",0)
 model:SetAttribute("Alerted",false)

 local alerted=false
 local lastSeenAt=0
 local lastSeenPosition=nil
 local lastAttackAt=-math.huge
 local lastLungeAt=-math.huge
 local nextPathAt=0
 local nextTargetScan=0
 local pathWaypoints={}
 local waypointIndex=1
 local currentTarget=nil
 local lastPosition=root.Position
 local nextStuckCheck=os.clock()+1.25
 local patrolOrigin=root.Position
 local patrolPoint=root.Position
 local nextPatrolAt=0
 local nextHearingAt=os.clock()+config.hearingDelay
 local heardPosition=nil

 local function stillActive()
  return model.Parent~=nil and humanoid.Parent~=nil and humanoid.Health>0 and (not context.isActive or context.isActive())
 end

 local function clearPath()
  table.clear(pathWaypoints)
  waypointIndex=1
 end

local function directClear(destination,targetCharacter)
  local origin=root.Position+Vector3.new(0,1.2,0)
  local goal=destination+Vector3.new(0,.8,0)
  return rayClearThroughCreatures(origin,goal,{model},targetCharacter,true)
 end

  local function navigationPoint(destination,isChasing,targetCharacter)
  if directClear(destination,targetCharacter) then
   clearPath()
   return destination
  end

  local now=os.clock()
  if now>=nextPathAt then
   nextPathAt=now+(isChasing and config.pathChaseInterval or config.pathWalkInterval)+math.random()*.18
   local path=PathfindingService:CreatePath({
    AgentRadius=2.2,
    AgentHeight=6.5,
    AgentCanJump=true,
    AgentCanClimb=true,
    WaypointSpacing=4,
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
  while waypoint and (waypoint.Position-root.Position).Magnitude<2.7 do
   waypointIndex+=1
   waypoint=pathWaypoints[waypointIndex]
  end
  if waypoint and waypoint.Action==Enum.PathWaypointAction.Jump then humanoid.Jump=true end
  return waypoint and waypoint.Position or destination
 end

 local function moveToward(destination,isChasing,targetCharacter)
  humanoid:MoveTo(navigationPoint(destination,isChasing,targetCharacter))
  local now=os.clock()
  if now>=nextStuckCheck then
   local travelled=(Vector3.new(root.Position.X,0,root.Position.Z)-Vector3.new(lastPosition.X,0,lastPosition.Z)).Magnitude
   if travelled<.55 and (destination-root.Position).Magnitude>5 then
    nextPathAt=0
    clearPath()
    humanoid.Jump=true
    root.AssemblyLinearVelocity+=root.CFrame.LookVector*2.5+Vector3.new(0,4.5,0)
   end
   lastPosition=root.Position
   nextStuckCheck=now+1.25
  end
 end

 local function visibleCandidate()
  local best,bestDistance
  for _,player in ipairs(Players:GetPlayers()) do
   if aliveTarget(player) then
    local targetRoot=player.Character.HumanoidRootPart
    local distance=(targetRoot.Position-root.Position).Magnitude
    if distance<=config.visionRadius and (not bestDistance or distance<bestDistance)
     and insideVision(root,targetRoot,distance,config)
     and lineOfSight(model,root,targetRoot,true) then
     best=player
     bestDistance=distance
    end
   end
  end
  return best,bestDistance
 end

 local function patrol()
  local now=os.clock()
  local flatDistance=(Vector3.new(root.Position.X,0,root.Position.Z)-Vector3.new(patrolPoint.X,0,patrolPoint.Z)).Magnitude
  if now>=nextPatrolAt or flatDistance<2.5 then
   local angle=math.random()*math.pi*2
   local radius=8+math.random()*16
   patrolPoint=patrolOrigin+Vector3.new(math.cos(angle)*radius,0,math.sin(angle)*radius)
   nextPatrolAt=now+3+math.random()*2
  end
  moveToward(patrolPoint,false,nil)
 end

 local function cinematicPause(state,target,duration)
  setState(model,state,target)
  humanoid.WalkSpeed=0
  humanoid:Move(Vector3.zero)
  humanoid.AutoRotate=false
  local finish=os.clock()+duration
  while stillActive() and os.clock()<finish do
   local targetRoot=target and target.Character and target.Character:FindFirstChild("HumanoidRootPart")
   if not targetRoot then break end
   model:SetAttribute("LookTargetPosition",targetRoot.Position)
   faceTarget(root,targetRoot.Position,.28)
   task.wait(.04)
  end
  humanoid.AutoRotate=true
 end

 local function dealBite(target,damage,multiplier)
  local targetRoot=target.Character and target.Character:FindFirstChild("HumanoidRootPart")
  if not targetRoot or not aliveTarget(target) then return false end
  if (targetRoot.Position-root.Position).Magnitude>5.2 or not lineOfSight(model,root,targetRoot) then return false end
  context.damagePlayer(target,damage*multiplier)
  model:SetAttribute("LastBiteAt",Workspace:GetServerTimeNow())
  return true
 end

 local function shortBite(target,damage)
  lastAttackAt=os.clock()
  cinematicPause("LungeWindup",target,.10)
  if not stillActive() then return end
  local targetRoot=target.Character and target.Character:FindFirstChild("HumanoidRootPart")
  if not targetRoot then return end
  humanoid.AutoRotate=false
  faceTarget(root,targetRoot.Position,1)
  setState(model,"Bite",target)
  task.wait(.12)
  dealBite(target,damage,1)
  local velocity=root.AssemblyLinearVelocity
  root.AssemblyLinearVelocity=Vector3.new(velocity.X*.15,math.min(velocity.Y,2),velocity.Z*.15)
  task.wait(.34)
  if not stillActive() then return end
  setState(model,"Recover",target)
  task.wait(.28)
  humanoid.AutoRotate=true
 end

 local function distanceToSegment(point,a,b)
  local segment=b-a
  local denominator=segment:Dot(segment)
  if denominator<.0001 then return (point-a).Magnitude end
  local alpha=math.clamp((point-a):Dot(segment)/denominator,0,1)
  return (point-(a+segment*alpha)).Magnitude
 end

 local function lunge(target,damage)
  local targetRoot=target.Character and target.Character:FindFirstChild("HumanoidRootPart")
  if not targetRoot then return end
  lastAttackAt=os.clock()
  lastLungeAt=lastAttackAt
  cinematicPause("LungeWindup",target,.16)
  if not stillActive() then return end
  targetRoot=target.Character and target.Character:FindFirstChild("HumanoidRootPart")
  if not targetRoot then return end

  local direction=flatDirection(root.Position,targetRoot.Position)
  local lungeOrigin=root.Position+Vector3.new(0,1.2,0)
  local lungeGoal=targetRoot.Position+Vector3.new(0,.8,0)
  if not rayClearThroughCreatures(lungeOrigin,lungeGoal,{model},targetRoot.Parent,true) then
   setState(model,"Recover",target)
   task.wait(.42)
   return
  end

  setState(model,"Lunge",target)
  humanoid.WalkSpeed=0
  humanoid.AutoRotate=false
  faceTarget(root,targetRoot.Position,1)
  root.AssemblyLinearVelocity=direction*config.lungeSpeed+Vector3.new(0,4,0)
  humanoid:MoveTo(targetRoot.Position)

  local contact=false
  local previousPosition=root.Position
  local deadline=os.clock()+.36
  while stillActive() and os.clock()<deadline do
   task.wait(.03)
   targetRoot=target.Character and target.Character:FindFirstChild("HumanoidRootPart")
   if not targetRoot or not aliveTarget(target) then break end
   local currentPosition=root.Position
   if distanceToSegment(targetRoot.Position,previousPosition,currentPosition)<=3.7
    and lineOfSight(model,root,targetRoot) then
    contact=true
    break
   end
   previousPosition=currentPosition
  end
  if not stillActive() then return end

  local velocity=root.AssemblyLinearVelocity
  root.AssemblyLinearVelocity=Vector3.new(velocity.X*.18,math.min(velocity.Y,2),velocity.Z*.18)
  if contact then
   setState(model,"Bite",target)
   task.wait(.08)
   dealBite(target,damage,1.25)
   task.wait(.18)
  end
  if not stillActive() then return end
  setState(model,"Recover",target)
  task.wait(.48)
  humanoid.AutoRotate=true
 end

 while stillActive() do
  local now=os.clock()
  if now>=nextTargetScan then
   nextTargetScan=now+.55+math.random()*.2
   local candidate,candidateDistance=visibleCandidate()
   local currentValid=currentTarget and aliveTarget(currentTarget)
   if not currentValid then
    currentTarget=candidate
    if candidate then heardPosition=nil end
    clearPath()
    alerted=false
    model:SetAttribute("Alerted",false)
   elseif candidate and candidate~=currentTarget then
    local currentRoot=currentTarget.Character and currentTarget.Character:FindFirstChild("HumanoidRootPart")
    local currentDistance=currentRoot and (currentRoot.Position-root.Position).Magnitude or math.huge
    if candidateDistance and candidateDistance+8<currentDistance then
     currentTarget=candidate
     clearPath()
     nextPathAt=0
    end
   end
  end

  if not currentTarget then
   alerted=false
   model:SetAttribute("Alerted",false)
   setState(model,"Walk",nil)
   humanoid.WalkSpeed=config.walkSpeed
   humanoid.AutoRotate=true
   if now>=nextHearingAt then
    nextHearingAt=now+config.hearingInterval
    local noiseTarget,noiseDistance=nearestTarget(root.Position)
    local noiseRoot=noiseTarget and noiseTarget.Character and noiseTarget.Character:FindFirstChild("HumanoidRootPart")
    if noiseRoot and noiseDistance and noiseDistance<=config.hearingRadius then
     local angle=math.random()*math.pi*2
     local uncertainty=6+math.random()*8
     heardPosition=noiseRoot.Position+Vector3.new(math.cos(angle)*uncertainty,0,math.sin(angle)*uncertainty)
    end
   end
   if heardPosition then
    if (heardPosition-root.Position).Magnitude<3 then
     heardPosition=nil
     nextHearingAt=now+2
     patrol()
    else
     moveToward(heardPosition,false,nil)
    end
   else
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
  if visible then
   lastSeenAt=now
   lastSeenPosition=targetRoot.Position
   model:SetAttribute("LookTargetPosition",targetRoot.Position)
  end
  model:SetAttribute("TargetDistance",math.floor(distance*10)/10)

  if not alerted then
   if visible and insideVision(root,targetRoot,distance,config) then
    alerted=true
    model:SetAttribute("Alerted",true)
    cinematicPause("Alert",currentTarget,.22)
    if stillActive() then cinematicPause("Signal",currentTarget,.55) end
    if stillActive() then
     humanoid.WalkSpeed=config.chaseSpeed
     setState(model,"Chase",currentTarget)
    end
   else
    currentTarget=nil
    setState(model,"Walk",nil)
   end
  elseif distance>config.loseDistance then
   currentTarget=nil
   alerted=false
   model:SetAttribute("Alerted",false)
   clearPath()
   setState(model,"Walk",nil)
  elseif visible then
   if distance<config.lungeMin and now-lastAttackAt>=config.biteCooldown then
    shortBite(currentTarget,context.damage)
   elseif distance<=config.lungeMax and now-lastAttackAt>=config.biteCooldown
    and now-lastLungeAt>=config.lungeCooldown then
    lunge(currentTarget,context.damage)
   else
    setState(model,"Chase",currentTarget)
    humanoid.WalkSpeed=config.chaseSpeed
    humanoid.AutoRotate=true
    moveToward(targetRoot.Position,true,targetRoot.Parent)
   end
  elseif lastSeenPosition and now-lastSeenAt<=config.memoryTime then
   setState(model,"Chase",currentTarget)
   model:SetAttribute("LookTargetPosition",lastSeenPosition)
   humanoid.WalkSpeed=config.chaseSpeed
   humanoid.AutoRotate=true
   moveToward(lastSeenPosition,true,nil)
  else
   currentTarget=nil
   alerted=false
   lastSeenPosition=nil
   model:SetAttribute("Alerted",false)
   clearPath()
   setState(model,"Walk",nil)
  end

  task.wait(.08)
 end

 humanoid.AutoRotate=true
 if model.Parent then setState(model,"Dead",nil) end
end

return TorcedorController