local DataStoreService=game:GetService("DataStoreService")
local Players=game:GetService("Players")

local profileStore=DataStoreService:GetDataStore("ContainmentProfile_v1")
local saving={}
local AUTOSAVE_SECONDS=120

local HOBGOBLIN_DEFAULTS={
 ReputationHalfUnits=0,
 TotalZombieKills=0,
 TotalAssists=0,
 BossKills=0,
}

local function ensureHobgoblinProfile(player)
 local folder=player:FindFirstChild("HobgoblinProfile")
 if not folder then
  folder=Instance.new("Folder")
  folder.Name="HobgoblinProfile"
  folder.Parent=player
 end
 for name,default in pairs(HOBGOBLIN_DEFAULTS) do
  local value=folder:FindFirstChild(name)
  if not value then
   value=Instance.new("IntValue")
   value.Name=name
   value.Value=default
   value.Parent=folder
  end
 end
 return folder
end

local function profileValues(player)
 local stats=player:FindFirstChild("leaderstats")
 if not stats then return nil end
 local data=stats:FindFirstChild("Dados")
 local best=stats:FindFirstChild("MelhorOnda")
 if not data or not best then return nil end
 return data,best
end

local function loadProfile(player)
 local stats=player:WaitForChild("leaderstats",15)
 if not stats then return end
 local data=stats:WaitForChild("Dados",15)
 local best=stats:WaitForChild("MelhorOnda",15)
 if not data or not best then return end
 local hobgoblin=ensureHobgoblinProfile(player)
 local success,result=pcall(function()
  return profileStore:GetAsync("u_"..player.UserId)
 end)
 if not player.Parent then return end
 if success then
  if type(result)=="table" then
   data.Value=math.max(0,math.floor(tonumber(result.containmentData) or 0))
   best.Value=math.max(0,math.floor(tonumber(result.bestWave) or 0))
   local savedHobgoblin=type(result.hobgoblin)=="table" and result.hobgoblin or {}
   hobgoblin.ReputationHalfUnits.Value=math.max(0,math.floor(tonumber(savedHobgoblin.reputationHalfUnits) or tonumber(result.hobgoblinReputationHalfUnits) or 0))
   hobgoblin.TotalZombieKills.Value=math.max(0,math.floor(tonumber(savedHobgoblin.totalZombieKills) or 0))
   hobgoblin.TotalAssists.Value=math.max(0,math.floor(tonumber(savedHobgoblin.totalAssists) or 0))
   hobgoblin.BossKills.Value=math.max(0,math.floor(tonumber(savedHobgoblin.bossKills) or 0))
  end
  player:SetAttribute("ProfileLoaded",true)
 else
  player:SetAttribute("ProfileLoaded",false)
  warn("Containment profile load failed for",player.UserId,result)
 end
end

local function saveProfile(player)
 if player:GetAttribute("ProfileLoaded")~=true or saving[player] then return end
 local data,best=profileValues(player)
 if not data or not best then return end
 local hobgoblin=ensureHobgoblinProfile(player)
 saving[player]=true
 local payload={
  containmentData=math.max(0,data.Value),
  bestWave=math.max(0,best.Value),
  hobgoblin={
   reputationHalfUnits=math.max(0,hobgoblin.ReputationHalfUnits.Value),
   totalZombieKills=math.max(0,hobgoblin.TotalZombieKills.Value),
   totalAssists=math.max(0,hobgoblin.TotalAssists.Value),
   bossKills=math.max(0,hobgoblin.BossKills.Value),
  },
  updatedAt=os.time(),
 }
 local success,result=pcall(function()
  return profileStore:UpdateAsync("u_"..player.UserId,function(previous)
   previous=type(previous)=="table" and previous or {}
   previous.containmentData=math.max(tonumber(previous.containmentData) or 0,payload.containmentData)
   previous.bestWave=math.max(tonumber(previous.bestWave) or 0,payload.bestWave)
   local oldHobgoblin=type(previous.hobgoblin)=="table" and previous.hobgoblin or {}
   previous.hobgoblin={
    reputationHalfUnits=math.max(tonumber(oldHobgoblin.reputationHalfUnits) or tonumber(previous.hobgoblinReputationHalfUnits) or 0,payload.hobgoblin.reputationHalfUnits),
    totalZombieKills=math.max(tonumber(oldHobgoblin.totalZombieKills) or 0,payload.hobgoblin.totalZombieKills),
    totalAssists=math.max(tonumber(oldHobgoblin.totalAssists) or 0,payload.hobgoblin.totalAssists),
    bossKills=math.max(tonumber(oldHobgoblin.bossKills) or 0,payload.hobgoblin.bossKills),
   }
   previous.updatedAt=payload.updatedAt
   return previous
  end)
 end)
 saving[player]=nil
 if not success then warn("Containment profile save failed for",player.UserId,result) end
end

local function onPlayerAdded(player)
 player:SetAttribute("ProfileLoaded",false)
 ensureHobgoblinProfile(player)
 task.spawn(loadProfile,player)
end

for _,player in ipairs(Players:GetPlayers()) do onPlayerAdded(player) end
Players.PlayerAdded:Connect(onPlayerAdded)
Players.PlayerRemoving:Connect(function(player)
 saveProfile(player)
 saving[player]=nil
end)

task.spawn(function()
 while task.wait(AUTOSAVE_SECONDS) do
  for _,player in ipairs(Players:GetPlayers()) do task.spawn(saveProfile,player) end
 end
end)

game:BindToClose(function()
 local online=Players:GetPlayers()
 local pending=#online
 for _,player in ipairs(online) do
  task.spawn(function()
   saveProfile(player)
   pending-=1
  end)
 end
 local deadline=os.clock()+8
 while pending>0 and os.clock()<deadline do task.wait(.1) end
end)

