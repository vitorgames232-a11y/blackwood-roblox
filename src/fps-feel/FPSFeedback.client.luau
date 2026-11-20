local Players=game:GetService("Players")
local ReplicatedStorage=game:GetService("ReplicatedStorage")
local RunService=game:GetService("RunService")
local TweenService=game:GetService("TweenService")
local player=Players.LocalPlayer
local feedback=ReplicatedStorage:WaitForChild("CreatureGameRemotes"):WaitForChild("CombatFeedback")
local gui=Instance.new("ScreenGui")
gui.Name="FPSFeedback"
gui.ResetOnSpawn=false
gui.IgnoreGuiInset=true
gui.DisplayOrder=12
gui.Enabled=player:GetAttribute("InArena")==true
gui.Parent=player:WaitForChild("PlayerGui")
player:GetAttributeChangedSignal("InArena"):Connect(function()
 gui.Enabled=player:GetAttribute("InArena")==true
end)

local function make(class,parent,props)
 local object=Instance.new(class)
 for key,value in pairs(props) do object[key]=value end
 object.Parent=parent
 return object
end

local crosshair=make("Frame",gui,{
 Name="DynamicCrosshair",AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromScale(.5,.5),
 Size=UDim2.fromOffset(1,1),BackgroundTransparency=1,Visible=false
})
local arms={}
for i=1,4 do
 local horizontal=i<=2
 local arm=make("Frame",crosshair,{
  AnchorPoint=Vector2.new(.5,.5),Size=horizontal and UDim2.fromOffset(9,2) or UDim2.fromOffset(2,9),
  BackgroundColor3=Color3.fromRGB(224,239,244),BorderSizePixel=0
 })
 arms[i]=arm
end
local dot=make("Frame",crosshair,{
 AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromScale(.5,.5),Size=UDim2.fromOffset(3,3),
 BackgroundColor3=Color3.fromRGB(224,239,244),BorderSizePixel=0
})
make("UICorner",dot,{CornerRadius=UDim.new(1,0)})

local hitMarker=make("Frame",gui,{
 Name="HitMarker",AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromScale(.5,.5),
 Size=UDim2.fromOffset(30,30),BackgroundTransparency=1,Visible=false
})
for _,rotation in ipairs({45,-45}) do
 make("Frame",hitMarker,{
  AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromScale(.5,.5),
  Size=UDim2.fromOffset(18,2),Rotation=rotation,
  BackgroundColor3=Color3.fromRGB(245,245,245),BorderSizePixel=0
 })
end

local killBanner=make("TextLabel",gui,{
 Name="KillBanner",AnchorPoint=Vector2.new(.5,.5),Position=UDim2.new(.5,0,.61,0),
 Size=UDim2.fromOffset(260,30),BackgroundTransparency=1,Text="ALVO ELIMINADO",
 TextColor3=Color3.fromRGB(242,26,51),TextTransparency=1,
 Font=Enum.Font.GothamBold,TextSize=13
})
local damageFlash=make("Frame",gui,{
 Name="DamageVignette",Size=UDim2.fromScale(1,1),BackgroundColor3=Color3.fromRGB(145,14,16),
 BackgroundTransparency=1,BorderSizePixel=0
})
make("UIGradient",damageFlash,{
 Transparency=NumberSequence.new({
  NumberSequenceKeypoint.new(0,.12),NumberSequenceKeypoint.new(.48,1),NumberSequenceKeypoint.new(1,.12)
 }),Rotation=90
})
local lowHealth=make("Frame",gui,{
 Name="LowHealth",Size=UDim2.fromScale(1,1),BackgroundColor3=Color3.fromRGB(112,8,13),
 BackgroundTransparency=1,BorderSizePixel=0
})
make("UIGradient",lowHealth,{
 Transparency=NumberSequence.new({
  NumberSequenceKeypoint.new(0,.32),NumberSequenceKeypoint.new(.5,1),NumberSequenceKeypoint.new(1,.32)
 }),Rotation=0
})

