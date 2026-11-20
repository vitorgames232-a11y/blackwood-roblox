local Players=game:GetService("Players")
local RunService=game:GetService("RunService")
local UIS=game:GetService("UserInputService")
local player=Players.LocalPlayer
local phase,moveBlend,runBlend=0,0,0
local landKick,verticalLast=0,0
local humanoid,root
local function bind(character)
 humanoid=character:WaitForChild("Humanoid")
 root=character:WaitForChild("HumanoidRootPart")
 phase=0; moveBlend=0; runBlend=0; landKick=0; verticalLast=0
 humanoid.StateChanged:Connect(function(old,new)
  if (old==Enum.HumanoidStateType.Freefall or old==Enum.HumanoidStateType.Jumping)
   and (new==Enum.HumanoidStateType.Landed or new==Enum.HumanoidStateType.Running) then
   landKick=math.clamp(math.abs(verticalLast)/55,0,.34)
  end
 end)
end
if player.Character then task.spawn(bind,player.Character) end
player.CharacterAdded:Connect(bind)
RunService:BindToRenderStep("FPSMovementAnimation",Enum.RenderPriority.Camera.Value+1,function(dt)
 local camera=workspace.CurrentCamera
 if not camera or not humanoid or not root or humanoid.Health<=0 or player:GetAttribute("InArena")~=true then return end
 verticalLast=root.AssemblyLinearVelocity.Y
 local moving=humanoid.MoveDirection.Magnitude>.05 and humanoid.FloorMaterial~=Enum.Material.Air
 local running=moving and humanoid.WalkSpeed>=20
 local easeMove=1-math.exp(-dt*9)
 local easeRun=1-math.exp(-dt*7)
 moveBlend+=((moving and 1 or 0)-moveBlend)*easeMove
 runBlend+=((running and 1 or 0)-runBlend)*easeRun
 phase+=dt*(moving and (running and 12.6 or 8.2) or 2)
 landKick=math.max(0,landKick-dt*2.8)
 local side=math.sin(phase)*(.011+runBlend*.012)*moveBlend
 local rise=math.cos(phase*2)*(.009+runBlend*.014)*moveBlend-landKick*.12
 local roll=math.sin(phase)*(.28+runBlend*.55)*moveBlend
 local forward=math.max(0,math.sin(phase*2))*.007*runBlend*moveBlend
 local localVelocity=root.CFrame:VectorToObjectSpace(root.AssemblyLinearVelocity)
 local strafe=math.clamp(-localVelocity.X/28,-1,1)*runBlend*1.15
 local mouse=UIS:GetMouseDelta()
 local lookRoll=math.clamp(-mouse.X*.012,-.45,.45)*runBlend
 camera.CFrame=camera.CFrame
  *CFrame.new(side,rise,forward)
  *CFrame.Angles(math.rad(-landKick*3),0,math.rad(roll+strafe+lookRoll))
end)

