local Players=game:GetService("Players")
local ReplicatedStorage=game:GetService("ReplicatedStorage")
local TweenService=game:GetService("TweenService")
local RunService=game:GetService("RunService")
local player=Players.LocalPlayer
local remotes=ReplicatedStorage:WaitForChild("CreatureGameRemotes")
local hudEvent=remotes:WaitForChild("ZombieHUD")
local feedbackEvent=remotes:WaitForChild("PurchaseFeedback")

local gui=Instance.new("ScreenGui")
gui.Name="ContainmentHUD"
gui.IgnoreGuiInset=true
gui.ResetOnSpawn=false
gui.DisplayOrder=28
gui.ZIndexBehavior=Enum.ZIndexBehavior.Sibling
gui.Parent=player:WaitForChild("PlayerGui")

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

local top=make("Frame",gui,{
 Name="WavePanel",AnchorPoint=Vector2.new(.5,0),Position=UDim2.new(.5,0,0,18),Size=UDim2.fromOffset(410,78),
 BackgroundColor3=Color3.fromRGB(5,10,16),BackgroundTransparency=.06,BorderSizePixel=0
})
corner(top,12); stroke(top,Color3.fromRGB(63,220,202),.34,1)
local accent=make("Frame",top,{Size=UDim2.new(0,4,1,-18),Position=UDim2.new(0,0,0,9),BackgroundColor3=Color3.fromRGB(63,220,202),BorderSizePixel=0})
local phaseLabel=make("TextLabel",top,{
 Position=UDim2.new(0,18,0,8),Size=UDim2.new(.55,-18,0,16),BackgroundTransparency=1,Text="ZONA DE CONTENÇÃO",
 TextColor3=Color3.fromRGB(119,145,164),Font=Enum.Font.GothamBold,TextSize=9,TextXAlignment=Enum.TextXAlignment.Left
})
local waveLabel=make("TextLabel",top,{
 Position=UDim2.new(0,18,0,26),Size=UDim2.new(.45,-18,0,36),BackgroundTransparency=1,Text="ONDA 00",
 TextColor3=Color3.fromRGB(242,248,250),Font=Enum.Font.GothamBlack,TextSize=24,TextXAlignment=Enum.TextXAlignment.Left
})
local remainingLabel=make("TextLabel",top,{
 AnchorPoint=Vector2.new(1,0),Position=UDim2.new(1,-18,0,15),Size=UDim2.new(.48,0,0,22),BackgroundTransparency=1,Text="AMEAÇAS 000",
 TextColor3=Color3.fromRGB(242,248,250),Font=Enum.Font.GothamBold,TextSize=13,TextXAlignment=Enum.TextXAlignment.Right
})
local objectiveLabel=make("TextLabel",top,{
 AnchorPoint=Vector2.new(1,0),Position=UDim2.new(1,-18,0,40),Size=UDim2.new(.60,0,0,21),BackgroundTransparency=1,Text="AGUARDANDO OPERADORES",
 TextColor3=Color3.fromRGB(63,220,202),Font=Enum.Font.GothamBold,TextSize=10,TextXAlignment=Enum.TextXAlignment.Right
})

