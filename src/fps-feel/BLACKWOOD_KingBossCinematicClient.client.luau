local Players=game:GetService("Players")
local ReplicatedStorage=game:GetService("ReplicatedStorage")
local TweenService=game:GetService("TweenService")
local RunService=game:GetService("RunService")
local UserInputService=game:GetService("UserInputService")
local Lighting=game:GetService("Lighting")

local player=Players.LocalPlayer
local remote=ReplicatedStorage:WaitForChild("BLACKWOOD_BossCinematic")
local cutsceneSerial=0
local currentTween
local shakeEnd=0
local shakeStrength=0
local shakeFrequency=23

local function aliveRoot()
 local character=player.Character
 local humanoid=character and character:FindFirstChildOfClass("Humanoid")
 local root=character and character:FindFirstChild("HumanoidRootPart")
 if humanoid and humanoid.Health>0 and root then return root,humanoid end
end

local function near(position,maxDistance)
 local root=aliveRoot()
 return root and (root.Position-position).Magnitude<=maxDistance
end

local function makeOverlay()
 local gui=Instance.new("ScreenGui")
 gui.Name="BLACKWOOD_KingBossPresentation"
 gui.IgnoreGuiInset=true
 gui.ResetOnSpawn=false
 gui.DisplayOrder=850
 local top=Instance.new("Frame"); top.Name="TopBar"; top.Size=UDim2.new(1,0,.115,0)
 top.Position=UDim2.fromScale(0,-.12); top.BackgroundColor3=Color3.fromRGB(2,3,5); top.BorderSizePixel=0; top.Parent=gui
 local bottom=top:Clone(); bottom.Name="BottomBar"; bottom.AnchorPoint=Vector2.new(0,1)
 bottom.Position=UDim2.fromScale(0,1.12); bottom.Parent=gui
 local accent=Instance.new("Frame"); accent.Size=UDim2.new(0,4,0,72); accent.AnchorPoint=Vector2.new(0,.5)
 accent.Position=UDim2.new(.065,0,.71,0); accent.BackgroundColor3=Color3.fromRGB(236,24,42); accent.BorderSizePixel=0; accent.Parent=gui
 local title=Instance.new("TextLabel"); title.BackgroundTransparency=1; title.Position=UDim2.new(.078,0,.655,0)
 title.Size=UDim2.new(.58,0,0,46); title.Text="KING ZOMBIE"; title.TextColor3=Color3.fromRGB(245,245,245)
 title.TextTransparency=1; title.Font=Enum.Font.GothamBlack; title.TextSize=34; title.TextXAlignment=Enum.TextXAlignment.Left; title.Parent=gui
 local sub=Instance.new("TextLabel"); sub.BackgroundTransparency=1; sub.Position=UDim2.new(.079,0,.71,0)
 sub.Size=UDim2.new(.58,0,0,24); sub.Text="AMEAÇA DE CONTENÇÃO  //  REI DO CEMITÉRIO"
 sub.TextColor3=Color3.fromRGB(238,42,54); sub.TextTransparency=1; sub.Font=Enum.Font.GothamBold
 sub.TextSize=12; sub.TextXAlignment=Enum.TextXAlignment.Left; sub.Parent=gui
 local skip=Instance.new("TextLabel"); skip.BackgroundTransparency=1; skip.AnchorPoint=Vector2.new(1,1)
 skip.Position=UDim2.new(.96,0,.96,0); skip.Size=UDim2.fromOffset(270,24)
 skip.Text="ESPAÇO / A  PARA PULAR"; skip.TextColor3=Color3.fromRGB(155,164,176)
 skip.TextTransparency=.2; skip.Font=Enum.Font.GothamMedium; skip.TextSize=11
 skip.TextXAlignment=Enum.TextXAlignment.Right; skip.Parent=gui
 gui.Parent=player:WaitForChild("PlayerGui")
 TweenService:Create(top,TweenInfo.new(.42,Enum.EasingStyle.Quint,Enum.EasingDirection.Out),{Position=UDim2.fromScale(0,0)}):Play()
 TweenService:Create(bottom,TweenInfo.new(.42,Enum.EasingStyle.Quint,Enum.EasingDirection.Out),{Position=UDim2.fromScale(0,1)}):Play()
 TweenService:Create(title,TweenInfo.new(.55),{TextTransparency=0}):Play()
 TweenService:Create(sub,TweenInfo.new(.7),{TextTransparency=.04}):Play()
 return gui
