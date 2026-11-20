local Players=game:GetService("Players")
local ReplicatedStorage=game:GetService("ReplicatedStorage")
local TweenService=game:GetService("TweenService")
local RunService=game:GetService("RunService")
local Lighting=game:GetService("Lighting")
local UserInputService=game:GetService("UserInputService")
local StarterGui=game:GetService("StarterGui")

local player=Players.LocalPlayer
local gameRemotes=ReplicatedStorage:WaitForChild("CreatureGameRemotes")
local menuPlay=gameRemotes:WaitForChild("MenuPlay")
local selectWeaponRemote=gameRemotes:WaitForChild("SelectWeapon")
local WeaponCatalog=require(ReplicatedStorage:WaitForChild("BLACKWOOD_WeaponCatalog"))

local COLORS={
 black=Color3.fromRGB(4,6,8),
 panel=Color3.fromRGB(8,11,15),
 panelSoft=Color3.fromRGB(14,18,23),
 border=Color3.fromRGB(49,58,68),
 white=Color3.fromRGB(236,237,232),
 muted=Color3.fromRGB(143,160,174),
 dim=Color3.fromRGB(85,99,111),
 red=Color3.fromRGB(224,21,42),
 redBright=Color3.fromRGB(255,42,59),
 redDark=Color3.fromRGB(90,4,16),
 orange=Color3.fromRGB(244,166,54),
 blue=Color3.fromRGB(80,130,164),
}

local WEAPONS=WeaponCatalog.Weapons
local WEAPON_ORDER=WeaponCatalog.Order
local menuSlots={[1]=player:GetAttribute("SelectedWeapon") or WeaponCatalog.Default,[2]=player:GetAttribute("BW_MenuSlot2") or "USP",[3]=player:GetAttribute("BW_MenuSlot3") or "Knife"}
local function isSelected(id) local data=WEAPONS[id];return data and menuSlots[data.slot or 1]==id end

local storedSelection=player:GetAttribute("SelectedWeapon")
local selectedWeapon=WEAPONS[storedSelection] and storedSelection or WeaponCatalog.Default
local gui
local menuGuard
local blur
local colorGrade
local depth
local starting=false
local profileConnections={}
local previewModel
local previewBase
local previewWeaponId
local previewSpin=0
local operatorPreviewState
local menuCameraBase=CFrame.lookAt(Vector3.new(0,10,-74),Vector3.new(0,5,5))

local function make(class,parent,properties)
 local object=Instance.new(class)
 for key,value in pairs(properties or {}) do object[key]=value end
 object.Parent=parent
 return object
end

local function corner(parent,radius)
 return make("UICorner",parent,{CornerRadius=UDim.new(0,radius)})
end

local function stroke(parent,color,transparency,thickness)
 return make("UIStroke",parent,{
  Color=color,
  Transparency=transparency or 0,
  Thickness=thickness or 1,
 })
end

local function tween(object,duration,properties,style,direction)
 if not object or not object.Parent then return end
 TweenService:Create(
  object,
  TweenInfo.new(duration,style or Enum.EasingStyle.Quart,direction or Enum.EasingDirection.Out),
  properties
 ):Play()
end

local function textConstraint(parent,minSize,maxSize)
 return make("UITextSizeConstraint",parent,{MinTextSize=minSize,MaxTextSize=maxSize})
end

local function disconnectProfiles()
 for _,connection in ipairs(profileConnections) do
  connection:Disconnect()
 end
 table.clear(profileConnections)
end

local function clearMenu()
 if menuGuard then menuGuard:Disconnect(); menuGuard=nil end
 disconnectProfiles()
 if gui then gui:Destroy(); gui=nil end
 for _,name in ipairs({"MenuBlur","MenuColorGrade","MenuDepth"}) do
  local effect=Lighting:FindFirstChild(name)
  if effect then effect:Destroy() end
 end
 blur=nil
 colorGrade=nil
 depth=nil
 previewModel=nil
 previewBase=nil
 previewWeaponId=nil
 operatorPreviewState=nil
end

-- Valores oficiais RightAim/LeftAim do ACS 2.0.1 para a pose de tiro do operador.
local PREVIEW_POSES={
 MP5={
  gun=CFrame.new(-.3,-1,-.4)*CFrame.Angles(math.rad(-90),0,0),
  right=CFrame.new(-.575,.2,-1)*CFrame.Angles(math.rad(-90),0,0),
  left=CFrame.new(1.4,.25,-1.45)*CFrame.Angles(math.rad(-120),math.rad(35),math.rad(-25)),
 },
 HK416={
  gun=CFrame.new(-.3,-1,-.4)*CFrame.Angles(math.rad(-90),0,0),
  right=CFrame.new(-.575,.1,-1)*CFrame.Angles(math.rad(-90),0,0),
  left=CFrame.new(1.4,.25,-1.45)*CFrame.Angles(math.rad(-120),math.rad(35),math.rad(-25)),
 },
 HK33={
  gun=CFrame.new(-.3,-1,-.4)*CFrame.Angles(math.rad(-90),0,0),
  right=CFrame.new(-.575,.1,-1)*CFrame.Angles(math.rad(-90),0,0),
  left=CFrame.new(1.4,.25,-1.45)*CFrame.Angles(math.rad(-120),math.rad(35),math.rad(-25)),
 },
 M870={
  gun=CFrame.new(-.3,-1,-.4)*CFrame.Angles(math.rad(-90),0,0),
  right=CFrame.new(-.575,.1,-1)*CFrame.Angles(math.rad(-90),0,0),
  left=CFrame.new(1.4,.25,-1.45)*CFrame.Angles(math.rad(-120),math.rad(35),math.rad(-25)),
 },
 R700={
  gun=CFrame.new(-.3,-1,-.4)*CFrame.Angles(math.rad(-90),0,0),
  right=CFrame.new(-.575,.1,-1)*CFrame.Angles(math.rad(-90),0,0),
  left=CFrame.new(1.4,.25,-1.45)*CFrame.Angles(math.rad(-120),math.rad(35),math.rad(-25)),
 },
 USP={
  gun=CFrame.new(-.3,-1,-.4)*CFrame.Angles(math.rad(-90),0,0),
  right=CFrame.new(-.575,1,-.65)*CFrame.Angles(math.rad(-90),0,0),
  left=CFrame.new(1.3,.35,-1.45)*CFrame.Angles(math.rad(-120),math.rad(35),math.rad(-25)),
 },
}

PREVIEW_POSES.Knife={gun=CFrame.new(-.3,-1,-.4)*CFrame.Angles(math.rad(-90),0,0),right=CFrame.new(-.575,.65,-1.185)*CFrame.Angles(math.rad(-90),0,0),left=CFrame.new(1.15,-.1,-1.65)*CFrame.Angles(math.rad(-120),math.rad(20),math.rad(-25))}
for _,id in require(ReplicatedStorage.BLACKWOOD_ContentExpansion).Order do
 local data=WEAPONS[id]
 PREVIEW_POSES[id]=data.slot==3 and PREVIEW_POSES.Knife or data.slot==2 and PREVIEW_POSES.USP or PREVIEW_POSES.HK416
end

local function clearViewport(viewport)
 for _,child in ipairs(viewport:GetChildren()) do
  if child:IsA("WorldModel") or child:IsA("Camera") then child:Destroy() end
 end
 viewport.CurrentCamera=nil
end

local function prepareWeaponPreview(sourceModel,parent,anchored)
 local preview=sourceModel:Clone()
 preview.Name="ShowcaseWeapon"
 preview.Parent=parent
 for _,item in ipairs(preview:GetDescendants()) do
  if item:IsA("BaseScript") or item:IsA("Constraint") or item:IsA("JointInstance") then
   item:Destroy()
  elseif item:IsA("BasePart") then
   local lower=string.lower(item.Name)
   if string.find(lower,"forearm",1,true) or string.find(lower,"glove",1,true) then
    item:Destroy()
   else
    item.Anchored=anchored~=false
    item.CanCollide=false
    item.CanTouch=false
    item.CanQuery=false
    item.CastShadow=true
    item.Massless=true
    if item.Transparency<.98 then
     local color=item.Color
     local luminance=color.R*.2126+color.G*.7152+color.B*.0722
     if luminance<.34 then
      item.Color=color:Lerp(Color3.fromRGB(145,155,162),.22)
     end
    end
   end
  end
 end
 if not preview:IsA("Model") then
  preview:Destroy()
  return nil
 end
 -- A orientação de cada arma parte do Handle do ACS. Isso evita que o
 -- pivot arbitrário do Model vire a MP5 nas miniaturas e na inspeção 3D.
 local handle=preview:FindFirstChild("Handle",true)
 if handle and handle:IsA("BasePart") then
  preview.PrimaryPart=handle
 end
 local highlight=Instance.new("Highlight")
 highlight.Name="StudioRim"
 highlight.Adornee=preview
 highlight.FillColor=Color3.fromRGB(124,151,165)
 highlight.FillTransparency=.88
 highlight.OutlineColor=Color3.fromRGB(214,226,232)
 highlight.OutlineTransparency=.55
 highlight.DepthMode=Enum.HighlightDepthMode.Occluded
 highlight.Parent=preview
 return preview
end

local function addPreview(viewport,weaponId,compact)
 clearViewport(viewport)
 viewport.BackgroundTransparency=1
 viewport.Ambient=Color3.fromRGB(185,192,202)
 viewport.LightColor=Color3.fromRGB(255,226,188)
 viewport.LightDirection=Vector3.new(-.45,-.7,-1)

 local folder=ReplicatedStorage:WaitForChild("WeaponPreviewModels")
 local sourceModel=folder:FindFirstChild(weaponId)
 if not sourceModel then return nil,nil end

 local world=Instance.new("WorldModel")
 world.Name="WeaponWorld"
 world.Parent=viewport
 local preview=prepareWeaponPreview(sourceModel,world,true)
 if not preview then return nil,nil end

 -- Todos os modelos ACS são normalizados pelo Handle: o cano aponta para +X na tela.
 preview:PivotTo(CFrame.Angles(math.rad(-5),math.rad(-88),math.rad(-3)))
 local boxCF,size=preview:GetBoundingBox()
 local longest=math.max(size.X,size.Y,size.Z)
 local distance=compact and math.max(3.7,longest*1.23) or math.max(4.1,longest*1.32)

 if not compact then
  local floor=Instance.new("Part")
  floor.Name="StudioFloor"
  floor.Size=Vector3.new(longest*3,.04,longest*2.2)
  floor.CFrame=CFrame.new(boxCF.Position.X,boxCF.Position.Y-size.Y*.62,boxCF.Position.Z)
  floor.Anchored=true
  floor.CanCollide=false
  floor.Color=Color3.fromRGB(19,26,32)
  floor.Material=Enum.Material.Metal
  floor.Reflectance=.05
  floor.Parent=world
 end

 local camera=Instance.new("Camera")
 camera.Name="ArsenalCamera"
 camera.FieldOfView=compact and 30 or 27
 camera.CFrame=CFrame.lookAt(
  boxCF.Position+Vector3.new(distance*.06,distance*.1,distance),
  boxCF.Position+Vector3.new(0,size.Y*.03,0)
 )
 camera.Parent=viewport
 viewport.CurrentCamera=camera
 return preview,preview:GetPivot()