local boss=make("Frame",gui,{
 Name="BossBar",AnchorPoint=Vector2.new(.5,0),Position=UDim2.new(.5,0,0,105),Size=UDim2.fromOffset(660,96),
 BackgroundColor3=Color3.fromRGB(8,9,12),BackgroundTransparency=.035,BorderSizePixel=0,Visible=false
})
corner(boss,8); stroke(boss,Color3.fromRGB(255,88,57),.16,1.4)
local bossAccent=make("Frame",boss,{Position=UDim2.fromOffset(0,8),Size=UDim2.new(0,4,0,80),BackgroundColor3=Color3.fromRGB(255,65,45),BorderSizePixel=0})
local bossName=make("TextLabel",boss,{
 Position=UDim2.new(0,16,0,5),Size=UDim2.new(.66,-16,0,17),BackgroundTransparency=1,Text="REI ZUMBI // GUARDIÃO DO CEMITÉRIO",
 TextColor3=Color3.fromRGB(255,211,185),Font=Enum.Font.GothamBlack,TextSize=12,TextXAlignment=Enum.TextXAlignment.Left
})
local bossHealthText=make("TextLabel",boss,{
 AnchorPoint=Vector2.new(1,0),Position=UDim2.new(1,-16,0,5),Size=UDim2.new(.32,0,0,17),BackgroundTransparency=1,Text="0 / 0",
 TextColor3=Color3.fromRGB(255,244,232),Font=Enum.Font.GothamBold,TextSize=12,TextXAlignment=Enum.TextXAlignment.Right
})
local bossState=make("TextLabel",boss,{
 Position=UDim2.new(0,16,0,21),Size=UDim2.new(1,-32,0,13),BackgroundTransparency=1,Text="FASE 01 // DESPERTANDO",
 TextColor3=Color3.fromRGB(196,91,70),Font=Enum.Font.GothamBold,TextSize=9,TextXAlignment=Enum.TextXAlignment.Left
})
local bossTrack=make("Frame",boss,{Position=UDim2.new(0,16,0,38),Size=UDim2.new(1,-32,0,10),BackgroundColor3=Color3.fromRGB(42,27,28),BorderSizePixel=0})
corner(bossTrack,5)
local bossFill=make("Frame",bossTrack,{Size=UDim2.fromScale(1,1),BackgroundColor3=Color3.fromRGB(255,73,52),BorderSizePixel=0})
corner(bossFill,5)
make("UIGradient",bossFill,{Color=ColorSequence.new(Color3.fromRGB(255,45,37),Color3.fromRGB(255,174,55))})
make("TextLabel",boss,{
 Position=UDim2.new(0,16,0,53),Size=UDim2.new(1,-32,0,11),BackgroundTransparency=1,Text="CONTRIBUIÇÃO DE DANO",
 TextColor3=Color3.fromRGB(125,139,151),Font=Enum.Font.GothamBold,TextSize=8,TextXAlignment=Enum.TextXAlignment.Left
})
local bossDamageTop=make("TextLabel",boss,{
 Position=UDim2.new(0,16,0,65),Size=UDim2.new(1,-32,0,13),BackgroundTransparency=1,Text="",
 TextColor3=Color3.fromRGB(236,239,241),Font=Enum.Font.GothamBold,TextSize=9,TextXAlignment=Enum.TextXAlignment.Left,TextTruncate=Enum.TextTruncate.AtEnd
})
local bossDamageBottom=make("TextLabel",boss,{
 Position=UDim2.new(0,16,0,79),Size=UDim2.new(1,-32,0,13),BackgroundTransparency=1,Text="",
 TextColor3=Color3.fromRGB(179,187,193),Font=Enum.Font.Gotham,TextSize=9,TextXAlignment=Enum.TextXAlignment.Left,TextTruncate=Enum.TextTruncate.AtEnd
})

local pointsPanel=make("Frame",gui,{
 AnchorPoint=Vector2.new(0,1),Position=UDim2.new(0,24,1,-28),Size=UDim2.fromOffset(238,76),
 BackgroundColor3=Color3.fromRGB(5,10,16),BackgroundTransparency=.05,BorderSizePixel=0
})
corner(pointsPanel,11); stroke(pointsPanel,Color3.fromRGB(255,190,66),.34,1)
make("TextLabel",pointsPanel,{
 Position=UDim2.new(0,16,0,9),Size=UDim2.new(1,-32,0,16),BackgroundTransparency=1,Text="CRÉDITOS DE COMBATE",
 TextColor3=Color3.fromRGB(135,151,164),Font=Enum.Font.GothamBold,TextSize=9,TextXAlignment=Enum.TextXAlignment.Left
})
local pointsLabel=make("TextLabel",pointsPanel,{
 Position=UDim2.new(0,16,0,26),Size=UDim2.new(1,-32,0,35),BackgroundTransparency=1,Text="00000",
 TextColor3=Color3.fromRGB(255,204,88),Font=Enum.Font.GothamBlack,TextSize=27,TextXAlignment=Enum.TextXAlignment.Left
})

