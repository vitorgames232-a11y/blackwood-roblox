local Players=game:GetService("Players")
local ReplicatedStorage=game:GetService("ReplicatedStorage")
local ServerStorage=game:GetService("ServerStorage")
local WeaponCatalog=require(ReplicatedStorage:WaitForChild("BLACKWOOD_WeaponCatalog"))
local CombatService=require(game:GetService("ServerScriptService"):WaitForChild("BLACKWOOD_Hobgoblin"):WaitForChild("CombatService"))
local StimulusService=require(game:GetService("ServerScriptService"):WaitForChild("BLACKWOOD_AI"):WaitForChild("StimulusService"))
local Debris=game:GetService("Debris")
local Workspace=game:GetService("Workspace")

local remotes=ReplicatedStorage:FindFirstChild("CreatureGameRemotes") or Instance.new("Folder")
remotes.Name="CreatureGameRemotes"
remotes.Parent=ReplicatedStorage

local function getRemote(name)
 local item=remotes:FindFirstChild(name) or Instance.new("RemoteEvent")
 item.Name=name
 item.Parent=remotes
 return item
end

local fireRemote=getRemote("FireAtCreature")
local statusRemote=getRemote("StatusUpdate")
local menuPlay=getRemote("MenuPlay")
local selectWeaponRemote=getRemote("SelectWeapon")
local ammoUpdate=getRemote("AmmoUpdate")
local reloadRemote=getRemote("ReloadWeapon")
local combatFeedback=getRemote("CombatFeedback")
local shotFX=getRemote("ShotFX")
local purchaseFeedback=getRemote("PurchaseFeedback")
local acsRefil=ReplicatedStorage:WaitForChild("ACS_Engine"):WaitForChild("Events"):WaitForChild("Refil")

local serverBus=ServerStorage:FindFirstChild("ZombieEconomyBus") or Instance.new("BindableEvent")
serverBus.Name="ZombieEconomyBus"
serverBus.Parent=ServerStorage
local weaponDelivery=ServerStorage:FindFirstChild("BLACKWOOD_WeaponDelivery") or Instance.new("BindableFunction")
weaponDelivery.Name="BLACKWOOD_WeaponDelivery"
weaponDelivery.Parent=ServerStorage

local arenaSpawn=Workspace:WaitForChild("SpawnDaArena")

local lobbyFolder=Workspace:FindFirstChild("Lobby")
if not lobbyFolder then
 lobbyFolder=Instance.new("Folder")
 lobbyFolder.Name="Lobby"
 lobbyFolder.Parent=Workspace
end

local lobbySpawn=lobbyFolder:FindFirstChild("LobbySpawn")
if not (lobbySpawn and lobbySpawn:IsA("BasePart")) then
 if lobbySpawn then lobbySpawn:Destroy() end
 lobbySpawn=Instance.new("Part")
 lobbySpawn.Name="LobbySpawn"
 lobbySpawn.Size=Vector3.new(8,1,8)
 lobbySpawn.Anchored=true
 lobbySpawn.CanCollide=false
 lobbySpawn.CanTouch=false
 lobbySpawn.CanQuery=false
 lobbySpawn.Transparency=1
 lobbySpawn.CFrame=CFrame.lookAt(Vector3.new(38,4,184),Vector3.new(0,4,18))
 lobbySpawn.Parent=lobbyFolder
end

local weaponTemplates=ServerStorage:WaitForChild("WeaponTemplates")
local gunModels=ReplicatedStorage:WaitForChild("ACS_Engine"):WaitForChild("GunModels")
local DEFAULT_WEAPON=WeaponCatalog.Default
local weaponConfigs={}

-- Catálogo único: o servidor só libera armas com Tool e GunModel ACS completos.
for _,weaponId in ipairs(WeaponCatalog.Order) do
 local data=WeaponCatalog.Weapons[weaponId]
 local template=weaponTemplates:FindFirstChild(weaponId)
 local gunModel=gunModels:FindFirstChild(weaponId)
 assert(data and template and template:IsA("Tool"),"Template ACS ausente para "..weaponId)
 assert(gunModel and gunModel:IsA("Model") and gunModel:FindFirstChild("Handle",true),"GunModel ACS incompleto para "..weaponId)
 assert(template:FindFirstChild("ACS_Settings") and template:FindFirstChild("ACS_Animations"),"Módulos ACS ausentes para "..weaponId)
 weaponConfigs[weaponId]={
  mag=data.mag,
  reserve=data.reserve,
  damage=data.damage,
  interval=data.interval,
  reloadTime=data.reloadTime,
  display=data.display or data.title or weaponId,
 }
