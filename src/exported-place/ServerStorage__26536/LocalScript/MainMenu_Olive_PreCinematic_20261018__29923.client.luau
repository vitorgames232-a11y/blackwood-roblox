local Players=game:GetService("Players")
local RS=game:GetService("ReplicatedStorage")
local TweenService=game:GetService("TweenService")
local RunService=game:GetService("RunService")
local Lighting=game:GetService("Lighting")
local UIS=game:GetService("UserInputService")
local StarterGui=game:GetService("StarterGui")

local player=Players.LocalPlayer
local menuPlay=RS:WaitForChild("CreatureGameRemotes"):WaitForChild("MenuPlay")
local selectedWeapon="MP5"
local gui,guard,blur,starting
local profileConnections={}

local COLORS={
 ink=Color3.fromRGB(8,10,8),
 coal=Color3.fromRGB(14,16,13),
 panel=Color3.fromRGB(20,23,18),
 panelRaised=Color3.fromRGB(29,32,25),
 olive=Color3.fromRGB(91,101,67),
 oliveBright=Color3.fromRGB(135,145,91),
 amber=Color3.fromRGB(214,151,55),
 amberSoft=Color3.fromRGB(235,190,103),
 bone=Color3.fromRGB(226,222,207),
 muted=Color3.fromRGB(139,145,130),
 dim=Color3.fromRGB(88,94,82),
 danger=Color3.fromRGB(154,67,46),
}

local WEAPONS={
 MP5={
  title="MP5",
  category="SUBMETRALHADORA  //  ACS 2.0.1",
  ammo="30 / 90 CARTUCHOS",
  role="CURTA E MÉDIA DISTÂNCIA",
  summary="Arma leve com animações ACS, alta cadência e mira integrada para combate dentro da casa.",
  stat="MOBILIDADE ALTA  •  CADÊNCIA RÁPIDA",
  bars={.9,.55,.94},
 },
 HK416={
  title="HK416",
  category="FUZIL DE ASSALTO  //  ACS 2.0.1",
  ammo="30 / 90 CARTUCHOS",
  role="MÉDIA E LONGA DISTÂNCIA",
  summary="Fuzil ACS preciso e estável, indicado para controlar corredores e eliminar ameaças à distância.",
  stat="CONTROLE ALTO  •  DANO CONSISTENTE",
  bars={.78,.82,.7},
 },
}

local function make(class,parent,props)
 local object=Instance.new(class)
 for key,value in pairs(props) do object[key]=value end
 object.Parent=parent
 return object
end

local function corner(parent,radius)
 return make("UICorner",parent,{CornerRadius=UDim.new(0,radius)})
end

local function stroke(parent,color,transparency,thickness)
 return make("UIStroke",parent,{Color=color,Transparency=transparency or 0,Thickness=thickness or 1})
end

local function tween(object,time,properties)
 TweenService:Create(object,TweenInfo.new(time,Enum.EasingStyle.Quart,Enum.EasingDirection.Out),properties):Play()
end

local function clearMenu()
 if guard then guard:Disconnect(); guard=nil end
 for _,connection in ipairs(profileConnections) do connection:Disconnect() end
 table.clear(profileConnections)
 if gui then gui:Destroy(); gui=nil end
 if blur then blur:Destroy(); blur=nil end
end