local perkPanel=make("Frame",gui,{
 AnchorPoint=Vector2.new(.5,1),Position=UDim2.new(.5,0,1,-98),Size=UDim2.fromOffset(370,34),
 BackgroundTransparency=1
})
local perkLayout=make("UIListLayout",perkPanel,{FillDirection=Enum.FillDirection.Horizontal,HorizontalAlignment=Enum.HorizontalAlignment.Center,Padding=UDim.new(0,8)})
local perkLabels={}
local perks={
 {"VitalityTier","PLACA",Color3.fromRGB(255,79,73)},
 {"SpeedTier","PASSO",Color3.fromRGB(73,160,255)},
 {"DamageTier","FORJA",Color3.fromRGB(255,190,66)},
 {"DoublePoints","2X",Color3.fromRGB(176,92,255)},
}
for _,data in ipairs(perks) do
 local chip=make("Frame",perkPanel,{Size=UDim2.fromOffset(78,28),BackgroundColor3=Color3.fromRGB(7,13,20),BackgroundTransparency=.1,BorderSizePixel=0,Visible=false})
 corner(chip,7); stroke(chip,data[3],.25,1)
 local label=make("TextLabel",chip,{Size=UDim2.fromScale(1,1),BackgroundTransparency=1,Text=data[2],TextColor3=data[3],Font=Enum.Font.GothamBlack,TextSize=10})
 perkLabels[data[1]]={frame=chip,label=label,base=data[2]}
end

local timerLabel=make("TextLabel",gui,{
 AnchorPoint=Vector2.new(.5,.5),Position=UDim2.new(.5,0,.32,0),Size=UDim2.fromOffset(450,100),
 BackgroundTransparency=1,Text="",TextColor3=Color3.fromRGB(238,246,250),TextTransparency=1,
 TextStrokeTransparency=.6,Font=Enum.Font.GothamBlack,TextSize=58
})

local toast=make("Frame",gui,{
 AnchorPoint=Vector2.new(1,.5),Position=UDim2.new(1,360,.5,0),Size=UDim2.fromOffset(340,82),
 BackgroundColor3=Color3.fromRGB(7,12,18),BackgroundTransparency=.03,BorderSizePixel=0
})
corner(toast,10)
local toastStroke=stroke(toast,Color3.fromRGB(63,220,202),.18,1.2)
local toastTitle=make("TextLabel",toast,{
 Position=UDim2.new(0,16,0,12),Size=UDim2.new(1,-32,0,22),BackgroundTransparency=1,Text="SISTEMA",
 TextColor3=Color3.fromRGB(63,220,202),Font=Enum.Font.GothamBlack,TextSize=13,TextXAlignment=Enum.TextXAlignment.Left
})
local toastMessage=make("TextLabel",toast,{
 Position=UDim2.new(0,16,0,39),Size=UDim2.new(1,-32,0,25),BackgroundTransparency=1,Text="OPERAÇÃO CONFIRMADA",
 TextColor3=Color3.fromRGB(230,239,243),Font=Enum.Font.GothamBold,TextSize=11,TextXAlignment=Enum.TextXAlignment.Left
})

local downed=make("Frame",gui,{Size=UDim2.fromScale(1,1),BackgroundColor3=Color3.fromRGB(112,9,13),BackgroundTransparency=1,BorderSizePixel=0,Visible=false})
make("UIGradient",downed,{Transparency=NumberSequence.new({
 NumberSequenceKeypoint.new(0,.22),NumberSequenceKeypoint.new(.38,1),NumberSequenceKeypoint.new(.62,1),NumberSequenceKeypoint.new(1,.22)
}),Rotation=0})
local downedText=make("TextLabel",downed,{
 AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromScale(.5,.72),Size=UDim2.fromOffset(520,64),BackgroundTransparency=1,
 Text="OPERADOR CAÍDO\\nAGUARDE REVIVER",TextColor3=Color3.fromRGB(255,213,207),Font=Enum.Font.GothamBlack,TextSize=19
})

local teammates=make("Frame",gui,{Position=UDim2.new(0,22,0,112),Size=UDim2.fromOffset(250,180),BackgroundTransparency=1})
local teamLayout=make("UIListLayout",teammates,{Padding=UDim.new(0,5)})
local teamRows={}

local lastPacket={}
local toastToken=0
local function showToast(success,title,message)
 toastToken+=1
 local token=toastToken
 local color=success and Color3.fromRGB(63,220,202) or Color3.fromRGB(255,82,73)
 toastStroke.Color=color; toastTitle.TextColor3=color; toastTitle.Text=title; toastMessage.Text=message
 toast.Position=UDim2.new(1,360,.5,0)
 TweenService:Create(toast,TweenInfo.new(.32,Enum.EasingStyle.Quint,Enum.EasingDirection.Out),{Position=UDim2.new(1,-24,.5,0)}):Play()
 task.delay(2.4,function()
  if token==toastToken then TweenService:Create(toast,TweenInfo.new(.28,Enum.EasingStyle.Quad),{Position=UDim2.new(1,360,.5,0)}):Play() end
 end)