end

local ammoState={}
local lastShot={}
local reloading={}

local RELOAD_MULTIPLIERS={1,.94,.88,.82,.76,.70}

local function weaponUpgradeTier(player,kind,weaponId)
 return math.clamp(math.floor(tonumber(player:GetAttribute("BW_"..kind.."_"..weaponId)) or 0),0,5)
end

local function upgradedMagazine(player,weaponId,baseMagazine)
 local tier=weaponUpgradeTier(player,"Magazine",weaponId)
 return math.max(baseMagazine+tier,math.floor(baseMagazine*(1+.10*tier)+.5))
end

local function reloadMultiplier(player,weaponId)
 return RELOAD_MULTIPLIERS[weaponUpgradeTier(player,"Reload",weaponId)+1] or 1
end

local function getPoints(player)
 local stats=player:FindFirstChild("leaderstats")
 return stats and stats:FindFirstChild("Pontos")
end

local function addPoints(player,amount)
 local points=getPoints(player)
 if not points then return end
 local multiplier=player:GetAttribute("DoublePoints")==true and 2 or 1
 points.Value+=math.max(0,math.floor(amount*multiplier))
end

local function equippedWeapon(player)
 local character=player.Character
 if not character then return nil end
 for _,item in ipairs(character:GetChildren()) do
  if item:IsA("Tool") and weaponConfigs[item:GetAttribute("WeaponId")] then return item end
 end
 return nil
end

local function sendAmmo(player)
 local state=ammoState[player]
 if player.Parent and state then
  ammoUpdate:FireClient(player,state.mag,state.reserve,reloading[player]==true)
 end
end

local function removeTools(player)
 for _,container in ipairs({player.Character,player:FindFirstChild("Backpack")}) do
  if container then
   for _,item in ipairs(container:GetChildren()) do
    if item:IsA("Tool") and (item:FindFirstChild("ACS_Settings") or weaponConfigs[item:GetAttribute("WeaponId")]) then item:Destroy() end
   end
  end
 end
end

local function giveWeapon(player,weaponId,keepReserve)
 local config=weaponConfigs[weaponId]
 local template=weaponTemplates:FindFirstChild(weaponId)
 if not config or not template then return false end
 local capacity=upgradedMagazine(player,weaponId,config.mag)
 removeTools(player)
 local weapon=template:Clone()
 weapon:SetAttribute("WeaponId",weaponId)
 weapon:SetAttribute("DisplayName",config.display)
 weapon:SetAttribute("MagSize",capacity)
 weapon:SetAttribute("BW_BaseMagazine",config.mag)
 weapon:SetAttribute("BW_RecoilMultiplier",({1,.92,.84,.76,.68,.60})[weaponUpgradeTier(player,"Recoil",weaponId)+1] or 1)
 weapon:SetAttribute("BW_ReloadMultiplier",reloadMultiplier(player,weaponId))
 weapon:SetAttribute("ReloadTime",config.reloadTime)
 weapon:SetAttribute("FireInterval",config.interval)
 weapon.Parent=player:WaitForChild("Backpack")
 local old=ammoState[player]
 ammoState[player]={
  mag=capacity,
  reserve=keepReserve and old and old.weaponId==weaponId and math.clamp(old.reserve,0,config.reserve) or config.reserve,
  weaponId=weaponId,
 }
 player:SetAttribute("SelectedWeapon",weaponId)
 sendAmmo(player)
 local character=player.Character
 local humanoid=character and character:FindFirstChildOfClass("Humanoid")
 if humanoid then
  task.defer(function()
   for _=1,4 do
    if not weapon.Parent or not humanoid.Parent or humanoid.Health<=0 then return end
    humanoid:EquipTool(weapon)
    if weapon.Parent==character then return end
    task.wait(.15)
   end
   warn("[BLACKWOOD] A arma permaneceu no Backpack após tentativas de equipar:",player.Name,weaponId)
  end)
 end
 return true
end

