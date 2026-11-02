local Players=game:GetService("Players")
local ReplicatedStorage=game:GetService("ReplicatedStorage")
local RunService=game:GetService("RunService")
local UserInputService=game:GetService("UserInputService")
local HttpService=game:GetService("HttpService")
local player=Players.LocalPlayer
local tool=script.Parent
local playerGui=player:WaitForChild("PlayerGui")
local guiOwner=HttpService:GenerateGUID(false)
for _,guiName in ipairs({"BlasterAmmoHUD","SprintWindFX","HolographicSight"}) do
 for _,existing in ipairs(playerGui:GetChildren()) do
  if existing:IsA("ScreenGui") and existing.Name==guiName then existing:Destroy() end
 end
end
local weaponNameText=tool:GetAttribute("DisplayName") or tool.Name
local magSize=tool:GetAttribute("MagSize") or 30
local reloadTime=tool:GetAttribute("ReloadTime") or 1.35
local fireInterval=tool:GetAttribute("FireInterval") or .1
local remotes=ReplicatedStorage:WaitForChild("CreatureGameRemotes")
local fire=remotes:WaitForChild("FireAtCreature")
local ammoUpdate=remotes:WaitForChild("AmmoUpdate")
local reloadRequest=remotes:WaitForChild("ReloadWeapon")
local ready=true
local equipped=false
local firing=false
local viewModel
local renderConnection
local ammo=30
local reserve=120
local reloadBusy=false
local recoil=0
local strideTime=0
local aiming=false
local aimAlpha=0
local baseFieldOfView
local runBlend=0
local moveBlend=0
local swayX,swayY=0,0
local animatedBolt,animatedMagazine
local opticHiddenParts={}
local boltLocal,magLocal
local reloadMotion=0
local firePulse=0
local equipStarted=0
local gui=Instance.new("ScreenGui")
gui.Name="BlasterAmmoHUD"
gui.ResetOnSpawn=false
gui:SetAttribute("WeaponClientOwner",guiOwner)
gui.Parent=playerGui
gui.Enabled=player:GetAttribute("InArena")==true
player:GetAttributeChangedSignal("InArena"):Connect(function()
 gui.Enabled=player:GetAttribute("InArena")==true
end)
local ammoPanel=Instance.new("Frame")
ammoPanel.Name="AmmoPanel"
ammoPanel.AnchorPoint=Vector2.new(1,1)
ammoPanel.Position=UDim2.new(1,-26,1,-28)
ammoPanel.Size=UDim2.fromOffset(210,72)
ammoPanel.BackgroundColor3=Color3.fromRGB(10,15,23)
ammoPanel.BackgroundTransparency=.06
ammoPanel.BorderSizePixel=0
ammoPanel.Parent=gui
local panelCorner=Instance.new("UICorner"); panelCorner.CornerRadius=UDim.new(0,12); panelCorner.Parent=ammoPanel
local panelStroke=Instance.new("UIStroke"); panelStroke.Color=Color3.fromRGB(67,88,104); panelStroke.Transparency=.28; panelStroke.Parent=ammoPanel
local accent=Instance.new("Frame"); accent.Size=UDim2.new(0,3,1,-18); accent.Position=UDim2.new(0,0,0,9); accent.BackgroundColor3=Color3.fromRGB(55,205,190); accent.BorderSizePixel=0; accent.Parent=ammoPanel
local weaponName=Instance.new("TextLabel")
weaponName.BackgroundTransparency=1; weaponName.Position=UDim2.new(0,16,0,7); weaponName.Size=UDim2.new(1,-28,0,16)
weaponName.Text=string.upper(weaponNameText).."   //   AUTOMÁTICA"; weaponName.TextColor3=Color3.fromRGB(131,154,171)
weaponName.Font=Enum.Font.GothamBold; weaponName.TextSize=9; weaponName.TextXAlignment=Enum.TextXAlignment.Left; weaponName.Parent=ammoPanel
local ammoLabel=Instance.new("TextLabel")
ammoLabel.Name="Ammo"; ammoLabel.BackgroundTransparency=1
ammoLabel.Position=UDim2.new(0,15,0,23); ammoLabel.Size=UDim2.new(1,-28,0,39)
ammoLabel.TextColor3=Color3.fromRGB(240,247,250); ammoLabel.Font=Enum.Font.GothamBlack
ammoLabel.TextSize=25; ammoLabel.TextXAlignment=Enum.TextXAlignment.Left
ammoLabel.Text="30   /   120"; ammoLabel.Parent=ammoPanel