end

local function updatePoints()
 local stats=player:FindFirstChild("leaderstats")
 local points=stats and stats:FindFirstChild("Pontos")
 pointsLabel.Text=string.format("%05d",points and points.Value or 0)
end

local function updatePerks()
 for attribute,data in pairs(perkLabels) do
  local value=player:GetAttribute(attribute)
  local active=value==true or (type(value)=="number" and value>0)
  data.frame.Visible=active
  data.label.Text=data.base..(type(value)=="number" and ("  "..value) or "")
 end
end

local function updateArenaState()
 local isDowned=player:GetAttribute("Downed")==true
 local isWaiting=player:GetAttribute("AwaitingRespawn")==true
 gui.Enabled=player:GetAttribute("InArena")==true or isDowned or isWaiting
 downed.Visible=isDowned or isWaiting
 downedText.Text=isWaiting and ("OPERADOR ELIMINADO"..string.char(10).."RETORNO NA PRÓXIMA ONDA") or ("OPERADOR CAÍDO"..string.char(10).."AGUARDE REVIVER")
 if downed.Visible then downed.BackgroundTransparency=isWaiting and .84 or .76 else downed.BackgroundTransparency=1 end
 updatePerks()
end

local function rebuildTeam()
 for _,row in pairs(teamRows) do row:Destroy() end
 table.clear(teamRows)
 for _,member in ipairs(Players:GetPlayers()) do
  if member~=player and (member:GetAttribute("InArena")==true or member:GetAttribute("Downed")==true or member:GetAttribute("AwaitingRespawn")==true) then
   local row=make("Frame",teammates,{Size=UDim2.fromOffset(230,34),BackgroundColor3=Color3.fromRGB(5,10,16),BackgroundTransparency=.16,BorderSizePixel=0})
   corner(row,7)
   local isDowned=member:GetAttribute("Downed")==true
   local isWaiting=member:GetAttribute("AwaitingRespawn")==true
   local stateColor=isWaiting and Color3.fromRGB(255,177,78) or isDowned and Color3.fromRGB(255,76,66) or Color3.fromRGB(63,220,202)
   local suffix=isWaiting and "  //  RETORNO PRÓX. ONDA" or isDowned and "  //  CAÍDO" or ""
   make("Frame",row,{Size=UDim2.new(0,3,1,-10),Position=UDim2.new(0,0,0,5),BackgroundColor3=stateColor,BorderSizePixel=0})
   make("TextLabel",row,{Position=UDim2.new(0,12,0,0),Size=UDim2.new(1,-24,1,0),BackgroundTransparency=1,
    Text=member.DisplayName..suffix,
    TextColor3=stateColor,Font=Enum.Font.GothamBold,TextSize=10,TextXAlignment=Enum.TextXAlignment.Left})
   table.insert(teamRows,row)
  end
 end
end

local bossActionNames={
 Awakening="O REI ROMPE O SELO",
 Hunting="EM PERSEGUIÇÃO",
 BrutalSwing="GOLPE BRUTAL",
 GraveSlam="IMPACTO SEPULCRAL",
 ChargeWindup="PREPARE-SE: INVESTIDA",
 GolemCharge="INVESTIDA DO COLOSSO",
 ChargeRecover="RECUPERANDO A GUARDA",
 SupernaturalBurst="EXPLOSÃO SOBRENATURAL",
 PhaseAwakening="FASE DOIS: IRA DESPERTA",
 Staggered="GUARDA ROMPIDA",
 Defeated="AMEAÇA ELIMINADA",
}
local function compactDamage(value)
 value=math.max(0,tonumber(value) or 0)
 if value>=1000000 then return string.format("%.1fM",value/1000000) end
 if value>=1000 then return string.format("%.1fK",value/1000) end
 return tostring(math.floor(value+.5))