local function refillAmmo(player)
 local acsTool
 for _,container in ipairs({player.Character,player:FindFirstChild("Backpack")}) do
  if container then
   for _,item in ipairs(container:GetChildren()) do
    if item:IsA("Tool") and item:FindFirstChild("ACS_Settings") then acsTool=item; break end
   end
  end
  if acsTool then break end
 end
 if acsTool then
  local ok,data=pcall(require,acsTool.ACS_Settings)
  if ok and type(data)=="table" then
   local supply=Instance.new("IntValue")
   supply.Name="BLACKWOOD_AmmoSupply"
   supply.Value=math.max(tonumber(data.MaxStoredAmmo) or 0,tonumber(data.StoredAmmo) or 0,300)
   supply.Parent=acsTool
   acsRefil:FireClient(player,acsTool,true,supply)
   Debris:AddItem(supply,3)
  end
 end
 local state=ammoState[player]
 local config=state and weaponConfigs[state.weaponId]
 if not config then return end
 state.mag=upgradedMagazine(player,state.weaponId,config.mag)
 state.reserve=config.reserve
 reloading[player]=nil
 sendAmmo(player)
end

local function placeCharacter(player,character)
 local root=character:WaitForChild("HumanoidRootPart")
 local humanoid=character:WaitForChild("Humanoid")
 local inArena=player:GetAttribute("InArena")==true
 if inArena then
  root.CFrame=arenaSpawn.CFrame*CFrame.new(0,4,0)
  root.Anchored=false
  humanoid.MaxHealth=100+(player:GetAttribute("VitalityTier") or 0)*25
  humanoid.Health=humanoid.MaxHealth
  humanoid.WalkSpeed=16+(player:GetAttribute("SpeedTier") or 0)*1.5
  humanoid.JumpPower=50
  humanoid.JumpHeight=7.2
  humanoid.AutoRotate=true
 else
  root.CFrame=lobbySpawn.CFrame*CFrame.new(0,2,0)
  root.Anchored=true
  humanoid.WalkSpeed=0
  humanoid.JumpPower=0
  humanoid.JumpHeight=0
  humanoid.AutoRotate=false
 end
end

local function initStats(player)
 local stats=player:FindFirstChild("leaderstats") or Instance.new("Folder")
 stats.Name="leaderstats"
 stats.Parent=player
 local kills=stats:FindFirstChild("Abates") or Instance.new("IntValue")
 kills.Name="Abates"
 kills.Parent=stats
 local points=stats:FindFirstChild("Pontos") or Instance.new("IntValue")
 points.Name="Pontos"
 points.Parent=stats
 local best=stats:FindFirstChild("MelhorOnda") or Instance.new("IntValue")
 best.Name="MelhorOnda"
 best.Parent=stats
end

local function onPlayerAdded(player)
 initStats(player)
 player:SetAttribute("InArena",false)
 player:SetAttribute("Downed",false)
 player:SetAttribute("AwaitingRespawn",false)
 local requestedWeapon=player:GetAttribute("SelectedWeapon")
 local initialWeaponId=weaponConfigs[requestedWeapon] and requestedWeapon or DEFAULT_WEAPON
 player:SetAttribute("SelectedWeapon",initialWeaponId)
 player:SetAttribute("DamageTier",0)
 player:SetAttribute("VitalityTier",0)
 player:SetAttribute("SpeedTier",0)
 player:SetAttribute("ReloadTier",0)
 player:SetAttribute("AmmoTier",0)
 player:SetAttribute("DoublePoints",false)
 player:SetAttribute("ExtractionLocked",false)
 local initialConfig=weaponConfigs[initialWeaponId]
 ammoState[player]={mag=initialConfig.mag,reserve=initialConfig.reserve,weaponId=initialWeaponId}

 player.CharacterAdded:Connect(function(character)
  task.spawn(placeCharacter,player,character)
  local humanoid=character:WaitForChild("Humanoid")
  humanoid.Died:Connect(function()
   if player:GetAttribute("InArena")==true or player:GetAttribute("Downed")==true then
    player:SetAttribute("InArena",false)
    player:SetAttribute("Downed",false)
    player:SetAttribute("AwaitingRespawn",true)
    player.CameraMode=Enum.CameraMode.Classic
    player.CameraMinZoomDistance=.5
    player.CameraMaxZoomDistance=12
    reloading[player]=nil
    lastShot[player]=nil
    removeTools(player)
   end
  end)
 end)
 if player.Character then task.spawn(placeCharacter,player,player.Character) end
 task.delay(2,function() if player.Parent then sendAmmo(player) end end)
