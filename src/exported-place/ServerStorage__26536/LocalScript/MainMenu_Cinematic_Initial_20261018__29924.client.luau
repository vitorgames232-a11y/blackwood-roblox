local Players=game:GetService("Players")
local ReplicatedStorage=game:GetService("ReplicatedStorage")
local TweenService=game:GetService("TweenService")
local RunService=game:GetService("RunService")
local Lighting=game:GetService("Lighting")
local UserInputService=game:GetService("UserInputService")
local StarterGui=game:GetService("StarterGui")

local player=Players.LocalPlayer
local menuPlay=ReplicatedStorage:WaitForChild("CreatureGameRemotes"):WaitForChild("MenuPlay")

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

local WEAPONS={
 MP5={
  title="MP5",
  class="SUBMETRALHADORA",
  description="Leve, rápida e ideal para limpar os corredores apertados da fazenda.",
  ammo="30 / 90",
  role="CURTA E MÉDIA DISTÂNCIA",
  bars={.91,.57,.93},
 },
 HK416={
  title="HK416",
  class="FUZIL DE ASSALTO",
  description="Controle e precisão para conter grupos antes que alcancem a equipe.",
  ammo="30 / 90",
  role="MÉDIA E LONGA DISTÂNCIA",
  bars={.78,.84,.69},
 },
}
local WEAPON_ORDER={"MP5","HK416"}

local storedSelection=player:GetAttribute("SelectedWeapon")
local selectedWeapon=WEAPONS[storedSelection] and storedSelection or "MP5"
local gui
local menuGuard
local blur
local colorGrade
local depth
local starting=false
local profileConnections={}
local previewModel
local previewBase
local previewSpin=0
local menuCameraBase=CFrame.lookAt(Vector3.new(38,23,184),Vector3.new(0,7,18))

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
end