end

local function createOperatorRig()
 local character=player.Character
 local humanoid=character and character:FindFirstChildOfClass("Humanoid")
 if character and humanoid and humanoid.RigType==Enum.HumanoidRigType.R6 then
  local oldArchivable=character.Archivable
  character.Archivable=true
  local success,clone=pcall(function() return character:Clone() end)
  character.Archivable=oldArchivable
  if success then return clone end
 end

 local description
 if humanoid then
  pcall(function() description=humanoid:GetAppliedDescription() end)
 end
 if not description then
  pcall(function() description=Players:GetHumanoidDescriptionFromUserId(player.UserId) end)
 end
 if description then
  local success,rig=pcall(function()
   return Players:CreateHumanoidModelFromDescription(description,Enum.HumanoidRigType.R6)
  end)
  if success then return rig end
 end
 return nil
end

local function cloneBarnShowcase(world)
 local scenes=ReplicatedStorage:FindFirstChild("MenuPreviewScenes")
 local template=scenes and scenes:FindFirstChild("BarnArsenal")
 if not template then return nil end
 local scene=template:Clone()
 scene.Name="BarnShowcase"
 scene.Parent=world
 return scene
end

-- Fit the actual upper body and held weapon after Motor6Ds settle.
-- Accessories are intentionally excluded so large avatar cosmetics do not hide the gun.
local function frameOperatorPreview(state)
 if operatorPreviewState~=state or not state.world.Parent or not state.weapon then return end
 local root=state.rig:FindFirstChild("HumanoidRootPart")
 if not root then return end
 local direction=root.CFrame:VectorToWorldSpace(Vector3.new(-4.2,.75,-4.3)).Unit
 local orientation=CFrame.lookAt(direction,Vector3.zero).Rotation
 local low=Vector3.new(math.huge,math.huge,math.huge)
 local high=Vector3.new(-math.huge,-math.huge,-math.huge)
 local parts={}
 for _,name in {"Head","Torso","Right Arm","Left Arm"} do
  local p=state.rig:FindFirstChild(name)
  if p and p:IsA("BasePart") then table.insert(parts,p) end
 end
 for _,p in state.weapon:GetDescendants() do
  if p:IsA("BasePart") and p.Transparency<.95 then table.insert(parts,p) end
 end
 for _,p in parts do
  for _,x in {-1,1} do for _,y in {-1,1} do for _,z in {-1,1} do
   local v=orientation:PointToObjectSpace(p.CFrame:PointToWorldSpace(p.Size*Vector3.new(x,y,z)*.5))
   low=low:Min(v) high=high:Max(v)
  end end end
 end
 if #parts==0 then return end
 local center=(low+high)*.5
 local half=(high-low)*.5
 local size=state.viewport.AbsoluteSize
 local aspect=math.max(1,size.X/math.max(1,size.Y))
 local tangent=math.tan(math.rad(state.camera.FieldOfView*.5))
 local distance=math.max(half.Y/tangent,half.X/(tangent*aspect))*1.14+half.Z
 state.cameraCFrame=orientation*CFrame.new(center+Vector3.new(0,0,distance))
 state.camera.CFrame=state.cameraCFrame
end

local function addOperatorPreview(viewport,weaponId)
 viewport.BackgroundTransparency=1
 viewport.Ambient=Color3.fromRGB(126,108,94)
 viewport.LightColor=Color3.fromRGB(255,199,137)
 viewport.LightDirection=Vector3.new(-.45,-.65,-1)

 local state=operatorPreviewState
 local stateValid=state
  and state.viewport==viewport
  and state.world
  and state.world.Parent==viewport
  and state.rig
  and state.rig.Parent==state.world

 if not stateValid then
  -- O lobby visual é construído uma vez. Nas próximas trocas, somente a arma muda.
  clearViewport(viewport)
  local world=Instance.new("WorldModel")
  world.Name="PersistentArsenalLobby"
  world.Parent=viewport
  cloneBarnShowcase(world)

  local rig=createOperatorRig()
  if not rig or not rig:IsA("Model") then
   world:Destroy()
   return
  end

  -- Remove qualquer ferramenta/arma ACS que estivesse equipada no avatar real clonado.
  for _,child in ipairs(rig:GetChildren()) do
   local clonedServerWeapon=child:IsA("Model")
    and string.sub(child.Name,1,1)=="S"
    and WEAPONS[string.sub(child.Name,2)]~=nil
   if child:IsA("Tool") or child.Name=="AnimBase" or clonedServerWeapon then
    child:Destroy()
   end
  end
  for _,item in ipairs(rig:GetDescendants()) do
   if item:IsA("BaseScript") or item:IsA("ForceField") then
    item:Destroy()
   elseif item:IsA("BasePart") then
    item.CanCollide=false
    item.CanTouch=false
    item.CanQuery=false
    item.Massless=true
    item.Anchored=false
   end
  end
  rig.Name="OperatorRig"
  rig.Parent=world

  local humanoid=rig:FindFirstChildOfClass("Humanoid")
  if humanoid then
   humanoid.DisplayDistanceType=Enum.HumanoidDisplayDistanceType.None
   humanoid.HealthDisplayType=Enum.HumanoidHealthDisplayType.AlwaysOff
  end
  local rootPart=rig:FindFirstChild("HumanoidRootPart")
  local torso=rig:FindFirstChild("Torso")
  local head=rig:FindFirstChild("Head")
  local rightArm=rig:FindFirstChild("Right Arm")
  local leftArm=rig:FindFirstChild("Left Arm")
  if not rootPart or not torso or not head or not rightArm or not leftArm then
   world:Destroy()
   return
  end

  local rightShoulder=torso:FindFirstChild("Right Shoulder")
  local leftShoulder=torso:FindFirstChild("Left Shoulder")
  if rightShoulder then rightShoulder.Enabled=false end
  if leftShoulder then leftShoulder.Enabled=false end

  local animBase=Instance.new("Part")
  animBase.Name="AnimBase"
  animBase.Size=Vector3.new(.1,.1,.1)
  animBase.Transparency=1
  animBase.CanCollide=false
  animBase.CanTouch=false
  animBase.CanQuery=false
  animBase.Massless=true
  animBase.Anchored=false
  animBase.Parent=rig

  local baseMotor=Instance.new("Motor6D")
  baseMotor.Name="AnimBaseW"
  baseMotor.Part0=head
  baseMotor.Part1=animBase
  baseMotor.Parent=animBase

  local rightMotor=Instance.new("Motor6D")
  rightMotor.Name="RAW"
  rightMotor.Part0=rightArm
  rightMotor.Part1=animBase
  rightMotor.Parent=animBase
  local leftMotor=Instance.new("Motor6D")
  leftMotor.Name="LAW"
  leftMotor.Part0=leftArm
  leftMotor.Part1=animBase
  leftMotor.Parent=animBase

  -- Enquadramento fechado: tronco, rosto e arma em perfil três-quartos.
  -- A câmera acompanha um CFrame local do operador e mantém o celeiro ao fundo.
  local rigCFrame=CFrame.new(4.2,3.2,-.5)*CFrame.Angles(0,math.rad(-82),0)
  local cameraCFrame=CFrame.lookAt(
   rigCFrame:PointToWorldSpace(Vector3.new(-4.2,1.8,-4.3)),
   rigCFrame:PointToWorldSpace(Vector3.new(0,1.05,-.75))
  )
  rootPart.Anchored=true
  rig:PivotTo(rigCFrame)

  local camera=Instance.new("Camera")
  camera.Name="OperatorCamera"
  camera.FieldOfView=29
  camera.CFrame=cameraCFrame
  camera.Parent=viewport
  viewport.CurrentCamera=camera

  local rim=Instance.new("Highlight")
  rim.Name="OperatorRim"
  rim.Adornee=rig
  rim.FillColor=Color3.fromRGB(194,142,94)
  rim.FillTransparency=.94
  rim.OutlineColor=Color3.fromRGB(238,205,173)
  rim.OutlineTransparency=.62
  rim.DepthMode=Enum.HighlightDepthMode.Occluded
  rim.Parent=rig

  state={
   viewport=viewport,
   world=world,
   rig=rig,
   camera=camera,
   cameraCFrame=cameraCFrame,
   rightArm=rightArm,
   rightMotor=rightMotor,
   leftMotor=leftMotor,
   weapon=nil,
   weaponId=nil,
  }
  operatorPreviewState=state
 end

 local pose=PREVIEW_POSES[weaponId] or PREVIEW_POSES[WeaponCatalog.Default]
 local weaponData=WEAPONS[weaponId]
 state.rightMotor.C0=pose.right
 state.leftMotor.C0=pose.left
 state.camera.FieldOfView=(weaponData and weaponData.showcaseFov) or 29
 state.camera.CFrame=state.cameraCFrame
 viewport.CurrentCamera=state.camera

 if state.weaponId==weaponId and state.weapon and state.weapon.Parent then
  return
 end

 -- Prepara a nova arma antes de retirar a anterior para evitar um frame de mãos vazias.
 local sourceFolder=ReplicatedStorage:FindFirstChild("WeaponPreviewModels")
 local sourceWeapon=sourceFolder and sourceFolder:FindFirstChild(weaponId)
 local weapon=sourceWeapon and prepareWeaponPreview(sourceWeapon,state.rig,false)
 if not weapon then return end
 local handle=weapon:FindFirstChild("Handle",true)
 if not handle or not handle:IsA("BasePart") then
  weapon:Destroy()
  return
 end

 for _,part in ipairs(weapon:GetDescendants()) do
  if part:IsA("BasePart") then
   part.Anchored=false
   if part~=handle then
    local weld=Instance.new("WeldConstraint")
    weld.Name="PreviewWeld"
    weld.Part0=handle
    weld.Part1=part
    weld.Parent=handle
   end
  end
 end
 local gunMotor=Instance.new("Motor6D")
 gunMotor.Name="Handle"
 gunMotor.Part0=state.rightArm
 gunMotor.Part1=handle
 gunMotor.C1=pose.gun:Inverse()
 gunMotor.Parent=handle

 local previousWeapon=state.weapon
 state.weapon=weapon
 state.weaponId=weaponId
 if previousWeapon then previousWeapon:Destroy() end
 task.spawn(function()
  RunService.RenderStepped:Wait()
  RunService.RenderStepped:Wait()
  if operatorPreviewState==state and state.weapon==weapon and weapon.Parent then
   frameOperatorPreview(state)
  end
 end)
