local Players=game:GetService("Players")
local Workspace=game:GetService("Workspace")
local ReplicatedStorage=game:GetService("ReplicatedStorage")

local CombatService={}

local contributions=setmetatable({},{__mode="k"})
local deathConnections=setmetatable({},{__mode="k"})
local stormHits=setmetatable({},{__mode="k"})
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

local function addCredits(player,amount)
 local stats=player and player:FindFirstChild("leaderstats")
 local points=stats and stats:FindFirstChild("Pontos")
 if not points then return end
 local now=Workspace:GetServerTimeNow()
 if player:GetAttribute("DoublePoints")==true or (tonumber(Workspace:GetAttribute("DoublePointsUntil")) or 0)>now then
  amount*=2
 end
 points.Value=math.max(0,points.Value+math.floor(amount))
end

local function toast(player,success,title,detail)
 if feedback and player and player.Parent then
  feedback:FireClient(player,success,title,detail)
 end
end

local function isCreature(model)
 return model and model:IsA("Model") and model:GetAttribute("IsCreature")==true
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

local function finalize(model)
 local ledger=contributions[model]
 contributions[model]=nil
 local connection=deathConnections[model]
 if connection then connection:Disconnect(); deathConnections[model]=nil end
 if not ledger then return end
 local tag=model:FindFirstChild("LastHit")
 local killer=tag and tag.Value
 if not (killer and killer:IsA("Player") and killer.Parent) then killer=nil end
 local enemyType=tostring(model:GetAttribute("EnemyType") or "")
 local boss=enemyType=="Boss" or model:GetAttribute("IsBoss")==true
 local maxHealth=math.max(1,tonumber(ledger.maxHealth) or 1)
 local threshold=maxHealth*(boss and .05 or .15)
 for player,damage in pairs(ledger.damage) do
  if player.Parent then
   if player==killer then
    addPermanent(player,"ReputationHalfUnits",boss and 10 or 2)
    addPermanent(player,"TotalZombieKills",1)
    if boss then addPermanent(player,"BossKills",1) end
    toast(player,true,boss and "REPUTAÇÃO DO HOBGOBLIN +5" or "REPUTAÇÃO +1",boss and "CHEFE ABATIDO" or "CRIATURA ABATIDA")
   elseif damage>=threshold then
    addPermanent(player,"ReputationHalfUnits",boss and 4 or 1)
    addPermanent(player,"TotalAssists",1)
    addCredits(player,boss and 250 or 35)
    toast(player,true,boss and "ASSISTÊNCIA DE CHEFE +2" or "ASSISTÊNCIA +0,5",string.format("%d%% DE CONTRIBUIÇÃO",math.floor(damage/maxHealth*100+.5)))
   end
  end
 end
end

local function ensureLedger(model,humanoid)
 local ledger=contributions[model]
 if ledger then return ledger end
 ledger={maxHealth=humanoid.MaxHealth,damage={}}
 contributions[model]=ledger
 deathConnections[model]=humanoid.Died:Connect(function() finalize(model) end)
 model.AncestryChanged:Connect(function(_,parent)
  if not parent and contributions[model] then
   contributions[model]=nil
   local connection=deathConnections[model]
   if connection then connection:Disconnect(); deathConnections[model]=nil end
  end
 end)
 return ledger
end

local function record(player,model,humanoid,amount)
 if not (player and player:IsA("Player") and player.Parent and isCreature(model) and humanoid and humanoid.Health>0) then return end
 local ledger=ensureLedger(model,humanoid)
 local applied=math.clamp(tonumber(amount) or 0,0,humanoid.Health)
 if applied<=0 then return end
 ledger.damage[player]=(ledger.damage[player] or 0)+applied
 setLastHit(model,player)
end

