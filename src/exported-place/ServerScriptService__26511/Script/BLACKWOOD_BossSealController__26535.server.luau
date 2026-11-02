local TweenService=game:GetService("TweenService")
local Workspace=game:GetService("Workspace")

local cemetery=Workspace:WaitForChild("ZombieModeMap"):WaitForChild("RuralFarm"):WaitForChild("Cemiterio")
local seal=cemetery:WaitForChild("BLACKWOOD_BossSealVFX")
local root=seal:WaitForChild("SealRoot")
local rune=root:WaitForChild("RuneAttachment"):WaitForChild("PortalCemRune")
local echo=root.RuneAttachment:WaitForChild("RuneAfterimage")
local burst=root:WaitForChild("BurstAttachment")
local sparks=burst:WaitForChild("RitualSparks")
local smoke=burst:WaitForChild("SealSmoke")
local light=root:WaitForChild("SealLight")
local sound=root:FindFirstChild("SealBreakSound")
local closedCF=seal:GetAttribute("ClosedCFrame")
local raisedCF=seal:GetAttribute("RaisedCFrame")
local animationSerial=0
local moveTween
local pulseTween
local beginPulse

local function setGeometryVisible(visible)
 for _,item in ipairs(seal:GetDescendants()) do
  if item:IsA("BasePart") and item~=root then
   local base=tonumber(item:GetAttribute("BaseTransparency")) or 0
   item.Transparency=visible and base or 1
  end
 end
end

local function emitNamed(name,count)
 local emitter=burst:FindFirstChild(name)
 if emitter and emitter:IsA("ParticleEmitter") then emitter:Emit(count) end
end

local function resetSeal()
 animationSerial+=1
 if pulseTween then pulseTween:Cancel(); pulseTween=nil end
 if moveTween then moveTween:Cancel(); moveTween=nil end
 root.CFrame=closedCF
 setGeometryVisible(true)
 rune.Enabled=true; rune.Rate=2
 echo.Enabled=true; echo.Rate=.65
 sparks.Enabled=true; sparks.Rate=6
 smoke.Enabled=true; smoke.Rate=2
 light.Enabled=true; light.Brightness=3.4; light.Range=18
 seal:SetAttribute("State","Sealed")
 beginPulse(3.4,5.2)
end

local function openSeal()
 if seal:GetAttribute("State")=="Breaking" or seal:GetAttribute("State")=="Raised" then return end
 if pulseTween then pulseTween:Cancel(); pulseTween=nil end
 animationSerial+=1
 local serial=animationSerial
 seal:SetAttribute("State","Breaking")
 rune.Rate=7
 echo.Rate=2
 sparks.Rate=28
 smoke.Rate=8
 light.Brightness=9
 light.Range=27
 rune:Emit(8); echo:Emit(4); sparks:Emit(45)
 task.wait(.55)
 if serial~=animationSerial then return end
 emitNamed("SealShockwave",3)
 emitNamed("SealFragments",42)
 sparks:Emit(70)
 if sound then sound:Play() end
 local flash=Instance.new("Part")
 flash.Name="BossSealFlash"
 flash.Shape=Enum.PartType.Ball
 flash.Size=Vector3.new(2,2,2)
 flash.CFrame=root.CFrame
 flash.Anchored=true
 flash.CanCollide=false
 flash.CanTouch=false
 flash.CanQuery=false
 flash.CastShadow=false
 flash.Material=Enum.Material.Neon
 flash.Color=Color3.fromRGB(255,42,50)
 flash.Transparency=.08
 flash.Parent=Workspace
 TweenService:Create(flash,TweenInfo.new(.7,Enum.EasingStyle.Quint,Enum.EasingDirection.Out),{Size=Vector3.new(32,32,32),Transparency=1}):Play()
 game:GetService("Debris"):AddItem(flash,.8)

 local value=Instance.new("CFrameValue")
 value.Value=root.CFrame
 local connection=value:GetPropertyChangedSignal("Value"):Connect(function()
  if serial==animationSerial then root.CFrame=value.Value end
 end)
 moveTween=TweenService:Create(value,TweenInfo.new(2.45,Enum.EasingStyle.Quint,Enum.EasingDirection.Out),{Value=raisedCF})
 moveTween:Play()
 moveTween.Completed:Wait()
 connection:Disconnect()
 value:Destroy()
 if serial~=animationSerial then return end
 root.CFrame=raisedCF
 moveTween=nil
 rune.Rate=1.15
 echo.Rate=.35
 sparks.Rate=3
 smoke.Rate=.8
 light.Brightness=2.5
 light.Range=22
 seal:SetAttribute("State","Raised")
 beginPulse(2.5,3.8)
end

beginPulse=function(low,high)
 if pulseTween then pulseTween:Cancel() end
 light.Brightness=low
 pulseTween=TweenService:Create(light,TweenInfo.new(1.4,Enum.EasingStyle.Sine,Enum.EasingDirection.InOut,-1,true),{Brightness=high})
 pulseTween:Play()
end
beginPulse(3.4,5.2)

Workspace:GetAttributeChangedSignal("CemeteryBossGateOpen"):Connect(function()
 if Workspace:GetAttribute("CemeteryBossGateOpen")==true then
  task.spawn(openSeal)
 else
  resetSeal()
 end
end)

if Workspace:GetAttribute("CemeteryBossGateOpen")==true then
 root.CFrame=raisedCF
 rune.Rate=1.15; echo.Rate=.35; sparks.Rate=3; smoke.Rate=.8
 light.Brightness=2.5; light.Range=22
 seal:SetAttribute("State","Raised")
 beginPulse(2.5,3.8)
else
 resetSeal()
end
