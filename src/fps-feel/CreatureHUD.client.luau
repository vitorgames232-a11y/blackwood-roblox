local Players=game:GetService("Players")
local ReplicatedStorage=game:GetService("ReplicatedStorage")
local UserInputService=game:GetService("UserInputService")
local RunService=game:GetService("RunService")
local TweenService=game:GetService("TweenService")
local player=Players.LocalPlayer
local statusRemote=ReplicatedStorage:WaitForChild("CreatureGameRemotes"):WaitForChild("StatusUpdate")
local gui=Instance.new("ScreenGui")
gui.Name="CreatureHUD"
gui.ResetOnSpawn=false
gui.IgnoreGuiInset=true
gui.Parent=player:WaitForChild("PlayerGui")
-- Visual presentation moved to BLACKWOOD_CombatHUD; sprint/stamina logic remains active here.
gui.Enabled=false
player:GetAttributeChangedSignal("InArena"):Connect(function()
 gui.Enabled=false
end)

local function make(class,parent,properties)
 local object=Instance.new(class)
 for key,value in pairs(properties) do object[key]=value end
 object.Parent=parent
 return object
end

local wavePanel=make("Frame",gui,{
 Name="WavePanel",AnchorPoint=Vector2.new(.5,0),Position=UDim2.new(.5,0,0,22),
 Size=UDim2.fromOffset(360,68),BackgroundColor3=Color3.fromRGB(10,15,23),
 BackgroundTransparency=.06,BorderSizePixel=0,Visible=false
})
make("UICorner",wavePanel,{CornerRadius=UDim.new(0,12)})
make("UIStroke",wavePanel,{Color=Color3.fromRGB(71,91,110),Transparency=.24,Thickness=1})
make("UIGradient",wavePanel,{Color=ColorSequence.new(Color3.fromRGB(20,30,42),Color3.fromRGB(9,14,22)),Rotation=90})
make("Frame",wavePanel,{
 Name="Accent",Position=UDim2.new(0,0,0,13),Size=UDim2.new(0,3,1,-26),
 BackgroundColor3=Color3.fromRGB(230,91,73),BorderSizePixel=0
})
make("TextLabel",wavePanel,{
 Name="SectionTitle",BackgroundTransparency=1,Position=UDim2.new(0,18,0,8),
 Size=UDim2.new(1,-36,0,14),Text="ZONA DE CONTENÇÃO     /     STATUS DA MISSÃO",
 TextColor3=Color3.fromRGB(132,153,170),Font=Enum.Font.GothamBold,TextSize=9,
 TextXAlignment=Enum.TextXAlignment.Left
})
local waveLabel=make("TextLabel",wavePanel,{
 Name="Status",BackgroundTransparency=1,Position=UDim2.new(0,18,0,25),
 Size=UDim2.new(1,-36,0,30),Text="ONDA  01      •      ELIMINAÇÕES  000",
 TextColor3=Color3.fromRGB(239,245,250),Font=Enum.Font.GothamBold,TextSize=15,
 TextXAlignment=Enum.TextXAlignment.Left
})
statusRemote.OnClientEvent:Connect(function(wave,kills)
 waveLabel.Text=string.format("ONDA  %02d      •      ELIMINAÇÕES  %03d",wave,kills)
end)

local panel=make("Frame",gui,{
 Name="PlayerBars",AnchorPoint=Vector2.new(.5,1),Position=UDim2.new(.5,0,1,-24),
 Size=UDim2.new(.92,0,0,104),BackgroundColor3=Color3.fromRGB(10,15,23),
 BackgroundTransparency=.035,BorderSizePixel=0
})
make("UISizeConstraint",panel,{MinSize=Vector2.new(320,104),MaxSize=Vector2.new(460,104)})
make("UICorner",panel,{CornerRadius=UDim.new(0,14)})
make("UIStroke",panel,{Color=Color3.fromRGB(69,88,106),Transparency=.2,Thickness=1})
make("UIGradient",panel,{Color=ColorSequence.new(Color3.fromRGB(23,31,42),Color3.fromRGB(9,13,20)),Rotation=90})
make("Frame",panel,{
 Name="TopAccent",Position=UDim2.new(0,15,0,0),Size=UDim2.new(1,-30,0,2),
 BackgroundColor3=Color3.fromRGB(75,195,185),BorderSizePixel=0
})