local windGui=Instance.new("ScreenGui")
windGui.Name="SprintWindFX"
windGui.ResetOnSpawn=false
windGui.IgnoreGuiInset=true
windGui.DisplayOrder=4
windGui.Enabled=false
windGui:SetAttribute("WeaponClientOwner",guiOwner)
windGui.Parent=playerGui
local windLines={}
for i=1,8 do
 local fromRight=i%2==0
 local line=Instance.new("Frame")
 line.Name="WindStreak"
 line.AnchorPoint=Vector2.new(fromRight and 1 or 0,.5)
 line.Position=UDim2.new(fromRight and 1 or 0,0,.10+((i*0.137)%0.78),0)
 line.Size=UDim2.fromOffset(26+(i%3)*14,2)
 line.Rotation=fromRight and -7 or 7
 line.BackgroundColor3=Color3.fromRGB(183,232,244)
 line.BackgroundTransparency=.62
 line.BorderSizePixel=0
 line.Parent=windGui
 table.insert(windLines,line)
end

local aimSight=Instance.new("ScreenGui")
aimSight.Name="HolographicSight"; aimSight.IgnoreGuiInset=true; aimSight.ResetOnSpawn=false
aimSight.DisplayOrder=18; aimSight.Enabled=false; aimSight:SetAttribute("WeaponClientOwner",guiOwner); aimSight.Parent=playerGui
local sightRing=Instance.new("Frame"); sightRing.AnchorPoint=Vector2.new(.5,.5)
sightRing.Position=UDim2.fromScale(.5,.5); sightRing.Size=UDim2.fromOffset(26,26)
sightRing.BackgroundTransparency=1; sightRing.Parent=aimSight
local ringCorner=Instance.new("UICorner"); ringCorner.CornerRadius=UDim.new(1,0); ringCorner.Parent=sightRing
local ringStroke=Instance.new("UIStroke"); ringStroke.Color=Color3.fromRGB(119,238,225)
ringStroke.Transparency=.72; ringStroke.Thickness=1.5; ringStroke.Parent=sightRing
local sightDot=Instance.new("Frame"); sightDot.AnchorPoint=Vector2.new(.5,.5)
sightDot.Position=UDim2.fromScale(.5,.5); sightDot.Size=UDim2.fromOffset(3,3)
sightDot.BackgroundColor3=Color3.fromRGB(255,77,68); sightDot.BorderSizePixel=0; sightDot.Parent=aimSight
local dotCorner=Instance.new("UICorner"); dotCorner.CornerRadius=UDim.new(1,0); dotCorner.Parent=sightDot
local dotGlow=Instance.new("UIStroke"); dotGlow.Color=Color3.fromRGB(255,165,132); dotGlow.Thickness=5; dotGlow.Transparency=.65; dotGlow.Parent=sightDot
-- ADS_VIGNETTE_V2: the weapon sight replaces the hip crosshair.
local vignette={}
local function shade(name,pos,size,rotation)
 local f=Instance.new("Frame"); f.Name=name; f.Position=pos; f.Size=size; f.Rotation=rotation or 0
 f.BackgroundColor3=Color3.fromRGB(2,5,8); f.BackgroundTransparency=1; f.BorderSizePixel=0; f.Parent=aimSight
 local g=Instance.new("UIGradient"); g.Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,.18),NumberSequenceKeypoint.new(1,1)}); g.Rotation=rotation or 0; g.Parent=f
 table.insert(vignette,f)
