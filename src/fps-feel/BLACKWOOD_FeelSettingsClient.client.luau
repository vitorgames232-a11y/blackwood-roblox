local Players = game:GetService("Players")
local UIS = game:GetService("UserInputService")
local CAS = game:GetService("ContextActionService")
local GuiService = game:GetService("GuiService")
local player = Players.LocalPlayer
local gui = Instance.new("ScreenGui")
gui.Name = "BLACKWOOD_FeelSettings"
gui.ResetOnSpawn = false
gui.DisplayOrder = 900
gui.Enabled = false
gui.Parent = player:WaitForChild("PlayerGui")

local function make(class, parent, props)
	local object = Instance.new(class)
	for key,value in props do object[key]=value end
	object.Parent=parent
	return object
end
local shade = make("TextButton", gui, {Name="Shade", Size=UDim2.fromScale(1,1), Text="",
	BackgroundColor3=Color3.fromRGB(3,3,4), BackgroundTransparency=.2, BorderSizePixel=0,
	AutoButtonColor=false, Modal=true})
local panel = make("Frame", shade, {Name="Panel", AnchorPoint=Vector2.new(.5,.5),
	Position=UDim2.fromScale(.5,.5), Size=UDim2.fromScale(.85,.88),
	BackgroundColor3=Color3.fromRGB(17,16,17), BorderSizePixel=0})
make("UISizeConstraint", panel, {MaxSize=Vector2.new(640,650),MinSize=Vector2.new(260,220)})
make("UIStroke",panel,{Color=Color3.fromRGB(112,26,32),Thickness=1})
make("TextLabel",panel,{Position=UDim2.fromOffset(20,14),Size=UDim2.new(1,-86,0,28),
	BackgroundTransparency=1,Text="CONFORTO E ÁUDIO",TextColor3=Color3.fromRGB(234,229,216),
	Font=Enum.Font.GothamBold,TextSize=19,TextXAlignment=Enum.TextXAlignment.Left})
local close=make("TextButton",panel,{Name="Close",Position=UDim2.new(1,-54,0,10),Size=UDim2.fromOffset(42,38),
	Text="×",TextSize=26,Font=Enum.Font.GothamBold,BackgroundColor3=Color3.fromRGB(60,23,27),
	TextColor3=Color3.fromRGB(234,229,216),BorderSizePixel=0})
local scroll=make("ScrollingFrame",panel,{Name="Options",Position=UDim2.fromOffset(18,54),
	Size=UDim2.new(1,-36,1,-97),AutomaticCanvasSize=Enum.AutomaticSize.Y,CanvasSize=UDim2.new(),
	BackgroundTransparency=1,BorderSizePixel=0,ScrollBarThickness=4})
make("UIListLayout",scroll,{Padding=UDim.new(0,6),SortOrder=Enum.SortOrder.LayoutOrder})
make("TextLabel",panel,{Position=UDim2.new(0,20,1,-35),Size=UDim2.new(1,-40,0,25),
	BackgroundTransparency=1,Text="Preferências desta sessão  •  F8 / botão Visão para abrir",
	TextColor3=Color3.fromRGB(145,139,132),Font=Enum.Font.Gotham,TextSize=10,
	TextWrapped=true,TextXAlignment=Enum.TextXAlignment.Left})