local function statCard(xScale,iconText,titleText,color)
 local card=make("Frame",panel,{
  BackgroundTransparency=1,Position=UDim2.new(xScale,0,0,13),
  Size=UDim2.new(.47,0,1,-26)
 })
 local icon=make("Frame",card,{
  Name="Icon",Position=UDim2.new(0,0,0,1),Size=UDim2.fromOffset(34,34),
  BackgroundColor3=color,BackgroundTransparency=.83,BorderSizePixel=0
 })
 make("UICorner",icon,{CornerRadius=UDim.new(0,9)})
 make("UIStroke",icon,{Color=color,Transparency=.55,Thickness=1})
 make("TextLabel",icon,{
  BackgroundTransparency=1,Size=UDim2.fromScale(1,1),Text=iconText,
  TextColor3=color,Font=Enum.Font.GothamBold,TextSize=14
 })
 make("TextLabel",card,{
  Name="Title",BackgroundTransparency=1,Position=UDim2.new(0,45,0,0),
  Size=UDim2.new(1,-45,0,14),Text=titleText,
  TextColor3=Color3.fromRGB(168,184,198),Font=Enum.Font.GothamBold,TextSize=10,
  TextXAlignment=Enum.TextXAlignment.Left
 })
 local value=make("TextLabel",card,{
  Name="Value",BackgroundTransparency=1,Position=UDim2.new(0,45,0,15),
  Size=UDim2.new(1,-45,0,19),Text="100 / 100",
  TextColor3=Color3.fromRGB(241,246,250),Font=Enum.Font.GothamSemibold,TextSize=14,
  TextXAlignment=Enum.TextXAlignment.Left
 })
 local track=make("Frame",card,{
  Name="Track",Position=UDim2.new(0,45,0,42),Size=UDim2.new(1,-45,0,9),
  BackgroundColor3=Color3.fromRGB(39,49,61),BorderSizePixel=0
 })
 make("UICorner",track,{CornerRadius=UDim.new(1,0)})
 local fill=make("Frame",track,{
  Name="Fill",Size=UDim2.fromScale(1,1),BackgroundColor3=color,BorderSizePixel=0
 })
 make("UICorner",fill,{CornerRadius=UDim.new(1,0)})
 make("UIGradient",fill,{Color=ColorSequence.new(color,color:Lerp(Color3.new(1,1,1),.2)),Rotation=0})
 return fill,value
end

local healthFill,healthValue=statCard(0,"+","VIDA",Color3.fromRGB(239,91,83))
local staminaFill,staminaValue=statCard(.53,"E","ESTAMINA",Color3.fromRGB(64,205,190))
make("Frame",panel,{
 Name="Divider",AnchorPoint=Vector2.new(.5,.5),Position=UDim2.new(.5,0,.5,0),
 Size=UDim2.new(0,1,0,46),BackgroundColor3=Color3.fromRGB(80,97,111),
 BackgroundTransparency=.48,BorderSizePixel=0
})

local runHint=make("TextLabel",gui,{
 Name="SprintHint",AnchorPoint=Vector2.new(.5,1),Position=UDim2.new(.5,0,1,-136),
 Size=UDim2.fromOffset(210,14),BackgroundTransparency=1,
 Text="SEGURE  [ SHIFT ]  PARA CORRER",TextColor3=Color3.fromRGB(145,164,179),
 Font=Enum.Font.GothamMedium,TextSize=9
})
local touchSprint
if UserInputService.TouchEnabled then
 touchSprint=make("TextButton",gui,{
  Name="SprintTouchButton",AnchorPoint=Vector2.new(1,1),Position=UDim2.new(1,-20,1,-146),
  Size=UDim2.fromOffset(106,46),BackgroundColor3=Color3.fromRGB(16,29,37),
  Text="CORRER",TextColor3=Color3.fromRGB(221,244,242),Font=Enum.Font.GothamBold,
  TextSize=12,AutoButtonColor=true
 })
 make("UICorner",touchSprint,{CornerRadius=UDim.new(0,11)})
 make("UIStroke",touchSprint,{Color=Color3.fromRGB(64,205,190),Transparency=.32,Thickness=1})
end