end

local function enterArenaUI()
 clearMenu()
 local camera=workspace.CurrentCamera
 local character=player.Character
 local humanoid=character and character:FindFirstChildOfClass("Humanoid")
 if camera then
  camera.CameraType=Enum.CameraType.Custom
  if humanoid then camera.CameraSubject=humanoid end
 end
 player.CameraMode=Enum.CameraMode.LockFirstPerson
 player.CameraMinZoomDistance=.5
 player.CameraMaxZoomDistance=.5
 UserInputService.MouseBehavior=Enum.MouseBehavior.LockCenter
 UserInputService.MouseIconEnabled=false
 pcall(function()
  -- BLACKWOOD 2.0 official HUD owns weapon presentation
  StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Backpack,false)
  StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.PlayerList,true)
 end)
end

local function createLogo(parent)
 local logo=make("Frame",parent,{
  Name="BlackwoodLogo",
  Position=UDim2.fromScale(.034,.038),
  Size=UDim2.fromScale(.43,.215),
  BackgroundTransparency=1,
  ZIndex=20,
 })

 local slashGroup=make("Frame",logo,{
  Position=UDim2.fromScale(.405,-.02),
  Size=UDim2.fromScale(.18,.62),
  BackgroundTransparency=1,
  ZIndex=20,
 })
 local slashData={
  {.18,.18,.055,.7,-5},
  {.38,.04,.06,.92,1},
  {.59,.16,.055,.7,6},
 }
 for _,data in ipairs(slashData) do
  local slash=make("Frame",slashGroup,{
   Position=UDim2.fromScale(data[1],data[2]),
   Size=UDim2.fromScale(data[3],data[4]),
   BackgroundColor3=COLORS.red,
   BorderSizePixel=0,
   Rotation=data[5],
   ZIndex=20,
  })
  make("UIGradient",slash,{
   Color=ColorSequence.new(COLORS.redBright,COLORS.redDark),
   Rotation=90,
  })
 end

 local shadow=make("TextLabel",logo,{
  Position=UDim2.new(0,5,.09,6),
  Size=UDim2.fromScale(.98,.6),
  BackgroundTransparency=1,
  Text="BLACKWOOD",
  TextColor3=Color3.fromRGB(0,0,0),
  TextTransparency=.12,
  Font=Enum.Font.GothamBlack,
  TextScaled=true,
  TextXAlignment=Enum.TextXAlignment.Left,
  ZIndex=21,
 })
 textConstraint(shadow,34,84)

 local title=make("TextLabel",logo,{
  Position=UDim2.fromScale(0,.09),
  Size=UDim2.fromScale(.98,.6),
  BackgroundTransparency=1,
  Text="BLACKWOOD",
  TextColor3=COLORS.white,
  TextStrokeColor3=Color3.fromRGB(12,12,12),
  TextStrokeTransparency=.18,
  Font=Enum.Font.GothamBlack,
  TextScaled=true,
  TextXAlignment=Enum.TextXAlignment.Left,
  ZIndex=22,
 })
 textConstraint(title,34,84)

 for index,mark in ipairs({
  {.07,.32,.09,.035,-4},{.22,.19,.06,.028,2},{.36,.46,.11,.025,-2},
  {.56,.24,.07,.03,4},{.73,.4,.1,.025,-3},{.86,.2,.055,.03,2},
 }) do
  make("Frame",logo,{
   Position=UDim2.fromScale(mark[1],mark[2]),
   Size=UDim2.fromScale(mark[3],mark[4]),
   BackgroundColor3=index%2==0 and Color3.fromRGB(28,29,27) or COLORS.black,
   BackgroundTransparency=.12,
   BorderSizePixel=0,
   Rotation=mark[5],
   ZIndex=23,
  })
 end

 local subtitle=make("TextLabel",logo,{
  Position=UDim2.fromScale(.055,.71),
  Size=UDim2.fromScale(.85,.13),
  BackgroundTransparency=1,
  Text="S O B R E V I V A   A O   D E S C O N H E C I D O",
  TextColor3=COLORS.redBright,
  Font=Enum.Font.GothamBold,
  TextScaled=true,
  TextXAlignment=Enum.TextXAlignment.Left,
  ZIndex=23,
 })
 textConstraint(subtitle,9,18)

 make("Frame",logo,{
  Position=UDim2.fromScale(0,.675),
  Size=UDim2.fromScale(.34,.012),
  BackgroundColor3=COLORS.red,
  BorderSizePixel=0,
  Rotation=-1,
  ZIndex=22,
 })
 make("Frame",logo,{
  Position=UDim2.fromScale(.67,.675),
  Size=UDim2.fromScale(.2,.012),
  BackgroundColor3=COLORS.red,
  BorderSizePixel=0,
  Rotation=1,
  ZIndex=22,
 })
 return logo
end

local function createPlayerBar(parent)
 local playerCard=make("Frame",parent,{
  Position=UDim2.fromScale(.63,.028),
  Size=UDim2.fromScale(.19,.07),
  BackgroundColor3=COLORS.panel,
  BackgroundTransparency=.08,
  BorderSizePixel=0,
  ZIndex=30,
 })
 corner(playerCard,9)
 stroke(playerCard,COLORS.border,.3,1)

 local avatarBack=make("Frame",playerCard,{
  Position=UDim2.fromScale(.025,.08),
  Size=UDim2.fromScale(.19,.84),
  BackgroundColor3=Color3.fromRGB(25,30,35),
  BorderSizePixel=0,
  ZIndex=31,
 })
 corner(avatarBack,8)
 local avatar=make("ImageLabel",avatarBack,{
  Size=UDim2.fromScale(1,1),
  BackgroundTransparency=1,
  Image="",
  ScaleType=Enum.ScaleType.Crop,
  ZIndex=32,
 })
 corner(avatar,8)
 task.spawn(function()
  local ok,image=pcall(function()
   return Players:GetUserThumbnailAsync(player.UserId,Enum.ThumbnailType.HeadShot,Enum.ThumbnailSize.Size180x180)
  end)
  if ok and avatar.Parent then avatar.Image=image end
 end)

 local nameLabel=make("TextLabel",playerCard,{
  Position=UDim2.fromScale(.245,.12),
  Size=UDim2.fromScale(.71,.28),
  BackgroundTransparency=1,
  Text=player.DisplayName,
  TextColor3=COLORS.white,
  Font=Enum.Font.GothamBold,
  TextScaled=true,
  TextXAlignment=Enum.TextXAlignment.Left,
  ZIndex=31,
 })
 textConstraint(nameLabel,11,20)

 local levelLabel=make("TextLabel",playerCard,{
  Position=UDim2.fromScale(.245,.43),
  Size=UDim2.fromScale(.71,.2),
  BackgroundTransparency=1,
  Text="NÍVEL 01",
  TextColor3=COLORS.muted,
  Font=Enum.Font.GothamMedium,
  TextScaled=true,
  TextXAlignment=Enum.TextXAlignment.Left,
  ZIndex=31,
 })
 textConstraint(levelLabel,8,13)

 local xpTrack=make("Frame",playerCard,{
  Position=UDim2.fromScale(.245,.73),
  Size=UDim2.fromScale(.7,.1),
  BackgroundColor3=Color3.fromRGB(42,47,52),
  BorderSizePixel=0,
  ZIndex=31,
 })
 corner(xpTrack,6)
 local xpFill=make("Frame",xpTrack,{
  Size=UDim2.fromScale(.22,1),
  BackgroundColor3=COLORS.orange,
  BorderSizePixel=0,
  ZIndex=32,
 })
 corner(xpFill,6)

 local currency=make("Frame",parent,{
  Position=UDim2.fromScale(.825,.028),
  Size=UDim2.fromScale(.087,.07),
  BackgroundColor3=COLORS.panel,
  BackgroundTransparency=.08,
  BorderSizePixel=0,
  ZIndex=30,
 })
 corner(currency,9)
 stroke(currency,COLORS.border,.3,1)
 make("TextLabel",currency,{
  Position=UDim2.fromScale(.08,.12),
  Size=UDim2.fromScale(.26,.76),
  BackgroundTransparency=1,
  Text="◆",
  TextColor3=COLORS.white,
  Font=Enum.Font.GothamBold,
  TextScaled=true,
  ZIndex=31,
 })
 local currencyLabel=make("TextLabel",currency,{
  Position=UDim2.fromScale(.37,.19),
  Size=UDim2.fromScale(.58,.62),
  BackgroundTransparency=1,
  Text="0",
  TextColor3=COLORS.white,
  Font=Enum.Font.GothamBold,
  TextScaled=true,
  TextXAlignment=Enum.TextXAlignment.Left,
  ZIndex=31,
 })
 textConstraint(currencyLabel,11,21)

 local utilities=make("Frame",parent,{
  Position=UDim2.fromScale(.917,.028),
  Size=UDim2.fromScale(.069,.07),
  BackgroundColor3=COLORS.panel,
  BackgroundTransparency=.08,
  BorderSizePixel=0,
  ZIndex=30,
 })
 corner(utilities,9)
 stroke(utilities,COLORS.border,.3,1)
 for index,symbol in ipairs({"●","⚙"}) do
  make("TextLabel",utilities,{
   Position=UDim2.fromScale((index-1)*.5,.15),
   Size=UDim2.fromScale(.5,.7),
   BackgroundTransparency=1,
   Text=symbol,
   TextColor3=index==1 and COLORS.white or Color3.fromRGB(190,198,202),
   Font=Enum.Font.GothamBold,
   TextScaled=true,
   ZIndex=31,
  })
 end

 return levelLabel,currencyLabel,xpFill
end

