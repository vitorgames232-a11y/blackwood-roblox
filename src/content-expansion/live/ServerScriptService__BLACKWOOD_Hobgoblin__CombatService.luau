local Players=game:GetService("Players")
local Workspace=game:GetService("Workspace")
local ReplicatedStorage=game:GetService("ReplicatedStorage")

local CombatService={}

local Balance=require(game:GetService("ServerStorage"):WaitForChild("BLACKWOOD_BalanceConfig"))
local contributions=setmetatable({},{__mode="k"})
local deathConnections=setmetatable({},{__mode="k"})
local ancestryConnections=setmetatable({},{__mode="k"})
local enemyRegistrations=setmetatable({},{__mode="k"})
local stormHits=setmetatable({},{__mode="k"})
local stormCooldowns=setmetatable({},{__mode="k"})
local waveStates={}
local nextWaveSerial=0
local feedback=ReplicatedStorage:WaitForChild("CreatureGameRemotes"):FindFirstChild("PurchaseFeedback")

local function profile(player)
 local folder=player and player:FindFirstChild("HobgoblinProfile")
 return folder
end

local function addPermanent(player,name,amount)
 local folder=profile(player)
 local value=folder and folder:FindFirstChild(name)
 if value and value:IsA("IntValue") then value.Value=math.max(0,value.Value+amount) end
end

local function grantCredits(player,amount,source)
 local stats=player and player:FindFirstChild("leaderstats")
 local points=stats and stats:FindFirstChild("Pontos")
 local base=math.max(0,math.floor((tonumber(amount) or 0)+.0001))
 if not points or base<=0 then return 0 end
 local doubled=(tonumber(player:GetAttribute("DoublePointsUntil")) or 0)>Workspace:GetServerTimeNow()
 local granted=base*(doubled and 2 or 1)
 points.Value=math.max(0,points.Value+granted)
 player:SetAttribute("BW_LastCreditSource",tostring(source or "Combat"))
 player:SetAttribute("BW_LastCreditAmount",granted)
 return granted
end

local function toast(player,success,title,detail)
 if feedback and player and player.Parent then
  feedback:FireClient(player,success,title,detail)
 end
end

local function isCreature(model)
 return model and model:IsA("Model") and model:GetAttribute("IsCreature")==true
end

local function bossProtected(model)
 if not model or model:GetAttribute("BossInvulnerable")~=true then return false end
 local expiresAt=tonumber(model:GetAttribute("BossInvulnerableUntil")) or 0
 if expiresAt>0 and Workspace:GetServerTimeNow()>=expiresAt then
  model:SetAttribute("BossInvulnerable",false)
  model:SetAttribute("BossInvulnerableUntil",nil)
  return false
 end
 return true
end

local function getWeaponId(player,gun)
 if gun and gun:IsA("Tool") then
  local id=gun:GetAttribute("WeaponId")
  if type(id)=="string" and id~="" then return id end
  return gun.Name
 end
 local character=player and player.Character
 if character then
  for _,child in ipairs(character:GetChildren()) do
   if child:IsA("Tool") and child:FindFirstChild("ACS_Settings") then
    return child:GetAttribute("WeaponId") or child.Name
   end
  end
 end
 return player and player:GetAttribute("SelectedWeapon") or "UNKNOWN"
end

local function setLastHit(model,player)
 local tag=model:FindFirstChild("LastHit")
 if not tag then
  tag=Instance.new("ObjectValue")
  tag.Name="LastHit"
  tag.Parent=model
 end
 tag.Value=player
 model:SetAttribute("LastHitAt",Workspace:GetServerTimeNow())
end

local function allocationKey(entry)
 local key=entry.key
 if typeof(key)=="Instance" and key:IsA("Player") then return key.UserId end
 return tonumber(key) or 0
end