end

local function screenFlash(color,transparency,duration)
 local gui=Instance.new("ScreenGui"); gui.Name="BLACKWOOD_BossFlash"; gui.IgnoreGuiInset=true
 gui.DisplayOrder=820; gui.ResetOnSpawn=false
 local frame=Instance.new("Frame"); frame.Size=UDim2.fromScale(1,1); frame.BorderSizePixel=0
 frame.BackgroundColor3=color; frame.BackgroundTransparency=transparency; frame.Parent=gui
 gui.Parent=player:WaitForChild("PlayerGui")
 TweenService:Create(frame,TweenInfo.new(duration,Enum.EasingStyle.Quint,Enum.EasingDirection.Out),{BackgroundTransparency=1}):Play()
 game:GetService("Debris"):AddItem(gui,duration+.1)
end

local function addShake(position,strength,radius,duration)
 local root=aliveRoot()
 if not root then return end
 local distance=(root.Position-position).Magnitude
 if distance>radius then return end
 local attenuation=(1-math.clamp(distance/radius,0,1))*math.clamp(tonumber(player:GetAttribute("BW_CameraShake")) or 1,0,1)
 shakeStrength=math.max(shakeStrength,strength*attenuation)
 shakeEnd=math.max(shakeEnd,os.clock()+duration)
end

RunService:BindToRenderStep("BLACKWOOD_KingBossCameraShake",Enum.RenderPriority.Camera.Value+48,function()
 if os.clock()>=shakeEnd or shakeStrength<=.001 then shakeStrength=0; return end
 local camera=workspace.CurrentCamera
 if not camera or camera.CameraType==Enum.CameraType.Scriptable then return end
 local remaining=math.clamp((shakeEnd-os.clock())/.65,0,1)
 local t=os.clock()*shakeFrequency
 local x=math.noise(t,0,0)*shakeStrength*remaining
 local y=math.noise(0,t*1.13,0)*shakeStrength*remaining
 local roll=math.noise(0,0,t*.83)*shakeStrength*.012*remaining
 camera.CFrame=camera.CFrame*CFrame.new(x*.12,y*.09,0)*CFrame.Angles(0,0,roll)
end)