local spread=8
local spreadKick=0
local lastHealth=100
local humanoid
local healthConnection
local function bindCharacter(character)
 if healthConnection then healthConnection:Disconnect() end
 humanoid=character:WaitForChild("Humanoid")
 lastHealth=humanoid.Health
 healthConnection=humanoid.HealthChanged:Connect(function(value)
  if value<lastHealth and gui.Enabled then
   damageFlash.BackgroundTransparency=.76
   TweenService:Create(damageFlash,TweenInfo.new(.42,Enum.EasingStyle.Quad),{BackgroundTransparency=1}):Play()
   local camera=workspace.CurrentCamera
   -- ACS owns combat camera motion. Legacy mode keeps its small damage response.
   if camera and camera.CameraType==Enum.CameraType.Custom and not character:FindFirstChild("ACS_Client") then
    local amount=math.clamp(tonumber(player:GetAttribute("BW_CameraShake")) or 1,0,1)
    camera.CFrame*=CFrame.Angles(math.rad(-1.2)*amount,math.rad((math.random()-.5)*1.2)*amount,0)
   end
  end
  lastHealth=value
 end)
end
if player.Character then task.spawn(bindCharacter,player.Character) end
player.CharacterAdded:Connect(bindCharacter)

feedback.OnClientEvent:Connect(function(kind,damage,killed)
 if kind~="Hit" or not gui.Enabled then return end
 spreadKick=math.min(spreadKick+5,10)
 hitMarker.Visible=true
 local color=killed and Color3.fromRGB(255,75,63) or Color3.fromRGB(245,245,245)
 for _,item in ipairs(hitMarker:GetChildren()) do
  if item:IsA("Frame") then item.BackgroundColor3=color; item.BackgroundTransparency=0 end
 end
 task.delay(.055,function()
  if hitMarker.Parent then hitMarker.Visible=false end
 end)
 if killed then
  killBanner.Text="ALVO ELIMINADO   +"..tostring(math.floor(damage))
  killBanner.TextTransparency=0
  killBanner.Position=UDim2.new(.5,0,.61,8)
  TweenService:Create(killBanner,TweenInfo.new(.55,Enum.EasingStyle.Quad),{
   TextTransparency=1,Position=UDim2.new(.5,0,.61,-8)
  }):Play()
 end
end)

RunService.RenderStepped:Connect(function(dt)
 local character=player.Character
 gui.Enabled=player:GetAttribute("InArena")==true
  and player:GetAttribute("Downed")~=true
  and player:GetAttribute("HobgoblinShopOpen")~=true
  and player:GetAttribute("BW_BossCinematicActive")~=true
  and player:GetAttribute("BW_SettingsOpen")~=true
  and humanoid~=nil and humanoid.Health>0
 if character then
  local head=character:FindFirstChild("Head")
  local camera=workspace.CurrentCamera
  local hide=player:GetAttribute("InArena")==true and camera~=nil
   and camera.CameraType==Enum.CameraType.Custom and head~=nil
   and (camera.CFrame.Position-head.Position).Magnitude<1.5
  if head and head:IsA("BasePart") then head.LocalTransparencyModifier=hide and 1 or 0 end
  for _,item in ipairs(character:GetChildren()) do
   if item:IsA("Accessory") then
    local handle=item:FindFirstChild("Handle")
    if handle and handle:IsA("BasePart") then handle.LocalTransparencyModifier=hide and 1 or 0 end
   end
  end
 end
 if not gui.Enabled then return end
 local moving=humanoid and humanoid.MoveDirection.Magnitude>.05 or false
 local running=moving and humanoid.WalkSpeed>=20
 spreadKick=math.max(0,spreadKick-dt*18)
 local target=running and 17 or moving and 11 or 7
 spread+=(target+spreadKick-spread)*math.clamp(dt*14,0,1)
 arms[1].Position=UDim2.fromOffset(-spread,0)
 arms[2].Position=UDim2.fromOffset(spread,0)
 arms[3].Position=UDim2.fromOffset(0,-spread)
 arms[4].Position=UDim2.fromOffset(0,spread)
 crosshair.Visible=false
 for _,arm in ipairs(arms) do arm.BackgroundTransparency=0 end
 dot.BackgroundTransparency=0
 local ratio=humanoid and humanoid.Health/math.max(humanoid.MaxHealth,1) or 1
 lowHealth.BackgroundTransparency=ratio<.28 and .78+math.sin(os.clock()*4)*.06 or 1
end)