local function createNavButton(parent,y,title,description,icon,isPlay,isSoon)
 local button=make("TextButton",parent,{
  Name=title,
  Position=UDim2.fromScale(0,y),
  Size=UDim2.fromScale(1,.155),
  BackgroundColor3=isPlay and COLORS.redDark or COLORS.panel,
  BackgroundTransparency=isPlay and .06 or .13,
  BorderSizePixel=0,
  Text="",
  AutoButtonColor=false,
  ZIndex=15,
 })
 corner(button,8)
 local outline=stroke(button,isPlay and COLORS.redBright or COLORS.border,isPlay and .06 or .28,isPlay and 2 or 1)

 if isPlay then
  make("UIGradient",button,{
   Color=ColorSequence.new({
    ColorSequenceKeypoint.new(0,Color3.fromRGB(124,5,22)),
    ColorSequenceKeypoint.new(.55,Color3.fromRGB(52,5,13)),
    ColorSequenceKeypoint.new(1,Color3.fromRGB(8,9,11)),
   }),
  })
  local glow=make("Frame",button,{
   Position=UDim2.new(0,-5,0,-5),
   Size=UDim2.new(1,10,1,10),
   BackgroundColor3=COLORS.red,
   BackgroundTransparency=.82,
   BorderSizePixel=0,
   ZIndex=14,
  })
  corner(glow,11)
 end

 make("Frame",button,{
  Size=UDim2.new(0,isPlay and 5 or 2,1,0),
  BackgroundColor3=isPlay and COLORS.redBright or COLORS.border,
  BorderSizePixel=0,
  ZIndex=17,
 })

 local iconBox=make("Frame",button,{
  Position=UDim2.fromScale(.045,.14),
  Size=UDim2.fromScale(.19,.72),
  BackgroundTransparency=1,
  ZIndex=17,
 })
 local iconLabel=make("TextLabel",iconBox,{
  Size=UDim2.fromScale(1,1),
  BackgroundTransparency=1,
  Text=icon,
  TextColor3=COLORS.white,
  Font=Enum.Font.GothamBlack,
  TextScaled=true,
  ZIndex=18,
 })
 textConstraint(iconLabel,18,44)

 local titleLabel=make("TextLabel",button,{
  Position=UDim2.fromScale(.29,.15),
  Size=UDim2.fromScale(.62,.37),
  BackgroundTransparency=1,
  Text=title,
  TextColor3=COLORS.white,
  Font=Enum.Font.GothamBlack,
  TextScaled=true,
  TextXAlignment=Enum.TextXAlignment.Left,
  ZIndex=18,
 })
 textConstraint(titleLabel,13,27)

 local descriptionLabel=make("TextLabel",button,{
  Position=UDim2.fromScale(.29,.56),
  Size=UDim2.fromScale(.64,.2),
  BackgroundTransparency=1,
  Text=description,
  TextColor3=COLORS.muted,
  Font=Enum.Font.GothamMedium,
  TextScaled=true,
  TextXAlignment=Enum.TextXAlignment.Left,
  ZIndex=18,
 })
 textConstraint(descriptionLabel,8,13)

 if isSoon then
  local soon=make("TextLabel",button,{
   AnchorPoint=Vector2.new(1,0),
   Position=UDim2.fromScale(.96,.12),
   Size=UDim2.fromScale(.18,.2),
   BackgroundColor3=Color3.fromRGB(23,27,31),
   BackgroundTransparency=.04,
   Text="EM BREVE",
   TextColor3=COLORS.dim,
   Font=Enum.Font.GothamBold,
   TextScaled=true,
   ZIndex=19,
  })
  corner(soon,4)
  textConstraint(soon,7,10)
 end

 local basePosition=button.Position
 button.MouseEnter:Connect(function()
  tween(button,.14,{Position=UDim2.new(basePosition.X.Scale,6,basePosition.Y.Scale,0)})
  outline.Color=isPlay and COLORS.redBright or Color3.fromRGB(94,107,118)
  outline.Transparency=isPlay and 0 or .05
 end)
 button.MouseLeave:Connect(function()
  tween(button,.14,{Position=basePosition})
  outline.Color=isPlay and COLORS.redBright or COLORS.border
  outline.Transparency=isPlay and .06 or .28
 end)
 return button,titleLabel,descriptionLabel
end