end

for _,player in ipairs(Players:GetPlayers()) do task.spawn(onPlayerAdded,player) end
Players.PlayerAdded:Connect(onPlayerAdded)
Players.PlayerRemoving:Connect(function(player)
 ammoState[player]=nil
 lastShot[player]=nil
 reloading[player]=nil
end)

selectWeaponRemote.OnServerEvent:Connect(function(player,requestedWeapon)
 if player:GetAttribute("InArena")==true or player:GetAttribute("AwaitingRespawn")==true then return end
 if weaponConfigs[requestedWeapon] then
  player:SetAttribute("SelectedWeapon",requestedWeapon)
 end
end)

menuPlay.OnServerEvent:Connect(function(player,requestedWeapon)
 if player:GetAttribute("InArena")==true or player:GetAttribute("AwaitingRespawn")==true or player:GetAttribute("WaveRespawnLocked")==true or player:GetAttribute("ExtractionLocked")==true then return end
 local weaponId=weaponConfigs[requestedWeapon] and requestedWeapon or DEFAULT_WEAPON
 player:SetAttribute("InArena",true)
 player:SetAttribute("AwaitingRespawn",false)
 player:SetAttribute("Downed",false)
 player:SetAttribute("WasInRun",true)
 local points=getPoints(player)
 if points then points.Value=math.max(points.Value,500) end
 local character=player.Character or player.CharacterAdded:Wait()
 placeCharacter(player,character)
 player.CameraMode=Enum.CameraMode.LockFirstPerson
 player.CameraMinZoomDistance=.5
 player.CameraMaxZoomDistance=.5
 giveWeapon(player,weaponId,false)
 statusRemote:FireClient(player,Workspace:GetAttribute("ZombieWave") or 0,0)
end)

reloadRemote.OnServerEvent:Connect(function(player)
 local state=ammoState[player]
 local config=state and weaponConfigs[state.weaponId]
 local weapon=equippedWeapon(player)
 if player:GetAttribute("InArena")~=true or player:GetAttribute("Downed")==true then return end
 local capacity=state and config and upgradedMagazine(player,state.weaponId,config.mag) or 0
 if not state or not config or not weapon or reloading[player] or state.mag>=capacity or state.reserve<=0 then return end
 reloading[player]=true
 sendAmmo(player)
 local multiplier=reloadMultiplier(player,state.weaponId)
 task.delay(config.reloadTime*multiplier,function()
  if not player.Parent then return end
  local current=ammoState[player]
  if current~=state then return end
  local needed=capacity-state.mag
  local loaded=math.min(needed,state.reserve)
  state.mag+=loaded
  state.reserve-=loaded
  reloading[player]=nil
  sendAmmo(player)
 end)
end)

