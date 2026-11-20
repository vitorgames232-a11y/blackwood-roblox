local Players=game:GetService("Players")
local RS=game:GetService("ReplicatedStorage")
local RunService=game:GetService("RunService")
local player=Players.LocalPlayer
local template=RS:WaitForChild("BLACKWOOD_AudioLibrary"):WaitForChild("CreatureGroan")
local tracked={}
local random=Random.new()
local function register(model)
	if not model:IsA("Model") or model:GetAttribute("IsCreature")~=true or tracked[model] then return end
	local root=model:FindFirstChild("HumanoidRootPart")
	local humanoid=model:FindFirstChildOfClass("Humanoid")
	if not root or not humanoid then return end
	local sound=template:Clone()
	sound.Name="BLACKWOOD_CreatureVoice"
	sound:SetAttribute("BW_AudioCategory","Creatures")
	sound.RollOffMinDistance=6; sound.RollOffMaxDistance=85
	sound.RollOffMode=Enum.RollOffMode.InverseTapered
	sound.Volume=.24; sound.Looped=false
	sound.Parent=root
	local state={nextIdle=os.clock()+random:NextNumber(6,16),lastCue=-10,sound=sound,connections={}}
	tracked[model]=state
	local kind=model:GetAttribute("EnemyType")
	local pitch=kind=="Boss" and .65 or kind=="Tank" and .78 or kind=="Runner" and 1.08 or .95
	local function cue(action)
		if player:GetAttribute("InArena")~=true then return end
		local camera=workspace.CurrentCamera
		if not camera or (camera.CFrame.Position-root.Position).Magnitude>85 then return end
		local urgent=action=="Dead" or action=="Bite" or action=="Lunge" or action:find("Attack")
		if os.clock()-state.lastCue<(urgent and 1.8 or 5) then return end
		state.lastCue=os.clock()
		sound:Stop()
		sound.Name=urgent and "BLACKWOOD_CreatureAttack" or "BLACKWOOD_CreatureVoice"
		sound.PlaybackSpeed=pitch*random:NextNumber(.94,1.06)
		sound.Volume=urgent and .34 or .20
		sound:Play()
	end
	table.insert(state.connections,model:GetAttributeChangedSignal("AIState"):Connect(function()
		local action=tostring(model:GetAttribute("AIState") or "")
		if action=="Chase" or action=="Bite" or action=="Lunge" or action=="Dead" or action:find("Attack") then cue(action) end
	end))
	table.insert(state.connections,model:GetAttributeChangedSignal("BossAction"):Connect(function()
		local action=tostring(model:GetAttribute("BossAction") or "")
		if action:find("Roar") or action:find("Awaken") then cue("Attack") end
	end))
	state.cue=cue
end
-- Streaming can deliver a model before its root/humanoid. Retry only on relevant descendants.
workspace.DescendantAdded:Connect(function(object)
 if object:IsA("Model") then task.defer(register,object)
 elseif object:IsA("Humanoid") or object.Name=="HumanoidRootPart" then
  local model=object.Parent
  if model and model:IsA("Model") then task.defer(register,model) end
 end
end)
for _,model in workspace:GetChildren() do register(model) end
local clock=0
RunService.Heartbeat:Connect(function(dt)
	clock+=dt
	if clock<.5 then return end
	clock=0
	for model,state in tracked do
		if not model.Parent then
			for _,connection in state.connections do connection:Disconnect() end
			tracked[model]=nil
		else
			local humanoid=model:FindFirstChildOfClass("Humanoid")
			if humanoid and humanoid.Health>0 and os.clock()>=state.nextIdle then
				state.nextIdle=os.clock()+random:NextNumber(10,19)
				state.cue("Idle")
			end
		end
	end
end)