end
shade("TopShade",UDim2.fromScale(0,0),UDim2.fromScale(1,.34),90)
shade("BottomShade",UDim2.fromScale(0,.66),UDim2.fromScale(1,.34),-90)
shade("LeftShade",UDim2.fromScale(0,.30),UDim2.fromScale(.32,.40),0)
shade("RightShade",UDim2.fromScale(.68,.30),UDim2.fromScale(.32,.40),180)
local adsText=Instance.new("TextLabel"); adsText.Name="SightStatus"; adsText.AnchorPoint=Vector2.new(.5,1); adsText.Position=UDim2.new(.5,0,.5,-34)
adsText.Size=UDim2.fromOffset(150,18); adsText.BackgroundTransparency=1; adsText.Text="◈  OPTIC LINK"; adsText.TextColor3=Color3.fromRGB(82,236,218)
adsText.TextTransparency=.35; adsText.Font=Enum.Font.GothamBold; adsText.TextSize=9; adsText.Parent=aimSight

for i=1,4 do
 local tick=Instance.new("Frame"); tick.AnchorPoint=Vector2.new(.5,.5); tick.BorderSizePixel=0
 tick.BackgroundColor3=Color3.fromRGB(177,247,237); tick.BackgroundTransparency=.12
 if i<=2 then
  tick.Size=UDim2.fromOffset(7,1); tick.Position=UDim2.new(.5,0,.5,(i==1 and -22 or 22))
 else
  tick.Size=UDim2.fromOffset(1,7); tick.Position=UDim2.new(.5,(i==3 and -22 or 22),.5,0)
 end
 tick.Parent=aimSight
end
local function drawAmmo()
 ammoLabel.Text=string.format("%02d  /  %03d%s",ammo,reserve,reloadBusy and "   RECARREGANDO" or "")
end
local function hideCharacterTool(hidden)
 for _,item in ipairs(tool:GetDescendants()) do
  if item:IsA("BasePart") then item.LocalTransparencyModifier=hidden and 1 or 0 end
 end
end
local function clearViewModel()
 if renderConnection then renderConnection:Disconnect(); renderConnection=nil end
 if viewModel then viewModel:Destroy(); viewModel=nil end
 windGui.Enabled=false
 aimSight.Enabled=false
 if baseFieldOfView and workspace.CurrentCamera then
  workspace.CurrentCamera.FieldOfView=baseFieldOfView
 end
 baseFieldOfView=nil
 hideCharacterTool(false)
end
local cleanedUp=false
local function cleanupWeaponClient()
 if cleanedUp then return end
 cleanedUp=true
 equipped=false
 firing=false
 aiming=false
 player:SetAttribute("IsAiming",false)
 clearViewModel()
 for _,screenGui in ipairs({gui,windGui,aimSight}) do
  if screenGui and screenGui.Parent and screenGui:GetAttribute("WeaponClientOwner")==guiOwner then
   screenGui:Destroy()
  end
 end
end
local function toolIsStillOwned()
 local backpack=player:FindFirstChildOfClass("Backpack")
 return tool.Parent==backpack or tool.Parent==player.Character
end
local function setViewCFrame(cf)
 if not viewModel then return end
 if viewModel:IsA("Model") then viewModel:PivotTo(cf) else viewModel.CFrame=cf end