local function burn(player,model,weaponId)
 local humanoid=model:FindFirstChildOfClass("Humanoid")
 if not humanoid or humanoid.Health<=0 then return end
 local now=Workspace:GetServerTimeNow()
 local token=now+2.7
 model:SetAttribute("BW_BurningUntil",token)
 task.spawn(function()
  for _=1,3 do
   task.wait(.8)
   if not model.Parent or model:GetAttribute("BW_BurningUntil")~=token then return end
   local current=model:FindFirstChildOfClass("Humanoid")
   if not current or current.Health<=0 then return end
   local amount=math.clamp(current.MaxHealth*.018,2,13)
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
   if otherRoot and humanoid and humanoid.Health>0 then
    local distance=(otherRoot.Position-root.Position).Magnitude
    if distance<=16 then table.insert(candidates,{model=other,humanoid=humanoid,distance=distance}) end
   end
  end
 end
 table.sort(candidates,function(a,b) return a.distance<b.distance end)
 local remote=ReplicatedStorage.CreatureGameRemotes:FindFirstChild("HobgoblinFX")
 for index=1,math.min(2,#candidates) do
  local entry=candidates[index]
  local amount=math.clamp(baseDamage*.32,4,28)
  record(player,entry.model,entry.humanoid,amount)
  entry.humanoid:TakeDamage(amount)
  if remote then remote:FireAllClients("StormArc",root.Position,(entry.model:FindFirstChild("HumanoidRootPart") or entry.model.PrimaryPart).Position) end
 end
end

local function pestilence(model)
 local humanoid=model:FindFirstChildOfClass("Humanoid")
 if not humanoid or humanoid.Health<=0 then return end
 local now=Workspace:GetServerTimeNow()
 local untilTime=now+4
 local already=(tonumber(model:GetAttribute("BW_PestilenceUntil")) or 0)>now
 model:SetAttribute("BW_PestilenceUntil",untilTime)
 if not already then
  local original=humanoid.WalkSpeed
  model:SetAttribute("BW_PestilenceBaseSpeed",original)
  local boss=model:GetAttribute("EnemyType")=="Boss"
  humanoid.WalkSpeed=original*(boss and .9 or .72)
 end
 task.delay(4.05,function()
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
 local weaponId=type(weaponOrId)=="string" and weaponOrId or getWeaponId(player,weaponOrId)
 local tier=math.clamp(math.floor(tonumber(player:GetAttribute("BW_Damage_"..weaponId)) or 0),0,5)
 local damage=math.max(0,tonumber(baseDamage) or 0)*(1+tier*.1)
 local enchant=tostring(player:GetAttribute("BW_Enchant_"..weaponId) or "")
 local enemyType=tostring(targetModel:GetAttribute("EnemyType") or "")
 if enchant=="Spectral" and (enemyType=="Boss" or enemyType=="Toxic" or enemyType=="TorcedorBR") then damage*=1.18 end
 record(player,targetModel,humanoid,damage)
 if enchant=="Ash" and math.random()<.24 then burn(player,targetModel,weaponId)
 elseif enchant=="Storm" then
  local key=weaponId.."@"..player.UserId
  stormHits[player]=stormHits[player] or {}
  local count=(stormHits[player][key] or 0)+1
  if count>=7 then
   count=0
   task.defer(chainLightning,player,targetModel,damage,weaponId)
  end
  stormHits[player][key]=count
 elseif enchant=="Pestilence" and math.random()<.32 then
  pestilence(targetModel)
 end
 return damage
end

function CombatService.DamageCreature(player,targetModel,amount,weaponId)
 local humanoid=targetModel and targetModel:FindFirstChildOfClass("Humanoid")
 if not humanoid or humanoid.Health<=0 or not isCreature(targetModel) then return false end
 local applied=math.min(math.max(0,tonumber(amount) or 0),humanoid.Health)
 record(player,targetModel,humanoid,applied)
 humanoid:TakeDamage(applied)
 return true
end

function CombatService.ClearPlayer(player)
 stormHits[player]=nil
 for _,ledger in pairs(contributions) do ledger.damage[player]=nil end
end

Players.PlayerRemoving:Connect(CombatService.ClearPlayer)

return CombatService