local function showMenu()
 -- ScreenGuis com ResetOnSpawn podem ser removidas pelo Roblox sem zerar esta referência local.
 -- Limpar o estado órfão permite reconstruir o menu depois da morte/respawn.
 if gui and not gui.Parent then clearMenu() end
 if gui or player:GetAttribute("InArena")==true or player:GetAttribute("AwaitingRespawn")==true then return end
 starting=false
 local stored=player:GetAttribute("SelectedWeapon")
 if WEAPONS[stored] then selectedWeapon=stored end

 player.CameraMode=Enum.CameraMode.Classic
 player.CameraMinZoomDistance=.5
 player.CameraMaxZoomDistance=12
 UserInputService.MouseBehavior=Enum.MouseBehavior.Default
 UserInputService.MouseIconEnabled=true
 pcall(function()
  StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Backpack,false)
  StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.PlayerList,false)
 end)

 clearMenu()
 blur=Instance.new("BlurEffect")
 blur.Name="MenuBlur"
 blur.Size=2
 blur.Parent=Lighting
 colorGrade=Instance.new("ColorCorrectionEffect")
 colorGrade.Name="MenuColorGrade"
 colorGrade.Brightness=.02
 colorGrade.Contrast=.09
 colorGrade.Saturation=-.16
 colorGrade.TintColor=Color3.fromRGB(216,229,255)
 colorGrade.Parent=Lighting
 depth=Instance.new("DepthOfFieldEffect")
 depth.Name="MenuDepth"
 depth.FocusDistance=90
 depth.InFocusRadius=35
 depth.NearIntensity=.02
 depth.FarIntensity=.1
 depth.Parent=Lighting

 local camera=workspace.CurrentCamera
 if camera then
  camera.CameraType=Enum.CameraType.Scriptable
  camera.CFrame=menuCameraBase
 end

 gui=Instance.new("ScreenGui")
 gui.Name="MainMenu"
 gui.IgnoreGuiInset=true
 gui.ResetOnSpawn=false
 gui.DisplayOrder=100
 gui.ZIndexBehavior=Enum.ZIndexBehavior.Sibling
 gui.Parent=player:WaitForChild("PlayerGui")

 local root=make("Frame",gui,{
  Name="CinematicMenu",
  Size=UDim2.fromScale(1,1),
  BackgroundTransparency=1,
 })

 local veil=make("Frame",root,{
  Size=UDim2.fromScale(1,1),
  BackgroundColor3=COLORS.black,
  BackgroundTransparency=.34,
  BorderSizePixel=0,
  ZIndex=1,
 })
 make("UIGradient",veil,{
  Color=ColorSequence.new({
   ColorSequenceKeypoint.new(0,Color3.fromRGB(1,2,3)),
   ColorSequenceKeypoint.new(.5,Color3.fromRGB(9,15,24)),
   ColorSequenceKeypoint.new(1,Color3.fromRGB(3,5,9)),
  }),
  Transparency=NumberSequence.new({
   NumberSequenceKeypoint.new(0,.02),
   NumberSequenceKeypoint.new(.52,.67),
   NumberSequenceKeypoint.new(1,.2),
  }),
 })

 local leftShade=make("Frame",root,{
  Size=UDim2.fromScale(.58,1),
  BackgroundColor3=Color3.fromRGB(0,1,3),
  BackgroundTransparency=.02,
  BorderSizePixel=0,
  ZIndex=2,
 })
 make("UIGradient",leftShade,{
  Transparency=NumberSequence.new({
   NumberSequenceKeypoint.new(0,.02),
   NumberSequenceKeypoint.new(.72,.22),
   NumberSequenceKeypoint.new(1,1),
  }),
 })

 local topShade=make("Frame",root,{
  Size=UDim2.fromScale(1,.2),
  BackgroundColor3=COLORS.black,
  BackgroundTransparency=.25,
  BorderSizePixel=0,
  ZIndex=3,
 })
 make("UIGradient",topShade,{
  Transparency=NumberSequence.new({
   NumberSequenceKeypoint.new(0,.1),
   NumberSequenceKeypoint.new(1,1),
  }),
  Rotation=90,
 })
 local bottomShade=make("Frame",root,{
  AnchorPoint=Vector2.new(0,1),
  Position=UDim2.fromScale(0,1),
  Size=UDim2.fromScale(1,.3),
  BackgroundColor3=COLORS.black,
  BackgroundTransparency=.08,
  BorderSizePixel=0,
  ZIndex=3,
 })
 make("UIGradient",bottomShade,{
  Transparency=NumberSequence.new({
   NumberSequenceKeypoint.new(0,1),
   NumberSequenceKeypoint.new(1,.02),
  }),
  Rotation=90,
 })

 local logo=createLogo(root)
 local levelLabel,currencyLabel,xpFill=createPlayerBar(root)

 local nav=make("Frame",root,{
  Name="Navigation",
  Position=UDim2.fromScale(.033,.292),
  Size=UDim2.fromScale(.285,.5),
  BackgroundTransparency=1,
  ZIndex=14,
 })
 local playButton,playTitle,playDescription=createNavButton(nav,0,"JOGAR","Entrar na operação cooperativa.","▶",true,false)
 local arsenalButton=createNavButton(nav,.18,"ARSENAL","Escolher arma e equipamento.","▰",false,false)
 createNavButton(nav,.36,"PERSONALIZAÇÃO","Operador, aparência e emotes.","●",false,true)
 createNavButton(nav,.54,"MISSÕES","Objetivos e recompensas.","▤",false,true)
 createNavButton(nav,.72,"CONFIGURAÇÕES","Gráficos, áudio e controles.","⚙",false,true)

 local equippedLine=make("TextLabel",nav,{
  Position=UDim2.fromScale(.29,.895),
  Size=UDim2.fromScale(.7,.06),
  BackgroundTransparency=1,
  Text="EQUIPADO  //  "..selectedWeapon,
  TextColor3=COLORS.redBright,
  Font=Enum.Font.GothamBold,
  TextScaled=true,
  TextXAlignment=Enum.TextXAlignment.Left,
  ZIndex=18,
 })
 textConstraint(equippedLine,8,13)

 local tagline=make("TextLabel",root,{
  Position=UDim2.fromScale(.038,.83),
  Size=UDim2.fromScale(.25,.12),
  BackgroundTransparency=1,
  Text="A FLORESTA ESCONDE MAIS\nDO QUE ZUMBIS...",
  TextColor3=Color3.fromRGB(174,179,179),
  TextTransparency=.18,
  Font=Enum.Font.GothamBlack,
  TextScaled=true,
  TextWrapped=true,
  TextXAlignment=Enum.TextXAlignment.Left,
  Rotation=-4,
  ZIndex=10,
 })
 textConstraint(tagline,12,24)
 make("Frame",tagline,{
  Position=UDim2.fromScale(.12,.87),
  Size=UDim2.fromScale(.56,.025),
  BackgroundColor3=COLORS.red,
  BorderSizePixel=0,
  Rotation=-4,
  ZIndex=11,
 })

 local devWaveButton
 local devWaveInput
 if RunService:IsStudio() and game.CreatorType==Enum.CreatorType.User and player.UserId==game.CreatorId then
  local devPanel=make("Frame",root,{
   Name="DevWaveSelector",
   AnchorPoint=Vector2.new(1,1),
   Position=UDim2.fromScale(.975,.975),
   Size=UDim2.fromScale(.255,.076),
   BackgroundColor3=Color3.fromRGB(8,10,14),
   BackgroundTransparency=.03,
   BorderSizePixel=0,
   ZIndex=20,
  })
  corner(devPanel,8)
  stroke(devPanel,COLORS.redBright,.18,1)
  local devLabel=make("TextLabel",devPanel,{
   Position=UDim2.fromScale(.04,.1),Size=UDim2.fromScale(.92,.22),
   BackgroundTransparency=1,Text="FERRAMENTA TEMPORÁRIA  //  ONDA DE TESTE",
   TextColor3=Color3.fromRGB(160,170,181),Font=Enum.Font.GothamBold,
   TextScaled=true,TextXAlignment=Enum.TextXAlignment.Left,ZIndex=21,
  })
  textConstraint(devLabel,8,11)
  devWaveInput=make("TextBox",devPanel,{
   Name="WaveNumberInput",Position=UDim2.fromScale(.04,.4),Size=UDim2.fromScale(.24,.45),
   BackgroundColor3=Color3.fromRGB(23,27,33),BorderSizePixel=0,ClearTextOnFocus=false,
   Text="15",PlaceholderText="ONDA",TextColor3=Color3.fromRGB(245,245,245),
   PlaceholderColor3=Color3.fromRGB(104,114,126),Font=Enum.Font.GothamBlack,
   TextScaled=true,TextXAlignment=Enum.TextXAlignment.Center,ZIndex=21,
  })
  corner(devWaveInput,6)
  stroke(devWaveInput,Color3.fromRGB(74,83,94),.15,1)
  textConstraint(devWaveInput,11,18)
  devWaveButton=make("TextButton",devPanel,{
   Name="DevStartWaveButton",Position=UDim2.fromScale(.31,.4),Size=UDim2.fromScale(.65,.45),
   BackgroundColor3=Color3.fromRGB(58,10,18),BorderSizePixel=0,AutoButtonColor=false,
   Text="INICIAR NESTA ONDA",TextColor3=Color3.fromRGB(255,225,229),
   Font=Enum.Font.GothamBold,TextScaled=true,ZIndex=21,
  })
  corner(devWaveButton,6)
  local devStroke=stroke(devWaveButton,COLORS.redBright,.08,1)
  textConstraint(devWaveButton,9,13)
  devWaveInput:GetPropertyChangedSignal("Text"):Connect(function()
   local digits=devWaveInput.Text:gsub("%D",""):sub(1,3)
   if devWaveInput.Text~=digits then devWaveInput.Text=digits end
  end)
  devWaveInput.FocusLost:Connect(function()
   local value=math.clamp(math.floor(tonumber(devWaveInput.Text) or 1),1,999)
   devWaveInput.Text=tostring(value)
  end)
  devWaveButton.MouseEnter:Connect(function()
   devStroke.Transparency=0
   tween(devWaveButton,.12,{BackgroundColor3=Color3.fromRGB(105,13,28)})
  end)
  devWaveButton.MouseLeave:Connect(function()
   devStroke.Transparency=.08
   tween(devWaveButton,.12,{BackgroundColor3=Color3.fromRGB(58,10,18)})
  end)
 end

 local updateCard=make("Frame",root,{
  AnchorPoint=Vector2.new(1,1),
  Position=UDim2.fromScale(.975,.89),
  Size=UDim2.fromScale(.255,.145),
  BackgroundColor3=COLORS.panel,
  BackgroundTransparency=.06,
  BorderSizePixel=0,
  ZIndex=14,
 })
 corner(updateCard,10)
 stroke(updateCard,COLORS.border,.22,1)

 local updateArt=make("Frame",updateCard,{
  Position=UDim2.fromScale(.025,.12),
  Size=UDim2.fromScale(.28,.76),
  BackgroundColor3=Color3.fromRGB(18,31,49),
  BorderSizePixel=0,
  ClipsDescendants=true,
  ZIndex=15,
 })
 corner(updateArt,6)
 make("UIGradient",updateArt,{
  Color=ColorSequence.new(Color3.fromRGB(15,26,48),Color3.fromRGB(91,7,20)),
  Rotation=55,
 })
 make("TextLabel",updateArt,{
  Position=UDim2.fromScale(-.08,.15),
  Size=UDim2.fromScale(1.16,.85),
  BackgroundTransparency=1,
  Text="▲  ▲\n ▲  ▲  ▲",
  TextColor3=Color3.fromRGB(4,8,11),
  Font=Enum.Font.GothamBlack,
  TextScaled=true,
  TextWrapped=true,
  ZIndex=16,
 })
 make("Frame",updateArt,{
  Position=UDim2.fromScale(.48,.08),
  Size=UDim2.fromScale(.035,.66),
  BackgroundColor3=COLORS.redBright,
  BorderSizePixel=0,
  ZIndex=17,
 })

 local updateTag=make("TextLabel",updateCard,{
  Position=UDim2.fromScale(.34,.13),
  Size=UDim2.fromScale(.58,.15),
  BackgroundTransparency=1,
  Text="ATUALIZAÇÃO",
  TextColor3=COLORS.redBright,
  Font=Enum.Font.GothamBold,
  TextScaled=true,
  TextXAlignment=Enum.TextXAlignment.Left,
  ZIndex=15,
 })
 textConstraint(updateTag,8,13)
 local updateTitle=make("TextLabel",updateCard,{
  Position=UDim2.fromScale(.34,.32),
  Size=UDim2.fromScale(.61,.22),
  BackgroundTransparency=1,
  Text="A FAZENDA ABANDONADA",
  TextColor3=COLORS.white,
  Font=Enum.Font.GothamBlack,
  TextScaled=true,
  TextXAlignment=Enum.TextXAlignment.Left,
  ZIndex=15,
 })
 textConstraint(updateTitle,10,18)
 local updateText=make("TextLabel",updateCard,{
  Position=UDim2.fromScale(.34,.59),
  Size=UDim2.fromScale(.57,.24),
  BackgroundTransparency=1,
  Text="Novo arsenal ACS, novas áreas e uma noite sem fim.",
  TextColor3=COLORS.muted,
  Font=Enum.Font.GothamMedium,
  TextScaled=true,
  TextWrapped=true,
  TextXAlignment=Enum.TextXAlignment.Left,
  TextYAlignment=Enum.TextYAlignment.Top,
  ZIndex=15,
 })
 textConstraint(updateText,8,12)

 local footer=make("TextLabel",root,{
  AnchorPoint=Vector2.new(1,1),
  Position=UDim2.fromScale(.975,.965),
  Size=UDim2.fromScale(.24,.035),
  BackgroundTransparency=1,
  Text="COOPERATIVO  //  ATÉ 8 JOGADORES",
  TextColor3=Color3.fromRGB(186,192,194),
  Font=Enum.Font.GothamBold,
  TextScaled=true,
  TextXAlignment=Enum.TextXAlignment.Right,
  ZIndex=14,
 })
 textConstraint(footer,8,13)

 local operatorPanel=make("Frame",root,{
  Name="OperatorPreviewPanel",
  Position=UDim2.fromScale(.028,.285),
  Size=UDim2.fromScale(.298,.585),
  BackgroundColor3=Color3.fromRGB(6,10,14),
  BackgroundTransparency=.02,
  BorderSizePixel=0,
  ClipsDescendants=true,
  Visible=false,
  ZIndex=40,
 })
 corner(operatorPanel,10)
 stroke(operatorPanel,Color3.fromRGB(63,73,82),.2,1)
 make("UIGradient",operatorPanel,{
  Color=ColorSequence.new(Color3.fromRGB(17,23,29),Color3.fromRGB(4,7,10)),
  Rotation=90,
 })
 make("Frame",operatorPanel,{
  Size=UDim2.new(1,0,0,3),
  BackgroundColor3=COLORS.red,
  BorderSizePixel=0,
  ZIndex=44,
 })
 local operatorTag=make("TextLabel",operatorPanel,{
  Position=UDim2.fromScale(.055,.035),
  Size=UDim2.fromScale(.9,.035),
  BackgroundTransparency=1,
  Text="OPERADOR // BLACKWOOD",
  TextColor3=COLORS.redBright,
  Font=Enum.Font.GothamBold,
  TextScaled=true,
  TextXAlignment=Enum.TextXAlignment.Left,
  ZIndex=46,
 })
 textConstraint(operatorTag,8,12)
 local operatorName=make("TextLabel",operatorPanel,{
  Position=UDim2.fromScale(.055,.078),
  Size=UDim2.fromScale(.9,.06),
  BackgroundTransparency=1,
  Text=string.upper(player.DisplayName),
  TextColor3=COLORS.white,
  Font=Enum.Font.GothamBlack,
  TextScaled=true,
  TextXAlignment=Enum.TextXAlignment.Left,
  ZIndex=46,
 })
 textConstraint(operatorName,14,25)

 local operatorBackdrop=make("Frame",operatorPanel,{
  Position=UDim2.fromScale(.045,.16),
  Size=UDim2.fromScale(.91,.68),
  BackgroundColor3=Color3.fromRGB(18,25,32),
  BorderSizePixel=0,
  ClipsDescendants=true,
  ZIndex=41,
 })
 corner(operatorBackdrop,8)
 stroke(operatorBackdrop,Color3.fromRGB(75,87,97),.32,1)
 make("UIGradient",operatorBackdrop,{
  Color=ColorSequence.new({
   ColorSequenceKeypoint.new(0,Color3.fromRGB(37,47,57)),
   ColorSequenceKeypoint.new(.58,Color3.fromRGB(14,20,26)),
   ColorSequenceKeypoint.new(1,Color3.fromRGB(6,9,13)),
  }),
  Rotation=90,
 })
 make("Frame",operatorBackdrop,{
  AnchorPoint=Vector2.new(.5,1),
  Position=UDim2.fromScale(.5,1),
  Size=UDim2.fromScale(.94,.22),
  BackgroundColor3=Color3.fromRGB(117,18,28),
  BackgroundTransparency=.76,
  BorderSizePixel=0,
  ZIndex=42,
 })
 local operatorViewport=make("ViewportFrame",operatorPanel,{
  Position=UDim2.fromScale(.045,.16),
  Size=UDim2.fromScale(.91,.68),
  BackgroundTransparency=1,
  BorderSizePixel=0,
  Ambient=Color3.fromRGB(175,184,197),
  LightColor=Color3.fromRGB(255,220,184),
  LightDirection=Vector3.new(-.75,-.45,-1),
  ZIndex=43,
 })
 corner(operatorViewport,8)
 operatorViewport.ClipsDescendants=true
 local operatorWeaponLabel=make("TextLabel",operatorPanel,{
  Position=UDim2.fromScale(.055,.865),
  Size=UDim2.fromScale(.89,.04),
  BackgroundTransparency=1,
  Text="ARMAMENTO // MP5",
  TextColor3=COLORS.white,
  Font=Enum.Font.GothamBlack,
  TextScaled=true,
  TextXAlignment=Enum.TextXAlignment.Left,
  ZIndex=46,
 })
 textConstraint(operatorWeaponLabel,9,15)
 local operatorMode=make("TextLabel",operatorPanel,{
  Position=UDim2.fromScale(.055,.915),
  Size=UDim2.fromScale(.89,.03),
  BackgroundTransparency=1,
  Text="POSE OFICIAL ACS  //  PRÉVIA DO JOGADOR",
  TextColor3=COLORS.dim,
  Font=Enum.Font.GothamBold,
  TextScaled=true,
  TextXAlignment=Enum.TextXAlignment.Left,
  ZIndex=46,
 })
 textConstraint(operatorMode,7,10)

 local arsenalPage=make("Frame",root,{
  Name="ArsenalPage",
  Position=UDim2.fromScale(.24,.18),
  Size=UDim2.fromScale(.725,.7),
  BackgroundColor3=COLORS.panel,
  BackgroundTransparency=.04,
  BorderSizePixel=0,
  Visible=false,
  ZIndex=40,
 })
 corner(arsenalPage,10)
 stroke(arsenalPage,Color3.fromRGB(76,84,92),.16,1)
 make("UIGradient",arsenalPage,{
  Color=ColorSequence.new(Color3.fromRGB(15,18,22),Color3.fromRGB(5,8,11)),
  Rotation=90,
 })
 make("Frame",arsenalPage,{
  Size=UDim2.new(1,0,0,3),
  BackgroundColor3=COLORS.red,
  BorderSizePixel=0,
  ZIndex=41,
 })

 local arsenalTag=make("TextLabel",arsenalPage,{
  Position=UDim2.fromScale(.035,.035),
  Size=UDim2.fromScale(.4,.04),
  BackgroundTransparency=1,
  Text="ARSENAL // BLACKWOOD",
  TextColor3=COLORS.redBright,
  Font=Enum.Font.GothamBold,
  TextScaled=true,
  TextXAlignment=Enum.TextXAlignment.Left,
  ZIndex=42,
 })
 textConstraint(arsenalTag,9,14)
 local arsenalTitle=make("TextLabel",arsenalPage,{
  Position=UDim2.fromScale(.035,.08),
  Size=UDim2.fromScale(.52,.075),
  BackgroundTransparency=1,
  Text="ESCOLHA SEU ARMAMENTO",
  TextColor3=COLORS.white,
  Font=Enum.Font.GothamBlack,
  TextScaled=true,
  TextXAlignment=Enum.TextXAlignment.Left,
  ZIndex=42,
 })
 textConstraint(arsenalTitle,18,34)

 local backButton=make("TextButton",arsenalPage,{
  AnchorPoint=Vector2.new(1,0),
  Position=UDim2.fromScale(.965,.055),
  Size=UDim2.fromScale(.14,.065),
  BackgroundColor3=Color3.fromRGB(21,25,29),
  BorderSizePixel=0,
  Text="‹  VOLTAR",
  TextColor3=COLORS.white,
  Font=Enum.Font.GothamBold,
  TextScaled=true,
  AutoButtonColor=false,
  ZIndex=43,
 })
 corner(backButton,6)
 stroke(backButton,COLORS.border,.2,1)
 textConstraint(backButton,9,15)

 local weaponList=make("ScrollingFrame",arsenalPage,{
  Position=UDim2.fromScale(.035,.19),
  Size=UDim2.fromScale(.29,.755),
  BackgroundTransparency=1,
  BorderSizePixel=0,
  CanvasSize=UDim2.new(),
  AutomaticCanvasSize=Enum.AutomaticSize.Y,
  ScrollingDirection=Enum.ScrollingDirection.Y,
  ScrollBarThickness=3,
  ScrollBarImageColor3=COLORS.redBright,
  ScrollBarImageTransparency=.2,
  VerticalScrollBarInset=Enum.ScrollBarInset.ScrollBar,
  ElasticBehavior=Enum.ElasticBehavior.WhenScrollable,
  ClipsDescendants=true,
  ZIndex=42,
 })
 make("UIPadding",weaponList,{
  PaddingTop=UDim.new(0,2),
  PaddingBottom=UDim.new(0,2),
  PaddingRight=UDim.new(0,6),
 })
 make("UIListLayout",weaponList,{
  Padding=UDim.new(0,8),
  SortOrder=Enum.SortOrder.LayoutOrder,
 })

 local viewportBackdrop=make("Frame",arsenalPage,{
  Position=UDim2.fromScale(.35,.18),
  Size=UDim2.fromScale(.615,.53),
  BackgroundColor3=Color3.fromRGB(16,22,28),
  BorderSizePixel=0,
  ClipsDescendants=true,
  ZIndex=41,
 })
 corner(viewportBackdrop,8)
 stroke(viewportBackdrop,Color3.fromRGB(83,95,105),.22,1)
 make("UIGradient",viewportBackdrop,{
  Color=ColorSequence.new({
   ColorSequenceKeypoint.new(0,Color3.fromRGB(42,51,60)),
   ColorSequenceKeypoint.new(.52,Color3.fromRGB(20,27,34)),
   ColorSequenceKeypoint.new(1,Color3.fromRGB(8,12,16)),
  }),
  Rotation=90,
 })
 make("Frame",viewportBackdrop,{
  AnchorPoint=Vector2.new(1,.5),
  Position=UDim2.fromScale(1,.52),
  Size=UDim2.fromScale(.018,.72),
  BackgroundColor3=COLORS.red,
  BackgroundTransparency=.15,
  BorderSizePixel=0,
  ZIndex=43,
 })
 for index=1,6 do
  make("Frame",viewportBackdrop,{
   Position=UDim2.fromScale(0,index/7),
   Size=UDim2.new(1,0,0,1),
   BackgroundColor3=Color3.fromRGB(140,157,168),
   BackgroundTransparency=.92,
   BorderSizePixel=0,
   ZIndex=42,
  })
 end
 local previewModeLabel=make("TextLabel",viewportBackdrop,{
  Position=UDim2.fromScale(.035,.035),
  Size=UDim2.fromScale(.48,.045),
  BackgroundTransparency=1,
  Text="CENÁRIO // CELEIRO DO HOBGOBLIN",
  TextColor3=Color3.fromRGB(171,184,193),
  Font=Enum.Font.GothamBold,
  TextScaled=true,
  TextXAlignment=Enum.TextXAlignment.Left,
  ZIndex=44,
 })

 local viewport=make("ViewportFrame",arsenalPage,{
  Position=UDim2.fromScale(.35,.18),
  Size=UDim2.fromScale(.615,.53),
  BackgroundTransparency=1,
  BorderSizePixel=0,
  Ambient=Color3.fromRGB(185,192,202),
  LightColor=Color3.fromRGB(255,226,188),
  LightDirection=Vector3.new(-.45,-.7,-1),
  ZIndex=43,
 })
 corner(viewport,8)
 viewport.ClipsDescendants=true

 -- A inspeção 3D usa outra camada. Assim o lobby, o avatar e a câmera
 -- permanecem vivos quando o jogador alterna entre PERSONAGEM e 3D.
 local weaponViewport=make("ViewportFrame",arsenalPage,{
  Position=UDim2.fromScale(.35,.18),
  Size=UDim2.fromScale(.615,.53),
  BackgroundTransparency=1,
  BorderSizePixel=0,
  Ambient=Color3.fromRGB(185,192,202),
  LightColor=Color3.fromRGB(255,226,188),
  LightDirection=Vector3.new(-.45,-.7,-1),
  Visible=false,
  ZIndex=43,
 })
 corner(weaponViewport,8)
 weaponViewport.ClipsDescendants=true

 local characterModeButton=make("TextButton",arsenalPage,{
  Position=UDim2.fromScale(.742,.205),
  Size=UDim2.fromScale(.135,.055),
  BackgroundColor3=COLORS.redDark,
  BorderSizePixel=0,
  Text="●  PERSONAGEM",
  TextColor3=COLORS.white,
  Font=Enum.Font.GothamBold,
  TextScaled=true,
  AutoButtonColor=false,
  ZIndex=47,
 })
 corner(characterModeButton,5)
 local characterModeStroke=stroke(characterModeButton,COLORS.redBright,.05,1)
 textConstraint(characterModeButton,8,13)
 local weaponModeButton=make("TextButton",arsenalPage,{
  Position=UDim2.fromScale(.885,.205),
  Size=UDim2.fromScale(.064,.055),
  BackgroundColor3=Color3.fromRGB(9,13,17),
  BorderSizePixel=0,
  Text="◇  3D",
  TextColor3=COLORS.white,
  Font=Enum.Font.GothamBold,
  TextScaled=true,
  AutoButtonColor=false,
  ZIndex=47,
 })
 corner(weaponModeButton,5)
 local weaponModeStroke=stroke(weaponModeButton,COLORS.border,.2,1)
 textConstraint(weaponModeButton,8,13)

 local viewBadge=make("Frame",arsenalPage,{
  Position=UDim2.fromScale(.755,.57),
  Size=UDim2.fromScale(.19,.075),
  BackgroundColor3=Color3.fromRGB(5,8,11),
  BackgroundTransparency=.18,
  BorderSizePixel=0,
  ZIndex=46,
 })
 corner(viewBadge,5)
 stroke(viewBadge,Color3.fromRGB(88,98,106),.42,1)
 make("Frame",viewBadge,{
  Size=UDim2.new(0,3,1,0),
  BackgroundColor3=COLORS.red,
  BorderSizePixel=0,
  ZIndex=47,
 })
 local viewBadgeText=make("TextLabel",viewBadge,{
  Position=UDim2.fromScale(.08,.18),
  Size=UDim2.fromScale(.86,.62),
  BackgroundTransparency=1,
  Text="CELEIRO DO HOBGOBLIN\nPOSE OFICIAL ACS",
  TextColor3=Color3.fromRGB(192,199,203),
  Font=Enum.Font.GothamBold,
  TextScaled=true,
  TextWrapped=true,
  TextXAlignment=Enum.TextXAlignment.Left,
  TextYAlignment=Enum.TextYAlignment.Center,
  ZIndex=47,
 })
 textConstraint(viewBadgeText,7,11)
 local arsenalMode="CHARACTER"

 local weaponTitle=make("TextLabel",arsenalPage,{
  Position=UDim2.fromScale(.615,.73),
  Size=UDim2.fromScale(.19,.055),
  BackgroundTransparency=1,
  Text="",
  TextColor3=COLORS.white,
  Font=Enum.Font.GothamBlack,
  TextScaled=true,
  TextXAlignment=Enum.TextXAlignment.Left,
  ZIndex=42,
 })
 textConstraint(weaponTitle,17,30)
 local weaponClass=make("TextLabel",arsenalPage,{
  Position=UDim2.fromScale(.615,.785),
  Size=UDim2.fromScale(.2,.03),
  BackgroundTransparency=1,
  Text="",
  TextColor3=COLORS.redBright,
  Font=Enum.Font.GothamBold,
  TextScaled=true,
  TextXAlignment=Enum.TextXAlignment.Left,
  ZIndex=42,
 })
 textConstraint(weaponClass,8,13)
 local weaponDescription=make("TextLabel",arsenalPage,{
  Position=UDim2.fromScale(.615,.825),
  Size=UDim2.fromScale(.195,.115),
  BackgroundTransparency=1,
  Text="",
  TextColor3=COLORS.muted,
  Font=Enum.Font.GothamMedium,
  TextScaled=true,
  TextWrapped=true,
  TextXAlignment=Enum.TextXAlignment.Left,
  TextYAlignment=Enum.TextYAlignment.Top,
  ZIndex=42,
 })
 textConstraint(weaponDescription,9,14)

 local specBox=make("Frame",arsenalPage,{
  Position=UDim2.fromScale(.825,.735),
  Size=UDim2.fromScale(.14,.115),
  BackgroundColor3=Color3.fromRGB(10,13,17),
  BackgroundTransparency=.05,
  BorderSizePixel=0,
  ZIndex=42,
 })
 corner(specBox,6)
 stroke(specBox,COLORS.border,.4,1)
 local ammoLabel=make("TextLabel",specBox,{
  Position=UDim2.fromScale(.07,.12),
  Size=UDim2.fromScale(.86,.3),
  BackgroundTransparency=1,
  Text="",
  TextColor3=COLORS.white,
  Font=Enum.Font.GothamBlack,
  TextScaled=true,
  TextXAlignment=Enum.TextXAlignment.Left,
  ZIndex=43,
 })
 textConstraint(ammoLabel,10,16)
 local roleLabel=make("TextLabel",specBox,{
  Position=UDim2.fromScale(.07,.52),
  Size=UDim2.fromScale(.86,.24),
  BackgroundTransparency=1,
  Text="",
  TextColor3=COLORS.muted,
  Font=Enum.Font.GothamBold,
  TextScaled=true,
  TextWrapped=true,
  TextXAlignment=Enum.TextXAlignment.Left,
  ZIndex=43,
 })
 textConstraint(roleLabel,7,11)

 local equipButton=make("TextButton",arsenalPage,{
  Position=UDim2.fromScale(.825,.875),
  Size=UDim2.fromScale(.14,.075),
  BackgroundColor3=COLORS.red,
  BorderSizePixel=0,
  Text="EQUIPAR",
  TextColor3=COLORS.white,
  Font=Enum.Font.GothamBlack,
  TextScaled=true,
  AutoButtonColor=false,
  ZIndex=43,
 })
 corner(equipButton,6)
 local equipStroke=stroke(equipButton,COLORS.redBright,.08,1)
 textConstraint(equipButton,11,18)

 local cardRefs={}
 local arsenalPreview=selectedWeapon
 local refreshArsenal
 local statNames={"CADÊNCIA","DANO","MOBILIDADE","CONTROLE"}

 for index,weaponId in ipairs(WEAPON_ORDER) do
  local data=WEAPONS[weaponId]
  local card=make("TextButton",weaponList,{
   Size=UDim2.new(1,-8,0,80),
   LayoutOrder=index,
   BackgroundColor3=COLORS.panelSoft,
   BackgroundTransparency=.08,
   BorderSizePixel=0,
   Text="",
   AutoButtonColor=false,
   ZIndex=43,
  })
  corner(card,7)
  local cardStroke=stroke(card,COLORS.border,.3,1)
  local cardAccent=make("Frame",card,{
   Size=UDim2.new(0,3,1,0),
   BackgroundColor3=COLORS.red,
   BackgroundTransparency=1,
   BorderSizePixel=0,
   ZIndex=44,
  })
  make("TextLabel",card,{
   Position=UDim2.fromScale(.06,.14),
   Size=UDim2.fromScale(.18,.22),
   BackgroundTransparency=1,
   Text=string.format("%02d",index),
   TextColor3=COLORS.dim,
   Font=Enum.Font.GothamBlack,
   TextScaled=true,
   TextXAlignment=Enum.TextXAlignment.Left,
   ZIndex=44,
  })
  local cardTitle=make("TextLabel",card,{
   Position=UDim2.fromScale(.25,.12),
   Size=UDim2.fromScale(.38,.28),
   BackgroundTransparency=1,
   Text=data.title,
   TextColor3=COLORS.white,
   Font=Enum.Font.GothamBlack,
   TextScaled=true,
   TextXAlignment=Enum.TextXAlignment.Left,
   ZIndex=44,
  })
  textConstraint(cardTitle,12,21)
  make("TextLabel",card,{
   Position=UDim2.fromScale(.25,.46),
   Size=UDim2.fromScale(.38,.18),
   BackgroundTransparency=1,
   Text=data.class,
   TextColor3=COLORS.muted,
   Font=Enum.Font.GothamBold,
   TextScaled=true,
   TextXAlignment=Enum.TextXAlignment.Left,
   ZIndex=44,
  })
  local cardState=make("TextLabel",card,{
   Position=UDim2.fromScale(.25,.7),
   Size=UDim2.fromScale(.38,.14),
   BackgroundTransparency=1,
   Text="SELECIONAR",
   TextColor3=COLORS.dim,
   Font=Enum.Font.GothamBold,
   TextScaled=true,
   TextXAlignment=Enum.TextXAlignment.Left,
   ZIndex=44,
  })
  local cardPreview=make("ViewportFrame",card,{
   Position=UDim2.fromScale(.63,.13),
   Size=UDim2.fromScale(.33,.72),
   BackgroundTransparency=1,
   BorderSizePixel=0,
   Ambient=Color3.fromRGB(185,192,202),
   LightColor=Color3.fromRGB(255,226,188),
   LightDirection=Vector3.new(-.45,-.7,-1),
   ZIndex=44,
  })
  addPreview(cardPreview,weaponId,true)
  cardRefs[weaponId]={button=card,stroke=cardStroke,state=cardState,accent=cardAccent}
  card.Activated:Connect(function()
   arsenalPreview=weaponId
   refreshArsenal()
  end)
 end

 local statsPanel=make("Frame",arsenalPage,{
  Position=UDim2.fromScale(.35,.735),
  Size=UDim2.fromScale(.245,.2),
  BackgroundColor3=Color3.fromRGB(8,11,14),
  BackgroundTransparency=.15,
  BorderSizePixel=0,
  ZIndex=42,
 })
 corner(statsPanel,7)
 stroke(statsPanel,COLORS.border,.5,1)
 local statFills={}
 for index,name in ipairs(statNames) do
  local y=.09+(index-1)*.23
  make("TextLabel",statsPanel,{
   Position=UDim2.fromScale(.06,y),
   Size=UDim2.fromScale(.3,.14),
   BackgroundTransparency=1,
   Text=name,
   TextColor3=COLORS.dim,
   Font=Enum.Font.GothamBold,
   TextScaled=true,
   TextXAlignment=Enum.TextXAlignment.Left,
   ZIndex=43,
  })
  local track=make("Frame",statsPanel,{
   Position=UDim2.fromScale(.38,y+.035),
   Size=UDim2.fromScale(.55,.06),
   BackgroundColor3=Color3.fromRGB(34,39,44),
   BorderSizePixel=0,
   ZIndex=43,
  })
  corner(track,4)
  local fill=make("Frame",track,{
   Size=UDim2.fromScale(.5,1),
   BackgroundColor3=index==2 and COLORS.orange or COLORS.red,
   BorderSizePixel=0,
   ZIndex=44,
  })
  corner(fill,4)
  statFills[index]=fill
 end

 local function refreshModeControls()
  local characterActive=arsenalMode=="CHARACTER"
  characterModeButton.BackgroundColor3=characterActive and COLORS.redDark or Color3.fromRGB(9,13,17)
  characterModeButton.TextColor3=characterActive and COLORS.white or COLORS.muted
  characterModeStroke.Color=characterActive and COLORS.redBright or COLORS.border
  characterModeStroke.Transparency=characterActive and .04 or .25
  weaponModeButton.BackgroundColor3=characterActive and Color3.fromRGB(9,13,17) or COLORS.redDark
  weaponModeButton.TextColor3=characterActive and COLORS.muted or COLORS.white
  weaponModeStroke.Color=characterActive and COLORS.border or COLORS.redBright
  weaponModeStroke.Transparency=characterActive and .25 or .04
  local title=(WEAPONS[arsenalPreview] and WEAPONS[arsenalPreview].title) or arsenalPreview
  if characterActive then
   previewModeLabel.Text="CENÁRIO // CELEIRO DO HOBGOBLIN"
   viewBadgeText.Text=string.upper(player.DisplayName).."  //  "..title.."\nPOSE OFICIAL ACS"
  else
   previewModeLabel.Text="INSPEÇÃO // MODELO 3D DA ARMA"
   viewBadgeText.Text="MODELO DE INSPEÇÃO  //  "..title.."\nGIRO AUTOMÁTICO"
  end
 end

 local function renderArsenalPreview()
  local characterActive=arsenalMode=="CHARACTER"
  viewport.Visible=characterActive
  weaponViewport.Visible=not characterActive
  refreshModeControls()

  if characterActive then
   -- addOperatorPreview mantém o mesmo WorldModel e troca apenas a arma.
   addOperatorPreview(viewport,arsenalPreview)
  elseif previewWeaponId~=arsenalPreview or not previewModel or not previewModel.Parent then
   previewSpin=0
   previewModel,previewBase=addPreview(weaponViewport,arsenalPreview)
   previewWeaponId=previewModel and arsenalPreview or nil
  end
 end

 refreshArsenal=function()
  local data=WEAPONS[arsenalPreview]
  weaponTitle.Text=data.title
  weaponClass.Text=data.class.."  //  ACS 2.0.1"
  weaponDescription.Text=data.description
  ammoLabel.Text="MUNIÇÃO  "..data.ammo
  roleLabel.Text=data.role
  local unlocked=WeaponCatalog.CanSelect(player,arsenalPreview)
  equipButton.Text=not unlocked and ("REQUER REPUTAÇÃO "..(data.unlockLevel or 1)) or isSelected(arsenalPreview) and "EQUIPADA" or "EQUIPAR"
  roleLabel.Text=(data.slot==3 and "CORPO A CORPO • SLOT 3" or data.slot==2 and "SECUNDÁRIA • SLOT 2" or "PRIMÁRIA • SLOT 1")
  weaponDescription.Text=data.description.."\n"..((data.unlockLevel or 1)>1 and ("DESBLOQUEIO PERMANENTE: REPUTAÇÃO "..data.unlockLevel) or "DISPONÍVEL DESDE O INÍCIO")
  for index,value in ipairs(data.bars) do
   tween(statFills[index],.28,{Size=UDim2.fromScale(value,1)})
  end
  for id,refs in pairs(cardRefs) do
   local active=id==arsenalPreview
   refs.button.BackgroundColor3=active and Color3.fromRGB(38,20,25) or COLORS.panelSoft
   refs.stroke.Color=active and COLORS.redBright or COLORS.border
   refs.stroke.Transparency=active and .03 or .3
   refs.accent.BackgroundTransparency=active and 0 or 1
   refs.state.Text=not WeaponCatalog.CanSelect(player,id) and ("REPUTAÇÃO "..(WEAPONS[id].unlockLevel or 1)) or isSelected(id) and "EQUIPADA" or active and "EM EXIBIÇÃO" or "SELECIONAR"
   refs.state.TextColor3=isSelected(id) and COLORS.redBright or COLORS.dim
  end
  renderArsenalPreview()
 end

 local function showArsenal()
  nav.Visible=false
  tagline.Visible=false
  updateCard.Visible=false
  footer.Visible=false
  arsenalPreview=selectedWeapon
  arsenalMode="CHARACTER"
  operatorPanel.Visible=false
  arsenalPage.Visible=true
  arsenalPage.Position=UDim2.fromScale(.27,.18)
  arsenalPage.BackgroundTransparency=.24
  tween(arsenalPage,.24,{Position=UDim2.fromScale(.24,.18),BackgroundTransparency=.04})
  refreshArsenal()
 end

 local function hideArsenal()
  arsenalPage.Visible=false
  operatorPanel.Visible=false
  nav.Visible=true
  tagline.Visible=true
  updateCard.Visible=true
  footer.Visible=true
  equippedLine.Text="EQUIPADO  //  "..selectedWeapon
  if player:GetAttribute("ExtractionLocked")~=true then
   playDescription.Text="Entrar com "..selectedWeapon.." na operação."
  end
 end

 characterModeButton.Activated:Connect(function()
  if arsenalMode=="CHARACTER" then return end
  arsenalMode="CHARACTER"
  renderArsenalPreview()
 end)
 weaponModeButton.Activated:Connect(function()
  if arsenalMode=="WEAPON" then return end
  arsenalMode="WEAPON"
  renderArsenalPreview()
 end)
 characterModeButton.MouseEnter:Connect(function()
  if arsenalMode~="CHARACTER" then tween(characterModeButton,.12,{BackgroundColor3=Color3.fromRGB(29,22,25)}) end
 end)
 characterModeButton.MouseLeave:Connect(function() refreshModeControls() end)
 weaponModeButton.MouseEnter:Connect(function()
  if arsenalMode~="WEAPON" then tween(weaponModeButton,.12,{BackgroundColor3=Color3.fromRGB(29,22,25)}) end
 end)
 weaponModeButton.MouseLeave:Connect(function() refreshModeControls() end)

 arsenalButton.Activated:Connect(showArsenal)
 backButton.Activated:Connect(hideArsenal)
 equipButton.Activated:Connect(function()
  if not WeaponCatalog.CanSelect(player,arsenalPreview) then return end
  local slot=WEAPONS[arsenalPreview].slot or 1
  menuSlots[slot]=arsenalPreview
  if slot==1 then selectedWeapon=arsenalPreview end
  selectWeaponRemote:FireServer(arsenalPreview)
  equippedLine.Text="EQUIPADO  //  "..selectedWeapon
  if player:GetAttribute("ExtractionLocked")~=true then
   playDescription.Text="Entrar com "..selectedWeapon.." na operação."
  end
  equipButton.Text="EQUIPADA"
  equipButton.BackgroundColor3=Color3.fromRGB(113,15,29)
  tween(equipButton,.16,{BackgroundColor3=COLORS.red})
  refreshArsenal()
 end)
 equipButton.MouseEnter:Connect(function()
  equipStroke.Transparency=0
  tween(equipButton,.12,{BackgroundColor3=COLORS.redBright})
 end)
 equipButton.MouseLeave:Connect(function()
  equipStroke.Transparency=.08
  tween(equipButton,.12,{BackgroundColor3=COLORS.red})
 end)
 backButton.MouseEnter:Connect(function() tween(backButton,.12,{BackgroundColor3=Color3.fromRGB(37,42,47)}) end)
 backButton.MouseLeave:Connect(function() tween(backButton,.12,{BackgroundColor3=Color3.fromRGB(21,25,29)}) end)

 local function updatePlayState()
  local locked=player:GetAttribute("ExtractionLocked")==true
  playButton.Active=not locked
  if locked then
   playTitle.Text="OPERAÇÃO CONCLUÍDA"
   playDescription.Text="Aguarde a próxima mobilização."
   playButton.BackgroundColor3=Color3.fromRGB(35,37,39)
  else
   playTitle.Text="JOGAR"
   playDescription.Text="Entrar com "..selectedWeapon.." na operação."
   playButton.BackgroundColor3=COLORS.redDark
  end
 end
 updatePlayState()

 if devWaveButton and devWaveInput then
  devWaveButton.Activated:Connect(function()
   if starting or player:GetAttribute("ExtractionLocked")==true then return end
   if player:GetAttribute("AwaitingRespawn")==true or player:GetAttribute("WaveRespawnLocked")==true then return end
   local chosenWave=math.clamp(math.floor(tonumber(devWaveInput.Text) or 1),1,999)
   devWaveInput.Text=tostring(chosenWave)
   starting=true
   devWaveButton.Active=false
   devWaveInput.TextEditable=false
   devWaveButton.Text="INICIANDO ONDA "..chosenWave.."..."
   playTitle.Text="PREPARANDO..."
   playDescription.Text="Entrada privada diretamente na onda "..chosenWave.."."
   menuPlay:FireServer(selectedWeapon,chosenWave)
   task.delay(3,function()
    if gui and gui.Parent and player:GetAttribute("InArena")~=true then
     starting=false
     devWaveButton.Active=true
     devWaveInput.TextEditable=true
     devWaveButton.Text="INICIAR NESTA ONDA"
     updatePlayState()
    end
   end)
  end)
 end

 playButton.Activated:Connect(function()
  if starting or player:GetAttribute("ExtractionLocked")==true then return end
  if player:GetAttribute("AwaitingRespawn")==true or player:GetAttribute("WaveRespawnLocked")==true then return end
  starting=true
  playTitle.Text="PREPARANDO..."
  playDescription.Text="Carregando "..selectedWeapon.." e entrando na área."
  playButton.Active=false
  local fade=make("Frame",root,{
   Size=UDim2.fromScale(1,1),
   BackgroundColor3=COLORS.black,
   BackgroundTransparency=1,
   BorderSizePixel=0,
   ZIndex=100,
  })
  tween(fade,.35,{BackgroundTransparency=.18})
  menuPlay:FireServer(selectedWeapon)
  task.delay(3,function()
   if gui and gui.Parent and player:GetAttribute("InArena")~=true then
    starting=false
    fade:Destroy()
    updatePlayState()
   end
  end)
 end)

 local thisMenu=gui
 task.spawn(function()
  local stats=player:WaitForChild("leaderstats",15)
  if not stats or gui~=thisMenu then return end
  local data=stats:FindFirstChild("Dados") or stats:WaitForChild("Dados",10)
  local best=stats:FindFirstChild("MelhorOnda") or stats:WaitForChild("MelhorOnda",10)
  if gui~=thisMenu or not data or not best or not levelLabel.Parent then return end
  local function refreshProfile()
   if gui~=thisMenu or not levelLabel.Parent then return end
   local value=data.Value
   local level,currentThreshold,nextThreshold=WeaponCatalog.GetPlayerLevel(player)
   levelLabel.Text=string.format("REPUTAÇÃO %02d  •  ONDA %02d",level,best.Value)
   currencyLabel.Text=tostring(value)
   local rep=player:FindFirstChild("HobgoblinProfile")
   local half=rep and rep:FindFirstChild("ReputationHalfUnits")
   xpFill.Size=UDim2.fromScale(nextThreshold>currentThreshold and math.clamp(((half and half.Value or 0)/2-currentThreshold)/(nextThreshold-currentThreshold),0,1) or 1,1)
  end
  local profile=player:WaitForChild("HobgoblinProfile",10)
  local reputation=profile and profile:WaitForChild("ReputationHalfUnits",10)
  if reputation then table.insert(profileConnections,reputation.Changed:Connect(function() refreshProfile();if arsenalPage.Visible then refreshArsenal() end end)) end
  table.insert(profileConnections,data:GetPropertyChangedSignal("Value"):Connect(refreshProfile))
  table.insert(profileConnections,best:GetPropertyChangedSignal("Value"):Connect(refreshProfile))
  refreshProfile()
 end)

 logo.Position=UDim2.fromScale(.034,-.03)
 nav.Position=UDim2.fromScale(-.31,.292)
 tween(logo,.45,{Position=UDim2.fromScale(.034,.038)})
 tween(nav,.52,{Position=UDim2.fromScale(.033,.292)})
 local fadeIn=make("Frame",root,{
  Size=UDim2.fromScale(1,1),
  BackgroundColor3=COLORS.black,
  BorderSizePixel=0,
  ZIndex=99,
 })
 tween(fadeIn,.65,{BackgroundTransparency=1})
 task.delay(.7,function() if fadeIn.Parent then fadeIn:Destroy() end end)

 menuGuard=RunService.RenderStepped:Connect(function(dt)
  if player:GetAttribute("InArena")~=true then
   UserInputService.MouseBehavior=Enum.MouseBehavior.Default
   UserInputService.MouseIconEnabled=true
  end
  local currentCamera=workspace.CurrentCamera
  if currentCamera and gui then
   local viewportSize=currentCamera.ViewportSize
   local mouse=UserInputService:GetMouseLocation()
   local x=viewportSize.X>0 and math.clamp(mouse.X/viewportSize.X-.5,-.5,.5) or 0
   local y=viewportSize.Y>0 and math.clamp(mouse.Y/viewportSize.Y-.5,-.5,.5) or 0
   currentCamera.CFrame=menuCameraBase*CFrame.Angles(math.rad(-y*.55),math.rad(-x*.8),0)
  end
  if arsenalPage.Visible and weaponViewport.Visible and previewModel and previewBase and previewModel.Parent then
   previewSpin+=dt*.16
   previewModel:PivotTo(previewBase*CFrame.Angles(0,previewSpin,math.sin(os.clock()*.7)*.008))
  end
 end)
end

player:GetAttributeChangedSignal("InArena"):Connect(function()
 if player:GetAttribute("InArena")==true then
  enterArenaUI()
 else
  task.defer(showMenu)
 end
end)

player:GetAttributeChangedSignal("AwaitingRespawn"):Connect(function()
 if player:GetAttribute("AwaitingRespawn")~=true and player:GetAttribute("InArena")~=true then
  task.defer(showMenu)
 end
end)

player:GetAttributeChangedSignal("ExtractionLocked"):Connect(function()
 if player:GetAttribute("InArena")~=true then
  clearMenu()
  task.defer(showMenu)
 end
end)

player.CharacterAdded:Connect(function()
 task.wait(.15)
 if player:GetAttribute("InArena")~=true then showMenu() end
end)

if player:GetAttribute("InArena")==true then
 enterArenaUI()
else
 showMenu()
end

