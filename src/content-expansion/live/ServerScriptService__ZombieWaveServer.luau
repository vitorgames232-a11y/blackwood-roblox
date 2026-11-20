local Players=game:GetService("Players")
local ReplicatedStorage=game:GetService("ReplicatedStorage")
local ServerStorage=game:GetService("ServerStorage")
local WeaponCatalog=require(ReplicatedStorage:WaitForChild("BLACKWOOD_WeaponCatalog"))
local Debris=game:GetService("Debris")
local Workspace=game:GetService("Workspace")
local PhysicsService=game:GetService("PhysicsService")
local PathfindingService=game:GetService("PathfindingService")
local RunService=game:GetService("RunService")
local TweenService=game:GetService("TweenService")
local CollectionService=game:GetService("CollectionService")
local ExpansionEnemies=require(script.Parent.BLACKWOOD_AI:WaitForChild("ExpansionEnemies"))
local TorcedorController=require(script.Parent:WaitForChild("BLACKWOOD_AI"):WaitForChild("TorcedorController"))
local CommonInfectedController=require(script.Parent:WaitForChild("BLACKWOOD_AI"):WaitForChild("CommonInfectedController"))
local Balance=require(ServerStorage:WaitForChild("BLACKWOOD_BalanceConfig"))
local CombatService=require(script.Parent:WaitForChild("BLACKWOOD_Hobgoblin"):WaitForChild("CombatService"))
local KingBossController=require(ServerStorage:WaitForChild("BLACKWOOD_KingBossController"))

pcall(function() PhysicsService:RegisterCollisionGroup("Creatures") end)
PhysicsService:CollisionGroupSetCollidable("Creatures","Creatures",false)

local remotes=ReplicatedStorage:WaitForChild("CreatureGameRemotes")
local function getRemote(name)
 local item=remotes:FindFirstChild(name) or Instance.new("RemoteEvent")
 item.Name=name; item.Parent=remotes; return item
end
local hudRemote=getRemote("ZombieHUD")
local purchaseFeedback=getRemote("PurchaseFeedback")
local statusRemote=getRemote("StatusUpdate")
local menuPlay=getRemote("MenuPlay")
local serverBus=ServerStorage:WaitForChild("ZombieEconomyBus")
local template=ServerStorage:WaitForChild("CreatureTemplate")
local enemyTemplates=ServerStorage:WaitForChild("EnemyTemplates")
local torcedorTemplate=enemyTemplates:WaitForChild("ZombieTorcedorBR")
local commonInfectedTemplate=enemyTemplates:WaitForChild("InfectadoComum")
local kingBossTemplate=enemyTemplates:WaitForChild("KingZombieBoss")
local map=Workspace:WaitForChild("ZombieModeMap")
local stationFolder=map:WaitForChild("Stations")
local spawnFolder=map:WaitForChild("EnemySpawns")
local relayFolder=map:WaitForChild("EnvironmentExpansion"):WaitForChild("ObjectiveRelays")
local cemetery=map:WaitForChild("RuralFarm"):WaitForChild("Cemiterio")
local kingBossSpawn=cemetery:WaitForChild("KingBossSpawn")
local cemeteryBarrier=cemetery:WaitForChild("Barrier Walls")
local cemeteryGate=cemetery:WaitForChild("BLACKWOOD_BossGate")
local cemeteryFrontBarrier
for _,part in ipairs(cemeteryBarrier:GetDescendants()) do
 if part:IsA("BasePart") and (not cemeteryFrontBarrier or part.Position.Z<cemeteryFrontBarrier.Position.Z) then cemeteryFrontBarrier=part end
end
local cemeteryUnlocked=false
local function setCemeteryOpen(open,instant)
 cemeteryUnlocked=open==true
 Workspace:SetAttribute("CemeteryBossGateOpen",cemeteryUnlocked)
 if cemeteryFrontBarrier then cemeteryFrontBarrier.CanCollide=not cemeteryUnlocked; cemeteryFrontBarrier.CanTouch=not cemeteryUnlocked end
 for _,part in ipairs(cemeteryGate:GetDescendants()) do
  if part:IsA("BasePart") then
   local closed=tonumber(part:GetAttribute("ClosedTransparency")) or .1
   local target=cemeteryUnlocked and 1 or closed
   if instant then part.Transparency=target else TweenService:Create(part,TweenInfo.new(.8,Enum.EasingStyle.Quad),{Transparency=target}):Play() end
  elseif part:IsA("Light") then part.Enabled=not cemeteryUnlocked end
 end
 if cemeteryUnlocked and not instant then
  local pulse=Instance.new("Part"); pulse.Name="CemeteryGateOpening"; pulse.Shape=Enum.PartType.Ball; pulse.Size=Vector3.new(2,2,2)
  pulse.CFrame=cemeteryGate:GetPivot(); pulse.Anchored=true; pulse.CanCollide=false; pulse.CanTouch=false; pulse.CanQuery=false; pulse.CastShadow=false
  pulse.Material=Enum.Material.Neon; pulse.Color=Color3.fromRGB(255,72,42); pulse.Transparency=.1; pulse.Parent=Workspace
  TweenService:Create(pulse,TweenInfo.new(.9,Enum.EasingStyle.Quad),{Size=Vector3.new(34,34,34),Transparency=1}):Play(); Debris:AddItem(pulse,1)
 end
end
setCemeteryOpen(false,true)
local extraction=stationFolder:FindFirstChild("Extraction")
local extractionPrompt=extraction and extraction:FindFirstChild("Interact",true)
if extractionPrompt and not extractionPrompt:IsA("ProximityPrompt") then extractionPrompt=nil end
if not extractionPrompt then
 local flare=map:FindFirstChild("ExtractionFlare",true)
 if flare and flare:IsA("BasePart") then
  extractionPrompt=flare:FindFirstChild("Interact")
  if not extractionPrompt or not extractionPrompt:IsA("ProximityPrompt") then
   extractionPrompt=Instance.new("ProximityPrompt")
   extractionPrompt.Name="Interact"
   extractionPrompt.ActionText="EXTRAIR"
   extractionPrompt.ObjectText="SINALIZADOR DE EXTRAÇÃO"
   extractionPrompt.HoldDuration=1.5
   extractionPrompt.MaxActivationDistance=12
   extractionPrompt.RequiresLineOfSight=false
   extractionPrompt.Parent=flare
  end
 end
end
if extractionPrompt then extractionPrompt.Enabled=false else warn("[BLACKWOOD] Sinalizador de extração ausente; ondas continuarão sem extração.") end
local function setExtractionEnabled(enabled)
 if extractionPrompt then extractionPrompt.Enabled=enabled end
end
local rng=Random.new()

local wave=0
local phase="Aguardando"
local timeLeft=0
local active={}
local gaitStates={}
local activeCount=0
local queuedCount=0
local currentEconomyWaveId=nil
local torcedorActive=0
local TORCEDOR_ACTIVE_LIMIT=3
local TORCEDOR_SPAWN_MIN_RADIUS=32
local TORCEDOR_SPAWN_MAX_RADIUS=90
local totalKills=0
local bossModel=nil
local runId=0
local activeRelay=nil
local relayProgress=0
local relayGoal=0

local enemyColors={
 Walker=Color3.fromRGB(104,159,126),
 Runner=Color3.fromRGB(190,74,66),
 Stalker=Color3.fromRGB(143,50,48),
 Ravager=Color3.fromRGB(133,101,66),
 Wailer=Color3.fromRGB(180,37,62),
 Brute=Color3.fromRGB(90,104,120),
 Toxic=Color3.fromRGB(90,255,114),
 Boss=Color3.fromRGB(255,92,55),
 TorcedorBR=Color3.fromRGB(226,199,63),
}

local enemyNames={
 Walker="INFECTADO COMUM",
 Runner="RASGADOR",
 Stalker="ESPREITADOR",
 Ravager="DEVASTADOR",
 Wailer="LAMENTADOR",
 Brute="BLINDADO DE SUCATA",
 Toxic="CUSPIDOR ÁCIDO",
 Boss="REI ZUMBI // GUARDIÃO DO CEMITÉRIO",
 TorcedorBR="TORCEDOR INFECTADO",
}

