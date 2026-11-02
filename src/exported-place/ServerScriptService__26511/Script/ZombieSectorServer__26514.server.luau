local Players=game:GetService("Players")
local ReplicatedStorage=game:GetService("ReplicatedStorage")
local TweenService=game:GetService("TweenService")
local Workspace=game:GetService("Workspace")

local remotes=ReplicatedStorage:WaitForChild("CreatureGameRemotes")
local feedback=remotes:WaitForChild("PurchaseFeedback")
local gates=Workspace:WaitForChild("ZombieModeMap"):WaitForChild("EnvironmentExpansion"):WaitForChild("SectorGates")
local gateStates={}

local function pointsValue(player)
 local stats=player:FindFirstChild("leaderstats")
 return stats and stats:FindFirstChild("Pontos")
end

local function notifyTeam(success,title,message)
 for _,member in ipairs(Players:GetPlayers()) do
  if member:GetAttribute("InArena")==true or member:GetAttribute("Downed")==true then
   feedback:FireClient(member,success,title,message)
  end
 end
end

local function resetGate(model,state)
 model:SetAttribute("Opened",false)
 model:SetAttribute("Unlocking",false)
 state.prompt.Enabled=true
 for part,closedCFrame in pairs(state.parts) do
  if part.Parent then
   part.CFrame=closedCFrame
   if part==state.gate then part.CanCollide=true end
  end
 end
end

local function openGate(model,state,player)
 if model:GetAttribute("Opened")==true or model:GetAttribute("Unlocking")==true then return end
 if player:GetAttribute("InArena")~=true or player:GetAttribute("Downed")==true then return end
 local points=pointsValue(player)
 local cost=model:GetAttribute("Cost") or 0
 if not points or points.Value<cost then
  feedback:FireClient(player,false,"CRÉDITOS INSUFICIENTES","NECESSÁRIO: "..cost.." CR")
  return
 end
 model:SetAttribute("Unlocking",true)
 points.Value-=cost
 state.prompt.Enabled=false
 notifyTeam(true,"ATALHO LIBERADO",player.DisplayName.." ABRIU "..string.upper(state.prompt.ObjectText))
 for part,closedCFrame in pairs(state.parts) do
  if part.Parent then
   TweenService:Create(part,TweenInfo.new(1.05,Enum.EasingStyle.Quint,Enum.EasingDirection.InOut),{
    CFrame=closedCFrame*CFrame.new(0,10.5,0)
   }):Play()
  end
 end
 task.delay(.8,function()
  if state.gate.Parent then state.gate.CanCollide=false end
 end)
 task.delay(1.1,function()
  if model.Parent then
   model:SetAttribute("Opened",true)
   model:SetAttribute("Unlocking",false)
  end
 end)
end

for _,model in ipairs(gates:GetChildren()) do
 local gate=model:FindFirstChild("Gate")
 local prompt=gate and gate:FindFirstChild("Unlock")
 if gate and prompt then
  local state={gate=gate,prompt=prompt,parts={}}
  for _,item in ipairs(model:GetChildren()) do
   if item:IsA("BasePart") then state.parts[item]=item.CFrame end
  end
  gateStates[model]=state
  resetGate(model,state)
  prompt.Triggered:Connect(function(player)
   openGate(model,state,player)
  end)
 end
end

local function resetAllIfIdle()
 if (Workspace:GetAttribute("ZombieWave") or 0)==0 and Workspace:GetAttribute("ZombiePhase")=="Aguardando" then
  for model,state in pairs(gateStates) do resetGate(model,state) end
 end
end
Workspace:GetAttributeChangedSignal("ZombieWave"):Connect(resetAllIfIdle)
Workspace:GetAttributeChangedSignal("ZombiePhase"):Connect(resetAllIfIdle)