local function addPreview(viewport,weaponId)
 for _,child in ipairs(viewport:GetChildren()) do
  if child:IsA("WorldModel") or child:IsA("Camera") then child:Destroy() end
 end
 local folder=RS:WaitForChild("WeaponPreviewModels")
 local source=folder:FindFirstChild(weaponId)
 if not source then return nil end
 local world=Instance.new("WorldModel")
 world.Name="WeaponWorld"
 world.Parent=viewport
 local preview=source:Clone()
 preview.Name="ShowcaseWeapon"
 preview.Parent=world
 for _,descendant in ipairs(preview:GetDescendants()) do
  if descendant:IsA("BaseScript") or descendant:IsA("Constraint") or descendant:IsA("JointInstance") then
   descendant:Destroy()
  elseif descendant:IsA("BasePart") then
   local lower=string.lower(descendant.Name)
   if string.find(lower,"forearm",1,true) or string.find(lower,"glove",1,true) then
    descendant:Destroy()
   else
    descendant.Anchored=true
    descendant.CanCollide=false
    descendant.CanTouch=false
    descendant.CanQuery=false
    descendant.CastShadow=true
   end
  end
 end
 if preview:IsA("Model") then
  preview:PivotTo(CFrame.Angles(math.rad(-2),math.rad(-18),math.rad(-4)))
 elseif preview:IsA("BasePart") then
  preview.CFrame=CFrame.Angles(math.rad(-2),math.rad(-18),math.rad(-4))
 end
 local boxCF,size
 if preview:IsA("Model") then
  boxCF,size=preview:GetBoundingBox()
 else
  boxCF,size=preview.CFrame,preview.Size
 end
 size=size or Vector3.new(4,1,2)
 local longest=math.max(size.X,size.Y,size.Z)
 local distance=math.max(4.6,longest*1.42)
 local camera=Instance.new("Camera")
 camera.Name="ShowcaseCamera"
 camera.FieldOfView=25
 camera.CFrame=CFrame.lookAt(
  boxCF.Position+Vector3.new(distance*.26,distance*.12,distance),
  boxCF.Position+Vector3.new(0,size.Y*.02,0)
 )
 camera.Parent=viewport
 viewport.CurrentCamera=camera
 return preview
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
 UIS.MouseBehavior=Enum.MouseBehavior.LockCenter
 UIS.MouseIconEnabled=false
 pcall(function()
  StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Backpack,true)
  StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.PlayerList,true)
 end)
end