end
local function makeViewModel()
 clearViewModel()
 local camera=workspace.CurrentCamera
 local handle=tool:FindFirstChild("Handle")
 if not camera or not handle or not handle:IsA("BasePart") then return end
 local weaponId=tool:GetAttribute("WeaponId")
 -- ACS_MOTION_V1: poses adapted from the ACS 2.0.1 MP5 equip, idle and sprint motion.
 local poseConfig
 if weaponId=="AegisRifle" then
  poseConfig={
   hipPos=Vector3.new(1.05,-.27,-2.45),
   sprintPos=Vector3.new(1.25,-.65,-2.30),
   aimPos=Vector3.new(.01,-.43,-2.35),
   equipPos=Vector3.new(1.32,-1.20,-1.75),
   hipAngles=Vector3.new(-3,101,-5),
   sprintAngles=Vector3.new(-17,110,-13),
   aimAngles=Vector3.new(0,90,0),
   equipAngles=Vector3.new(42,118,24),
  }
 else
  poseConfig={
   hipPos=Vector3.new(.62,-.62,-1.05),
   sprintPos=Vector3.new(.78,-.88,-.72),
   aimPos=Vector3.new(-.054,-.64,-1.10),
   equipPos=Vector3.new(.90,-1.45,-.25),
   hipAngles=Vector3.new(-2,0,-3),
   sprintAngles=Vector3.new(15,-22,12),
   aimAngles=Vector3.new(0,0,0),
   equipAngles=Vector3.new(58,-25,20),
  }
 end
 local visualFolder=ReplicatedStorage:FindFirstChild("WeaponViewmodels")
 local visual=visualFolder and visualFolder:FindFirstChild(weaponId)
 if visual and visual:IsA("Model") then
  viewModel=visual:Clone()
  viewModel.Name="FirstPersonWeapon"
  for _,item in ipairs(viewModel:GetDescendants()) do
   if item:IsA("BasePart") then
    item.Anchored=true; item.CanCollide=false; item.CanTouch=false; item.CanQuery=false
    item.CastShadow=false
   elseif item:IsA("BaseScript") or item:IsA("Constraint") or item:IsA("JointInstance") then
    item:Destroy()
   end
  end
 else
  viewModel=handle:Clone()
  viewModel.Name="FirstPersonWeapon"
  for _,item in ipairs(viewModel:GetDescendants()) do item:Destroy() end
  viewModel.Anchored=true; viewModel.CanCollide=false; viewModel.CanTouch=false
  viewModel.CanQuery=false; viewModel.CastShadow=false; viewModel.Massless=true
  viewModel.Size=handle.Size*(tool:GetAttribute("ViewScale") or 2.35)
 end
 -- REMOVE_PHYSICAL_SIGHT_DOT: use only the digital reticle during ADS.
 if viewModel:IsA("Model") then
  local physicalDot=viewModel:FindFirstChild("SightDot",true)
  if physicalDot then physicalDot:Destroy() end
 end
 viewModel.Parent=camera
 -- OPTIC_FOCUS_MODE: only the holographic sight remains during ADS.
 table.clear(opticHiddenParts)
 if viewModel:IsA("Model") then
  local sightNames={SightBase=true,SightLeft=true,SightRight=true,SightTop=true,SightGlass=true}
  for _,piece in ipairs(viewModel:GetDescendants()) do
   if piece:IsA("BasePart") and not sightNames[piece.Name] then
    table.insert(opticHiddenParts,piece)
   end
  end
 end
 if viewModel:IsA("Model") then
  animatedBolt=viewModel:FindFirstChild("ChargingHandle",true) or viewModel:FindFirstChild("Bolt",true)
  animatedMagazine=viewModel:FindFirstChild("Magazine",true) or viewModel:FindFirstChild("Mag",true)
  local pivot=viewModel:GetPivot()
  if animatedBolt and animatedBolt:IsA("BasePart") then boltLocal=pivot:ToObjectSpace(animatedBolt.CFrame) end
  if animatedMagazine and animatedMagazine:IsA("BasePart") then magLocal=pivot:ToObjectSpace(animatedMagazine.CFrame) end
 end
 hideCharacterTool(true)
 recoil=0; strideTime=0; equipStarted=os.clock(); baseFieldOfView=camera.FieldOfView
 renderConnection=RunService.RenderStepped:Connect(function(dt)
  local currentCamera=workspace.CurrentCamera
  if not equipped or not viewModel or not currentCamera then return end
  -- Respect a future perspective toggle; until then, follow the real camera mode.
  local viewSetting=player:GetAttribute("FirstPersonView")
  local head=player.Character and player.Character:FindFirstChild("Head")
  local cameraIsFirstPerson=head and (currentCamera.CFrame.Position-head.Position).Magnitude<1.35 or false
  local inFirstPerson=viewSetting==nil and (player.CameraMode==Enum.CameraMode.LockFirstPerson or cameraIsFirstPerson) or viewSetting==true
  if not inFirstPerson then
   if viewModel.Parent then viewModel.Parent=nil end
   hideCharacterTool(false)
   aimSight.Enabled=false
   windGui.Enabled=false
   aiming=false
   player:SetAttribute("IsAiming",false)
   return
  elseif viewModel.Parent~=currentCamera then
   viewModel.Parent=currentCamera
   hideCharacterTool(true)
  end
  local character=player.Character
  local humanoid=character and character:FindFirstChildOfClass("Humanoid")
  local moving=humanoid and humanoid.MoveDirection.Magnitude>.06 or false
  local running=moving and humanoid.WalkSpeed>=20 and player:GetAttribute("InArena")==true
  local active=player:GetAttribute("InArena")==true
  recoil=math.max(0,recoil-dt*3.5)
  if running then aiming=false; player:SetAttribute("IsAiming",false) end
  local equipT=math.clamp((os.clock()-equipStarted)/.62,0,1)
  local targetAim=aiming and not running and equipT>.82 and 1 or 0
  aimAlpha+=(targetAim-aimAlpha)*math.clamp(dt*12,0,1)
  aimSight.Enabled=active and aimAlpha>.12
  for _,piece in ipairs(opticHiddenParts) do
   if piece and piece.Parent then piece.LocalTransparencyModifier=0 end
  end
  ringStroke.Transparency=.88-aimAlpha*.20
  for _,shadeFrame in ipairs(vignette) do shadeFrame.BackgroundTransparency=1-aimAlpha*.48 end
  adsText.TextTransparency=1-aimAlpha*.72
  local smooth=1-math.exp(-dt*10)
  runBlend+=( (running and 1 or 0)-runBlend)*smooth
  moveBlend+=( (moving and 1 or 0)-moveBlend)*(1-math.exp(-dt*8))
  local speedScale=.35+moveBlend*.65+runBlend*.48
  strideTime+=dt*(2.2+8.4*speedScale)
  local phase=strideTime
  local mouseDelta=UserInputService:GetMouseDelta()
  local targetSwayX=math.clamp(-mouseDelta.X*.0017,-.055,.055)
  local targetSwayY=math.clamp(-mouseDelta.Y*.0013,-.045,.045)
  swayX+=(targetSwayX-swayX)*(1-math.exp(-dt*14))
  swayY+=(targetSwayY-swayY)*(1-math.exp(-dt*14))
  local aimDamp=1-aimAlpha*.82
  local walkAmp=moveBlend*(.026+runBlend*.035)*aimDamp
  local bobX=math.sin(phase)*walkAmp
  local bobY=(math.cos(phase*2)*.012-math.abs(math.sin(phase))*.010)*moveBlend*(1+runBlend*.7)*aimDamp
  local bobZ=math.sin(phase*2+.65)*.012*moveBlend*runBlend
  local stepKick=math.max(0,math.sin(phase*2))*runBlend
  local roll=math.sin(phase)*(.8+runBlend*2.4)*moveBlend*aimDamp+swayX*25
  local pitch=math.cos(phase*2)*(.45+runBlend*1.05)*moveBlend*aimDamp+swayY*20-stepKick*.65
  local yaw=math.sin(phase+.8)*(.28+runBlend*.75)*moveBlend*aimDamp
  local equipEase=1-(1-equipT)^3+math.sin(equipT*math.pi)*.06
  local reloadWave=math.sin(math.clamp(reloadMotion,0,1)*math.pi)
  local carriedPos=poseConfig.hipPos:Lerp(poseConfig.sprintPos,runBlend)
  local stagedPos=poseConfig.equipPos:Lerp(carriedPos,equipEase)
  local finalPos=stagedPos:Lerp(poseConfig.aimPos,aimAlpha)
   +Vector3.new(bobX+swayX-.10*reloadWave,bobY+swayY-.04*reloadWave,bobZ+recoil*.08+.08*reloadWave)
  local carriedAngles=poseConfig.hipAngles:Lerp(poseConfig.sprintAngles,runBlend)
  local stagedAngles=poseConfig.equipAngles:Lerp(carriedAngles,equipEase)
  local finalAngles=stagedAngles:Lerp(poseConfig.aimAngles,aimAlpha)
   +Vector3.new(-8*reloadWave,-18*reloadWave,-20*reloadWave)
  local pose=CFrame.new(finalPos)
   *CFrame.Angles(
    math.rad(finalAngles.X-recoil*8+pitch),
    math.rad(finalAngles.Y+yaw),
    math.rad(finalAngles.Z+roll)
   )
  setViewCFrame(currentCamera.CFrame*pose)
  firePulse=math.max(0,firePulse-dt*15)
  reloadMotion=math.max(0,reloadMotion-dt/math.max(reloadTime,.1))
  if viewModel and viewModel:IsA("Model") then
   local vp=viewModel:GetPivot()
   if animatedBolt and boltLocal then
    local boltKick=weaponId=="Blaster" and CFrame.new(0,0,firePulse*.14) or CFrame.new(-firePulse*.18,0,0)
    animatedBolt.CFrame=vp*boltLocal*boltKick
   end
   if animatedMagazine and magLocal then
    local t=reloadMotion
    local drop=math.sin(t*math.pi)*.52
    local twist=math.sin(t*math.pi)*math.rad(18)
    animatedMagazine.CFrame=vp*magLocal*CFrame.new(0,-drop,0)*CFrame.Angles(0,0,twist)
   end
  end
  if baseFieldOfView then
   local targetFov=baseFieldOfView+(running and 7 or moving and 1.5 or 0)-(aimAlpha*15)
   currentCamera.FieldOfView+=(targetFov-currentCamera.FieldOfView)*math.clamp(dt*5,0,1)
  end
  windGui.Enabled=running and active
  if windGui.Enabled then
   for i,line in ipairs(windLines) do
    local fromRight=i%2==0
    local progress=(strideTime*1.35+i*.23)%1
    local edge=fromRight and 1 or 0
    local offset=(fromRight and -1 or 1)*progress*150
    line.Position=UDim2.new(edge,offset,line.Position.Y.Scale,0)
    line.BackgroundTransparency=.48+progress*.30
   end
  end
 end)
