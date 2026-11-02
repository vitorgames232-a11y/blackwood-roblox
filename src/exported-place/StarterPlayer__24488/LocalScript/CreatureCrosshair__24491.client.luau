local player=game:GetService("Players").LocalPlayer
local playerGui=player:WaitForChild("PlayerGui")
local gui=Instance.new("ScreenGui"); gui.Name="CreatureCrosshair"; gui.ResetOnSpawn=false; gui.DisplayOrder=12; gui.Parent=playerGui
local holder=Instance.new("Frame"); holder.Name="HipCrosshair"; holder.AnchorPoint=Vector2.new(.5,.5); holder.Position=UDim2.fromScale(.5,.5); holder.Size=UDim2.fromOffset(38,38); holder.BackgroundTransparency=1; holder.Parent=gui
local function line(name,size,pos)
 local f=Instance.new("Frame"); f.Name=name; f.AnchorPoint=Vector2.new(.5,.5); f.Position=pos
 f.Size=size; f.BorderSizePixel=0; f.BackgroundColor3=Color3.fromRGB(225,255,246); f.Parent=holder
 local c=Instance.new("UICorner"); c.CornerRadius=UDim.new(1,0); c.Parent=f
end
line("Top",UDim2.fromOffset(2,7),UDim2.new(.5,0,.5,-8))
line("Bottom",UDim2.fromOffset(2,7),UDim2.new(.5,0,.5,8))
line("Left",UDim2.fromOffset(7,2),UDim2.new(.5,-8,.5,0))
line("Right",UDim2.fromOffset(7,2),UDim2.new(.5,8,.5,0))
local dot=Instance.new("Frame"); dot.AnchorPoint=Vector2.new(.5,.5); dot.Position=UDim2.fromScale(.5,.5); dot.Size=UDim2.fromOffset(3,3); dot.BackgroundColor3=Color3.fromRGB(72,235,210); dot.BorderSizePixel=0; dot.Parent=holder
local dc=Instance.new("UICorner"); dc.CornerRadius=UDim.new(1,0); dc.Parent=dot
local function update()
 local arena=player:GetAttribute("InArena")==true
 local aiming=player:GetAttribute("IsAiming")==true
 local dynamicCrosshairOwner=playerGui:FindFirstChild("FPSFeedback")
 gui.Enabled=arena and not aiming and dynamicCrosshairOwner==nil
end
player:GetAttributeChangedSignal("InArena"):Connect(update)
player:GetAttributeChangedSignal("IsAiming"):Connect(update)
playerGui.ChildAdded:Connect(update)
playerGui.ChildRemoved:Connect(update)
update()