local function allocateIntegers(total,entries)
 local allocations={}
 local amount=math.max(0,math.floor(tonumber(total) or 0))
 if amount<=0 or #entries==0 then return allocations end
 local weightTotal=0
 for _,entry in ipairs(entries) do weightTotal+=math.max(0,tonumber(entry.weight) or 0) end
 if weightTotal<=0 then return allocations end
 local remainders={}
 local used=0
 for _,entry in ipairs(entries) do
  local exact=amount*math.max(0,tonumber(entry.weight) or 0)/weightTotal
  local base=math.floor(exact)
  allocations[entry.key]=base
  used+=base
  table.insert(remainders,{key=entry.key,fraction=exact-base})
 end
 table.sort(remainders,function(a,b)
  if a.fraction==b.fraction then return allocationKey(a)<allocationKey(b) end
  return a.fraction>b.fraction
 end)
 for index=1,amount-used do
  local entry=remainders[((index-1)%#remainders)+1]
  allocations[entry.key]=(allocations[entry.key] or 0)+1
 end
 return allocations
end

local function cleanupLedger(model)
 contributions[model]=nil
 enemyRegistrations[model]=nil
 local died=deathConnections[model]
 if died then died:Disconnect(); deathConnections[model]=nil end
 local ancestry=ancestryConnections[model]
 if ancestry then ancestry:Disconnect(); ancestryConnections[model]=nil end
end

local function validKiller(model,boss)
 local tag=model:FindFirstChild("LastHit")
 local killer=tag and tag.Value
 if not (killer and killer:IsA("Player") and killer.Parent) then return nil end
 local lastHitAt=tonumber(model:GetAttribute("LastHitAt")) or 0
 local age=Workspace:GetServerTimeNow()-lastHitAt
 if age>(boss and 60 or 20) then return nil end
 return killer
end

local function finalizeReward(model,ledger,killer,boss)
 local token=ledger.token
 local wave=ledger.waveId and waveStates[ledger.waveId]
 if not token or token.used or not wave or wave.cancelled or wave.completed then return end
 token.used=true
 local value=math.max(0,math.floor(tonumber(token.amount) or 0))
 if value<=0 then return end

 local qualified={}
 local threshold=math.max(1,ledger.maxHealth*(boss and wave.economy.BossThreshold or wave.economy.CommonThreshold))
 for player,damage in pairs(ledger.damage) do
  if wave.participantsSet[player] and player.Parent and (damage>=threshold or player==killer) then
   table.insert(qualified,{key=player,weight=math.max(0,damage)})
  end
 end
 if killer and wave.participantsSet[killer] and killer.Parent then
  local found=false
  for _,entry in ipairs(qualified) do if entry.key==killer then found=true break end end
  if not found then table.insert(qualified,{key=killer,weight=1}) end
 end

 local finisher=0
 if killer and wave.participantsSet[killer] and killer.Parent then
  finisher=math.floor(value*wave.economy.FinisherShare+.5)
 end
 local contribution=value-finisher
 local split=allocateIntegers(contribution,qualified)
 local distributed=0
 for player,amount in pairs(split) do
  distributed+=amount
  grantCredits(player,amount,"EnemyContribution")
 end
 if contribution>distributed then wave.carry+=contribution-distributed end
 if finisher>0 then grantCredits(killer,finisher,"EnemyFinisher") end
 if boss then wave.bossDefeated=true end
end

local function finalize(model)
 local ledger=contributions[model]
 if not ledger or ledger.finalized then return end
 ledger.finalized=true
 local enemyType=tostring(model:GetAttribute("EnemyType") or ledger.enemyType or "")
 local boss=enemyType=="Boss" or model:GetAttribute("IsBoss")==true
 local killer=validKiller(model,boss)
 finalizeReward(model,ledger,killer,boss)

 if not ledger.isSummon then
  if killer then
   addPermanent(killer,"ReputationHalfUnits",boss and 10 or 2)
   addPermanent(killer,"TotalZombieKills",1)
   if boss then addPermanent(killer,"BossKills",1) end
   toast(killer,true,boss and "REPUTAÇÃO DO HOBGOBLIN +5" or "REPUTAÇÃO +1",boss and "CHEFE ABATIDO" or "CRIATURA ABATIDA")
  end
  local threshold=math.max(1,ledger.maxHealth*(boss and .05 or .15))
  for player,damage in pairs(ledger.damage) do
   if player.Parent and player~=killer and damage>=threshold then
    addPermanent(player,"ReputationHalfUnits",boss and 4 or 1)
    addPermanent(player,"TotalAssists",1)
    toast(player,true,boss and "ASSISTÊNCIA DE CHEFE +2" or "ASSISTÊNCIA +0,5",string.format("%d%% DE CONTRIBUIÇÃO",math.floor(damage/ledger.maxHealth*100+.5)))
   end
  end
 end
 cleanupLedger(model)
end

local function abandon(model)
 local ledger=contributions[model]
 if ledger and not ledger.finalized then
  ledger.finalized=true
  local token=ledger.token
  local wave=ledger.waveId and waveStates[ledger.waveId]
  if token and not token.used and wave and not wave.cancelled and not wave.completed then
   token.used=true
   wave.carry+=math.max(0,math.floor(tonumber(token.amount) or 0))
  end
 end
 cleanupLedger(model)
end

local function ensureLedger(model,humanoid)
 local ledger=contributions[model]
 if ledger then return ledger end
 ledger={maxHealth=humanoid.MaxHealth,damage={},finalized=false}
 contributions[model]=ledger
 deathConnections[model]=humanoid.Died:Connect(function() finalize(model) end)
 ancestryConnections[model]=model.AncestryChanged:Connect(function(_,parent)
  if not parent and contributions[model] then abandon(model) end
 end)
 return ledger
end

local function record(player,model,humanoid,amount)
 if not (player and player:IsA("Player") and player.Parent and isCreature(model) and humanoid and humanoid.Health>0) then return end
 local ledger=ensureLedger(model,humanoid)
 local applied=math.clamp(tonumber(amount) or 0,0,humanoid.Health)
 if applied<=0 then return end
 ledger.damage[player]=(ledger.damage[player] or 0)+applied
 local wave=ledger.waveId and waveStates[ledger.waveId]
 if wave and wave.participantsSet[player] and not wave.cancelled and not wave.completed then
  local activity=wave.activity[player]
  if activity then activity.damage+=applied end
 end
 setLastHit(model,player)
end

local function burn(player,model,weaponId,baseDamage)
 local humanoid=model:FindFirstChildOfClass("Humanoid")
 if not humanoid or humanoid.Health<=0 then return end
 local now=Workspace:GetServerTimeNow()
 local token=now+4.1
 local boss=model:GetAttribute("EnemyType")=="Boss" or model:GetAttribute("IsBoss")==true
 local totalDamage=math.max(0,tonumber(baseDamage) or 0)*.16*(boss and .55 or 1)
 model:SetAttribute("BW_BurningUntil",token)
 task.spawn(function()
  for _=1,4 do
   task.wait(1)
   if not model.Parent or model:GetAttribute("BW_BurningUntil")~=token then return end
   local current=model:FindFirstChildOfClass("Humanoid")
   if not current or current.Health<=0 then return end
   if bossProtected(model) then continue end
   local amount=math.min(totalDamage/4,current.Health)
   record(player,model,current,amount)
   current:TakeDamage(amount)
  end
 end)
end

local function chainLightning(player,originModel,baseDamage,weaponId)
 local root=originModel:FindFirstChild("HumanoidRootPart") or originModel.PrimaryPart
 local container=originModel.Parent
 if not root or not container then return end
 local candidates={}
 for _,other in ipairs(container:GetChildren()) do
  if other~=originModel and isCreature(other) then
   local otherRoot=other:FindFirstChild("HumanoidRootPart") or other.PrimaryPart
   local humanoid=other:FindFirstChildOfClass("Humanoid")
   if otherRoot and humanoid and humanoid.Health>0 and not bossProtected(other) then
    local distance=(otherRoot.Position-root.Position).Magnitude
    if distance<=16 then table.insert(candidates,{model=other,humanoid=humanoid,distance=distance}) end
   end
  end
 end
 table.sort(candidates,function(a,b) return a.distance<b.distance end)
 local remote=ReplicatedStorage.CreatureGameRemotes:FindFirstChild("HobgoblinFX")
 for index=1,math.min(3,#candidates) do
  local entry=candidates[index]
  local amount=math.clamp(baseDamage*.30,4,32)
  record(player,entry.model,entry.humanoid,amount)
  entry.humanoid:TakeDamage(amount)
  if remote then remote:FireAllClients("StormArc",root.Position,(entry.model:FindFirstChild("HumanoidRootPart") or entry.model.PrimaryPart).Position) end
 end
end

local function pestilence(model)
 local humanoid=model:FindFirstChildOfClass("Humanoid")
 if not humanoid or humanoid.Health<=0 then return end
 local now=Workspace:GetServerTimeNow()
 local boss=model:GetAttribute("EnemyType")=="Boss" or model:GetAttribute("IsBoss")==true
 local duration=boss and 1.5 or 2.5
 local untilTime=now+duration
 local already=(tonumber(model:GetAttribute("BW_PestilenceUntil")) or 0)>now
 model:SetAttribute("BW_PestilenceUntil",untilTime)
 if not already then
  local original=humanoid.WalkSpeed
  model:SetAttribute("BW_PestilenceBaseSpeed",original)
  humanoid.WalkSpeed=original*(boss and .94 or .82)
 end
 task.delay(duration+.05,function()
  if not model.Parent or (tonumber(model:GetAttribute("BW_PestilenceUntil")) or 0)>Workspace:GetServerTimeNow() then return end
  local current=model:FindFirstChildOfClass("Humanoid")
  local original=tonumber(model:GetAttribute("BW_PestilenceBaseSpeed"))
  if current and current.Health>0 and original then current.WalkSpeed=math.max(current.WalkSpeed,original) end
  model:SetAttribute("BW_PestilenceBaseSpeed",nil)
 end)
end

function CombatService.GetWeaponId(player,gun)
 return getWeaponId(player,gun)
end

function CombatService.ApplyHit(player,targetModel,humanoid,baseDamage,weaponOrId)
 if not (player and targetModel and humanoid and isCreature(targetModel)) then return tonumber(baseDamage) or 0 end
 if bossProtected(targetModel) then
  targetModel:SetAttribute("LastHitDamage",0)
  return 0
 end
 local weaponId=type(weaponOrId)=="string" and weaponOrId or getWeaponId(player,weaponOrId)
 local tier=math.clamp(math.floor(tonumber(player:GetAttribute("BW_Damage_"..weaponId)) or 0),0,5)
 local damage=math.max(0,tonumber(baseDamage) or 0)*(1+tier*.1)
 local enchant=tostring(player:GetAttribute("BW_Enchant_"..weaponId) or "")
 local enemyType=tostring(targetModel:GetAttribute("EnemyType") or "")
 if enchant=="Spectral" and (enemyType=="Boss" or enemyType=="Toxic" or enemyType=="TorcedorBR") then damage*=1.25 end
 record(player,targetModel,humanoid,damage)
 local melee=game.ReplicatedStorage.BLACKWOOD_WeaponCatalog
 local entry=require(melee).Weapons[weaponId]
 if entry and entry.slot==3 then
  local root=targetModel:FindFirstChild("HumanoidRootPart")
  local fx=ReplicatedStorage.CreatureGameRemotes:FindFirstChild("ExpansionFX")
  if root and fx then fx:FireAllClients("MeleeHit",root.Position,1) end
 end
 if enchant=="Ash" and math.random()<.24 then burn(player,targetModel,weaponId,damage)
 elseif enchant=="Storm" then
  local key=weaponId.."@"..player.UserId
  stormHits[player]=stormHits[player] or {}
  local count=(stormHits[player][key] or 0)+1
  stormCooldowns[player]=stormCooldowns[player] or {}
  local now=Workspace:GetServerTimeNow()
  if count>=6 and now>=(stormCooldowns[player][key] or 0) then
   count=0
   stormCooldowns[player][key]=now+1
   task.defer(chainLightning,player,targetModel,damage,weaponId)
  else
   count=math.min(count,6)
  end
  stormHits[player][key]=count
 elseif enchant=="Pestilence" and math.random()<.32 then
  pestilence(targetModel)
 end
 targetModel:SetAttribute("LastHitDamage",damage)
 return damage
end

function CombatService.DamageCreature(player,targetModel,amount,weaponId)
 local humanoid=targetModel and targetModel:FindFirstChildOfClass("Humanoid")
 if not humanoid or humanoid.Health<=0 or not isCreature(targetModel) then return false end
 if bossProtected(targetModel) then
  targetModel:SetAttribute("LastHitDamage",0)
  return false
 end
 local applied=math.min(math.max(0,tonumber(amount) or 0),humanoid.Health)
 record(player,targetModel,humanoid,applied)
 targetModel:SetAttribute("LastHitDamage",applied)
 humanoid:TakeDamage(applied)
 return true
end

function CombatService.GrantCredits(player,amount,source)
 return grantCredits(player,amount,source)
end

function CombatService.BeginWave(context)
 context=type(context)=="table" and context or {}
 nextWaveSerial+=1
 local waveNumber=math.max(1,math.floor(tonumber(context.Wave) or 1))
 local participants={}
 local participantsSet={}
 for _,player in ipairs(type(context.Participants)=="table" and context.Participants or {}) do
  if player and player:IsA("Player") and player.Parent and not participantsSet[player] then
   participantsSet[player]=true
   table.insert(participants,player)
  end
 end
 local queue=type(context.Queue)=="table" and context.Queue or {}
 local bossInterval=math.max(1,math.floor(tonumber(Balance.GetSettings and Balance.GetSettings().BossInterval) or 15))
  local bossWave=context.Plan and context.Plan.BossWave==true or waveNumber%bossInterval==0
 local economy=Balance.GetEconomyPlan(waveNumber,math.max(1,#participants),bossWave)
 local waveId=string.format("%d:%d:%d",game.JobId~="" and #game.JobId or 0,waveNumber,nextWaveSerial)
 local tokenAmounts={}
 local bossIndex=nil
 for index,enemyType in ipairs(queue) do if enemyType=="Boss" and not bossIndex then bossIndex=index end end
 if bossIndex and #queue>1 then
  local bossAmount=math.clamp(math.floor(economy.CombatPool*economy.BossTokenShare+.5),0,economy.CombatPool)
  tokenAmounts[bossIndex]=bossAmount
  local entries={}
  for index,enemyType in ipairs(queue) do
   if index~=bossIndex then table.insert(entries,{key=index,weight=Balance.GetThreatWeight(enemyType)}) end
  end
  local support=allocateIntegers(economy.CombatPool-bossAmount,entries)
  for index,amount in pairs(support) do tokenAmounts[index]=amount end
 else
  local entries={}
  for index,enemyType in ipairs(queue) do table.insert(entries,{key=index,weight=Balance.GetThreatWeight(enemyType)}) end
  tokenAmounts=allocateIntegers(economy.CombatPool,entries)
 end
 local tokens={}
 for index,enemyType in ipairs(queue) do
  tokens[index]={
   id=waveId..":"..index,
   waveId=waveId,
   enemyType=enemyType,
   amount=tokenAmounts[index] or 0,
   used=false,
   bound=false,
  }
 end
 local activity={}
 for _,player in ipairs(participants) do activity[player]={damage=0,revives=0,healing=0} end
 waveStates[waveId]={
  id=waveId,
  wave=waveNumber,
  bossWave=bossWave,
  participants=participants,
  participantsSet=participantsSet,
  economy=economy,
  tokens=tokens,
  activity=activity,
  totalRegisteredHealth=0,
  carry=0,
  bossDefeated=false,
  completed=false,
  cancelled=false,
 }
 Workspace:SetAttribute("BW_EconomyWaveId",waveId)
 Workspace:SetAttribute("BW_EconomyCombatPool",economy.CombatPool)
 return {Id=waveId,Tokens=tokens,Economy=economy}
end

function CombatService.RegisterWaveEnemy(model,waveId,token,options)
 local wave=waveStates[waveId]
 if not wave or wave.cancelled or wave.completed or not model or not token then return false end
 if token.waveId~=waveId or token.used or token.bound then return false end
 local humanoid=model:FindFirstChildOfClass("Humanoid")
 if not humanoid then return false end
 token.bound=true
 local ledger=ensureLedger(model,humanoid)
 ledger.waveId=waveId
 ledger.token=token
 ledger.maxHealth=math.max(1,humanoid.MaxHealth)
 ledger.enemyType=tostring((options and options.EnemyType) or model:GetAttribute("EnemyType") or token.enemyType or "")
 ledger.isSummon=options and options.IsSummon==true or false
 enemyRegistrations[model]={waveId=waveId,token=token}
 wave.totalRegisteredHealth+=ledger.maxHealth
 model:SetAttribute("BW_RewardWaveId",waveId)
 model:SetAttribute("BW_RewardTokenId",token.id)
 return true
end

function CombatService.ForfeitWaveToken(waveId,token)
 local wave=waveStates[waveId]
 if not wave or wave.cancelled or wave.completed or not token or token.waveId~=waveId or token.used then return false end
 token.used=true
 wave.carry+=math.max(0,math.floor(tonumber(token.amount) or 0))
 return true
end

function CombatService.MarkFinisher(model,player)
 if not (model and player and player:IsA("Player") and player.Parent) then return false end
 setLastHit(model,player)
 return true
end

function CombatService.RecordSupport(player,waveId,kind,amount)
 local wave=waveStates[waveId]
 local activity=wave and wave.activity[player]
 if not activity or wave.cancelled or wave.completed then return false end
 local value=math.max(0,tonumber(amount) or 0)
 if kind=="Revive" then activity.revives+=value
 elseif kind=="Healing" then activity.healing+=value
 else return false end
 return true
end

function CombatService.CompleteWave(waveId)
 local wave=waveStates[waveId]
 if not wave or wave.cancelled or wave.completed then return nil end
 wave.completed=true
 local damageMinimum=math.max(20,wave.totalRegisteredHealth*.002)
 local eligible={}
 for _,player in ipairs(wave.participants) do
  local activity=wave.activity[player]
  if player.Parent and activity and (activity.damage>=damageMinimum or activity.revives>=1 or activity.healing>=20) then
   table.insert(eligible,player)
  end
 end
 local carrySplit={}
 if wave.carry>0 and #eligible>0 then
  local entries={}
  for _,player in ipairs(eligible) do table.insert(entries,{key=player,weight=1}) end
  carrySplit=allocateIntegers(wave.carry,entries)
  for player,amount in pairs(carrySplit) do grantCredits(player,amount,"WaveCarry") end
 end
 local completionBase=wave.economy.WaveBonus+(wave.bossDefeated and wave.economy.BossBonus or 0)
 for _,player in ipairs(eligible) do
  grantCredits(player,completionBase,"WaveCompletion")
  toast(player,true,"ONDA "..wave.wave.." CONCLUÍDA","RECOMPENSA DE OPERAÇÃO  +"..completionBase)
 end
 Workspace:SetAttribute("BW_LastEconomyWave",wave.wave)
 Workspace:SetAttribute("BW_LastEconomyEligible",#eligible)
 Workspace:SetAttribute("BW_LastEconomyCarry",wave.carry)
 Workspace:SetAttribute("BW_LastEconomyCompletion",completionBase)
 task.delay(60,function()
  if waveStates[waveId]==wave then waveStates[waveId]=nil end
 end)
 return {
  Eligible=eligible,
  WaveBonus=wave.economy.WaveBonus,
  BossBonus=wave.bossDefeated and wave.economy.BossBonus or 0,
  Carry=wave.carry,
 }
end

function CombatService.CancelWave(waveId)
 local wave=waveStates[waveId]
 if not wave or wave.completed or wave.cancelled then return false end
 wave.cancelled=true
 task.delay(60,function()
  if waveStates[waveId]==wave then waveStates[waveId]=nil end
 end)
 return true
end

function CombatService.GetContributionSnapshot(model)
 local ledger=contributions[model]
 if not ledger then return {} end
 local result={}
 local maximum=math.max(1,tonumber(ledger.maxHealth) or 1)
 for player,damage in pairs(ledger.damage) do
  if player and player.Parent then
   table.insert(result,{
    userId=player.UserId,
    name=player.Name,
    displayName=player.DisplayName,
    damage=math.max(0,math.floor((tonumber(damage) or 0)+.5)),
    percent=math.clamp((tonumber(damage) or 0)/maximum,0,1),
   })
  end
 end
 table.sort(result,function(a,b)
  if a.damage==b.damage then return a.userId<b.userId end
  return a.damage>b.damage
 end)
 return result
end

function CombatService.ClearPlayer(player)
 stormHits[player]=nil
 for _,ledger in pairs(contributions) do ledger.damage[player]=nil end
end

Players.PlayerRemoving:Connect(CombatService.ClearPlayer)

return CombatService
