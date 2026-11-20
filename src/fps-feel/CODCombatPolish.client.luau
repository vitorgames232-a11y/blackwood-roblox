local Players=game:GetService("Players")
local RS=game:GetService("ReplicatedStorage")
local RunService=game:GetService("RunService")
local TweenService=game:GetService("TweenService")
local Debris=game:GetService("Debris")
local Lighting=game:GetService("Lighting")
local player=Players.LocalPlayer
local remotes=RS:WaitForChild("CreatureGameRemotes")
local shotFX=remotes:WaitForChild("ShotFX")
local feedback=remotes:WaitForChild("CombatFeedback")
local rng=Random.new()
local recoilPitch,recoilYaw,shake=0,0,0
local streak=0
local streakToken=0

local gui=Instance.new("ScreenGui")
gui.Name="CODCombatPolish"; gui.IgnoreGuiInset=true; gui.ResetOnSpawn=false; gui.DisplayOrder=30
gui.Enabled=player:GetAttribute("InArena")==true; gui.Parent=player:WaitForChild("PlayerGui")
local flash=Instance.new("Frame"); flash.AnchorPoint=Vector2.new(.5,.5); flash.Position=UDim2.fromScale(.5,.5)
flash.Size=UDim2.fromOffset(22,22); flash.BackgroundColor3=Color3.fromRGB(255,225,168); flash.BackgroundTransparency=1
flash.BorderSizePixel=0; flash.Parent=gui
local fc=Instance.new("UICorner"); fc.CornerRadius=UDim.new(1,0); fc.Parent=flash
local fs=Instance.new("UIStroke"); fs.Color=Color3.fromRGB(255,244,218); fs.Thickness=2; fs.Transparency=1; fs.Parent=flash

local streakLabel=Instance.new("TextLabel"); streakLabel.AnchorPoint=Vector2.new(.5,0); streakLabel.Position=UDim2.new(.5,0,.15,0)
streakLabel.Size=UDim2.fromOffset(320,42); streakLabel.BackgroundTransparency=1; streakLabel.TextTransparency=1
streakLabel.Font=Enum.Font.GothamBlack; streakLabel.TextSize=17; streakLabel.TextColor3=Color3.fromRGB(255,205,91)
streakLabel.TextStrokeTransparency=.55; streakLabel.Parent=gui

local mode=Instance.new("TextLabel"); mode.AnchorPoint=Vector2.new(.5,1); mode.Position=UDim2.new(.5,0,1,-92)
mode.Size=UDim2.fromOffset(350,24); mode.BackgroundTransparency=1; mode.Text="V  •  ALTERNAR CÂMERA"
mode.Visible=false -- FPS camera is controlled by ACS.
mode.Font=Enum.Font.GothamBold; mode.TextSize=10; mode.TextColor3=Color3.fromRGB(139,161,177); mode.TextTransparency=.25; mode.Parent=gui

local hitSound=Instance.new("Sound"); hitSound.Name="HitConfirm"; hitSound.SoundId="rbxassetid://79407920582095"
hitSound.Volume=.28; hitSound.PlaybackSpeed=1.35; hitSound.Parent=gui
local killSound=Instance.new("Sound"); killSound.Name="KillConfirm"; killSound.SoundId="rbxassetid://73065624827496"
killSound.Volume=.38; killSound.PlaybackSpeed=.82; killSound.Parent=gui
local shotSound=Instance.new("Sound"); shotSound.Name="LocalWeaponReport"; shotSound.SoundId="rbxassetid://83902660261659"
shotSound.Volume=.18; shotSound.PlaybackSpeed=1.12; shotSound.Parent=gui

local function pulseShot()
 flash.Size=UDim2.fromOffset(12,12); flash.BackgroundTransparency=.68; fs.Transparency=.38
 TweenService:Create(flash,TweenInfo.new(.10,Enum.EasingStyle.Quad),{Size=UDim2.fromOffset(34,34),BackgroundTransparency=1}):Play()
 TweenService:Create(fs,TweenInfo.new(.12),{Transparency=1}):Play()