end
local function requestReload()
 if reloadBusy or ammo>=magSize or reserve<=0 then return end
 reloadBusy=true
 reloadMotion=1
 drawAmmo()
 reloadRequest:FireServer()
 task.delay(reloadTime+.35,function() reloadBusy=false; drawAmmo() end)
end
ammoUpdate.OnClientEvent:Connect(function(mag,spare,isReloading)
 ammo=mag
 reserve=spare
 reloadBusy=isReloading==true
 drawAmmo()
end)
UserInputService.InputBegan:Connect(function(input,processed)
 if processed then return end
 if input.KeyCode==Enum.KeyCode.R and equipped then requestReload() end
 if input.UserInputType==Enum.UserInputType.MouseButton2 and equipped then aiming=true; player:SetAttribute("IsAiming",true) end
end)
UserInputService.InputEnded:Connect(function(input)
 if input.UserInputType==Enum.UserInputType.MouseButton2 then aiming=false; player:SetAttribute("IsAiming",false) end
end)
tool.Equipped:Connect(function()
 equipped=true
 makeViewModel()
end)
tool.Unequipped:Connect(function()
 equipped=false
 firing=false
 aiming=false
 player:SetAttribute("IsAiming",false)
 aimAlpha=0
 clearViewModel()
end)
local function shootOnce()
 if not ready or not equipped or reloadBusy then return end
 if ammo<=0 then requestReload(); return end
 ready=false
 recoil=math.min(recoil+.72,2)
 firePulse=1
 local camera=workspace.CurrentCamera
 if camera then
  fire:FireServer(camera.CFrame.Position+camera.CFrame.LookVector*220)
 end
 task.delay(fireInterval,function() ready=true end)
end
tool.Activated:Connect(function()
 if firing then return end
 firing=true
 task.spawn(function()
  while firing and equipped do
   shootOnce()
   task.wait(fireInterval)
  end
 end)
end)
tool.Deactivated:Connect(function() firing=false end)
tool.Destroying:Connect(cleanupWeaponClient)
tool.AncestryChanged:Connect(function()
 task.defer(function()
  if cleanedUp then return end
  if not toolIsStillOwned() then cleanupWeaponClient() end
 end)
end)
drawAmmo()