end
local function contributionRows(entries)
 local rows={"",""}
 for index,entry in ipairs(entries or {}) do
  if index>8 then break end
  local label=string.format("%d. %s  %s (%d%%)",index,entry.displayName or entry.name or "Jogador",compactDamage(entry.damage),math.floor((entry.percent or 0)*100+.5))
  local row=index<=4 and 1 or 2
  rows[row]=rows[row]..(rows[row]~="" and "   •   " or "")..label
 end
 if rows[1]=="" then rows[1]="AGUARDANDO PRIMEIRO IMPACTO" end
 return rows[1],rows[2]
end

hudEvent.OnClientEvent:Connect(function(packet)
 if type(packet)~="table" then return end
 lastPacket=packet
 waveLabel.Text=string.format("ONDA %02d",packet.wave or 0)
 phaseLabel.Text="ZONA DE CONTENÇÃO  /  "..string.upper(packet.phase or "")
 remainingLabel.Text=string.format("AMEAÇAS %03d",packet.remaining or 0)
 objectiveLabel.Text=packet.objective or ""
 local bossMax=packet.bossMax or 0
 boss.Visible=bossMax>0
 if boss.Visible then
  local health=math.max(0,packet.bossHealth or 0)
  bossName.Text=packet.bossName or "AMEAÇA PRIORITÁRIA"
  bossHealthText.Text=packet.bossInvulnerable and string.format("INVULNERÁVEL  //  %s / %s",compactDamage(health),compactDamage(bossMax)) or string.format("%s / %s",compactDamage(health),compactDamage(bossMax))
  bossFill.Size=UDim2.fromScale(math.clamp(health/bossMax,0,1),1)
  local phase=math.max(1,math.floor(packet.bossPhase or 1))
  bossState.Text=string.format("FASE %02d  //  %s",phase,bossActionNames[packet.bossAction] or "AMEAÇA ATIVA")
  bossState.TextColor3=phase>=2 and Color3.fromRGB(255,72,47) or Color3.fromRGB(196,91,70)
  bossDamageTop.Text,bossDamageBottom.Text=contributionRows(packet.bossContributions)
 end
 local timer=packet.timer or 0
 if timer>0 then
  timerLabel.Text=tostring(timer)
  timerLabel.TextTransparency=.12
  timerLabel.Size=UDim2.fromOffset(450,100)
  TweenService:Create(timerLabel,TweenInfo.new(.75),{TextTransparency=.65,Size=UDim2.fromOffset(380,80)}):Play()
 else timerLabel.TextTransparency=1 end
end)

feedbackEvent.OnClientEvent:Connect(showToast)

player:GetAttributeChangedSignal("InArena"):Connect(updateArenaState)
player:GetAttributeChangedSignal("Downed"):Connect(function() updateArenaState(); rebuildTeam() end)
player:GetAttributeChangedSignal("AwaitingRespawn"):Connect(function() updateArenaState(); rebuildTeam() end)
for _,attribute in ipairs({"VitalityTier","SpeedTier","DamageTier","DoublePoints"}) do
 player:GetAttributeChangedSignal(attribute):Connect(updatePerks)
end
local observedMembers={}
local function observeMember(member)
 if observedMembers[member] then return end
 observedMembers[member]=true
 member:GetAttributeChangedSignal("InArena"):Connect(rebuildTeam)
 member:GetAttributeChangedSignal("Downed"):Connect(rebuildTeam)
 member:GetAttributeChangedSignal("AwaitingRespawn"):Connect(rebuildTeam)
end
for _,member in ipairs(Players:GetPlayers()) do observeMember(member) end
Players.PlayerAdded:Connect(function(member)
 observeMember(member)
 rebuildTeam()
end)
Players.PlayerRemoving:Connect(function(member)
 observedMembers[member]=nil
 rebuildTeam()
end)

task.spawn(function()
 local stats=player:WaitForChild("leaderstats",15)
 local points=stats and stats:WaitForChild("Pontos",5)
 if points then points:GetPropertyChangedSignal("Value"):Connect(updatePoints) end
 updatePoints()
end)

local pulse=0
RunService.RenderStepped:Connect(function(dt)
 pulse+=dt
 if downed.Visible then
  local waiting=player:GetAttribute("AwaitingRespawn")==true
  downed.BackgroundTransparency=(waiting and .84 or .74)+math.sin(pulse*4)*.035
 end
end)
updateArenaState()
rebuildTeam()