local function playAwakening(model,payload)
 local bossRoot=model and model:FindFirstChild("HumanoidRootPart")
 local playerRoot,humanoid=aliveRoot()
 if not bossRoot or not playerRoot or player:GetAttribute("InArena")~=true then return end
 if (playerRoot.Position-bossRoot.Position).Magnitude>220 then return end
 cutsceneSerial+=1
 local serial=cutsceneSerial
 local duration=math.clamp(tonumber(payload and payload.duration) or 7.6,5.5,11)
 local camera=workspace.CurrentCamera
 if not camera then return end
 local snapshot={
  cameraType=camera.CameraType,cframe=camera.CFrame,focus=camera.Focus,fov=camera.FieldOfView,
  subject=camera.CameraSubject,mouse=UserInputService.MouseBehavior,icon=UserInputService.MouseIconEnabled,
 }
 local equippedTool
 local character=player.Character
 if character then
  for _,child in ipairs(character:GetChildren()) do
   if child:IsA("Tool") then equippedTool=child; break end
  end
 end
 player:SetAttribute("BW_BossCinematicActive",true)
 humanoid:UnequipTools()
 local gui=makeOverlay()
 local grade=Instance.new("ColorCorrectionEffect"); grade.Name="BLACKWOOD_KingBossGrade"
 grade.TintColor=Color3.fromRGB(255,210,212); grade.Contrast=.18; grade.Saturation=-.18; grade.Brightness=-.025; grade.Parent=Lighting
 local dof=Instance.new("DepthOfFieldEffect"); dof.Name="BLACKWOOD_KingBossDOF"
 dof.FocusDistance=34; dof.InFocusRadius=24; dof.NearIntensity=.05; dof.FarIntensity=.12; dof.Parent=Lighting
 local skipped=false
 local function stop()
  if skipped then return end
  skipped=true; cutsceneSerial+=1
  if currentTween then currentTween:Cancel(); currentTween=nil end
 end
 local input=UserInputService.InputBegan:Connect(function(key,processed)
  if processed then return end
  if key.KeyCode==Enum.KeyCode.Space or key.KeyCode==Enum.KeyCode.Return or key.KeyCode==Enum.KeyCode.ButtonA then stop() end
 end)
 local died=humanoid.Died:Connect(stop)
 camera.CameraType=Enum.CameraType.Scriptable
 UserInputService.MouseBehavior=Enum.MouseBehavior.Default
 UserInputService.MouseIconEnabled=false

 local function targetFrame(offset,lookOffset)
  if not bossRoot.Parent then return camera.CFrame end
  local position=bossRoot.CFrame:PointToWorldSpace(offset)
  local look=bossRoot.CFrame:PointToWorldSpace(lookOffset)
  return CFrame.lookAt(position,look)
 end
 local function tweenCamera(seconds,offset,lookOffset,fov)
  if skipped or serial~=cutsceneSerial then return false end
  currentTween=TweenService:Create(camera,TweenInfo.new(seconds,Enum.EasingStyle.Sine,Enum.EasingDirection.InOut),{
   CFrame=targetFrame(offset,lookOffset),FieldOfView=fov,
  })
  currentTween:Play(); currentTween.Completed:Wait(); currentTween=nil
  return not skipped and serial==cutsceneSerial
 end

 local ok=pcall(function()
  camera.CFrame=targetFrame(Vector3.new(30,12,45),Vector3.new(0,2,0)); camera.FieldOfView=58
  if not tweenCamera(1.35,Vector3.new(20,9,34),Vector3.new(0,2.5,0),54) then return end
  if not tweenCamera(2.15,Vector3.new(-17,7,29),Vector3.new(0,3.2,0),48) then return end
  screenFlash(Color3.fromRGB(160,8,18),.84,.8)
  if not tweenCamera(1.75,Vector3.new(0,6,22),Vector3.new(0,3.8,0),45) then return end
  local remaining=math.max(.25,duration-5.25)
  task.wait(remaining)
 end)
 if serial==cutsceneSerial then cutsceneSerial+=1 end
 input:Disconnect(); died:Disconnect()
 if currentTween then currentTween:Cancel(); currentTween=nil end
 if gui then gui:Destroy() end
 if grade then grade:Destroy() end
 if dof then dof:Destroy() end
 local current=workspace.CurrentCamera
 if current then
  current.CameraType=snapshot.cameraType
  current.CameraSubject=snapshot.subject
  current.CFrame=snapshot.cframe
  current.Focus=snapshot.focus
  current.FieldOfView=snapshot.fov
 end
 player:SetAttribute("BW_BossCinematicActive",false)
 UserInputService.MouseBehavior=snapshot.mouse
 UserInputService.MouseIconEnabled=snapshot.icon
 if equippedTool and equippedTool.Parent==player:FindFirstChildOfClass("Backpack") and humanoid.Parent and humanoid.Health>0 then
  humanoid:EquipTool(equippedTool)
 end
 if not ok then warn("[BLACKWOOD] A apresentação local do chefe foi restaurada após uma interrupção.") end
end

remote.OnClientEvent:Connect(function(cue,model,payload)
 if type(cue)~="string" or not model then return end
 payload=type(payload)=="table" and payload or {}
 if cue=="Awakening" then
  task.spawn(playAwakening,model,payload)
 elseif cue=="Impact" then
  local position=payload.position or (model.PrimaryPart and model.PrimaryPart.Position)
  if position then
   addShake(position,tonumber(payload.strength) or .6,tonumber(payload.radius) or 70,.65)
   screenFlash(Color3.fromRGB(115,4,12),.91,.42)
  end
 elseif cue=="Roar" or cue=="PhaseAwakening" then
  local position=payload.position or (model.PrimaryPart and model.PrimaryPart.Position)
  if position then addShake(position,tonumber(payload.strength) or .72,115,.8) end
  screenFlash(Color3.fromRGB(190,12,26),.86,.7)
 elseif cue=="Charge" then
  local position=payload.position or (model.PrimaryPart and model.PrimaryPart.Position)
  if position then addShake(position,.35,85,.5) end
 elseif cue=="Footstep" then
  if payload.position then addShake(payload.position,tonumber(payload.strength) or .12,55,.24) end
 elseif cue=="Stagger" then
  local position=payload.position or (model.PrimaryPart and model.PrimaryPart.Position)
  if position then addShake(position,.24,65,.35) end
 elseif cue=="Defeated" then
  local position=payload.position or (model.PrimaryPart and model.PrimaryPart.Position)
  if position then addShake(position,.72,110,1) end
  screenFlash(Color3.fromRGB(100,0,10),.84,.9)
 end
end)