end

local function casing(camera)
 if not camera then return end
 local p=Instance.new("Part"); p.Name="LocalShell"; p.Shape=Enum.PartType.Cylinder
 p.Size=Vector3.new(.045,.045,.15); p.Material=Enum.Material.Metal; p.Color=Color3.fromRGB(197,147,65)
 p.CanCollide=false; p.CanTouch=false; p.CanQuery=false; p.Massless=false
 p.CFrame=camera.CFrame*CFrame.new(.45,-.26,-.9)*CFrame.Angles(0,0,math.rad(90)); p.Parent=workspace
 p.AssemblyLinearVelocity=camera.CFrame.RightVector*rng:NextNumber(4.5,7)+camera.CFrame.UpVector*rng:NextNumber(2.5,4)+camera.CFrame.LookVector*-1
 p.AssemblyAngularVelocity=Vector3.new(rng:NextNumber(-15,15),rng:NextNumber(-15,15),rng:NextNumber(-15,15))
 Debris:AddItem(p,1.4)
end

shotFX.OnClientEvent:Connect(function(shooterId)
 if shooterId~=player.UserId or player:GetAttribute("InArena")~=true then return end
 if player.Character and player.Character:FindFirstChild("ACS_Client") then return end -- ACS provides its own report/recoil/casings.
 recoilPitch=math.min(recoilPitch+rng:NextNumber(.28,.48),1.5)
 recoilYaw+=rng:NextNumber(-.16,.16); shake=math.min(shake+.11,.35)
 pulseShot(); casing(workspace.CurrentCamera)
 shotSound.PlaybackSpeed=rng:NextNumber(1.04,1.16); shotSound.TimePosition=0; shotSound:Play()
end)

feedback.OnClientEvent:Connect(function(kind,damage,killed)
 if kind~="Hit" then return end
 hitSound.TimePosition=0; hitSound:Play()
 if killed then
  streak+=1; streakToken+=1
  local myToken=streakToken
  killSound.TimePosition=0; killSound:Play()
  local title=streak>=5 and "SEQUÊNCIA DOMINANTE" or streak>=3 and "SEQUÊNCIA DE ELIMINAÇÕES" or "ELIMINAÇÃO CONFIRMADA"
  streakLabel.Text=title.."   //   "..streak
  streakLabel.Position=UDim2.new(.5,0,.15,12); streakLabel.TextTransparency=0
  TweenService:Create(streakLabel,TweenInfo.new(.22,Enum.EasingStyle.Quint),{Position=UDim2.new(.5,0,.15,0)}):Play()
  task.delay(1.6,function()
   if myToken==streakToken then TweenService:Create(streakLabel,TweenInfo.new(.35),{TextTransparency=1}):Play() end
  end)
  task.delay(8,function() if myToken==streakToken then streak=0 end end)
 end
end)

player:GetAttributeChangedSignal("InArena"):Connect(function()
 gui.Enabled=player:GetAttribute("InArena")==true
 if not gui.Enabled then streak=0; streakToken+=1 end
end)

RunService:BindToRenderStep("CODCameraPolish",Enum.RenderPriority.Camera.Value+2,function(dt)
 local camera=workspace.CurrentCamera
 if not camera or camera.CameraType~=Enum.CameraType.Custom or player:GetAttribute("InArena")~=true then return end
 if player.Character and player.Character:FindFirstChild("ACS_Client") then return end
 local recovery=math.clamp(dt*13,0,1)
 recoilPitch+=(0-recoilPitch)*recovery; recoilYaw+=(0-recoilYaw)*recovery; shake+=(0-shake)*math.clamp(dt*18,0,1)
 local sx=rng:NextNumber(-shake,shake)*.0018; local sy=rng:NextNumber(-shake,shake)*.0018
 camera.CFrame=camera.CFrame*CFrame.Angles(math.rad(-recoilPitch)*dt*7+sy,recoilYaw*dt*.08+sx,0)
end)