local function pointsValue(player)
 local stats=player:FindFirstChild("leaderstats")
 return stats and stats:FindFirstChild("Pontos")
end

local function doublePointsActive(player)
 local expires=player:GetAttribute("DoublePointsUntil") or 0
 local active=expires>Workspace:GetServerTimeNow()
 if player:GetAttribute("DoublePoints")~=active then player:SetAttribute("DoublePoints",active) end
 return active
end

local function addRawPoints(player,amount)
 local points=pointsValue(player)
 if not points then return end
 local multiplier=doublePointsActive(player) and 2 or 1
 points.Value+=math.max(0,math.floor(amount*multiplier))
end

local function aliveArenaPlayers(includeDowned)
 local list={}
 for _,player in ipairs(Players:GetPlayers()) do
  if player:GetAttribute("InArena")==true and (includeDowned or player:GetAttribute("Downed")~=true) then
   local character=player.Character
   local humanoid=character and character:FindFirstChildOfClass("Humanoid")
   local root=character and character:FindFirstChild("HumanoidRootPart")
   if humanoid and humanoid.Health>0 and root then table.insert(list,player) end
  end
 end
 return list
end

local function bestWave(player)
 local stats=player:FindFirstChild("leaderstats")
 local best=stats and stats:FindFirstChild("MelhorOnda")
 if best then best.Value=math.max(best.Value,wave) end
end

local function broadcast(objective)
 local bossHealth,bossMax,bossName=0,0,""
 local bossInvulnerable=false
 if bossModel and bossModel.Parent then
  local humanoid=bossModel:FindFirstChildOfClass("Humanoid")
  if humanoid then bossHealth=humanoid.Health; bossMax=humanoid.MaxHealth; bossName=enemyNames.Boss end
  bossInvulnerable=bossModel:GetAttribute("BossInvulnerable")==true
 end
 local relayObjective=activeRelay and string.format("RESTABELEÇA O SINAL  //  %02d%%",math.floor(math.clamp(relayProgress/math.max(relayGoal,1),0,1)*100)) or nil
 local packet={
  wave=wave,
  phase=phase,
  timer=timeLeft,
  remaining=activeCount+queuedCount,
  active=activeCount,
  queued=queuedCount,
  objective=objective or relayObjective or (phase=="Onda" and "ELIMINE A HORDA" or phase=="Intervalo" and "REABASTEÇA E PREPARE-SE" or "AGUARDANDO OPERADORES"),
  contractProgress=relayProgress,
  contractGoal=relayGoal,
  totalKills=totalKills,
  bossHealth=bossHealth,
  bossMax=bossMax,
  bossName=bossName,
  bossInvulnerable=bossInvulnerable,
  bossContributions=bossModel and CombatService.GetContributionSnapshot(bossModel) or {},
  bossPhase=bossModel and (bossModel:GetAttribute("BossPhase") or 1) or 0,
  bossAction=bossModel and (bossModel:GetAttribute("BossAction") or "") or "",
 }
 hudRemote:FireAllClients(packet)
 statusRemote:FireAllClients(wave,totalKills)
 Workspace:SetAttribute("ZombieWave",wave)
 Workspace:SetAttribute("ZombieRemaining",activeCount+queuedCount)
 Workspace:SetAttribute("ZombieActive",activeCount)
 Workspace:SetAttribute("ZombieQueued",queuedCount)
 Workspace:SetAttribute("ZombiePhase",phase)
end

local function notify(player,success,title,message)
 purchaseFeedback:FireClient(player,success,title,message)
end

local function setRelayVisual(model,isActive)
 if not model then return end
 model:SetAttribute("Active",isActive)
 local zone=model:FindFirstChild("Zone")
 local core=model:FindFirstChild("Core")
 local gui=model:FindFirstChild("RelayUI")
 if zone and zone:IsA("BasePart") then zone.Transparency=isActive and .58 or .88 end
 if core and core:IsA("BasePart") then
  core.Transparency=isActive and .05 or .35
  local light=core:FindFirstChild("RelayLight")
  if light and light:IsA("PointLight") then light.Brightness=isActive and 2.2 or .4 end
 end
 if gui and gui:IsA("BillboardGui") then gui.Enabled=isActive end
end

local function stopRelay()
 if activeRelay then setRelayVisual(activeRelay,false) end
 activeRelay=nil
 relayProgress=0
 relayGoal=0
end