local function showMenu()
 if gui or player:GetAttribute("InArena")==true or player:GetAttribute("AwaitingRespawn")==true then return end
 starting=false
 player.CameraMode=Enum.CameraMode.Classic
 player.CameraMinZoomDistance=.5
 player.CameraMaxZoomDistance=12
 UIS.MouseBehavior=Enum.MouseBehavior.Default
 UIS.MouseIconEnabled=true
 pcall(function()
  StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Backpack,false)
  StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.PlayerList,false)
 end)

 local staleBlur=Lighting:FindFirstChild("MenuBlur")
 if staleBlur then staleBlur:Destroy() end
 blur=Instance.new("BlurEffect")
 blur.Name="MenuBlur"
 blur.Size=9
 blur.Parent=Lighting

 local camera=workspace.CurrentCamera
 if camera then
  camera.CameraType=Enum.CameraType.Scriptable
  camera.CFrame=CFrame.lookAt(Vector3.new(38,23,184),Vector3.new(0,7,18))
 end

 gui=Instance.new("ScreenGui")
 gui.Name="MainMenu"
 gui.IgnoreGuiInset=true
 gui.ResetOnSpawn=false
 gui.DisplayOrder=100
 gui.ZIndexBehavior=Enum.ZIndexBehavior.Sibling
 gui.Parent=player:WaitForChild("PlayerGui")

 local veil=make("Frame",gui,{
  Name="AtmosphereVeil",
  Size=UDim2.fromScale(1,1),
  BackgroundColor3=COLORS.ink,
  BackgroundTransparency=.17,
  BorderSizePixel=0,
 })
 make("UIGradient",veil,{
  Color=ColorSequence.new({
   ColorSequenceKeypoint.new(0,Color3.fromRGB(7,9,7)),
   ColorSequenceKeypoint.new(.52,Color3.fromRGB(17,18,13)),
   ColorSequenceKeypoint.new(1,Color3.fromRGB(4,5,4)),
  }),
  Transparency=NumberSequence.new({
   NumberSequenceKeypoint.new(0,.02),
   NumberSequenceKeypoint.new(.48,.46),
   NumberSequenceKeypoint.new(1,.12),
  }),
  Rotation=0,
 })

 local leftShade=make("Frame",veil,{
  Position=UDim2.fromScale(0,0),
  Size=UDim2.fromScale(.58,1),
  BackgroundColor3=COLORS.ink,
  BackgroundTransparency=.1,
  BorderSizePixel=0,
 })
 make("UIGradient",leftShade,{
  Color=ColorSequence.new(COLORS.ink,Color3.fromRGB(18,20,15)),
  Transparency=NumberSequence.new({
   NumberSequenceKeypoint.new(0,0),
   NumberSequenceKeypoint.new(.72,.16),
   NumberSequenceKeypoint.new(1,1),
  }),
 })

 for index=1,11 do
  make("Frame",veil,{
   Position=UDim2.new(0,0,index/12,0),
   Size=UDim2.new(1,0,0,1),
   BackgroundColor3=Color3.fromRGB(121,126,105),
   BackgroundTransparency=.94,
   BorderSizePixel=0,
  })
 end

 local header=make("Frame",veil,{
  Position=UDim2.fromScale(.045,.035),
  Size=UDim2.fromScale(.91,.075),
  BackgroundTransparency=1,
 })
 make("Frame",header,{
  Position=UDim2.fromScale(0,.08),
  Size=UDim2.new(0,4,.84,0),
  BackgroundColor3=COLORS.amber,
  BorderSizePixel=0,
 })
 make("TextLabel",header,{
  BackgroundTransparency=1,
  Position=UDim2.new(0,16,0,0),
  Size=UDim2.new(.56,0,.45,0),
  Text="NOITE DAS CRIATURAS",
  TextColor3=COLORS.bone,
  Font=Enum.Font.GothamBlack,
  TextScaled=true,
  TextXAlignment=Enum.TextXAlignment.Left,
 })
 make("UITextSizeConstraint",header:FindFirstChildOfClass("TextLabel"),{MinTextSize=16,MaxTextSize=30})
 local headerSubtitle=make("TextLabel",header,{
  BackgroundTransparency=1,
  Position=UDim2.new(0,17,.53,0),
  Size=UDim2.new(.62,0,.25,0),
  Text="OPERAÇÃO // PERÍMETRO RURAL     •     SOBREVIVÊNCIA COOPERATIVA",
  TextColor3=COLORS.amberSoft,
  Font=Enum.Font.GothamBold,
  TextScaled=true,
  TextXAlignment=Enum.TextXAlignment.Left,
 })
 make("UITextSizeConstraint",headerSubtitle,{MinTextSize=8,MaxTextSize=11})

 local protocol=make("Frame",header,{
  AnchorPoint=Vector2.new(1,.5),
  Position=UDim2.fromScale(1,.48),
  Size=UDim2.fromScale(.25,.62),
  BackgroundColor3=COLORS.coal,
  BackgroundTransparency=.14,
  BorderSizePixel=0,
 })
 stroke(protocol,COLORS.olive,.22,1)
 make("TextLabel",protocol,{
  BackgroundTransparency=1,
  Position=UDim2.fromScale(.06,.12),
  Size=UDim2.fromScale(.88,.28),
  Text="PROTOCOLO DE CONTENÇÃO",
  TextColor3=COLORS.muted,
  Font=Enum.Font.GothamBold,
  TextScaled=true,
  TextXAlignment=Enum.TextXAlignment.Left,
 })
 make("TextLabel",protocol,{
  BackgroundTransparency=1,
  Position=UDim2.fromScale(.06,.48),
  Size=UDim2.fromScale(.88,.31),
  Text="STATUS  //  AGUARDANDO OPERADOR",
  TextColor3=COLORS.oliveBright,
  Font=Enum.Font.GothamBlack,
  TextScaled=true,
  TextXAlignment=Enum.TextXAlignment.Left,
 })

 local shell=make("Frame",veil,{
  AnchorPoint=Vector2.new(.5,.5),
  Position=UDim2.fromScale(.5,.52),
  Size=UDim2.fromScale(.91,.72),
  BackgroundColor3=COLORS.coal,
  BackgroundTransparency=.06,
  BorderSizePixel=0,
 })
 make("UISizeConstraint",shell,{MinSize=Vector2.new(760,430),MaxSize=Vector2.new(1460,730)})
 stroke(shell,Color3.fromRGB(105,111,91),.37,1)
 make("UIGradient",shell,{
  Color=ColorSequence.new(Color3.fromRGB(20,23,18),Color3.fromRGB(9,11,9)),
  Rotation=90,
 })

 local topRail=make("Frame",shell,{
  Position=UDim2.fromScale(0,0),
  Size=UDim2.new(1,0,0,3),
  BackgroundColor3=COLORS.amber,
  BorderSizePixel=0,
 })
 make("UIGradient",topRail,{
  Color=ColorSequence.new(COLORS.amber,Color3.fromRGB(91,102,67)),
 })

 local leftPanel=make("Frame",shell,{
  Size=UDim2.fromScale(.365,1),
  BackgroundColor3=Color3.fromRGB(12,14,11),
  BackgroundTransparency=.04,
  BorderSizePixel=0,
 })
 make("Frame",leftPanel,{
  AnchorPoint=Vector2.new(1,0),
  Position=UDim2.fromScale(1,0),
  Size=UDim2.new(0,1,1,0),
  BackgroundColor3=Color3.fromRGB(99,105,85),
  BackgroundTransparency=.48,
  BorderSizePixel=0,
 })

 make("TextLabel",leftPanel,{
  BackgroundTransparency=1,
  Position=UDim2.fromScale(.065,.055),
  Size=UDim2.fromScale(.87,.035),
  Text="CRIAR CLASSE",
  TextColor3=COLORS.amber,
  Font=Enum.Font.GothamBlack,
  TextScaled=true,
  TextXAlignment=Enum.TextXAlignment.Left,
 })
 make("TextLabel",leftPanel,{
  BackgroundTransparency=1,
  Position=UDim2.fromScale(.065,.1),
  Size=UDim2.fromScale(.87,.025),
  Text="ESCOLHA O ARMAMENTO PRIMÁRIO",
  TextColor3=COLORS.dim,
  Font=Enum.Font.GothamBold,
  TextScaled=true,
  TextXAlignment=Enum.TextXAlignment.Left,
 })

 local rightPanel=make("Frame",shell,{
  Position=UDim2.fromScale(.365,0),
  Size=UDim2.fromScale(.635,1),
  BackgroundColor3=Color3.fromRGB(16,18,14),
  BackgroundTransparency=.2,
  BorderSizePixel=0,
 })
 make("UIGradient",rightPanel,{
  Color=ColorSequence.new({
   ColorSequenceKeypoint.new(0,Color3.fromRGB(27,30,23)),
   ColorSequenceKeypoint.new(.62,Color3.fromRGB(14,16,13)),
   ColorSequenceKeypoint.new(1,Color3.fromRGB(8,10,8)),
  }),
  Rotation=35,
 })

 make("TextLabel",rightPanel,{
  BackgroundTransparency=1,
  Position=UDim2.fromScale(.055,.055),
  Size=UDim2.fromScale(.48,.035),
  Text="ARSENAL // PRÉVIA TRIDIMENSIONAL",
  TextColor3=COLORS.oliveBright,
  Font=Enum.Font.GothamBold,
  TextScaled=true,
  TextXAlignment=Enum.TextXAlignment.Left,
 })
 local operatorPlate=make("Frame",rightPanel,{
  AnchorPoint=Vector2.new(1,0),
  Position=UDim2.fromScale(.955,.04),
  Size=UDim2.fromScale(.32,.055),
  BackgroundColor3=COLORS.ink,
  BackgroundTransparency=.12,
  BorderSizePixel=0,
 })
 stroke(operatorPlate,COLORS.olive,.5,1)
 make("Frame",operatorPlate,{
  Size=UDim2.new(0,3,1,0),
  BackgroundColor3=COLORS.amber,
  BorderSizePixel=0,
 })
 make("TextLabel",operatorPlate,{
  BackgroundTransparency=1,
  Position=UDim2.fromScale(.07,.2),
  Size=UDim2.fromScale(.88,.55),
  Text="OPERADOR // "..string.upper(player.DisplayName),
  TextColor3=COLORS.bone,
  Font=Enum.Font.GothamBold,
  TextScaled=true,
  TextXAlignment=Enum.TextXAlignment.Left,
 })

 local previewViewport=make("ViewportFrame",rightPanel,{
  Position=UDim2.fromScale(.045,.105),
  Size=UDim2.fromScale(.91,.595),
  BackgroundColor3=Color3.fromRGB(10,12,10),
  BackgroundTransparency=.16,
  BorderSizePixel=0,
  Ambient=Color3.fromRGB(117,113,96),
  LightColor=Color3.fromRGB(255,226,172),
  LightDirection=Vector3.new(-1,-.45,-1),
 })
 stroke(previewViewport,COLORS.olive,.48,1)
 make("UIGradient",previewViewport,{
  Color=ColorSequence.new(Color3.fromRGB(34,38,28),Color3.fromRGB(8,10,8)),
  Rotation=90,
 })
 for index=1,5 do
  make("Frame",previewViewport,{
   Position=UDim2.new(0,index*2,index/6,0),
   Size=UDim2.new(1,-index*4,0,1),
   BackgroundColor3=COLORS.oliveBright,
   BackgroundTransparency=.92,
   BorderSizePixel=0,
   ZIndex=4,
  })
 end

 local cornerMarks={
  {UDim2.fromScale(.025,.04),UDim2.new(0,26,0,2)},
  {UDim2.fromScale(.025,.04),UDim2.new(0,2,0,26)},
  {UDim2.new(.975,-26,.04,0),UDim2.new(0,26,0,2)},
  {UDim2.new(.975,-2,.04,0),UDim2.new(0,2,0,26)},
 }
 for _,mark in ipairs(cornerMarks) do
  make("Frame",previewViewport,{
   Position=mark[1],
   Size=mark[2],
   BackgroundColor3=COLORS.amber,
   BorderSizePixel=0,
   ZIndex=5,
  })
 end
 make("TextLabel",previewViewport,{
  BackgroundTransparency=1,
  AnchorPoint=Vector2.new(1,0),
  Position=UDim2.fromScale(.965,.045),
  Size=UDim2.fromScale(.3,.05),
  Text="MODELO / 360",
  TextColor3=COLORS.dim,
  Font=Enum.Font.GothamBold,
  TextScaled=true,
  TextXAlignment=Enum.TextXAlignment.Right,
  ZIndex=5,
 })

 local showcaseTitle=make("TextLabel",rightPanel,{
  BackgroundTransparency=1,
  Position=UDim2.fromScale(.055,.735),
  Size=UDim2.fromScale(.62,.07),
  Text="",
  TextColor3=COLORS.bone,
  Font=Enum.Font.GothamBlack,
  TextScaled=true,
  TextXAlignment=Enum.TextXAlignment.Left,
 })
 make("UITextSizeConstraint",showcaseTitle,{MinTextSize=18,MaxTextSize=32})
 local showcaseCategory=make("TextLabel",rightPanel,{
  BackgroundTransparency=1,
  Position=UDim2.fromScale(.057,.81),
  Size=UDim2.fromScale(.6,.035),
  Text="",
  TextColor3=COLORS.amberSoft,
  Font=Enum.Font.GothamBold,
  TextScaled=true,
  TextXAlignment=Enum.TextXAlignment.Left,
 })
 local showcaseSummary=make("TextLabel",rightPanel,{
  BackgroundTransparency=1,
  Position=UDim2.fromScale(.057,.855),
  Size=UDim2.fromScale(.61,.075),
  Text="",
  TextColor3=COLORS.muted,
  Font=Enum.Font.GothamMedium,
  TextScaled=true,
  TextWrapped=true,
  TextXAlignment=Enum.TextXAlignment.Left,
  TextYAlignment=Enum.TextYAlignment.Top,
 })

 local specPanel=make("Frame",rightPanel,{
  Position=UDim2.fromScale(.72,.755),
  Size=UDim2.fromScale(.235,.17),
  BackgroundColor3=COLORS.ink,
  BackgroundTransparency=.18,
  BorderSizePixel=0,
 })
 stroke(specPanel,COLORS.olive,.48,1)
 make("TextLabel",specPanel,{
  BackgroundTransparency=1,
  Position=UDim2.fromScale(.08,.08),
  Size=UDim2.fromScale(.84,.17),
  Text="CONFIGURAÇÃO",
  TextColor3=COLORS.dim,
  Font=Enum.Font.GothamBold,
  TextScaled=true,
  TextXAlignment=Enum.TextXAlignment.Left,
 })
 local specAmmo=make("TextLabel",specPanel,{
  BackgroundTransparency=1,
  Position=UDim2.fromScale(.08,.33),
  Size=UDim2.fromScale(.84,.21),
  Text="",
  TextColor3=COLORS.bone,
  Font=Enum.Font.GothamBlack,
  TextScaled=true,
  TextXAlignment=Enum.TextXAlignment.Left,
 })
 local specRole=make("TextLabel",specPanel,{
  BackgroundTransparency=1,
  Position=UDim2.fromScale(.08,.64),
  Size=UDim2.fromScale(.84,.16),
  Text="",
  TextColor3=COLORS.oliveBright,
  Font=Enum.Font.GothamBold,
  TextScaled=true,
  TextWrapped=true,
  TextXAlignment=Enum.TextXAlignment.Left,
 })

 local cards={}
 local playButton
 local playStroke
 local playMarker
 local previewModel
 local previewBase
 local detailTitle=make("TextLabel",leftPanel,{
  BackgroundTransparency=1,
  Position=UDim2.fromScale(.065,.48),
  Size=UDim2.fromScale(.87,.045),
  Text="",
  TextColor3=COLORS.bone,
  Font=Enum.Font.GothamBlack,
  TextScaled=true,
  TextXAlignment=Enum.TextXAlignment.Left,
 })
 local detailClass=make("TextLabel",leftPanel,{
  BackgroundTransparency=1,
  Position=UDim2.fromScale(.065,.53),
  Size=UDim2.fromScale(.87,.027),
  Text="",
  TextColor3=COLORS.amberSoft,
  Font=Enum.Font.GothamBold,
  TextScaled=true,
  TextXAlignment=Enum.TextXAlignment.Left,
 })
 local detailDescription=make("TextLabel",leftPanel,{
  BackgroundTransparency=1,
  Position=UDim2.fromScale(.065,.575),
  Size=UDim2.fromScale(.87,.07),
  Text="",
  TextColor3=COLORS.muted,
  Font=Enum.Font.GothamMedium,
  TextScaled=true,
  TextWrapped=true,
  TextXAlignment=Enum.TextXAlignment.Left,
  TextYAlignment=Enum.TextYAlignment.Top,
 })
 local statNames={"CADÊNCIA","PODER","MOBILIDADE"}
 local statFills={}
 for index,name in ipairs(statNames) do
  local y=.665+(index-1)*.046
  make("TextLabel",leftPanel,{
   BackgroundTransparency=1,
   Position=UDim2.fromScale(.065,y),
   Size=UDim2.fromScale(.22,.02),
   Text=name,
   TextColor3=COLORS.dim,
   Font=Enum.Font.GothamBold,
   TextScaled=true,
   TextXAlignment=Enum.TextXAlignment.Left,
  })
  local track=make("Frame",leftPanel,{
   Position=UDim2.fromScale(.31,y+.004),
   Size=UDim2.fromScale(.625,.011),
   BackgroundColor3=Color3.fromRGB(45,49,39),
   BorderSizePixel=0,
  })
  local fill=make("Frame",track,{
   Size=UDim2.fromScale(.5,1),
   BackgroundColor3=index==2 and COLORS.amber or COLORS.oliveBright,
   BorderSizePixel=0,
  })
  statFills[index]=fill
 end

 local function refreshShowcase()
  local data=WEAPONS[selectedWeapon]
  if not data then return end
  detailTitle.Text=data.title
  detailClass.Text=data.category.."  //  "..data.stat
  detailDescription.Text=data.summary
  showcaseTitle.Text=data.title
  showcaseCategory.Text=data.category.."  •  "..data.stat
  showcaseSummary.Text=data.summary
  specAmmo.Text=data.ammo
  specRole.Text=data.role
  for index,value in ipairs(data.bars) do
   tween(statFills[index],.28,{Size=UDim2.fromScale(value,1)})
  end
  previewModel=addPreview(previewViewport,selectedWeapon)
  previewBase=previewModel and previewModel:GetPivot() or nil
 end

 local function updateSelection()
  for id,data in pairs(cards) do
   local active=id==selectedWeapon
   tween(data.frame,.18,{
    BackgroundColor3=active and Color3.fromRGB(38,42,30) or Color3.fromRGB(20,23,18),
   })
   data.stroke.Color=active and COLORS.amber or COLORS.olive
   data.stroke.Transparency=active and .05 or .54
   data.stroke.Thickness=active and 2 or 1
   data.marker.BackgroundTransparency=active and 0 or 1
   data.number.TextColor3=active and COLORS.amberSoft or COLORS.dim
   data.title.TextColor3=active and COLORS.bone or COLORS.muted
   data.check.Text=active and "EQUIPADO" or "SELECIONAR"
   data.check.TextColor3=active and COLORS.amberSoft or COLORS.dim
  end
  refreshShowcase()
  if playButton then
   local extracted=player:GetAttribute("ExtractionLocked")==true
   local data=WEAPONS[selectedWeapon]
   playButton.Text=extracted and "EXTRAÇÃO CONCLUÍDA  //  AGUARDE A EQUIPE" or "JOGAR  //  "..data.title.."     ›"
   playButton.Active=not extracted
   playButton.AutoButtonColor=false
   playButton.BackgroundColor3=extracted and Color3.fromRGB(46,48,42) or COLORS.amber
   playButton.TextColor3=extracted and COLORS.dim or COLORS.ink
   playStroke.Color=extracted and COLORS.dim or COLORS.amberSoft
   playMarker.BackgroundColor3=extracted and COLORS.dim or COLORS.bone
  end
 end

 local function weaponCard(id,index,y)
  local data=WEAPONS[id]
  local button=make("TextButton",leftPanel,{
   Position=UDim2.fromScale(.065,y),
   Size=UDim2.fromScale(.87,.135),
   BackgroundColor3=Color3.fromRGB(20,23,18),
   BorderSizePixel=0,
   Text="",
   AutoButtonColor=false,
  })
  local cardStroke=stroke(button,COLORS.olive,.54,1)
  local marker=make("Frame",button,{
   Size=UDim2.new(0,4,1,0),
   BackgroundColor3=COLORS.amber,
   BackgroundTransparency=1,
   BorderSizePixel=0,
  })
  local number=make("TextLabel",button,{
   BackgroundTransparency=1,
   Position=UDim2.fromScale(.045,.14),
   Size=UDim2.fromScale(.12,.22),
   Text=string.format("%02d",index),
   TextColor3=COLORS.dim,
   Font=Enum.Font.GothamBlack,
   TextScaled=true,
   TextXAlignment=Enum.TextXAlignment.Left,
  })
  local title=make("TextLabel",button,{
   BackgroundTransparency=1,
   Position=UDim2.fromScale(.18,.13),
   Size=UDim2.fromScale(.58,.25),
   Text=data.title,
   TextColor3=COLORS.muted,
   Font=Enum.Font.GothamBlack,
   TextScaled=true,
   TextXAlignment=Enum.TextXAlignment.Left,
  })
  make("TextLabel",button,{
   BackgroundTransparency=1,
   Position=UDim2.fromScale(.18,.43),
   Size=UDim2.fromScale(.73,.17),
   Text=data.category,
   TextColor3=COLORS.dim,
   Font=Enum.Font.GothamBold,
   TextScaled=true,
   TextXAlignment=Enum.TextXAlignment.Left,
  })
  local check=make("TextLabel",button,{
   BackgroundTransparency=1,
   Position=UDim2.fromScale(.18,.69),
   Size=UDim2.fromScale(.7,.15),
   Text="SELECIONAR",
   TextColor3=COLORS.dim,
   Font=Enum.Font.GothamBold,
   TextScaled=true,
   TextXAlignment=Enum.TextXAlignment.Left,
  })
  make("TextLabel",button,{
   BackgroundTransparency=1,
   AnchorPoint=Vector2.new(1,.5),
   Position=UDim2.fromScale(.95,.5),
   Size=UDim2.fromScale(.08,.32),
   Text="›",
   TextColor3=COLORS.oliveBright,
   Font=Enum.Font.GothamBlack,
   TextScaled=true,
  })
  cards[id]={frame=button,stroke=cardStroke,marker=marker,number=number,title=title,check=check}
  button.MouseEnter:Connect(function()
   if not starting and selectedWeapon~=id then
    tween(button,.14,{BackgroundColor3=Color3.fromRGB(28,31,24)})
   end
  end)
  button.MouseLeave:Connect(function()
   if selectedWeapon~=id then
    tween(button,.14,{BackgroundColor3=Color3.fromRGB(20,23,18)})
   end
  end)
  button.Activated:Connect(function()
   if not starting then
    selectedWeapon=id
    updateSelection()
   end
  end)
 end

 weaponCard("MP5",1,.155)
 weaponCard("HK416",2,.305)

 playButton=make("TextButton",leftPanel,{
  Position=UDim2.fromScale(.065,.825),
  Size=UDim2.fromScale(.87,.095),
  BackgroundColor3=COLORS.amber,
  BorderSizePixel=0,
  Text="",
  TextColor3=COLORS.ink,
  Font=Enum.Font.GothamBlack,
  TextScaled=true,
  AutoButtonColor=false,
 })
 playStroke=stroke(playButton,COLORS.amberSoft,.08,1)
 playMarker=make("Frame",playButton,{
  AnchorPoint=Vector2.new(0,.5),
  Position=UDim2.fromScale(.035,.5),
  Size=UDim2.fromScale(.012,.54),
  BackgroundColor3=COLORS.bone,
  BorderSizePixel=0,
 })
 playButton.MouseEnter:Connect(function()
  if playButton.Active then tween(playButton,.14,{BackgroundColor3=COLORS.amberSoft}) end
 end)
 playButton.MouseLeave:Connect(function()
  if playButton.Active then tween(playButton,.14,{BackgroundColor3=COLORS.amber}) end
 end)

 local profileStrip=make("Frame",leftPanel,{
  Position=UDim2.fromScale(.065,.94),
  Size=UDim2.fromScale(.87,.035),
  BackgroundTransparency=1,
 })
 local profileLabel=make("TextLabel",profileStrip,{
  BackgroundTransparency=1,
  Size=UDim2.fromScale(1,1),
  Text="DADOS  000     •     MELHOR ONDA  00",
  TextColor3=COLORS.oliveBright,
  Font=Enum.Font.GothamBold,
  TextScaled=true,
  TextXAlignment=Enum.TextXAlignment.Left,
 })

 local controls=make("Frame",veil,{
  AnchorPoint=Vector2.new(.5,1),
  Position=UDim2.fromScale(.5,.965),
  Size=UDim2.fromScale(.91,.045),
  BackgroundColor3=COLORS.ink,
  BackgroundTransparency=.18,
  BorderSizePixel=0,
 })
 stroke(controls,COLORS.olive,.62,1)
 make("TextLabel",controls,{
  BackgroundTransparency=1,
  Position=UDim2.fromScale(.018,.18),
  Size=UDim2.fromScale(.964,.58),
  Text=UIS.TouchEnabled and "JOYSTICK  MOVER     •     BOTÃO  CORRER     •     TOQUE  ATIRAR" or "WASD  MOVER     •     SHIFT  CORRER     •     R  RECARREGAR     •     BOTÃO DIREITO  MIRAR",
  TextColor3=COLORS.muted,
  Font=Enum.Font.GothamBold,
  TextScaled=true,
  TextXAlignment=Enum.TextXAlignment.Left,
 })

 local thisMenu=gui
 task.spawn(function()
  local stats=player:WaitForChild("leaderstats",15)
  local containmentData=stats and stats:WaitForChild("Dados",15)
  local best=stats and stats:WaitForChild("MelhorOnda",15)
  if not stats or not containmentData or not best or gui~=thisMenu or not profileLabel.Parent then return end
  local function refreshProfile()
   if profileLabel.Parent then
    profileLabel.Text=string.format("DADOS  %03d     •     MELHOR ONDA  %02d",containmentData.Value,best.Value)
   end
  end
  table.insert(profileConnections,containmentData:GetPropertyChangedSignal("Value"):Connect(refreshProfile))
  table.insert(profileConnections,best:GetPropertyChangedSignal("Value"):Connect(refreshProfile))
  refreshProfile()
 end)

 guard=RunService.RenderStepped:Connect(function()
  if player:GetAttribute("InArena")~=true then
   UIS.MouseBehavior=Enum.MouseBehavior.Default
   UIS.MouseIconEnabled=true
  end
  if previewModel and previewBase and previewModel.Parent then
   local now=os.clock()
   previewModel:PivotTo(previewBase*CFrame.Angles(
    math.sin(now*.55)*.006,
    math.sin(now*.42)*.018,
    math.sin(now*.5)*.004
   ))
  end
 end)

 updateSelection()
 playButton.Activated:Connect(function()
  if starting or player:GetAttribute("ExtractionLocked")==true then return end
  starting=true
  playButton.Text="PREPARANDO ARMAMENTO..."
  playButton.Active=false
  menuPlay:FireServer(selectedWeapon)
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