local function addPreview(viewport,weaponId)
 for _,child in ipairs(viewport:GetChildren()) do
  if child:IsA("WorldModel") or child:IsA("Camera") then child:Destroy() end
 end
 local folder=ReplicatedStorage:WaitForChild("WeaponPreviewModels")
 local sourceModel=folder:FindFirstChild(weaponId)
 if not sourceModel then return nil,nil end

 local world=Instance.new("WorldModel")
 world.Name="WeaponWorld"
 world.Parent=viewport

 local preview=sourceModel:Clone()
 preview.Name="ShowcaseWeapon"
 preview.Parent=world
 for _,item in ipairs(preview:GetDescendants()) do
  if item:IsA("BaseScript") or item:IsA("Constraint") or item:IsA("JointInstance") then
   item:Destroy()
  elseif item:IsA("BasePart") then
   local lower=string.lower(item.Name)
   if string.find(lower,"forearm",1,true) or string.find(lower,"glove",1,true) then
    item:Destroy()
   else
    item.Anchored=true
    item.CanCollide=false
    item.CanTouch=false
    item.CanQuery=false
    item.CastShadow=true
   end
  end
 end

 if not preview:IsA("Model") then return nil,nil end
 preview:PivotTo(CFrame.Angles(math.rad(-3),math.rad(-18),math.rad(-4)))
 local boxCF,size=preview:GetBoundingBox()
 local longest=math.max(size.X,size.Y,size.Z)
 local distance=math.max(5,longest*1.52)

 local camera=Instance.new("Camera")
 camera.Name="ArsenalCamera"
 camera.FieldOfView=24
 camera.CFrame=CFrame.lookAt(
  boxCF.Position+Vector3.new(distance*.22,distance*.12,distance),
  boxCF.Position+Vector3.new(0,size.Y*.02,0)
 )
 camera.Parent=viewport
 viewport.CurrentCamera=camera
 return preview,preview:GetPivot()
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
  StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Backpack,true)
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
 blur.Size=4
 blur.Parent=Lighting
 colorGrade=Instance.new("ColorCorrectionEffect")
 colorGrade.Name="MenuColorGrade"
 colorGrade.Brightness=-.09
 colorGrade.Contrast=.2
 colorGrade.Saturation=-.27
 colorGrade.TintColor=Color3.fromRGB(193,211,232)
 colorGrade.Parent=Lighting
 depth=Instance.new("DepthOfFieldEffect")
 depth.Name="MenuDepth"
 depth.FocusDistance=90
 depth.InFocusRadius=35
 depth.NearIntensity=.05
 depth.FarIntensity=.18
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

 local arsenalPage=make("Frame",root,{
  Name="ArsenalPage",
  Position=UDim2.fromScale(.355,.19),
  Size=UDim2.fromScale(.61,.69),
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

 local weaponList=make("Frame",arsenalPage,{
  Position=UDim2.fromScale(.035,.19),
  Size=UDim2.fromScale(.29,.65),
  BackgroundTransparency=1,
  ZIndex=42,
 })

 local viewport=make("ViewportFrame",arsenalPage,{
  Position=UDim2.fromScale(.35,.18),
  Size=UDim2.fromScale(.615,.49),
  BackgroundColor3=Color3.fromRGB(7,11,15),
  BackgroundTransparency=.04,
  BorderSizePixel=0,
  Ambient=Color3.fromRGB(115,121,126),
  LightColor=Color3.fromRGB(255,229,196),
  LightDirection=Vector3.new(-1,-.55,-1),
  ZIndex=42,
 })
 corner(viewport,8)
 stroke(viewport,COLORS.border,.3,1)
 make("UIGradient",viewport,{
  Color=ColorSequence.new(Color3.fromRGB(25,33,40),Color3.fromRGB(5,8,11)),
  Rotation=90,
 })
 for index=1,6 do
  make("Frame",viewport,{
   Position=UDim2.fromScale(0,index/7),
   Size=UDim2.new(1,0,0,1),
   BackgroundColor3=Color3.fromRGB(104,123,136),
   BackgroundTransparency=.94,
   BorderSizePixel=0,
   ZIndex=44,
  })
 end
 make("TextLabel",viewport,{
  Position=UDim2.fromScale(.035,.035),
  Size=UDim2.fromScale(.3,.045),
  BackgroundTransparency=1,
  Text="PRÉVIA / 3D",
  TextColor3=COLORS.dim,
  Font=Enum.Font.GothamBold,
  TextScaled=true,
  TextXAlignment=Enum.TextXAlignment.Left,
  ZIndex=45,
 })

 local weaponTitle=make("TextLabel",arsenalPage,{
  Position=UDim2.fromScale(.35,.705),
  Size=UDim2.fromScale(.35,.06),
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
  Position=UDim2.fromScale(.35,.765),
  Size=UDim2.fromScale(.35,.032),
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
  Position=UDim2.fromScale(.35,.81),
  Size=UDim2.fromScale(.36,.095),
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
  Position=UDim2.fromScale(.725,.705),
  Size=UDim2.fromScale(.24,.12),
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
  Position=UDim2.fromScale(.725,.845),
  Size=UDim2.fromScale(.24,.075),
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
 local statNames={"CADÊNCIA","DANO","MOBILIDADE"}

 for index,weaponId in ipairs(WEAPON_ORDER) do
  local data=WEAPONS[weaponId]
  local card=make("TextButton",weaponList,{
   Position=UDim2.fromScale(0,(index-1)*.255),
   Size=UDim2.fromScale(1,.22),
   BackgroundColor3=COLORS.panelSoft,
   BackgroundTransparency=.08,
   BorderSizePixel=0,
   Text="",
   AutoButtonColor=false,
   ZIndex=43,
  })
  corner(card,7)
  local cardStroke=stroke(card,COLORS.border,.3,1)
  make("Frame",card,{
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
   Size=UDim2.fromScale(.68,.28),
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
   Size=UDim2.fromScale(.68,.18),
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
   Size=UDim2.fromScale(.68,.14),
   BackgroundTransparency=1,
   Text="SELECIONAR",
   TextColor3=COLORS.dim,
   Font=Enum.Font.GothamBold,
   TextScaled=true,
   TextXAlignment=Enum.TextXAlignment.Left,
   ZIndex=44,
  })
  cardRefs[weaponId]={button=card,stroke=cardStroke,state=cardState}
  card.Activated:Connect(function()
   arsenalPreview=weaponId
   refreshArsenal()
  end)
 end

 local statsPanel=make("Frame",weaponList,{
  Position=UDim2.fromScale(0,.55),
  Size=UDim2.fromScale(1,.35),
  BackgroundColor3=Color3.fromRGB(8,11,14),
  BackgroundTransparency=.15,
  BorderSizePixel=0,
  ZIndex=42,
 })
 corner(statsPanel,7)
 stroke(statsPanel,COLORS.border,.5,1)
 local statFills={}
 for index,name in ipairs(statNames) do
  local y=.15+(index-1)*.27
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

 refreshArsenal=function()
  local data=WEAPONS[arsenalPreview]
  weaponTitle.Text=data.title
  weaponClass.Text=data.class.."  //  ACS 2.0.1"
  weaponDescription.Text=data.description
  ammoLabel.Text="MUNIÇÃO  "..data.ammo
  roleLabel.Text=data.role
  equipButton.Text=arsenalPreview==selectedWeapon and "EQUIPADA" or "EQUIPAR  "..data.title
  for index,value in ipairs(data.bars) do
   tween(statFills[index],.28,{Size=UDim2.fromScale(value,1)})
  end
  for id,refs in pairs(cardRefs) do
   local active=id==arsenalPreview
   refs.button.BackgroundColor3=active and Color3.fromRGB(38,20,25) or COLORS.panelSoft
   refs.stroke.Color=active and COLORS.redBright or COLORS.border
   refs.stroke.Transparency=active and .03 or .3
   refs.state.Text=id==selectedWeapon and "EQUIPADA" or active and "EM EXIBIÇÃO" or "SELECIONAR"
   refs.state.TextColor3=id==selectedWeapon and COLORS.redBright or COLORS.dim
  end
  previewModel,previewBase=addPreview(viewport,arsenalPreview)
  previewSpin=0
 end

 local function showArsenal()
  nav.Visible=false
  tagline.Visible=false
  updateCard.Visible=false
  footer.Visible=false
  arsenalPreview=selectedWeapon
  arsenalPage.Visible=true
  arsenalPage.Position=UDim2.fromScale(.38,.19)
  arsenalPage.BackgroundTransparency=.24
  tween(arsenalPage,.24,{Position=UDim2.fromScale(.355,.19),BackgroundTransparency=.04})
  refreshArsenal()
 end

 local function hideArsenal()
  arsenalPage.Visible=false
  nav.Visible=true
  tagline.Visible=true
  updateCard.Visible=true
  footer.Visible=true
  previewModel=nil
  previewBase=nil
  equippedLine.Text="EQUIPADO  //  "..selectedWeapon
  if player:GetAttribute("ExtractionLocked")~=true then
   playDescription.Text="Entrar com "..selectedWeapon.." na operação."
  end
 end

 arsenalButton.Activated:Connect(showArsenal)
 backButton.Activated:Connect(hideArsenal)
 equipButton.Activated:Connect(function()
  selectedWeapon=arsenalPreview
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
   local level=math.max(1,math.floor(value/3)+1)
   levelLabel.Text=string.format("NÍVEL %02d  •  ONDA %02d",level,best.Value)
   currencyLabel.Text=tostring(value)
   xpFill.Size=UDim2.fromScale((value%3)/3,1)
  end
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
  if previewModel and previewBase and previewModel.Parent then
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
