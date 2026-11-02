local TweenService=game:GetService("TweenService")
local Debris=game:GetService("Debris")
local Workspace=game:GetService("Workspace")

local Controller={}

local RED=Color3.fromRGB(220,34,27)
local GOLD=Color3.fromRGB(255,177,48)
local ASH=Color3.fromRGB(73,18,19)

local function effectPart(name,color,material)
 local part=Instance.new("Part")
 part.Name=name
 part.Anchored=true
 part.CanCollide=false
 part.CanTouch=false
 part.CanQuery=false
 part.CastShadow=false
 part.Color=color
 part.Material=material or Enum.Material.Neon
 return part
end

local function groundPoint(position,ignore)
 local params=RaycastParams.new()
 params.FilterType=Enum.RaycastFilterType.Exclude
 params.FilterDescendantsInstances={ignore}
 local hit=Workspace:Raycast(position+Vector3.new(0,12,0),Vector3.new(0,-80,0),params)
 return hit and hit.Position+hit.Normal*.08 or position
end

local function disc(center,radius,color,duration)
 local part=effectPart("KingBoss_Telegraph",color)
 part.Shape=Enum.PartType.Cylinder
 part.Size=Vector3.new(.16,radius*2,radius*2)
 part.CFrame=CFrame.new(center)*CFrame.Angles(0,0,math.rad(90))
 part.Transparency=.67
 part.Parent=Workspace
 TweenService:Create(part,TweenInfo.new(duration,Enum.EasingStyle.Quad),{
  Transparency=.24,
  Size=Vector3.new(.18,radius*2.08,radius*2.08),
 }):Play()
 Debris:AddItem(part,duration+.25)
 return part
end

local function tracer(fromPosition,toPosition,color,lifetime,thickness)
 local delta=toPosition-fromPosition
 local length=delta.Magnitude
 if length<.05 then return end
 local part=effectPart("KingBoss_Tracer",color)
 part.Size=Vector3.new(thickness or .22,thickness or .22,length)
 part.CFrame=CFrame.lookAt(fromPosition,toPosition)*CFrame.new(0,0,-length*.5)
 part.Transparency=.08
 part.Parent=Workspace
 TweenService:Create(part,TweenInfo.new(lifetime or .1),{Transparency=1}):Play()
 Debris:AddItem(part,(lifetime or .1)+.05)
end

local function pulse(position,color,startSize,endSize,lifetime)
 local part=effectPart("KingBoss_Impact",color)
 part.Shape=Enum.PartType.Ball
 part.Size=Vector3.one*startSize
 part.Position=position
 part.Transparency=.12
 part.Parent=Workspace
 TweenService:Create(part,TweenInfo.new(lifetime,Enum.EasingStyle.Quad),{
  Size=Vector3.one*endSize,
  Transparency=1,
 }):Play()
 Debris:AddItem(part,lifetime+.05)
end

local function playerRoot(player)
 local character=player and player.Character
 local humanoid=character and character:FindFirstChildOfClass("Humanoid")
 local root=character and character:FindFirstChild("HumanoidRootPart")
 if humanoid and humanoid.Health>0 and root then return root end
 return nil
end

local function nearestTarget(ctx,position)
 local best,bestRoot,bestDistance
 for _,player in ipairs(ctx.getTargets()) do
  local root=playerRoot(player)
  if root then
   local distance=(root.Position-position).Magnitude
   if not bestDistance or distance<bestDistance then
    best,bestRoot,bestDistance=player,root,distance
   end
  end
 end
 return best,bestRoot,bestDistance
end

local function damageArea(ctx,center,radius,multiplier,force)
 for _,player in ipairs(ctx.getTargets()) do
  local root=playerRoot(player)
  if root then
   local delta=root.Position-center
   local horizontal=Vector3.new(delta.X,0,delta.Z)
   if horizontal.Magnitude<=radius then
    ctx.damagePlayer(player,ctx.damage*multiplier)
    if force and horizontal.Magnitude>.1 then
     root.AssemblyLinearVelocity+=horizontal.Unit*force+Vector3.new(0,math.min(force*.55,22),0)
    end
   end
  end
 end
end

local function barrelParts(model)
 local result={}
 for _,d in ipairs(model:GetDescendants()) do
  if d:IsA("BasePart") and (d.Name=="One" or d.Name=="Two") and d.Parent and d.Parent.Name=="GunBarrel" then
   table.insert(result,d)
  end
 end
 return result
end

local function spinBarrels(model,duration)
 local barrels=barrelParts(model)
 local base={}
 for i,part in ipairs(barrels) do base[i]=part.CFrame end
 local started=os.clock()
 while model.Parent and os.clock()-started<duration do
  local angle=(os.clock()-started)*math.rad(900)
  for i,part in ipairs(barrels) do
   if part.Parent then part.CFrame=base[i]*CFrame.Angles(angle,0,0) end
  end
  task.wait()
 end
 for i,part in ipairs(barrels) do if part.Parent then part.CFrame=base[i] end end
end

