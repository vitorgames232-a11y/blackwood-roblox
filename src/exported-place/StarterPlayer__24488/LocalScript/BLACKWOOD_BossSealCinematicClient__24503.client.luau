local Players=game:GetService("Players")
local TweenService=game:GetService("TweenService")
local RunService=game:GetService("RunService")
local Lighting=game:GetService("Lighting")

local player=Players.LocalPlayer
local seal=workspace:WaitForChild("ZombieModeMap"):WaitForChild("RuralFarm"):WaitForChild("Cemiterio"):WaitForChild("BLACKWOOD_BossSealVFX")
local root=seal:WaitForChild("SealRoot")
local binding="BLACKWOOD_BossSealShake"
local playing=false

local function playCinematic()
 if playing or player:GetAttribute("InArena")~=true then return end
 local character=player.Character
 local hrp=character and character:FindFirstChild("HumanoidRootPart")
 if not hrp then return end
 local distance=(hrp.Position-root.Position).Magnitude
 if distance>210 then return end
 playing=true
 local strength=math.clamp(1-distance/210,.25,1)

 local gui=Instance.new("ScreenGui")
 gui.Name="BossSealFlash"
 gui.IgnoreGuiInset=true
 gui.DisplayOrder=500
 gui.ResetOnSpawn=false
 local flash=Instance.new("Frame")
 flash.Size=UDim2.fromScale(1,1)
 flash.BorderSizePixel=0
 flash.BackgroundColor3=Color3.fromRGB(185,0,20)
 flash.BackgroundTransparency=.82
 flash.Parent=gui
 gui.Parent=player:WaitForChild("PlayerGui")
 TweenService:Create(flash,TweenInfo.new(1.25,Enum.EasingStyle.Quint),{BackgroundTransparency=1}):Play()

 local grade=Instance.new("ColorCorrectionEffect")
 grade.Name="BLACKWOOD_BossSealGrade"
 grade.TintColor=Color3.fromRGB(255,155,160)
 grade.Contrast=.22*strength
 grade.Saturation=-.08
 grade.Brightness=.035
 grade.Parent=Lighting
 TweenService:Create(grade,TweenInfo.new(1.5,Enum.EasingStyle.Quint),{
  TintColor=Color3.fromRGB(255,255,255),
  Contrast=0,
  Saturation=0,
  Brightness=0,
 }):Play()

 local started=os.clock()
 RunService:BindToRenderStep(binding,Enum.RenderPriority.Camera.Value+35,function()
  local elapsed=os.clock()-started
  if elapsed>1.2 then
   RunService:UnbindFromRenderStep(binding)
   return
  end
  local camera=workspace.CurrentCamera
  if not camera then return end
  local fade=(1-elapsed/1.2)*strength
  local nx=math.noise(elapsed*19,0,0)
  local ny=math.noise(0,elapsed*23,0)
  camera.CFrame=camera.CFrame*CFrame.new(nx*.065*fade,ny*.05*fade,0)*CFrame.Angles(0,0,nx*.008*fade)
 end)

 task.delay(1.65,function()
  RunService:UnbindFromRenderStep(binding)
  if gui then gui:Destroy() end
  if grade then grade:Destroy() end
  playing=false
 end)
end

workspace:GetAttributeChangedSignal("CemeteryBossGateOpen"):Connect(function()
 if workspace:GetAttribute("CemeteryBossGateOpen")==true then
  task.spawn(playCinematic)
 end
end)