local function startRelay()
 stopRelay()
 if wave%4~=0 or wave%10==0 then return end
 local choices=relayFolder:GetChildren()
 if #choices==0 then return end
 activeRelay=choices[rng:NextInteger(1,#choices)]
 relayProgress=0
 relayGoal=math.min(28,16+wave*.6)
 setRelayVisual(activeRelay,true)
 for _,member in ipairs(aliveArenaPlayers(true)) do
  notify(member,true,"CONTRATO DE EQUIPE","MANTENHA O EQUIPAMENTO ATIVO PARA RECEBER CRÉDITOS")
 end
end

local function updateRelay(dt)
 if not activeRelay or not activeRelay.Parent then return false end
 local zone=activeRelay:FindFirstChild("Zone")
 if not zone or not zone:IsA("BasePart") then stopRelay(); return false end
 local operators=0
 for _,member in ipairs(aliveArenaPlayers(false)) do
  local root=member.Character and member.Character:FindFirstChild("HumanoidRootPart")
  if root then
   local offset=root.Position-zone.Position
   local flatDistance=Vector3.new(offset.X,0,offset.Z).Magnitude
   if flatDistance<=zone.Size.Z*.52 and math.abs(offset.Y)<=7 then operators+=1 end
  end
 end
 if operators>0 then relayProgress=math.min(relayGoal,relayProgress+dt*math.min(1.75,1+(operators-1)*.25)) end
 local gui=activeRelay:FindFirstChild("RelayUI")
 local label=gui and gui:FindFirstChild("Status")
 if label and label:IsA("TextLabel") then
  local kind=activeRelay:GetAttribute("ContractType")
  local title=kind=="Generator" and "GERADOR" or kind=="Pump" and "BOMBA DO POÇO" or "SINAL DO RÁDIO"
  label.Text=string.format("%s  //  %02d%%",title,math.floor(math.clamp(relayProgress/math.max(relayGoal,1),0,1)*100))
 end
 if relayProgress>=relayGoal then
  local bonus=math.min(180,45+wave*5)
  for _,member in ipairs(aliveArenaPlayers(true)) do
   CombatService.GrantCredits(member,bonus,"RelayContract")
   notify(member,true,"EQUIPAMENTO RESTABELECIDO","BÔNUS DE CONTRATO  +"..bonus)
  end
  stopRelay()
  return true
 end
 return false
end

local function downPlayer(player)
 if not player or player:GetAttribute("Downed")==true or player:GetAttribute("InArena")~=true then return end
 local character=player.Character
 local humanoid=character and character:FindFirstChildOfClass("Humanoid")
 local root=character and character:FindFirstChild("HumanoidRootPart")
 if not humanoid or not root or humanoid.Health<=0 then return end
 player:SetAttribute("Downed",true)
 humanoid.Health=1
 humanoid.WalkSpeed=2.5
 humanoid.JumpPower=0
 humanoid.JumpHeight=0
 local prompt=Instance.new("ProximityPrompt")
 prompt.Name="RevivePrompt"
 prompt.ActionText="USAR KIT E REVIVER"
 prompt.ObjectText=player.DisplayName.."  //  KIT MÉDICO x1"
 prompt.HoldDuration=2.6
 prompt.MaxActivationDistance=9
 prompt.RequiresLineOfSight=false
 prompt.Parent=root
 prompt.Triggered:Connect(function(rescuer)
  if rescuer==player or rescuer:GetAttribute("InArena")~=true or rescuer:GetAttribute("Downed")==true then return end
  if player:GetAttribute("Downed")~=true or humanoid.Health<=0 then return end
  local medkits=math.max(0,math.floor(tonumber(rescuer:GetAttribute("BW_Medkits")) or 0))
  if medkits<1 then
   notify(rescuer,false,"KIT MÉDICO NECESSÁRIO","COMPRE SUPRIMENTOS COM O HOBGOBLIN")
   return
  end
  rescuer:SetAttribute("BW_Medkits",medkits-1)
  player:SetAttribute("Downed",false)
  humanoid.MaxHealth=100+(player:GetAttribute("VitalityTier") or 0)*25
  humanoid.Health=math.max(45,humanoid.MaxHealth*.45)
  humanoid.WalkSpeed=16+(player:GetAttribute("SpeedTier") or 0)*1.5
  humanoid.JumpPower=50
  humanoid.JumpHeight=7.2
  prompt:Destroy()
  if currentEconomyWaveId then CombatService.RecordSupport(rescuer,currentEconomyWaveId,"Revive",1) end
  notify(rescuer,true,"REVIVER","CONTRIBUIÇÃO DE EQUIPE REGISTRADA")
  notify(player,true,"OPERADOR ESTABILIZADO","RETORNE À FORMAÇÃO")
 end)
 notify(player,false,"VOCÊ ESTÁ CAÍDO","UM ALIADO COM KIT TEM 20 SEGUNDOS PARA REVIVER")
 task.delay(20,function()
  if player.Parent and player:GetAttribute("Downed")==true and humanoid.Parent and humanoid.Health>0 then
   player:SetAttribute("Downed",false)
   humanoid.Health=0
  end
 end)
end

local function damagePlayer(player,amount)
 if not player or player:GetAttribute("Downed")==true or player:GetAttribute("BarnProtected")==true then return end
 local humanoid=player.Character and player.Character:FindFirstChildOfClass("Humanoid")
 if not humanoid or humanoid.Health<=0 then return end
 local resistance=1-math.min((player:GetAttribute("VitalityTier") or 0)*.08,.16)
 local serverNow=Workspace:GetServerTimeNow()
 local relicReduction=0
 if (tonumber(player:GetAttribute("BW_AmuletUntil")) or 0)>serverNow then
  relicReduction+=math.clamp(tonumber(player:GetAttribute("BW_AmuletDamageReduction")) or .20,0,.40)
 end
 if (tonumber(player:GetAttribute("BW_TotemProtectionUntil")) or 0)>serverNow then
  relicReduction+=math.clamp(tonumber(player:GetAttribute("BW_TotemDamageReduction")) or .30,0,.40)
 end
 resistance*=1-math.min(relicReduction,.40)
 local damage=amount*resistance
 if humanoid.Health-damage<=0 then downPlayer(player) else humanoid:TakeDamage(damage) end
end

local function nearestTarget(position)
 local best,bestDistance
 for _,player in ipairs(aliveArenaPlayers(false)) do
  if player:GetAttribute("BarnProtected")==true then continue end
  local root=player.Character and player.Character:FindFirstChild("HumanoidRootPart")
  if root then
   local distance=(root.Position-position).Magnitude
   if not bestDistance or distance<bestDistance then best=player; bestDistance=distance end
  end
 end
 return best,bestDistance
end

local function powerup(position)
 if rng:NextNumber()>0.11 then return end
 local choices={"MaxAmmo","DoublePoints","InstaKill","Nuke"}
 local kind=choices[rng:NextInteger(1,#choices)]
 local names={MaxAmmo="MUNIÇÃO TOTAL",DoublePoints="CRÉDITOS 2X",InstaKill="PULSO LETAL",Nuke="DESCARGA DE CONTENÇÃO"}
 local colors={MaxAmmo=Color3.fromRGB(54,219,255),DoublePoints=Color3.fromRGB(255,211,65),InstaKill=Color3.fromRGB(255,70,70),Nuke=Color3.fromRGB(119,255,128)}
 local orb=Instance.new("Part")
 orb.Name="Powerup_"..kind
 orb.Shape=Enum.PartType.Ball
 orb.Size=Vector3.new(2.2,2.2,2.2)
 orb.Position=position+Vector3.new(0,2.4,0)
 orb.Anchored=true; orb.CanCollide=false; orb.CanTouch=false; orb.CanQuery=false; orb.Material=Enum.Material.Neon; orb.Color=colors[kind]; orb.Parent=Workspace
 local light=Instance.new("PointLight"); light.Color=colors[kind]; light.Brightness=2.5; light.Range=14; light.Parent=orb
 local gui=Instance.new("BillboardGui"); gui.Size=UDim2.fromOffset(210,34); gui.StudsOffset=Vector3.new(0,2,0); gui.AlwaysOnTop=true; gui.Parent=orb
 local text=Instance.new("TextLabel"); text.Size=UDim2.fromScale(1,1); text.BackgroundTransparency=1; text.Text=names[kind]
 text.TextColor3=colors[kind]; text.TextStrokeTransparency=.35; text.Font=Enum.Font.GothamBlack; text.TextSize=14; text.Parent=gui
 local prompt=Instance.new("ProximityPrompt"); prompt.ActionText="COLETAR"; prompt.ObjectText=names[kind]; prompt.HoldDuration=.1
 prompt.MaxActivationDistance=9; prompt.RequiresLineOfSight=false; prompt.Parent=orb
 local collected=false
 prompt.Triggered:Connect(function(player)
  if collected or player:GetAttribute("InArena")~=true then return end
  collected=true
  if kind=="MaxAmmo" then
   for _,member in ipairs(aliveArenaPlayers(true)) do serverBus:Fire("RefillAmmo",member) end
  elseif kind=="DoublePoints" then
   for _,member in ipairs(aliveArenaPlayers(true)) do
    local now=Workspace:GetServerTimeNow()
    local current=member:GetAttribute("DoublePointsUntil") or 0
    local expires=(current>now and current or now)+30
    member:SetAttribute("DoublePointsUntil",expires)
    member:SetAttribute("DoublePoints",true)
    task.delay(math.max(0,expires-now)+.05,function()
     if member.Parent and (member:GetAttribute("DoublePointsUntil") or 0)<=Workspace:GetServerTimeNow() then
      member:SetAttribute("DoublePoints",false)
     end
    end)
   end
  elseif kind=="InstaKill" then
   Workspace:SetAttribute("InstaKillUntil",Workspace:GetServerTimeNow()+20)
  elseif kind=="Nuke" then
   for model in pairs(active) do
    if model.Parent and model:GetAttribute("EnemyType")~="Boss" then
     local humanoid=model:FindFirstChildOfClass("Humanoid")
     if humanoid and humanoid.Health>0 then
      CombatService.MarkFinisher(model,player)
      humanoid.Health=0
     end
    end
   end
  end
  for _,member in ipairs(aliveArenaPlayers(true)) do notify(member,true,names[kind],"POWER-UP ATIVADO") end
  orb:Destroy()
 end)
 Debris:AddItem(orb,18)
end

local function spawnPosition()
 local points=spawnFolder:GetChildren()
 if #points==0 then return Workspace.SpawnDaArena.Position+Vector3.new(0,2,-45) end
 return points[rng:NextInteger(1,#points)].Position+Vector3.new(0,3,0)
end

local function horizontalDistance(a,b)
 local delta=a-b
 return Vector3.new(delta.X,0,delta.Z).Magnitude
end

local function spawnPointHiddenFrom(player,position)
 local character=player.Character
 local originPart=character and (character:FindFirstChild("Head") or character:FindFirstChild("HumanoidRootPart"))
 if not originPart or not originPart:IsA("BasePart") then return false end
 local target=position+Vector3.new(0,2.5,0)
 local direction=target-originPart.Position
 if direction.Magnitude<=1 then return false end
 local params=RaycastParams.new()
 params.FilterType=Enum.RaycastFilterType.Exclude
 params.FilterDescendantsInstances={character,spawnFolder}
 params.IgnoreWater=true
 local result=Workspace:Raycast(originPart.Position,direction,params)
 return result~=nil and (result.Position-originPart.Position).Magnitude<direction.Magnitude-1.5
end

local function torcedorSpawnPosition()
 local targets=aliveArenaPlayers(false)
 if #targets==0 then targets=aliveArenaPlayers(true) end
 if #targets==0 then return spawnPosition(),nil end
 local targetPlayer=targets[rng:NextInteger(1,#targets)]
 local targetCharacter=targetPlayer.Character
 local targetRoot=targetCharacter and targetCharacter:FindFirstChild("HumanoidRootPart")
 if not targetRoot or not targetRoot:IsA("BasePart") then return spawnPosition(),nil end

 local safetyPlayers=aliveArenaPlayers(true)
 local hiddenCandidates={}
 local radiusCandidates={}
 local safeOutsideRadius={}
 local allCandidates={}
 for _,point in ipairs(spawnFolder:GetChildren()) do
  if point:IsA("BasePart") then
   local distance=horizontalDistance(point.Position,targetRoot.Position)
   local minimumPlayerDistance=math.huge
   for _,player in ipairs(safetyPlayers) do
    local character=player.Character
    local playerRoot=character and character:FindFirstChild("HumanoidRootPart")
    if playerRoot and playerRoot:IsA("BasePart") then
     minimumPlayerDistance=math.min(minimumPlayerDistance,horizontalDistance(point.Position,playerRoot.Position))
    end
   end
   local entry={part=point,distance=distance,minimumPlayerDistance=minimumPlayerDistance}
   table.insert(allCandidates,entry)
   if minimumPlayerDistance>=TORCEDOR_SPAWN_MIN_RADIUS then
    table.insert(safeOutsideRadius,entry)
    if distance<=TORCEDOR_SPAWN_MAX_RADIUS then
     table.insert(radiusCandidates,entry)
     if spawnPointHiddenFrom(targetPlayer,point.Position) then table.insert(hiddenCandidates,entry) end
    end
   end
  end
 end

 local selected
 local preferred=#hiddenCandidates>0 and hiddenCandidates or radiusCandidates
 if #preferred>0 then
  selected=preferred[rng:NextInteger(1,#preferred)]
 elseif #safeOutsideRadius>0 then
  table.sort(safeOutsideRadius,function(a,b) return a.distance<b.distance end)
  selected=safeOutsideRadius[1]
 elseif #allCandidates>0 then
  table.sort(allCandidates,function(a,b) return a.minimumPlayerDistance>b.minimumPlayerDistance end)
  selected=allCandidates[1]
 end
 if not selected then return spawnPosition(),targetRoot end
 return selected.part.Position+Vector3.new(0,3,0),targetRoot
end

local function configureVisual(model,enemyType)
 local color=enemyColors[enemyType]
 local highlight=Instance.new("Highlight")
 highlight.Name="ThreatOutline"
 highlight.FillColor=color
 highlight.FillTransparency=enemyType=="Boss" and .45 or .78
 highlight.OutlineColor=color
 highlight.OutlineTransparency=.12
 highlight.DepthMode=Enum.HighlightDepthMode.Occluded
 highlight.Parent=model
 for _,item in ipairs(model:GetDescendants()) do
  if item:IsA("BaseScript") then item.Disabled=true end
  if item:IsA("BasePart") then
   item.Anchored=false
   item.CollisionGroup="Creatures"
   local decoration=item:GetAttribute("TorcedorDecoration")==true or item:GetAttribute("CommonDecoration")==true
   item.CanCollide=not decoration and (item.Name=="Torso" or item.Name=="LowerTorso")
   item.CanTouch=not decoration
   if decoration then item.CanQuery=false; item.Massless=true end
   if item.Name=="Head" then item:SetAttribute("WeakPoint",true) end
  end
 end
end

local function addVariantDetails(model,enemyType)
 local torso=model:FindFirstChild("Torso") or model:FindFirstChild("UpperTorso")
 local head=model:FindFirstChild("Head")
 if not torso or not torso:IsA("BasePart") then return end
 local function detail(name,parentPart,size,offset,color,material,transparency)
  local part=Instance.new("Part")
  part.Name=name
  part.Size=size
  part.CFrame=parentPart.CFrame*offset
  part.Anchored=false
  part.CanCollide=false
  part.CanTouch=false
  part.Massless=true
  part.Material=material or Enum.Material.Metal
  part.Color=color
  part.Transparency=transparency or 0
  part.CollisionGroup="Creatures"
  part.Parent=model
  local weld=Instance.new("WeldConstraint")
  weld.Part0=parentPart
  weld.Part1=part
  weld.Parent=part
  return part
 end
 if enemyType=="Runner" then
  local spine=detail("RunnerSpine",torso,Vector3.new(.18,torso.Size.Y*.92,torso.Size.Z*.72),CFrame.new(0,0,torso.Size.Z*.52),enemyColors.Runner,Enum.Material.Neon,.16)
  local light=Instance.new("PointLight"); light.Color=enemyColors.Runner; light.Brightness=.7; light.Range=6; light.Parent=spine
 elseif enemyType=="Brute" then
  local chest=detail("BruteChest",torso,Vector3.new(torso.Size.X*1.08,torso.Size.Y*.68,.38),CFrame.new(0,.08,-torso.Size.Z*.55),Color3.fromRGB(54,65,78),Enum.Material.DiamondPlate,0)
  chest:SetAttribute("DamageMultiplier",.42)
  local core=detail("BruteCore",torso,Vector3.new(torso.Size.X*.34,torso.Size.Y*.28,.44),CFrame.new(0,.1,-torso.Size.Z*.6),Color3.fromRGB(255,171,56),Enum.Material.Neon,.05)
  core:SetAttribute("WeakPoint",true)
 elseif enemyType=="Toxic" then
  for side=-1,1,2 do
   local sac=detail("AcidSac",torso,Vector3.new(1.05,1.05,1.05),CFrame.new(side*torso.Size.X*.3,.15,torso.Size.Z*.62),enemyColors.Toxic,Enum.Material.Neon,.12)
   sac.Shape=Enum.PartType.Ball
   sac:SetAttribute("WeakPoint",true)
   local light=Instance.new("PointLight"); light.Color=enemyColors.Toxic; light.Brightness=1.2; light.Range=8; light.Parent=sac
  end
 elseif enemyType=="Boss" then
  local chest=detail("BossChest",torso,Vector3.new(torso.Size.X*1.12,torso.Size.Y*.74,.62),CFrame.new(0,.08,-torso.Size.Z*.56),Color3.fromRGB(45,34,39),Enum.Material.DiamondPlate,0)
  chest:SetAttribute("DamageMultiplier",.6)
  local core=detail("BossCore",torso,Vector3.new(torso.Size.X*.4,torso.Size.Y*.32,.7),CFrame.new(0,.08,-torso.Size.Z*.64),enemyColors.Boss,Enum.Material.Neon,.02)
  core:SetAttribute("WeakPoint",true)
  local light=Instance.new("PointLight"); light.Color=enemyColors.Boss; light.Brightness=2.4; light.Range=18; light.Shadows=true; light.Parent=core
  if head and head:IsA("BasePart") then
   detail("BossCrownLeft",head,Vector3.new(.38,head.Size.Y*.8,.38),CFrame.new(-head.Size.X*.28,head.Size.Y*.58,0)*CFrame.Angles(0,0,math.rad(-18)),enemyColors.Boss,Enum.Material.Neon,.04)
   detail("BossCrownRight",head,Vector3.new(.38,head.Size.Y*.8,.38),CFrame.new(head.Size.X*.28,head.Size.Y*.58,0)*CFrame.Angles(0,0,math.rad(18)),enemyColors.Boss,Enum.Material.Neon,.04)
  end
 end
end

local function registerGait(model,enemyType)
 local torso=model:FindFirstChild("Torso") or model:FindFirstChild("UpperTorso")
 if not torso then return end
 local function joint(name)
  local motor=torso:FindFirstChild(name)
  return motor and motor:IsA("Motor6D") and motor or nil
 end
 local joints={
  leftShoulder=joint("Left Shoulder") or joint("LeftShoulder"),
  rightShoulder=joint("Right Shoulder") or joint("RightShoulder"),
  leftHip=joint("Left Hip") or joint("LeftHip"),
  rightHip=joint("Right Hip") or joint("RightHip"),
  neck=joint("Neck"),
 }
 local bases={}
 for name,motor in pairs(joints) do if motor then bases[name]=motor.C0 end end
 gaitStates[model]={
  phase=rng:NextNumber(0,math.pi*2),
  rate=enemyType=="Runner" and 8.4 or enemyType=="Boss" and 3.7 or enemyType=="Brute" and 4.1 or 5.2,
  amplitude=enemyType=="Runner" and .72 or enemyType=="Boss" and .32 or enemyType=="Brute" and .38 or .48,
  joints=joints,
  bases=bases,
 }
end

local gaitAccumulator=0
RunService.Heartbeat:Connect(function(dt)
 gaitAccumulator+=dt
 if gaitAccumulator<.055 then return end
 local step=gaitAccumulator
 gaitAccumulator=0
 for model,state in pairs(gaitStates) do
  local root=model.Parent and model:FindFirstChild("HumanoidRootPart")
  local humanoid=model.Parent and model:FindFirstChildOfClass("Humanoid")
  if not root or not humanoid or humanoid.Health<=0 then
   gaitStates[model]=nil
  else
   local planarSpeed=Vector3.new(root.AssemblyLinearVelocity.X,0,root.AssemblyLinearVelocity.Z).Magnitude
   local motion=math.clamp(planarSpeed/math.max(humanoid.WalkSpeed,1),0,1)
   state.phase+=step*state.rate*(.35+.65*motion)
   local swing=math.sin(state.phase)*state.amplitude*motion
   local bob=math.sin(state.phase*2)*.035*motion
   local j,b=state.joints,state.bases
   if j.leftShoulder then j.leftShoulder.C0=b.leftShoulder*CFrame.Angles(swing*.75,0,-.08) end
   if j.rightShoulder then j.rightShoulder.C0=b.rightShoulder*CFrame.Angles(-swing*.75,0,.08) end
   if j.leftHip then j.leftHip.C0=b.leftHip*CFrame.Angles(-swing,0,0) end
   if j.rightHip then j.rightHip.C0=b.rightHip*CFrame.Angles(swing,0,0) end
   if j.neck then j.neck.C0=b.neck*CFrame.Angles(bob,math.sin(state.phase*.5)*.045,0) end
  end
 end
end)

local function spawnEnemy(enemyType,wavePlan,rewardToken,economyWaveId,forcedPosition)
 local commonEnemy=enemyType=="Walker" or ExpansionEnemies.Types[enemyType]==true
 if enemyType=="TorcedorBR" and torcedorActive>=TORCEDOR_ACTIVE_LIMIT then enemyType="Runner" end
 local sourceTemplate=enemyType=="Boss" and kingBossTemplate or (enemyType=="TorcedorBR" and torcedorTemplate or (commonEnemy and commonInfectedTemplate or template))
 local model=sourceTemplate:Clone()
 model.Name=enemyNames[enemyType]
 model:SetAttribute("IsCreature",true)
 model:SetAttribute("EnemyType",enemyType)
 if enemyType=="TorcedorBR" then
  model:SetAttribute("AIState","Walk")
  model:SetAttribute("StateStartedAt",Workspace:GetServerTimeNow())
  model:SetAttribute("StateSerial",0)
  model:SetAttribute("AnimSeed",rng:NextNumber(0,1000))
  model:SetAttribute("Alerted",false)
  model:SetAttribute("TargetUserId",0)
  CollectionService:AddTag(model,"BLACKWOOD_Torcedor")
 elseif commonEnemy then
  model:SetAttribute("AIState","Walk")
  model:SetAttribute("StateStartedAt",Workspace:GetServerTimeNow())
  model:SetAttribute("StateSerial",0)
  model:SetAttribute("AnimSeed",rng:NextNumber(0,1000))
  model:SetAttribute("Alerted",false)
  model:SetAttribute("TargetUserId",0)
  model:SetAttribute("CommonInfected",true)
  CollectionService:AddTag(model,"BLACKWOOD_CommonInfected")
 end
 local humanoid=model:FindFirstChildOfClass("Humanoid")
 local root=model:FindFirstChild("HumanoidRootPart") or model.PrimaryPart or model:FindFirstChildWhichIsA("BasePart",true)
 if not humanoid or not root then model:Destroy(); return nil end
 model.PrimaryPart=root
 local plan=wavePlan or Balance.GetWavePlan(wave,math.max(1,#aliveArenaPlayers(true)))
 local enemyStats=Balance.GetEnemyStats(plan,enemyType)
 local baseHealth=enemyStats.Health
 local speed=enemyStats.Speed
 local damage=enemyStats.Damage
 local scale=enemyStats.Scale
 if enemyType~="TorcedorBR" and enemyType~="Boss" then pcall(function() model:ScaleTo(scale) end) end
 humanoid.MaxHealth=math.floor(baseHealth)
 humanoid.Health=humanoid.MaxHealth
 humanoid.WalkSpeed=speed
 humanoid.DisplayName=enemyNames[enemyType]
 humanoid.HealthDisplayType=enemyType=="Boss" and Enum.HumanoidHealthDisplayType.AlwaysOff or Enum.HumanoidHealthDisplayType.DisplayWhenDamaged
 humanoid.DisplayDistanceType=Enum.HumanoidDisplayDistanceType.Viewer
 if enemyType~="Boss" then
  configureVisual(model,enemyType)
  addVariantDetails(model,enemyType)
  if ExpansionEnemies.Types[enemyType] then ExpansionEnemies.Decorate(model,enemyType) end
 end
 if rewardToken and economyWaveId then
  local registered=CombatService.RegisterWaveEnemy(model,economyWaveId,rewardToken,{EnemyType=enemyType})
  if not registered then CombatService.ForfeitWaveToken(economyWaveId,rewardToken) end
 end
 model.Parent=Workspace
 if enemyType~="TorcedorBR" and not commonEnemy then registerGait(model,enemyType) end
 local spawnPoint,spawnTargetRoot
 local spawnCFrame
 if enemyType=="Boss" then
  spawnPoint=kingBossSpawn.Position
  spawnCFrame=kingBossSpawn.CFrame
 elseif forcedPosition then
  spawnPoint=forcedPosition
  spawnCFrame=CFrame.new(forcedPosition)
 elseif enemyType=="TorcedorBR" then
  spawnPoint,spawnTargetRoot=torcedorSpawnPosition()
 else
  spawnPoint=spawnPosition()
 end
 if not spawnCFrame then
  local spawnOffset=enemyType=="TorcedorBR" and Vector3.new(0,1.25,0) or Vector3.zero
  local spawnWorldPosition=spawnPoint+spawnOffset
  spawnCFrame=CFrame.new(spawnWorldPosition)
  if spawnTargetRoot and spawnTargetRoot.Parent then
   local lookTarget=Vector3.new(spawnTargetRoot.Position.X,spawnWorldPosition.Y,spawnTargetRoot.Position.Z)
   if (lookTarget-spawnWorldPosition).Magnitude>.1 then spawnCFrame=CFrame.lookAt(spawnWorldPosition,lookTarget) end
  end
 end
 model:PivotTo(spawnCFrame)
 local spawnPulse=Instance.new("Part")
 spawnPulse.Name="SpawnPulse"
 spawnPulse.Shape=Enum.PartType.Ball
 spawnPulse.Size=Vector3.new(2,2,2)
 spawnPulse.CFrame=CFrame.new(root.Position)
 spawnPulse.Anchored=true
 spawnPulse.CanCollide=false
 spawnPulse.CanTouch=false
 spawnPulse.CanQuery=false
 spawnPulse.Material=Enum.Material.Neon
 spawnPulse.Color=enemyColors[enemyType]
 spawnPulse.Transparency=.25
 spawnPulse.Parent=Workspace
 TweenService:Create(spawnPulse,TweenInfo.new(.45,Enum.EasingStyle.Quad),{Size=Vector3.new(8,8,8),Transparency=1}):Play()
 Debris:AddItem(spawnPulse,.55)
 pcall(function() root:SetNetworkOwner(nil) end)
 active[model]=true
 if ExpansionEnemies.Types[enemyType] then ExpansionEnemies.Start(model,enemyType,damage,damagePlayer,function() return active[model]==true end) end
 activeCount+=1
 if enemyType=="TorcedorBR" then torcedorActive+=1 end
 if enemyType=="Boss" then bossModel=model end
 broadcast()

 humanoid.Died:Connect(function()
  if enemyType=="TorcedorBR" or commonEnemy then
   model:SetAttribute("AIState","Dead")
   model:SetAttribute("StateStartedAt",Workspace:GetServerTimeNow())
   model:SetAttribute("StateSerial",(model:GetAttribute("StateSerial") or 0)+1)
   if commonEnemy then
    local region=string.lower(tostring(model:GetAttribute("LastHitRegion") or ""))
    model:SetAttribute("DeathVariant",string.find(region,"head") and 1 or rng:NextInteger(1,3))
   end
   humanoid.AutoRotate=false
  end
  if not active[model] then return end
  active[model]=nil
  gaitStates[model]=nil
  activeCount=math.max(0,activeCount-1)
  if enemyType=="TorcedorBR" then torcedorActive=math.max(0,torcedorActive-1) end
  totalKills+=1
  if bossModel==model then bossModel=nil end
  local tag=model:FindFirstChild("LastHit")
  local owner=tag and tag.Value
  if owner and owner:IsA("Player") then
   local stats=owner:FindFirstChild("leaderstats")
   local kills=stats and stats:FindFirstChild("Abates")
   if kills then kills.Value+=1 end
   -- A recompensa temporária é distribuída pelo CombatService conforme a contribuição.
  end
  if enemyType=="Boss" then
   for _,member in ipairs(aliveArenaPlayers(true)) do
    local stats=member:FindFirstChild("leaderstats")
    local data=stats and stats:FindFirstChild("Dados")
    if data then data.Value+=1 end
    notify(member,true,"CHEFE ELIMINADO","+1 DADO DE CONTENÇÃO")
   end
  else powerup(root.Position) end
  broadcast()
  Debris:AddItem(model,2.5)
 end)

 task.spawn(function()
  if enemyType=="Boss" and model:GetAttribute("BLACKWOODKingBoss")==true then
   local ok,controllerError=xpcall(function()
    KingBossController.Run({
     model=model,
     humanoid=humanoid,
     root=root,
     damage=damage,
     damagePlayer=damagePlayer,
     getTargets=function() return aliveArenaPlayers(false) end,
     isActive=function() return active[model]==true end,
    })
   end,debug.traceback)
   if not ok and active[model] then
    warn("[BLACKWOOD] IA do Rei Zumbi encerrada: "..tostring(controllerError))
    active[model]=nil; activeCount=math.max(0,activeCount-1); bossModel=nil
    if model.Parent then model:Destroy() end
    broadcast()
   end
   return
  end
  if commonEnemy then
   local ok,controllerError=xpcall(function()
    CommonInfectedController.Run({
     model=model,
     humanoid=humanoid,
     root=root,
     damage=damage,
     damagePlayer=damagePlayer,
     isActive=function() return active[model]==true end,
     config={walkSpeed=math.max(5.8,speed*.68),chaseSpeed=math.max(11.5,speed)},
    })
   end,debug.traceback)
   if not ok and active[model] then
    warn("[BLACKWOOD] IA do Infectado Comum encerrada: "..tostring(controllerError))
    active[model]=nil
    activeCount=math.max(0,activeCount-1)
    if model.Parent then model:Destroy() end
    broadcast()
   elseif active[model] then
    warn("[BLACKWOOD] IA do Infectado Comum retornou enquanto ainda estava ativo")
    active[model]=nil
    activeCount=math.max(0,activeCount-1)
    if model.Parent then model:Destroy() end
    broadcast()
   end
   return
  end
  if enemyType=="TorcedorBR" then
   local ok,controllerError=xpcall(function()
    TorcedorController.Run({
     model=model,
     humanoid=humanoid,
     root=root,
     damage=damage,
     damagePlayer=damagePlayer,
     isActive=function() return active[model]==true end,
     config={walkSpeed=speed,chaseSpeed=speed+5.2},
    })
   end,debug.traceback)
   local function retireController(reason)
    if not active[model] then return end
    if reason then warn("[BLACKWOOD] IA do Torcedor encerrada: "..tostring(reason)) end
    active[model]=nil
    activeCount=math.max(0,activeCount-1)
    torcedorActive=math.max(0,torcedorActive-1)
    if model.Parent then model:Destroy() end
    broadcast()
   end
   if not ok then
    retireController(controllerError)
   elseif active[model] then
    retireController("controller retornou enquanto o inimigo ainda estava ativo")
   end
   return
  end
  local attackAt=0
  local specialAt=0
  local repathAt=0
  local pathWaypoints={}
  local waypointIndex=1
  local navRayParams=RaycastParams.new()
  navRayParams.FilterType=Enum.RaycastFilterType.Exclude
  navRayParams.FilterDescendantsInstances={model}
  local function navigationPoint(target,targetRoot)
   local directVector=targetRoot.Position-root.Position
   local obstruction=Workspace:Raycast(root.Position,directVector,navRayParams)
   local obstructionModel=obstruction and obstruction.Instance:FindFirstAncestorOfClass("Model")
   local creatureInFront=obstructionModel and obstructionModel:GetAttribute("IsCreature")==true
   if not obstruction or creatureInFront or (target.Character and obstruction.Instance:IsDescendantOf(target.Character)) then
    table.clear(pathWaypoints)
    waypointIndex=1
    return targetRoot.Position
   end
   local now=os.clock()
   if now>=repathAt then
    repathAt=now+rng:NextNumber(1.15,1.75)
    local radius=enemyType=="Boss" and 4.5 or enemyType=="Brute" and 3.2 or 2.2
    local height=enemyType=="Boss" and 11 or enemyType=="Brute" and 8 or 6
    local path=PathfindingService:CreatePath({
     AgentRadius=radius,
     AgentHeight=height,
     AgentCanJump=true,
     WaypointSpacing=5,
     Costs={Danger=8},
    })
    local ok=pcall(function() path:ComputeAsync(root.Position,targetRoot.Position) end)
    if ok and path.Status==Enum.PathStatus.Success then
     pathWaypoints=path:GetWaypoints()
     waypointIndex=math.min(2,#pathWaypoints)
    else
     table.clear(pathWaypoints)
     waypointIndex=1
    end
   end
   local waypoint=pathWaypoints[waypointIndex]
   while waypoint and (waypoint.Position-root.Position).Magnitude<3 do
    waypointIndex+=1
    waypoint=pathWaypoints[waypointIndex]
   end
   if waypoint and waypoint.Action==Enum.PathWaypointAction.Jump then humanoid.Jump=true end
   return waypoint and waypoint.Position or targetRoot.Position
  end
  while model.Parent and humanoid.Health>0 and active[model] do
   local target,distance=nearestTarget(root.Position)
   if not target then task.wait(.35) continue end
   local targetRoot=target.Character and target.Character:FindFirstChild("HumanoidRootPart")
   if not targetRoot then task.wait(.25) continue end
   if enemyType=="Toxic" and distance and distance<22 and os.clock()-specialAt>3 then
    specialAt=os.clock()
    local warning=Instance.new("Part"); warning.Name="AcidWarning"; warning.Shape=Enum.PartType.Ball
    warning.Size=Vector3.new(1,1,1); warning.Material=Enum.Material.Neon; warning.Color=enemyColors.Toxic
    warning.Anchored=true; warning.CanCollide=false; warning.CanTouch=false; warning.CanQuery=false; warning.Position=root.Position+Vector3.new(0,2,0); warning.Parent=Workspace
    task.spawn(function()
     for step=1,12 do
      if not warning.Parent or not targetRoot.Parent then break end
      warning.Position=warning.Position:Lerp(targetRoot.Position,step/12)
      task.wait(.035)
     end
     if warning.Parent and targetRoot.Parent and (warning.Position-targetRoot.Position).Magnitude<5 then damagePlayer(target,damage) end
     warning:Destroy()
    end)
   elseif enemyType=="Boss" and distance and distance<11 and os.clock()-specialAt>4 then
    specialAt=os.clock()
    attackAt=os.clock()
    local rayParams=RaycastParams.new()
    rayParams.FilterType=Enum.RaycastFilterType.Exclude
    rayParams.FilterDescendantsInstances={model}
    local ground=Workspace:Raycast(root.Position,Vector3.new(0,-30,0),rayParams)
    local center=ground and ground.Position+ground.Normal*.08 or root.Position-Vector3.new(0,root.Size.Y*.5,0)
    local telegraph=Instance.new("Part")
    telegraph.Name="BossSlamTelegraph"
    telegraph.Shape=Enum.PartType.Cylinder
    telegraph.Size=Vector3.new(.14,24,24)
    telegraph.CFrame=CFrame.new(center)*CFrame.Angles(0,0,math.rad(90))
    telegraph.Anchored=true
    telegraph.CanCollide=false
    telegraph.CanTouch=false
    telegraph.CanQuery=false
    telegraph.CastShadow=false
    telegraph.Material=Enum.Material.Neon
    telegraph.Color=enemyColors.Boss
    telegraph.Transparency=.72
    telegraph.Parent=Workspace
    Debris:AddItem(telegraph,1.2)
    for _=1,4 do
     if not telegraph.Parent or humanoid.Health<=0 then break end
     telegraph.Transparency=.72
     task.wait(.1)
     if telegraph.Parent then telegraph.Transparency=.38 end
     task.wait(.1)
    end
    local impactCenter=telegraph.Parent and telegraph.Position or root.Position
    if telegraph.Parent then telegraph:Destroy() end
    if model.Parent and humanoid.Health>0 then
     for _,victim in ipairs(aliveArenaPlayers(false)) do
      local vr=victim.Character and victim.Character:FindFirstChild("HumanoidRootPart")
      local delta=vr and (vr.Position-impactCenter)
      if vr and delta.Magnitude<12 then
       damagePlayer(victim,damage*1.35)
       local push=delta.Magnitude>.1 and delta.Unit or root.CFrame.LookVector
       vr.AssemblyLinearVelocity+=push*32+Vector3.new(0,18,0)
      end
     end
    end
   end
   if distance and distance>4.5 then
    humanoid:MoveTo(navigationPoint(target,targetRoot))
   elseif os.clock()-attackAt>1.05 then
    attackAt=os.clock()
    damagePlayer(target,damage)
   end
   task.wait(.25)
  end
 end)
 return model
end

local function chooseEnemy()
 local roll=rng:NextNumber()
 if wave>=7 and roll<.10 then return "Toxic" end
 if wave>=5 and roll<.25 then return "Brute" end
 if wave>=4 and roll<.42 then return "TorcedorBR" end
 if wave>=3 and roll<.68 then return "Runner" end
 return "Walker"
end

local function spend(player,cost)
 local points=pointsValue(player)
 if not points or points.Value<cost then
  notify(player,false,"CRÉDITOS INSUFICIENTES","NECESSÁRIO: "..cost)
  return false
 end
 points.Value-=cost
 return true
end

for _,station in ipairs(stationFolder:GetChildren()) do
 local core=station:FindFirstChild("Core")
 local prompt=core and core:FindFirstChild("Interact")
 if prompt and station.Name~="Extraction" then
  prompt.Triggered:Connect(function(player)
   if player:GetAttribute("InArena")~=true or player:GetAttribute("Downed")==true then return end
   local kind=station.Name
   local cost=station:GetAttribute("Cost") or 0
   if kind=="Forge" then notify(player,false,"OFICINA TRANSFERIDA","USE A OFICINA DO HOBGOBLIN PARA APRIMORAR CADA ARMA"); return end
   if kind=="Vitality" and (player:GetAttribute("VitalityTier") or 0)>=2 then notify(player,false,"LIMITE ATINGIDO","TÔNICO NO NÍVEL MÁXIMO"); return end
   if kind=="Speed" and (player:GetAttribute("SpeedTier") or 0)>=2 then notify(player,false,"LIMITE ATINGIDO","ADRENALINA NO NÍVEL MÁXIMO"); return end
   if not spend(player,cost) then return end
   if kind=="Ammo" then
    serverBus:Fire("RefillAmmo",player)
    notify(player,true,"REABASTECIMENTO","MUNIÇÃO COMPLETA")
   elseif kind=="Vitality" then
    local tier=(player:GetAttribute("VitalityTier") or 0)+1
    player:SetAttribute("VitalityTier",tier)
    local hum=player.Character and player.Character:FindFirstChildOfClass("Humanoid")
    if hum then hum.MaxHealth=100+tier*25; hum.Health=hum.MaxHealth end
    notify(player,true,"TÔNICO DE SOBREVIVÊNCIA","VIDA MÁXIMA AUMENTADA")
   elseif kind=="Speed" then
    local tier=(player:GetAttribute("SpeedTier") or 0)+1
    player:SetAttribute("SpeedTier",tier)
    local hum=player.Character and player.Character:FindFirstChildOfClass("Humanoid")
    if hum then hum.WalkSpeed=16+tier*1.5 end
    notify(player,true,"ADRENALINA","MOBILIDADE AUMENTADA")
   elseif kind=="Vault" then
    local current=player:GetAttribute("SelectedWeapon")
    local eligible={}
    for _,id in WeaponCatalog.Order do if WeaponCatalog.Weapons[id].slot==1 and WeaponCatalog.CanSelect(player,id) then table.insert(eligible,id) end end
    local currentIndex=table.find(eligible,current) or 0
    local weapon=eligible[(currentIndex%math.max(1,#eligible))+1] or WeaponCatalog.Default
    serverBus:Fire("GiveWeapon",player,weapon)
    notify(player,true,"ARMÁRIO DE ARMAS",string.upper(weapon).." OBTIDA")
   end
  end)
 end
end

if extractionPrompt then
 extractionPrompt.Triggered:Connect(function(player)
  if player:GetAttribute("InArena")~=true or wave<10 or phase~="Intervalo" then return end
  bestWave(player)
  player:SetAttribute("ExtractionLocked",true)
  local stats=player:FindFirstChild("leaderstats")
  local data=stats and stats:FindFirstChild("Dados")
  if data then data.Value+=math.max(1,math.floor(wave/5)) end
  player:SetAttribute("InArena",false)
  player:SetAttribute("AwaitingRespawn",false)
  player:SetAttribute("WaveRespawnLocked",false)
  player:SetAttribute("Downed",false)
  player:SetAttribute("WasInRun",false)
  player:SetAttribute("DoublePointsUntil",0)
  player:SetAttribute("DoublePoints",false)
  player:SetAttribute("DamageTier",0)
  player:SetAttribute("VitalityTier",0)
  player:SetAttribute("SpeedTier",0)
  player:SetAttribute("ReloadTier",0)
  player:SetAttribute("AmmoTier",0)
  local points=pointsValue(player)
  if points then points.Value=0 end
  notify(player,true,"EXTRAÇÃO CONCLUÍDA","DADOS DE CONTENÇÃO GARANTIDOS")
  task.delay(.5,function() if player.Parent then player:LoadCharacter() end end)
 end)
end

local function ensureDataStat()
 for _,player in ipairs(Players:GetPlayers()) do
  local stats=player:FindFirstChild("leaderstats")
  if stats and not stats:FindFirstChild("Dados") then
   local data=Instance.new("IntValue"); data.Name="Dados"; data.Parent=stats
  end
 end
end
local function bindRespawnLock(player)
 if player:GetAttribute("WaveRespawnLocked")==nil then
  player:SetAttribute("WaveRespawnLocked",player:GetAttribute("AwaitingRespawn")==true)
 end
 player:GetAttributeChangedSignal("AwaitingRespawn"):Connect(function()
  if player:GetAttribute("AwaitingRespawn")==true then player:SetAttribute("WaveRespawnLocked",true) end
 end)
end

Players.PlayerAdded:Connect(function(player)
 bindRespawnLock(player)
 task.defer(function()
  local stats=player:WaitForChild("leaderstats",10)
  if stats and not stats:FindFirstChild("Dados") then local data=Instance.new("IntValue"); data.Name="Dados"; data.Parent=stats end
 end)
end)
for _,player in ipairs(Players:GetPlayers()) do bindRespawnLock(player) end
ensureDataStat()

menuPlay.OnServerEvent:Connect(function(player,requestedWeapon,devStartWave)
 local chosenDevWave=math.clamp(math.floor(tonumber(devStartWave) or 0),1,999)
 if RunService:IsStudio() and game.CreatorType==Enum.CreatorType.User and player.UserId==game.CreatorId and tonumber(devStartWave) and wave<chosenDevWave then
  wave=chosenDevWave-1
  Workspace:SetAttribute("BLACKWOOD_DevWaveStart",chosenDevWave)
 end
 local locked=player:GetAttribute("WaveRespawnLocked")==true
 if locked then
  task.defer(function()
   if not player.Parent then return end
   player:SetAttribute("InArena",false)
   player:SetAttribute("AwaitingRespawn",true)
   player.CameraMode=Enum.CameraMode.Classic
   player.CameraMinZoomDistance=.5
   player.CameraMaxZoomDistance=12
   notify(player,false,"AGUARDE A PRÓXIMA ONDA","VOCÊ RETORNARÁ COM A EQUIPE")
   player:LoadCharacter()
  end)
  return
 end
 task.defer(function()
  if not player.Parent or player:GetAttribute("InArena")~=true then return end
  if player:GetAttribute("CombatRunId")~=runId then
   local points=pointsValue(player)
   if points then points.Value=500 end
   player:SetAttribute("CombatRunId",runId)
   player:SetAttribute("DoublePointsUntil",0)
   player:SetAttribute("DoublePoints",false)
  end
 end)
end)

local function destroyEnemies()
 for model in pairs(active) do if model.Parent then model:Destroy() end end
 table.clear(active)
 table.clear(gaitStates)
 activeCount=0
 queuedCount=0
 torcedorActive=0
 bossModel=nil
end

local function resetRun(message)
 if currentEconomyWaveId then
  CombatService.CancelWave(currentEconomyWaveId)
  currentEconomyWaveId=nil
 end
 runId+=1
 phase="Falha"
 timeLeft=0
 stopRelay()
 broadcast(message or "CONTENÇÃO PERDIDA")
 destroyEnemies()
 setExtractionEnabled(false)
 setCemeteryOpen(false)
 for _,player in ipairs(Players:GetPlayers()) do
  player:SetAttribute("ExtractionLocked",false)
  if player:GetAttribute("WasInRun")==true then
   bestWave(player)
   player:SetAttribute("InArena",false)
   player:SetAttribute("Downed",false)
   player:SetAttribute("AwaitingRespawn",false)
   player:SetAttribute("WasInRun",false)
   player:SetAttribute("WaveRespawnLocked",false)
   player:SetAttribute("DamageTier",0)
   player:SetAttribute("VitalityTier",0)
   player:SetAttribute("SpeedTier",0)
   player:SetAttribute("ReloadTier",0)
   player:SetAttribute("AmmoTier",0)
   player:SetAttribute("DoublePointsUntil",0)
   player:SetAttribute("DoublePoints",false)
   local points=pointsValue(player)
   if points then points.Value=0 end
   task.defer(function() if player.Parent then player:LoadCharacter() end end)
  end
 end
 task.wait(5)
 wave=0
 totalKills=0
 phase="Aguardando"
 timeLeft=0
 Workspace:SetAttribute("InstaKillUntil",0)
 broadcast("ENTRE NA ARENA PARA INICIAR")
end

local function respawnEliminated()
 for _,player in ipairs(Players:GetPlayers()) do
  if player:GetAttribute("AwaitingRespawn")==true and player:GetAttribute("WasInRun")==true then
   player:SetAttribute("AwaitingRespawn",false)
   player:SetAttribute("WaveRespawnLocked",false)
   player:SetAttribute("InArena",true)
   player:SetAttribute("Downed",false)
   player:LoadCharacter()
   task.delay(1.2,function()
    if player.Parent and player:GetAttribute("InArena")==true then serverBus:Fire("RestoreLoadout",player) end
   end)
  end
 end
end

task.spawn(function()
 while true do
  while #aliveArenaPlayers(true)==0 do
   phase="Aguardando"; timeLeft=0; queuedCount=0; broadcast("ENTRE NA ARENA PARA INICIAR")
   task.wait(1)
  end
  local thisRun=runId
  phase="Intervalo"
  for t=8,1,-1 do
   if runId~=thisRun or #aliveArenaPlayers(true)==0 then break end
   timeLeft=t
   setExtractionEnabled(wave>=10)
   broadcast(wave>=10 and "EXTRAIA OU CONTINUE A OPERAÇÃO" or "PREPARE-SE PARA A PRÓXIMA ONDA")
   task.wait(1)
  end
  if #aliveArenaPlayers(true)==0 then resetRun("EQUIPE ELIMINADA") continue end
  respawnEliminated()
  task.wait(1)
  wave+=1
  local participants=aliveArenaPlayers(true)
  for _,player in ipairs(participants) do bestWave(player) end
  Balance.Refresh()
  local wavePlan=Balance.GetWavePlan(wave,math.max(1,#participants))
  local spawnQueue=Balance.BuildSpawnQueue(wavePlan,rng)
  local economyWave=CombatService.BeginWave({
   Wave=wave,
   Participants=participants,
   Plan=wavePlan,
   Queue=spawnQueue,
  })
  currentEconomyWaveId=economyWave.Id
  local queueIndex=1
  queuedCount=#spawnQueue
  Workspace:SetAttribute("BLACKWOOD_BalanceVersion",wavePlan.Version)
  Workspace:SetAttribute("ZombieWaveTotal",wavePlan.TotalEnemies)
  Workspace:SetAttribute("ZombieActiveCap",wavePlan.ActiveCap)
  Workspace:SetAttribute("ZombieSpawnInterval",wavePlan.SpawnInterval)
  phase="Onda"; timeLeft=0; setExtractionEnabled(false)
  if wavePlan.BossWave and not cemeteryUnlocked then setCemeteryOpen(true) end
  startRelay()
  broadcast(wavePlan.BossWave and "O SELO CAIU // ELIMINE O REI ZUMBI" or nil)

  local allDownSince=nil
  local nextSpawnAt=0
  local loopStep=.2
  while activeCount>0 or queueIndex<=#spawnQueue do
   local fighting=aliveArenaPlayers(false)
   local present=aliveArenaPlayers(true)
   if #present==0 then break end

   local now=os.clock()
   if queueIndex<=#spawnQueue and activeCount<wavePlan.ActiveCap and now>=nextSpawnAt then
    local enemyType=spawnQueue[queueIndex]
    local rewardToken=economyWave.Tokens[queueIndex]
    queueIndex+=1
    queuedCount=math.max(0,#spawnQueue-queueIndex+1)
    local spawned=spawnEnemy(enemyType,wavePlan,rewardToken,economyWave.Id)
    if not spawned then CombatService.ForfeitWaveToken(economyWave.Id,rewardToken) end
    nextSpawnAt=now+wavePlan.SpawnInterval
   end

   if #fighting==0 then
    allDownSince=allDownSince or now
    if now-allDownSince>5 then
     for _,player in ipairs(present) do
      local hum=player.Character and player.Character:FindFirstChildOfClass("Humanoid")
      if hum then hum.Health=0 end
     end
     break
    end
   else allDownSince=nil end
   updateRelay(loopStep)
   broadcast()
   task.wait(loopStep)
  end
  queuedCount=0
  if #aliveArenaPlayers(true)==0 then
   resetRun("EQUIPE ELIMINADA")
  else
   if activeRelay then
    for _,member in ipairs(aliveArenaPlayers(true)) do notify(member,false,"CONTRATO EXPIRADO","O RELÉ NÃO FOI ESTABILIZADO") end
    stopRelay()
   end
   phase="Concluída"; timeLeft=0
   if currentEconomyWaveId then
    CombatService.CompleteWave(currentEconomyWaveId)
    currentEconomyWaveId=nil
   end
   broadcast("SETOR TEMPORARIAMENTE SEGURO")
   task.wait(4)
  end
 end
end)