local function royalVolley(ctx,phaseTwo)
 local model,root=ctx.model,ctx.root
 local target,targetRoot=nearestTarget(ctx,root.Position)
 if not targetRoot then return end
 model:SetAttribute("BossAction","RoyalVolley")
 local locked=targetRoot.Position+targetRoot.AssemblyLinearVelocity*.28
 local muzzleCenter=root.Position+root.CFrame.LookVector*5+Vector3.new(0,3,0)
 local warning=tracer(muzzleCenter,locked,RED,.8,.12)
 local marker=disc(groundPoint(locked,model),5.5,RED,.8)
 task.wait(.8)
 if marker and marker.Parent then marker:Destroy() end
 local shots=phaseTwo and 9 or 6
 task.spawn(spinBarrels,model,shots*.11+.25)
 for shot=1,shots do
  if not ctx.isActive() or ctx.humanoid.Health<=0 then break end
  local side=shot%2==0 and -1 or 1
  local muzzle=root.Position+root.CFrame.RightVector*(side*5.5)+root.CFrame.LookVector*3+Vector3.new(0,3.2,0)
  local spread=Vector3.new(math.sin(shot*2.31)*3.4,0,math.cos(shot*1.77)*3.4)
  local impact=groundPoint(locked+spread,model)+Vector3.new(0,1.2,0)
  tracer(muzzle,impact,GOLD,.12,.3)
  pulse(impact,RED,.45,2.8,.18)
  damageArea(ctx,impact,4.25,phaseTwo and .34 or .30,5)
  task.wait(.11)
 end
end

local function graveSlam(ctx,phaseTwo)
 local model,root=ctx.model,ctx.root
 model:SetAttribute("BossAction","GraveSlam")
 local center=groundPoint(root.Position,model)
 local radius=phaseTwo and 24 or 20
 local warning=disc(center,radius,RED,1.25)
 for step=1,5 do
  if not ctx.isActive() then return end
  pulse(root.Position+Vector3.new(0,2,0),step%2==0 and GOLD or ASH,2,4+step*1.5,.22)
  task.wait(.18)
 end
 task.wait(.35)
 if warning and warning.Parent then warning:Destroy() end
 if not ctx.isActive() then return end
 pulse(center+Vector3.new(0,1,0),GOLD,3,radius*2,.45)
 damageArea(ctx,center,radius,phaseTwo and 1.45 or 1.20,phaseTwo and 44 or 34)
end

local function royalCommand(ctx,phaseTwo)
 ctx.model:SetAttribute("BossAction","RoyalCommand")
 local center=groundPoint(ctx.root.Position,ctx.model)
 local warning=disc(center,phaseTwo and 17 or 13,GOLD,1)
 for i=1,4 do
  pulse(ctx.root.Position+Vector3.new(0,2+i*.8,0),i%2==0 and RED or GOLD,1.5,5+i*2,.3)
  task.wait(.2)
 end
 if warning and warning.Parent then warning:Destroy() end
 if ctx.summon then ctx.summon(phaseTwo and 4 or 2) end
end

local function phaseTransition(ctx)
 ctx.model:SetAttribute("BossAction","CrownAwakening")
 ctx.model:SetAttribute("BossPhase",2)
 local light=ctx.root:FindFirstChild("CrownAwakeningLight") or Instance.new("PointLight")
 light.Name="CrownAwakeningLight"
 light.Color=RED
 light.Brightness=0
 light.Range=42
 light.Shadows=true
 light.Parent=ctx.root
 TweenService:Create(light,TweenInfo.new(.65),{Brightness=6}):Play()
 for i=1,6 do
  pulse(ctx.root.Position+Vector3.new(0,3,0),i%2==0 and GOLD or RED,3,10+i*6,.45)
  task.wait(.16)
 end
 TweenService:Create(light,TweenInfo.new(1.2),{Brightness=1.5}):Play()
 if ctx.summon then ctx.summon(4) end
end

local function entrance(model)
 local home=model:GetPivot()
 model:PivotTo(home*CFrame.new(0,-8,0))
 local aura=disc(groundPoint(home.Position,model),18,GOLD,1.5)
 for step=1,18 do
  if not model.Parent then return home end
  local alpha=1-(1-step/18)^3
  model:PivotTo(home*CFrame.new(0,-8*(1-alpha),0))
  task.wait(.055)
 end
 if aura and aura.Parent then aura:Destroy() end
 pulse(home.Position,GOLD,4,28,.75)
 model:PivotTo(home)
 return home
end

function Controller.Run(ctx)
 assert(ctx and ctx.model and ctx.humanoid and ctx.root,"Contexto inválido do King Boss")
 local model,humanoid=ctx.model,ctx.humanoid
 model:SetAttribute("BossPhase",1)
 model:SetAttribute("BossAction","Emerging")
 entrance(model)
 local phaseTwo=false
 local attackIndex=0
 local nextAttack=os.clock()+1.25
 while model.Parent and humanoid.Health>0 and ctx.isActive() do
  if not phaseTwo and humanoid.Health<=humanoid.MaxHealth*.5 then
   phaseTwo=true
   phaseTransition(ctx)
   nextAttack=os.clock()+1
  end
  if os.clock()>=nextAttack then
   attackIndex+=1
   if attackIndex%3==1 then
    royalVolley(ctx,phaseTwo)
   elseif attackIndex%3==2 then
    graveSlam(ctx,phaseTwo)
   else
    royalCommand(ctx,phaseTwo)
   end
   nextAttack=os.clock()+(phaseTwo and 2.4 or 3.2)
  end
  task.wait(.15)
 end
 model:SetAttribute("BossAction","Defeated")
end

return Controller