local MAX_STAMINA=100
local stamina=MAX_STAMINA
local BASE_WALK_SPEED=16
local BASE_RUN_SPEED=26
local SPEED_BONUS_PER_TIER=.08
local DRAIN_PER_SECOND=10 -- 10 seconds at base stamina; upgrades retain their existing multiplier.
local REGEN_PER_SECOND=20
local EXHAUSTED_RECOVERY_THRESHOLD=25
local shiftHeld=false
local touchWantsRun=false
local gamepadWantsRun=false
local sprintExhausted=false
local lastPublishedSprint
local lastPublishedStamina=-1
local humanoid
local healthConnection
local maxHealthConnection
local function getMovementSpeeds()
 local speedTier=math.max(0,player:GetAttribute("SpeedTier") or 0)
 local multiplier=1+speedTier*SPEED_BONUS_PER_TIER
 return BASE_WALK_SPEED*multiplier,BASE_RUN_SPEED*multiplier
end
local function refreshWalkSpeed()
 if not humanoid then return end
 if player:GetAttribute("InArena")~=true then
  humanoid.WalkSpeed=0
  return
 end
 if player:GetAttribute("Downed")==true then
  humanoid.WalkSpeed=2.5
  return
 end
 local walkSpeed=getMovementSpeeds()
 humanoid.WalkSpeed=walkSpeed
end
player:GetAttributeChangedSignal("InArena"):Connect(function()
 shiftHeld=false
 touchWantsRun=false
 sprintExhausted=false
 player:SetAttribute("BW_Sprinting",false)
 refreshWalkSpeed()
end)
player:GetAttributeChangedSignal("SpeedTier"):Connect(refreshWalkSpeed)
player:GetAttributeChangedSignal("Downed"):Connect(function()
 shiftHeld=false
 touchWantsRun=false
 sprintExhausted=false
 player:SetAttribute("BW_Sprinting",false)
 refreshWalkSpeed()
end)
local function updateHealth()
 if not humanoid then return end
 local maxHealth=math.max(humanoid.MaxHealth,1)
 local current=math.clamp(humanoid.Health,0,maxHealth)
 TweenService:Create(healthFill,TweenInfo.new(.16,Enum.EasingStyle.Quad,Enum.EasingDirection.Out),{
  Size=UDim2.fromScale(current/maxHealth,1)
 }):Play()
 healthValue.Text=string.format("%d / %d",math.ceil(current),math.ceil(maxHealth))
 healthFill.BackgroundColor3=current/maxHealth<=.25 and Color3.fromRGB(255,111,74) or Color3.fromRGB(239,91,83)
end
local function bindCharacter(character)
 if healthConnection then healthConnection:Disconnect(); healthConnection=nil end
 if maxHealthConnection then maxHealthConnection:Disconnect(); maxHealthConnection=nil end
 humanoid=character:WaitForChild("Humanoid")
 stamina=MAX_STAMINA
 sprintExhausted=false
 gamepadWantsRun=false
 touchWantsRun=false
 refreshWalkSpeed()
 updateHealth()
 healthConnection=humanoid.HealthChanged:Connect(updateHealth)
 maxHealthConnection=humanoid:GetPropertyChangedSignal("MaxHealth"):Connect(updateHealth)
end
if player.Character then task.spawn(bindCharacter,player.Character) end
player.CharacterAdded:Connect(bindCharacter)

local function wantsToRun()
 local keyboardWantsRun=UserInputService:IsKeyDown(Enum.KeyCode.LeftShift)
  or UserInputService:IsKeyDown(Enum.KeyCode.RightShift)
 return keyboardWantsRun or touchWantsRun or gamepadWantsRun
end
local movementGui=Instance.new("ScreenGui")
movementGui.Name="BLACKWOOD_MovementControls"
movementGui.ResetOnSpawn=false
movementGui.DisplayOrder=60
movementGui.Parent=player.PlayerGui
if touchSprint then
 touchSprint.Parent=movementGui
 touchSprint.AnchorPoint=Vector2.new(0,1)
 touchSprint.Position=UDim2.new(0,24,1,-205)
 touchSprint.BackgroundColor3=Color3.fromRGB(28,25,23)
 touchSprint.UIStroke.Color=Color3.fromRGB(130,35,40)
end
UserInputService.InputBegan:Connect(function(input,processed)
 if not processed and input.KeyCode==Enum.KeyCode.ButtonL3 then
  gamepadWantsRun=not gamepadWantsRun
 end
end)
UserInputService.WindowFocusReleased:Connect(function()
 gamepadWantsRun=false
 touchWantsRun=false
 shiftHeld=false
end)
if touchSprint then
 touchSprint.Activated:Connect(function()
  touchWantsRun=not touchWantsRun
  touchSprint.Text=touchWantsRun and "PARAR" or "CORRER"
 end)
