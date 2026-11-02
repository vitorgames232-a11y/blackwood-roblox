local Players=game:GetService("Players")
local TweenService=game:GetService("TweenService")

local POSE_TIME=.22
local characterState={}

local function tweenJoint(joint,target)
 if not joint or not joint.Parent then return end
 TweenService:Create(
  joint,
  TweenInfo.new(POSE_TIME,Enum.EasingStyle.Sine,Enum.EasingDirection.Out),
  {C0=target}
 ):Play()
end

local function restore(character)
 local state=characterState[character]
 if not state then return end
 state.token+=1
 tweenJoint(state.right,state.rightC0)
 tweenJoint(state.left,state.leftC0)
 state.activeTool=nil
end

local function pose(character,tool)
 if not tool:GetAttribute("UseACSPose") then return end
 local humanoid=character:FindFirstChildOfClass("Humanoid")
 local torso=character:FindFirstChild("Torso")
 if not humanoid or humanoid.RigType~=Enum.HumanoidRigType.R6 or not torso then return end
 local right=torso:FindFirstChild("Right Shoulder")
 local left=torso:FindFirstChild("Left Shoulder")
 if not right or not left then return end

 local state=characterState[character]
 if not state then
  state={
   right=right,
   left=left,
   rightC0=right.C0,
   leftC0=left.C0,
   token=0,
  }
  characterState[character]=state
 end
 state.token+=1
 state.activeTool=tool

 -- R6 shoulder offsets adapted from the ACS 2.0.1 server idle pose.
 tweenJoint(right,state.rightC0*CFrame.Angles(math.rad(-66),math.rad(-6),math.rad(13)))
 tweenJoint(left,state.leftC0*CFrame.Angles(math.rad(-74),math.rad(9),math.rad(-24)))
end

local function watchCharacter(character)
 restore(character)
 characterState[character]=nil

 local function consider(child)
  if child:IsA("Tool") then
   task.defer(function()
    if child.Parent==character then pose(character,child) end
   end)
  end
 end

 character.ChildAdded:Connect(consider)
 character.ChildRemoved:Connect(function(child)
  local state=characterState[character]
  if state and child==state.activeTool then restore(character) end
 end)
 for _,child in ipairs(character:GetChildren()) do consider(child) end

 local humanoid=character:FindFirstChildOfClass("Humanoid")
 if humanoid then humanoid.Died:Connect(function() restore(character) end) end
 character.AncestryChanged:Connect(function(_,parent)
  if not parent then
   restore(character)
   characterState[character]=nil
  end
 end)
end

local function watchPlayer(player)
 player.CharacterAdded:Connect(watchCharacter)
 if player.Character then watchCharacter(player.Character) end
end

Players.PlayerAdded:Connect(watchPlayer)
Players.PlayerRemoving:Connect(function(player)
 if player.Character then
  restore(player.Character)
  characterState[player.Character]=nil
 end
end)
for _,player in ipairs(Players:GetPlayers()) do watchPlayer(player) end