fireRemote.OnServerEvent:Connect(function(player,targetPosition)
 if typeof(targetPosition)~="Vector3" then return end
 if player:GetAttribute("InArena")~=true or player:GetAttribute("Downed")==true then return end
 local character=player.Character
 local humanoid=character and character:FindFirstChildOfClass("Humanoid")
 local root=character and character:FindFirstChild("HumanoidRootPart")
 local head=character and character:FindFirstChild("Head")
 local state=ammoState[player]
 local config=state and weaponConfigs[state.weaponId]
 local weapon=equippedWeapon(player)
 if not character or not humanoid or humanoid.Health<=0 or not root or not head or not config or not weapon then return end
 if weapon:GetAttribute("WeaponId")~=state.weaponId or reloading[player] then return end
 local origin=head.Position
 local rawDirection=targetPosition-origin
 local distance=rawDirection.Magnitude
 if distance~=distance or distance<1 or distance>650 then return end
 local flatDirection=Vector3.new(rawDirection.X,0,rawDirection.Z)
 local flatFacing=Vector3.new(root.CFrame.LookVector.X,0,root.CFrame.LookVector.Z)
 if flatDirection.Magnitude>1 and flatFacing.Magnitude>0 then
  local facingDot=flatDirection.Unit:Dot(flatFacing.Unit)
  if facingDot<0.15 then return end
 end

 local now=os.clock()
 local interval=config.interval*.84
 if lastShot[player] and now-lastShot[player]<interval then return end
 lastShot[player]=now
 if state.mag<=0 then sendAmmo(player); return end
 state.mag-=1
 sendAmmo(player)
 StimulusService.EmitShot(player,false)

 local direction=rawDirection.Unit*math.min(distance,500)
 local params=RaycastParams.new()
 params.FilterType=Enum.RaycastFilterType.Exclude
 params.FilterDescendantsInstances={character}
 local hit=Workspace:Raycast(origin,direction,params)
 local hitCreature=false
 if hit then
  local model=hit.Instance:FindFirstAncestorOfClass("Model")
  local enemyHumanoid=model and model:FindFirstChildOfClass("Humanoid")
  if model and model:GetAttribute("IsCreature")==true and enemyHumanoid and enemyHumanoid.Health>0 then
   hitCreature=true
   local tag=model:FindFirstChild("LastHit") or Instance.new("ObjectValue")
   tag.Name="LastHit"
   tag.Parent=model
   tag.Value=player
   local hitName=hit.Instance.Name
   local lowerName=string.lower(hitName)
   local hitRegion
   if hitName=="Head" or hit.Instance:GetAttribute("WeakPoint")==true then
    hitRegion="Head"
   elseif string.find(lowerName,"left") and (string.find(lowerName,"arm") or string.find(lowerName,"hand")) then
    hitRegion="LeftArm"
   elseif string.find(lowerName,"right") and (string.find(lowerName,"arm") or string.find(lowerName,"hand")) then
    hitRegion="RightArm"
   elseif string.find(lowerName,"left") and (string.find(lowerName,"leg") or string.find(lowerName,"foot")) then
    hitRegion="LeftLeg"
   elseif string.find(lowerName,"right") and (string.find(lowerName,"leg") or string.find(lowerName,"foot")) then
    hitRegion="RightLeg"
   else
    hitRegion="Torso"
   end
   model:SetAttribute("LastHitPartName",hitName)
   model:SetAttribute("LastHitRegion",hitRegion)
   model:SetAttribute("LastHitAt",Workspace:GetServerTimeNow())
   model:SetAttribute("HitSerial",(tonumber(model:GetAttribute("HitSerial")) or 0)+1)
   local baseDamage=config.damage
   local critical=hit.Instance.Name=="Head" or hit.Instance:GetAttribute("WeakPoint")==true
   local armorMultiplier=math.clamp(tonumber(hit.Instance:GetAttribute("DamageMultiplier")) or 1,.1,2)
   local damage=baseDamage*(critical and 1.65 or 1)*armorMultiplier
   damage=CombatService.ApplyHit(player,model,enemyHumanoid,damage,state.weaponId)
   local serverNow=Workspace:GetServerTimeNow()
   if (Workspace:GetAttribute("InstaKillUntil") or 0)>serverNow and model:GetAttribute("EnemyType")~="Boss" then
    damage=enemyHumanoid.Health
   end
   local before=enemyHumanoid.Health
   enemyHumanoid:TakeDamage(damage)
   -- Créditos por acerto foram removidos; o orçamento da onda é distribuído pelo CombatService.
   combatFeedback:FireClient(player,"Hit",math.min(damage,before),enemyHumanoid.Health<=0,critical)
  end
 end
 local endPosition=hit and hit.Position or origin+direction
 shotFX:FireAllClients(player.UserId,state.weaponId,origin,endPosition,hit and hit.Instance or nil,hit and hit.Normal or Vector3.zero,hitCreature)
end)

weaponDelivery.OnInvoke=function(action,player,value,keepReserve)
 if not player or not player:IsA("Player") then return false end
 if action=="GiveWeapon" and weaponConfigs[value] then return giveWeapon(player,value,keepReserve==true) end
 if action=="RefillAmmo" then refillAmmo(player); return true end
 return false
end

serverBus.Event:Connect(function(action,player,value)
 if not player or not player:IsA("Player") then return end
 if action=="RefillAmmo" then
  refillAmmo(player)
 elseif action=="GiveWeapon" and weaponConfigs[value] then
  giveWeapon(player,value,false)
 elseif action=="RestoreLoadout" then
  local weaponId=weaponConfigs[player:GetAttribute("SelectedWeapon")] and player:GetAttribute("SelectedWeapon") or DEFAULT_WEAPON
  giveWeapon(player,weaponId,true)
 elseif action=="SendAmmo" then
  sendAmmo(player)
 elseif action=="AddPoints" then
  addPoints(player,tonumber(value) or 0)
 end
end)

Workspace:SetAttribute("WeaponServerReady",true)