local rows={}
local options={
	{"Balanço da câmera","BW_HeadBob",true},
	{"Inclinação e tremores","BW_CameraShake",true},
	{"Ampliação de visão ao correr","BW_SprintFOV",true},
	{"Balanço da arma","BW_WeaponSway",true},
	{"Armas","BW_Volume_Weapons"},
	{"Movimentação","BW_Volume_Movement"},
	{"Criaturas","BW_Volume_Creatures"},
	{"Ambiente","BW_Volume_Ambient"},
	{"Interface","BW_Volume_Interface"},
	{"Música","BW_Volume_Music"},
	{"Sobrenatural","BW_Volume_Supernatural"},
}
for index, option in options do
	local row=make("TextButton",scroll,{Name=option[2],Size=UDim2.new(1,-6,0,41),
		LayoutOrder=index,BackgroundColor3=Color3.fromRGB(28,25,26),BorderSizePixel=0,
		Text="",AutoButtonColor=true,Selectable=true})
	make("TextLabel",row,{Position=UDim2.fromOffset(12,0),Size=UDim2.new(.72,-12,1,0),
		BackgroundTransparency=1,Text=option[1],TextColor3=Color3.fromRGB(225,220,211),
		Font=Enum.Font.GothamMedium,TextSize=12,TextXAlignment=Enum.TextXAlignment.Left})
	local value=make("TextLabel",row,{Position=UDim2.fromScale(.72,0),Size=UDim2.fromScale(.26,1),
		BackgroundTransparency=1,TextColor3=Color3.fromRGB(206,109,111),
		Font=Enum.Font.GothamBold,TextSize=11,TextXAlignment=Enum.TextXAlignment.Right})
	local function refresh()
		local current=player:GetAttribute(option[2])
		if typeof(current)~="number" then current=1 end
		value.Text=option[3] and (current==0 and "DESLIGADO" or current<1 and "REDUZIDO" or "PADRÃO")
			or string.format("%d%%",math.floor(current*100+.5))
	end
	row.Activated:Connect(function()
		local current=tonumber(player:GetAttribute(option[2])) or 1
		local nextValue=option[3] and (current>=1 and .3 or current>0 and 0 or 1)
			or (current>=.99 and .75 or current>=.74 and .5 or current>=.49 and .25 or current>0 and 0 or 1)
		player:SetAttribute(option[2],nextValue)
	end)
	player:GetAttributeChangedSignal(option[2]):Connect(refresh)
	refresh()
	rows[index]=row
end
local function setOpen(open)
	if open and (player:GetAttribute("Downed")==true or player:GetAttribute("BW_BossCinematicActive")==true) then return end
	gui.Enabled=open
	player:SetAttribute("BW_SettingsOpen",open)
	if open then
		player:SetAttribute("BW_Sprinting",false)
		CAS:BindActionAtPriority("BLACKWOOD_SettingsCapture",function() return Enum.ContextActionResult.Sink end,false,5000,
			Enum.UserInputType.MouseButton1,Enum.UserInputType.MouseButton2,
			Enum.KeyCode.ButtonR2,Enum.KeyCode.ButtonL2)
		UIS.MouseBehavior=Enum.MouseBehavior.Default
		UIS.MouseIconEnabled=true
		if UIS.GamepadEnabled then GuiService.SelectedObject=rows[1] end
	else
		CAS:UnbindAction("BLACKWOOD_SettingsCapture")
		GuiService.SelectedObject=nil
		if player:GetAttribute("InArena")==true then
			UIS.MouseBehavior=Enum.MouseBehavior.LockCenter
			UIS.MouseIconEnabled=false
		end
	end
end
close.Activated:Connect(function() setOpen(false) end)
CAS:BindAction("BLACKWOOD_ToggleComfort",function(_,state)
	if state==Enum.UserInputState.Begin then setOpen(not gui.Enabled) end
	return Enum.ContextActionResult.Sink
end,false,Enum.KeyCode.F8,Enum.KeyCode.ButtonSelect)
UIS.InputBegan:Connect(function(input)
	if gui.Enabled and input.KeyCode==Enum.KeyCode.ButtonB then setOpen(false) end
end)
for _,key in {"InArena","Downed","BW_BossCinematicActive"} do
	player:GetAttributeChangedSignal(key):Connect(function() if gui.Enabled then setOpen(false) end end)
end
player.CharacterAdded:Connect(function() setOpen(false) end)
local hooked=setmetatable({}, {__mode="k"})
local function hookMenu(object)
	if object:IsA("GuiButton") and object.Name=="CONFIGURAÇÕES" and not hooked[object] then
		hooked[object]=true
		object.Activated:Connect(function() setOpen(true) end)
		for _,desc in object:GetDescendants() do
			if desc:IsA("TextLabel") and desc.Text=="EM BREVE" then desc.Visible=false end
		end
	end
end
player.PlayerGui.DescendantAdded:Connect(hookMenu)
for _,object in player.PlayerGui:GetDescendants() do hookMenu(object) end