end
UserInputService.InputBegan:Connect(function(input,processed)
 if not processed and (input.KeyCode==Enum.KeyCode.LeftShift or input.KeyCode==Enum.KeyCode.RightShift) then
  shiftHeld=true
  if stamina>=EXHAUSTED_RECOVERY_THRESHOLD then sprintExhausted=false end
 end
end)
UserInputService.InputEnded:Connect(function(input)
 if input.KeyCode==Enum.KeyCode.LeftShift or input.KeyCode==Enum.KeyCode.RightShift then
  shiftHeld=false
 end
end)
local function publishMovementState(sprinting)
 player:SetAttribute("BW_SprintExhausted",sprintExhausted)
 if lastPublishedSprint~=sprinting then
  lastPublishedSprint=sprinting
  player:SetAttribute("BW_Sprinting",sprinting)
 end
 local rounded=math.clamp(math.floor(stamina+.5),0,MAX_STAMINA)
 if rounded~=lastPublishedStamina then
  lastPublishedStamina=rounded
  player:SetAttribute("BW_Stamina",rounded)
 end
end

RunService.Heartbeat:Connect(function(dt)
 if not humanoid or not humanoid.Parent then return end
 if touchSprint then
  touchSprint.Visible=player:GetAttribute("InArena")==true and player:GetAttribute("Downed")~=true
   and player:GetAttribute("HobgoblinShopOpen")~=true and player:GetAttribute("BW_BossCinematicActive")~=true
 end
 if player:GetAttribute("InArena")~=true then
  gamepadWantsRun=false
  humanoid.WalkSpeed=0
  publishMovementState(false)
  return
 end
 if player:GetAttribute("Downed")==true then
  shiftHeld=false
  touchWantsRun=false
  sprintExhausted=false
  humanoid.WalkSpeed=2.5
  stamina=math.min(MAX_STAMINA,stamina+REGEN_PER_SECOND*dt)
  staminaFill.Size=UDim2.fromScale(stamina/MAX_STAMINA,1)
  staminaValue.Text=string.format("%d / %d",math.ceil(stamina),MAX_STAMINA)
  publishMovementState(false)
  return
 end
 if sprintExhausted and not wantsToRun() and stamina>=EXHAUSTED_RECOVERY_THRESHOLD then
  sprintExhausted=false
 end
 local walkSpeed,runSpeed=getMovementSpeeds()
 local moving=humanoid.MoveDirection.Magnitude>.05
 local sprinting=wantsToRun() and moving and not sprintExhausted and stamina>0
  and humanoid.Health>0 and player:GetAttribute("HobgoblinShopOpen")~=true
  and player:GetAttribute("BW_BossCinematicActive")~=true and player:GetAttribute("BW_SettingsOpen")~=true
  and player:GetAttribute("BW_AimRequested")~=true and player:GetAttribute("IsAiming")~=true
 if sprinting then
  stamina=math.max(0,stamina-DRAIN_PER_SECOND*dt)
  if stamina<=.01 then
   stamina=0
   sprintExhausted=true
   sprinting=false
   touchWantsRun=false
   gamepadWantsRun=false
  end
 else
  stamina=math.min(MAX_STAMINA,stamina+REGEN_PER_SECOND*dt)
 end
 local immobilized=player:GetAttribute("HobgoblinShopOpen")==true or player:GetAttribute("BW_BossCinematicActive")==true or player:GetAttribute("BW_SettingsOpen")==true
 local targetSpeed=immobilized and 0 or (sprinting and runSpeed or walkSpeed)
 local speedResponse=sprinting and 9 or 12
 humanoid.WalkSpeed+=(targetSpeed-humanoid.WalkSpeed)*(1-math.exp(-dt*speedResponse))
 staminaFill.Size=UDim2.fromScale(stamina/MAX_STAMINA,1)
 staminaValue.Text=string.format("%d / %d",math.ceil(stamina),MAX_STAMINA)
 staminaFill.BackgroundColor3=stamina<25 and Color3.fromRGB(230,157,76) or Color3.fromRGB(65,202,190)
 publishMovementState(sprinting)
 if touchSprint then
  touchSprint.Text=touchWantsRun and "PARAR" or "CORRER"
  touchSprint.BackgroundColor3=sprinting and Color3.fromRGB(36,76,78) or Color3.fromRGB(17,29,39)
 end
end)

