-- BLACKWOOD: additional silhouettes and a telegraphed, server-authoritative scream.
local Players=game:GetService("Players")
local RS=game:GetService("ReplicatedStorage")
local FX=RS.CreatureGameRemotes.ExpansionFX
local M={}
M.Types={Stalker=true,Ravager=true,Wailer=true}
local function plate(model,parent,name,size,offset,color,material)
 local p=Instance.new("Part");p.Name=name;p.Size=size;p.CFrame=parent.CFrame*offset;p.Color=color;p.Material=material or Enum.Material.Fabric;p.CanCollide=false;p.CanTouch=false;p.CanQuery=false;p.Massless=true;p:SetAttribute("CommonDecoration",true);p.Parent=model
 local w=Instance.new("WeldConstraint");w.Part0=parent;w.Part1=p;w.Parent=p
 return p
end
function M.Decorate(model,kind)
 local torso=model:FindFirstChild("Torso");local head=model:FindFirstChild("Head")
 if not torso or not head then return end
 model:SetAttribute("BW_ExpansionEnemy",true)
 if kind=="Stalker" then
  plate(model,torso,"StalkerScarf",Vector3.new(torso.Size.X*.9,.3,torso.Size.Z*1.05),CFrame.new(0,torso.Size.Y*.35,0),Color3.fromRGB(87,26,31))
  for _,name in {"Left Arm","Right Arm"} do local arm=model:FindFirstChild(name);if arm then plate(model,arm,"TornWrap",arm.Size*Vector3.new(1.02,.3,1.02),CFrame.new(0,-arm.Size.Y*.25,0),Color3.fromRGB(62,54,43)) end end
 elseif kind=="Ravager" then
  plate(model,torso,"RustedBreastplate",Vector3.new(torso.Size.X*1.04,torso.Size.Y*.8,.3),CFrame.new(0,0,-torso.Size.Z*.55),Color3.fromRGB(70,53,42),Enum.Material.CorrodedMetal)
  for _,name in {"Left Arm","Right Arm"} do local arm=model:FindFirstChild(name);if arm then plate(model,arm,"ScrapShoulder",Vector3.new(arm.Size.X*1.2,.4,arm.Size.Z*1.2),CFrame.new(0,arm.Size.Y*.4,0),Color3.fromRGB(54,56,49),Enum.Material.Metal) end end
 elseif kind=="Wailer" then
  plate(model,torso,"CultistSash",Vector3.new(.35,torso.Size.Y*.95,torso.Size.Z*1.05),CFrame.Angles(0,0,.25),Color3.fromRGB(61,17,25))
  plate(model,head,"ScreamThroat",Vector3.new(.25,.38,.12),CFrame.new(0,-head.Size.Y*.42,-head.Size.Z*.52),Color3.fromRGB(165,35,43),Enum.Material.Neon)
 end
end
function M.Start(model,kind,damage,damagePlayer,isActive)
 if kind~="Wailer" then return end
 task.spawn(function()
  local nextCast=os.clock()+5
  while model.Parent and isActive() do
   task.wait(.4)
   local root=model:FindFirstChild("HumanoidRootPart");local hum=model:FindFirstChildOfClass("Humanoid")
   if not root or not hum or hum.Health<=0 then break end
   if os.clock()<nextCast then continue end
   local nearby=false
   for _,player in Players:GetPlayers() do
    local pr=player.Character and player.Character:FindFirstChild("HumanoidRootPart")
    if player:GetAttribute("InArena")==true and player:GetAttribute("Downed")~=true and pr and (pr.Position-root.Position).Magnitude<=18 then nearby=true;break end
   end
   if not nearby then continue end
   nextCast=os.clock()+12
   local center=root.Position
   model:SetAttribute("BW_Screaming",true)
   FX:FireAllClients("ScreamWarning",center,10)
   task.wait(1.2)
   model:SetAttribute("BW_Screaming",false)
   if not model.Parent or hum.Health<=0 or not isActive() then break end
   FX:FireAllClients("ScreamPulse",center,10)
   local ray=RaycastParams.new();ray.FilterType=Enum.RaycastFilterType.Exclude;ray.FilterDescendantsInstances={model}
   for _,player in Players:GetPlayers() do
    local character=player.Character;local pr=character and character:FindFirstChild("HumanoidRootPart")
    local ph=character and character:FindFirstChildOfClass("Humanoid")
    if pr and ph and ph.Health>0 and player:GetAttribute("InArena")==true and player:GetAttribute("Downed")~=true and (pr.Position-center).Magnitude<=10 then
     local hit=workspace:Raycast(center,pr.Position-center,ray)
     if not hit or hit.Instance:IsDescendantOf(character) then damagePlayer(player,damage*.8) end
    end
   end
  end
 end)
end
return M

